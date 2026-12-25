//! Night light on an output whose display engine cannot tint, with the GLES
//! renderer: the GPU copies the scene through the tint, as it does for a
//! desktop look, but only while night light tints.
//!
//! Flutter draws straight into the buffers KMS shows until then. The event
//! loop hands a scene buffer for each of them over when the tint begins
//! (`attach_night_scenes`), and the raster thread moves a target's
//! framebuffer onto its scene when it next draws into that target. The
//! framebuffer keeps its name, which is all Flutter and the buffer broker
//! know of it, and the scene starts with what the buffer held, so partial
//! repaints go on as before. When the tint ends the framebuffer moves back
//! the same way. Neither rebuilds the output pools, which would restart the
//! shell.
//!
//! Captures read the scene (`night_scene`), without the tint, as they do
//! where the display engine tints.

use super::*;

#[derive(Default)]
pub(super) struct NightScenes {
    /// The outputs that tint, with a scene for each of their buffers.
    wanted: Vec<(OutputId, Vec<Dmabuf>)>,
    /// The scenes drawn into now, by their target's framebuffer.
    attached: Vec<(u32, Dmabuf)>,
}

impl NightScenes {
    fn wanted(&self, target: &GlTarget) -> Option<&Dmabuf> {
        self.wanted
            .iter()
            .find(|(output, _)| *output == target.output_id)
            .and_then(|(_, scenes)| scenes.get(target.buffer_index))
    }
}

impl FlutterGlHandler {
    /// Whether outputs start and stop copying their scenes while they run.
    /// The Vulkan shell draws into images its composer imported once: its
    /// pools are rebuilt instead (`output_color::night_in_pool`).
    pub(in crate::flutter_runtime) fn moves_night_scenes(&self) -> bool {
        self.scene_composer.is_none()
    }

    /// Whether any scene is handed over or drawn into: the raster thread's
    /// check per frame.
    pub(in crate::flutter_runtime) fn has_night_scenes(&self) -> bool {
        self.night_moves.load(Ordering::Acquire)
    }

    /// Whether `output` has scenes to tint from.
    pub(in crate::flutter_runtime) fn wants_night_scenes(&self, output: OutputId) -> bool {
        self.has_night_scenes()
            && lock(&self.night_scenes)
                .wanted
                .iter()
                .any(|(wanted, _)| *wanted == output)
    }

    /// Hands over one scene buffer per buffer of `output`. Its frames are
    /// copied from the next one drawn on.
    pub(in crate::flutter_runtime) fn attach_night_scenes(
        &self,
        output: OutputId,
        scenes: Vec<Dmabuf>,
    ) {
        let mut night = lock(&self.night_scenes);
        night.wanted.retain(|(wanted, _)| *wanted != output);
        night.wanted.push((output, scenes));
        self.night_moves.store(true, Ordering::Release);
    }

    /// `output` draws straight into the buffers KMS shows again, each once it
    /// is off the screen and another frame is drawn.
    pub(in crate::flutter_runtime) fn detach_night_scenes(&self, output: OutputId) {
        lock(&self.night_scenes)
            .wanted
            .retain(|(wanted, _)| *wanted != output);
    }

    /// The scene behind buffer `index` of `output`, when the buffer holds a
    /// tinted copy of one. A buffer on screen keeps it until it is drawn
    /// into again.
    pub(in crate::flutter_runtime) fn night_scene(
        &self,
        output: OutputId,
        index: usize,
    ) -> Option<Dmabuf> {
        if !self.has_night_scenes() {
            return None;
        }
        let framebuffer = self
            .target_info
            .iter()
            .find(|target| target.output_id == output && target.buffer_index == index)?
            .render_framebuffer;
        lock(&self.night_scenes)
            .attached
            .iter()
            .find(|(attached, _)| *attached == framebuffer)
            .map(|(_, scene)| scene.clone())
    }

    /// Whether the frame drawn into `info`'s framebuffer is copied into the
    /// buffer KMS shows.
    pub(super) fn needs_blit(&self, info: &GlTargetInfo) -> bool {
        info.needs_blit
            || (self.has_night_scenes()
                && lock(&self.targets)
                    .iter()
                    .find(|target| target.render_framebuffer == info.render_framebuffer)
                    .is_some_and(|target| target.needs_blit()))
    }

    /// Moves `framebuffer` onto its scene, or back when night light is off,
    /// before Flutter draws into it. The buffers nobody uses now go back with
    /// it: one the display seldom needs would keep its scene. Raster thread,
    /// context current.
    pub(super) fn sync_night_scene(&self, framebuffer: u32) {
        if !self.has_night_scenes() {
            return;
        }
        let (Some(gl), Ok(copy)) = (self.loaded_gl(), self.ensure_shader_blit()) else {
            return;
        };
        // Only this thread takes a buffer to draw into, so these stay idle.
        let idle = lock(&self.broker).idle_framebuffers();
        let mut night = lock(&self.night_scenes);
        let mut targets = lock(&self.targets);
        for target in targets.iter_mut() {
            let drawn = target.render_framebuffer == framebuffer;
            let scene = night.wanted(target).cloned();
            if target.night_scene
                && scene.is_none()
                && (drawn || idle.contains(&target.render_framebuffer))
            {
                self.leave_scene(gl, copy, target, &mut night);
            } else if drawn
                && !target.needs_blit()
                && let Some(scene) = scene
            {
                self.enter_scene(gl, copy, target, scene, &mut night);
            }
        }
        if night.wanted.is_empty() && night.attached.is_empty() {
            self.night_moves.store(false, Ordering::Release);
        }
    }

    fn enter_scene(
        &self,
        gl: GlApi,
        copy: ShaderBlit,
        target: &mut GlTarget,
        scene: Dmabuf,
        night: &mut NightScenes,
    ) {
        let moved = self.import_scene(gl, &scene).and_then(|(image, texture)| {
            move_to_scene(gl, copy, target, texture).inspect_err(|_| {
                // SAFETY: the raster context is current and both were made
                // in it just now.
                unsafe { (gl.delete_textures)(1, &texture) };
                self.destroy_image(image);
            })?;
            target.render_image = image;
            Ok(())
        });
        match moved {
            Ok(()) => night.attached.push((target.render_framebuffer, scene)),
            Err(error) => {
                let output = target.output_id;
                warn!(
                    ?output,
                    %error,
                    "could not draw the scene beside the screen's buffer; night light stays off there"
                );
                crate::output_color::refuse_night_copy(output);
                night.wanted.retain(|(wanted, _)| *wanted != output);
            }
        }
    }

    fn leave_scene(
        &self,
        gl: GlApi,
        copy: ShaderBlit,
        target: &mut GlTarget,
        night: &mut NightScenes,
    ) {
        if let Err(error) = move_to_scanout(gl, copy, target) {
            warn!(output = ?target.output_id, error = format_args!("{error:#x}"), "could not hand the scene back to the screen's buffer");
        }
        self.destroy_image(mem::take(&mut target.render_image));
        night
            .attached
            .retain(|(attached, _)| *attached != target.render_framebuffer);
    }

    /// `scene` as an EGL image and the texture it backs.
    fn import_scene(&self, gl: GlApi, scene: &Dmabuf) -> Result<(usize, u32), String> {
        let view = render_view(scene).map_err(|error| error.to_string())?;
        let image = lock(&self.render_context)
            .display()
            .create_image_from_dmabuf(&view)
            .map_err(|error| error.to_string())?;
        // SAFETY: the raster context is current, the image is live, and the
        // previous binding is restored.
        let (texture, error) = unsafe {
            let mut previous = 0;
            let mut texture = 0;
            (gl.get_integer_v)(gl::TEXTURE_BINDING_2D, &mut previous);
            clear_errors(gl);
            (gl.gen_textures)(1, &mut texture);
            (gl.bind_texture)(gl::TEXTURE_2D, texture);
            for (name, value) in [
                (gl::TEXTURE_MIN_FILTER, gl::NEAREST),
                (gl::TEXTURE_MAG_FILTER, gl::NEAREST),
                (gl::TEXTURE_WRAP_S, gl::CLAMP_TO_EDGE),
                (gl::TEXTURE_WRAP_T, gl::CLAMP_TO_EDGE),
            ] {
                (gl.tex_parameter_i)(gl::TEXTURE_2D, name, value as i32);
            }
            (gl.image_target_texture)(gl::TEXTURE_2D, image.cast());
            let error = (gl.get_error)();
            (gl.bind_texture)(gl::TEXTURE_2D, previous as u32);
            (texture, error)
        };
        if texture == 0 || error != gl::NO_ERROR {
            // SAFETY: as above; zero is ignored.
            unsafe { (gl.delete_textures)(1, &texture) };
            self.destroy_image(image as usize);
            return Err(format!("scene texture: error {error:#x}"));
        }
        Ok((image as usize, texture))
    }

    fn destroy_image(&self, image: usize) {
        if image != 0 {
            // SAFETY: the image was made on this display and is destroyed
            // once; GL keeps the storage while a texture uses it.
            unsafe {
                egl_ffi::egl::DestroyImageKHR(
                    self.display.handle,
                    image as egl_ffi::egl::types::EGLImageKHR,
                );
            }
        }
    }
}

/// Attributes the next error to the calls that follow.
fn clear_errors(gl: GlApi) {
    for _ in 0..8 {
        // SAFETY: the raster context is current.
        if unsafe { (gl.get_error)() } == gl::NO_ERROR {
            break;
        }
    }
}

/// Puts `framebuffer`'s colour onto `texture` and says whether it can be
/// drawn into. The bindings stay as they were.
fn attach_colour(gl: GlApi, framebuffer: u32, texture: u32) -> Result<(), String> {
    // SAFETY: the raster context is current and both names are live in it.
    let (status, error) = unsafe {
        let mut previous = 0;
        (gl.get_integer_v)(gl::DRAW_FRAMEBUFFER_BINDING, &mut previous);
        clear_errors(gl);
        (gl.bind_framebuffer)(gl::DRAW_FRAMEBUFFER, framebuffer);
        (gl.framebuffer_texture_2d)(
            gl::DRAW_FRAMEBUFFER,
            gl::COLOR_ATTACHMENT0,
            gl::TEXTURE_2D,
            texture,
            0,
        );
        let status = (gl.check_framebuffer_status)(gl::DRAW_FRAMEBUFFER);
        let error = (gl.get_error)();
        (gl.bind_framebuffer)(gl::DRAW_FRAMEBUFFER, previous as u32);
        (status, error)
    };
    if status != gl::FRAMEBUFFER_COMPLETE || error != gl::NO_ERROR {
        return Err(format!("framebuffer status {status:#x}, error {error:#x}"));
    }
    Ok(())
}

/// Makes `target` draw into `scene` instead of its scanout buffer. The scene
/// takes over what the buffer holds. A failure leaves the target as it was.
fn move_to_scene(
    gl: GlApi,
    copy: ShaderBlit,
    target: &mut GlTarget,
    scene: u32,
) -> Result<(), String> {
    let drawn = target.render_framebuffer;
    let mut scanout = 0;
    // SAFETY: the raster context is current.
    unsafe { (gl.gen_framebuffers)(1, &mut scanout) };
    let moved = attach_colour(gl, scanout, target.scanout_texture)
        .and_then(|()| attach_colour(gl, drawn, scene))
        .and_then(|()| {
            copy_to_scanout(
                gl,
                target.scanout_texture,
                drawn,
                target.size,
                copy,
                CopyColor::default(),
                None,
            )
            .map_err(|error| format!("first copy: {error:#x}"))
        });
    if let Err(error) = moved {
        let _ = attach_colour(gl, drawn, target.scanout_texture);
        // SAFETY: the raster context is current and `scanout` was made above.
        unsafe { (gl.delete_framebuffers)(1, &scanout) };
        return Err(error);
    }
    target.render_texture = scene;
    target.scanout_framebuffer = scanout;
    target.night_scene = true;
    target.copied = None;
    Ok(())
}

/// Undoes `move_to_scene`: the scanout buffer takes the scene, untinted, and
/// `target` draws into it again.
fn move_to_scanout(gl: GlApi, copy: ShaderBlit, target: &mut GlTarget) -> Result<(), u32> {
    let copied = copy_to_scanout(
        gl,
        target.render_texture,
        target.scanout_framebuffer,
        target.size,
        copy,
        CopyColor::default(),
        None,
    );
    let attached = attach_colour(gl, target.render_framebuffer, target.scanout_texture);
    // SAFETY: the raster context is current; both were made for the scene and
    // nothing names them any more.
    unsafe {
        (gl.delete_framebuffers)(1, &target.scanout_framebuffer);
        (gl.delete_textures)(1, &target.render_texture);
    }
    target.scanout_framebuffer = target.render_framebuffer;
    target.render_texture = 0;
    target.night_scene = false;
    target.copied = None;
    attached.map_err(|_| gl::INVALID_FRAMEBUFFER_OPERATION)?;
    copied
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::night_light::NightStage;
    use smithay::backend::egl::{EGLContext, EGLDevice, EGLDisplay};

    type ReadPixels = unsafe extern "system" fn(i32, i32, i32, i32, u32, u32, *mut c_void);
    type ClearColor = unsafe extern "system" fn(f32, f32, f32, f32);
    type Clear = unsafe extern "system" fn(u32);

    const SIZE: PixelSize = PixelSize {
        width: 32,
        height: 32,
    };

    /// Mesa's software renderer, current on this thread.
    fn software_gles() -> (GlApi, EGLContext) {
        let device = EGLDevice::enumerate()
            .expect("EGL devices")
            .find(EGLDevice::is_software)
            .expect("a software EGL device");
        // SAFETY: the display has no native handle that could go away.
        let display = unsafe { EGLDisplay::new(device) }.expect("EGL display");
        let context = EGLContext::new(&display).expect("GLES context");
        // SAFETY: the context is new and current nowhere else.
        unsafe { context.make_current() }.expect("current context");
        (GlApi::load().expect("GLES"), context)
    }

    fn symbol<T: Copy>(name: &str) -> T {
        assert_eq!(size_of::<T>(), size_of::<*const c_void>());
        // SAFETY: each caller names a GLES function and gives its signature.
        unsafe { mem::transmute_copy(&get_proc_address(name)) }
    }

    fn texture(gl: GlApi, format: u32) -> u32 {
        let kind = match format {
            gl::RGB10_A2 => gl::UNSIGNED_INT_2_10_10_10_REV,
            _ => gl::UNSIGNED_BYTE,
        };
        let mut texture = 0;
        // SAFETY: the context is current; no pixels are read.
        unsafe {
            (gl.gen_textures)(1, &mut texture);
            (gl.bind_texture)(gl::TEXTURE_2D, texture);
            (gl.tex_parameter_i)(gl::TEXTURE_2D, gl::TEXTURE_MIN_FILTER, gl::NEAREST as i32);
            (gl.tex_image_2d)(
                gl::TEXTURE_2D,
                0,
                format as i32,
                SIZE.width as i32,
                SIZE.height as i32,
                0,
                gl::RGBA,
                kind,
                ptr::null(),
            );
            (gl.bind_texture)(gl::TEXTURE_2D, 0);
        }
        texture
    }

    /// An output buffer Flutter draws straight into.
    fn direct_target(gl: GlApi, format: u32) -> GlTarget {
        let scanout = texture(gl, format);
        let mut drawn = 0;
        // SAFETY: the context is current.
        unsafe { (gl.gen_framebuffers)(1, &mut drawn) };
        attach_colour(gl, drawn, scanout).unwrap();
        let output = OutputId(1);
        GlTarget {
            output_id: output,
            render_view_id: RenderViewId::for_output(output).unwrap(),
            configuration_generation: 1,
            size: SIZE,
            buffer_index: 0,
            gl_backed: true,
            scanout_image: 0,
            render_image: 0,
            scanout_texture: scanout,
            scanout_framebuffer: drawn,
            render_texture: 0,
            render_framebuffer: drawn,
            gl_format: format,
            gamut: None,
            pq_white: 0.0,
            copied: None,
            night_scene: false,
        }
    }

    /// Fills `rows` of `framebuffer`, as Flutter repaints a part of it.
    fn draw(gl: GlApi, framebuffer: u32, rows: std::ops::Range<i32>, grey: f32) {
        // SAFETY: the context is current.
        unsafe {
            (gl.bind_framebuffer)(gl::FRAMEBUFFER, framebuffer);
            (gl.enable)(gl::SCISSOR_TEST);
            (gl.scissor)(0, rows.start, SIZE.width as i32, rows.len() as i32);
            symbol::<ClearColor>("glClearColor")(grey, grey, grey, 1.0);
            symbol::<Clear>("glClear")(gl::COLOR_BUFFER_BIT);
            (gl.disable)(gl::SCISSOR_TEST);
            (gl.bind_framebuffer)(gl::FRAMEBUFFER, 0);
        }
    }

    /// The colour of `texture` at `row`, 0 to 1.
    fn colour(gl: GlApi, texture: u32, row: i32) -> [f32; 3] {
        let mut framebuffer = 0;
        let mut bytes = [0u8; 4];
        // SAFETY: the context is current and one RGBA pixel fits `bytes`.
        unsafe {
            (gl.gen_framebuffers)(1, &mut framebuffer);
            (gl.bind_framebuffer)(gl::FRAMEBUFFER, framebuffer);
            (gl.framebuffer_texture_2d)(
                gl::FRAMEBUFFER,
                gl::COLOR_ATTACHMENT0,
                gl::TEXTURE_2D,
                texture,
                0,
            );
            symbol::<ReadPixels>("glReadPixels")(
                16,
                row,
                1,
                1,
                gl::RGBA,
                gl::UNSIGNED_BYTE,
                bytes.as_mut_ptr().cast(),
            );
            assert_eq!((gl.get_error)(), gl::NO_ERROR);
            (gl.bind_framebuffer)(gl::FRAMEBUFFER, 0);
            (gl.delete_framebuffers)(1, &framebuffer);
        }
        [0, 1, 2].map(|channel| f32::from(bytes[channel]) / 255.0)
    }

    fn near(seen: [f32; 3], wanted: [f32; 3]) -> bool {
        seen.iter()
            .zip(wanted)
            .all(|(seen, wanted)| (seen - wanted).abs() < 1.5 / 255.0)
    }

    #[test]
    #[ignore = "needs Mesa's software EGL device"]
    fn a_white_screen_turns_warm_and_white_again_without_a_copy_left() {
        let (gl, _context) = software_gles();
        let copy = create_shader_blit(gl).expect("copy program");
        let night = NightStage::new(1.0, 0.4).gains.map(|gain| gain as f32);
        for format in [gl::RGBA8, gl::RGB10_A2] {
            let mut target = direct_target(gl, format);
            let (scanout, drawn) = (target.scanout_texture, target.render_framebuffer);
            let present = |target: &GlTarget, area: Option<&[[i32; 4]]>| {
                copy_to_scanout(
                    gl,
                    target.render_texture,
                    target.scanout_framebuffer,
                    SIZE,
                    copy,
                    CopyColor {
                        night: Some(night),
                        ..CopyColor::default()
                    },
                    area,
                )
                .unwrap();
            };

            // Off: Flutter draws into the buffer KMS shows.
            draw(gl, drawn, 0..32, 1.0);
            assert!(!target.needs_blit());
            let off = colour(gl, scanout, 4);
            assert!(near(off, [1.0; 3]), "{off:?}");

            // On: the framebuffer Flutter knows is another one's now, and
            // what it held came along.
            move_to_scene(gl, copy, &mut target, texture(gl, format)).unwrap();
            assert!(target.needs_blit() && target.render_framebuffer == drawn);
            assert_eq!(target.frame_texture(), target.render_texture);
            present(&target, None);
            let on = colour(gl, scanout, 4);
            assert!(near(on, night), "{on:?} is not {night:?}");
            println!("{format:#x}: white {off:?}, with night light {on:?}");
            // A capture reads white.
            assert!(near(colour(gl, target.render_texture, 4), [1.0; 3]));

            // A partial repaint copies its part alone, tinted once.
            draw(gl, drawn, 16..32, 0.5);
            present(&target, Some(&[[0, 16, 32, 16]]));
            assert!(near(colour(gl, scanout, 24), night.map(|gain| gain * 0.5)));
            assert!(near(colour(gl, scanout, 4), night));

            // Off again: the buffer holds the scene and takes the next
            // drawing without a copy.
            move_to_scanout(gl, copy, &mut target).unwrap();
            assert!(!target.needs_blit() && !target.night_scene);
            assert_eq!(target.scanout_framebuffer, drawn);
            assert_eq!(target.render_texture, 0);
            assert!(near(colour(gl, scanout, 4), [1.0; 3]));
            assert!(near(colour(gl, scanout, 24), [0.5; 3]));
            draw(gl, drawn, 0..8, 0.25);
            assert!(near(colour(gl, scanout, 4), [0.25; 3]));
        }
    }

    #[test]
    #[ignore = "needs Mesa's software EGL device"]
    fn a_scene_that_cannot_be_drawn_into_leaves_the_screen_as_it_was() {
        let (gl, _context) = software_gles();
        let copy = create_shader_blit(gl).expect("copy program");
        let mut target = direct_target(gl, gl::RGBA8);
        let (scanout, drawn) = (target.scanout_texture, target.render_framebuffer);
        draw(gl, drawn, 0..32, 1.0);
        // No texture at all makes the framebuffer incomplete.
        assert!(move_to_scene(gl, copy, &mut target, 0).is_err());
        assert!(!target.needs_blit() && !target.night_scene);
        draw(gl, drawn, 0..32, 0.5);
        assert!(near(colour(gl, scanout, 4), [0.5; 3]));
    }
}
