//! The camera in front on the phone. Its picture is upright for the phone
//! held upright, so the screen keeps that way round while it is there.

use smithay::reexports::wayland_server::Resource;
use smithay::reexports::wayland_server::protocol::wl_surface::WlSurface;

use super::WaylandFrontend;
use super::managed_window::ManagedWindow;
use crate::flutter_runtime::system_command::LOCKED_CAMERA_APP;

const CAMERA_APP: &str = "org.denialwm.Camera";

/// The title the camera gives its window, in every language, while it shows
/// photos in place of the viewfinder.
const PHOTOS_TITLE: &str = "Camera photos";

fn is_camera(app_id: &str) -> bool {
    app_id == CAMERA_APP || app_id == LOCKED_CAMERA_APP
}

/// A camera that does not say so shows its viewfinder: its volume keys must
/// not stop being the shutter.
fn shows_viewfinder(title: &str) -> bool {
    title != PHOTOS_TITLE
}

impl WaylandFrontend {
    /// The camera's root surface while its window is the phone's front one:
    /// the topmost that is neither minimized nor under the lock screen.
    pub(crate) fn camera_in_front(&self) -> Option<WlSurface> {
        self.front_camera().map(|(_, root)| root)
    }

    /// [`Self::camera_in_front`], unless it shows photos already taken.
    pub(super) fn viewfinder_in_front(&self) -> Option<WlSurface> {
        self.front_camera()
            .filter(|(camera, _)| shows_viewfinder(&camera.metadata().0))
            .map(|(_, root)| root)
    }

    fn front_camera(&self) -> Option<(ManagedWindow<'_>, WlSurface)> {
        if !self.mobile_shell {
            return None;
        }
        let (window, root) = self.space.elements().rev().find_map(|window| {
            if self.window_covered(window) || !self.window_on_phone(window) {
                return None;
            }
            let root = self.window_root_surface(window)?;
            (!self.surface_is_minimized(&root.id())).then_some((window, root))
        })?;
        let managed = ManagedWindow::new(window)?;
        managed
            .identity()
            .is_some_and(|identity| is_camera(identity.app_id()))
            .then_some((managed, root))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_camera_and_the_lock_screens_camera_are_cameras() {
        assert!(is_camera("org.denialwm.Camera"));
        assert!(is_camera("org.denialwm.Camera.Locked"));
        for other in ["", "org.denialwm.Camera.Other", "org.denialwm.Gallery"] {
            assert!(!is_camera(other), "{other}");
        }
    }

    #[test]
    fn only_the_title_of_its_photos_says_that_the_viewfinder_is_gone() {
        assert!(!shows_viewfinder("Camera photos"));
        for title in ["", "Camera", "Kamera", "相机"] {
            assert!(shows_viewfinder(title), "{title}");
        }
    }
}
