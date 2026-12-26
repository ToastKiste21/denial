//! What the volume keys do before they are volume: the first press quietens a
//! ringing alarm, and over the camera in front they are its shutter.

use smithay::backend::input::{InputTime, KeyState, Keycode};
use smithay::reexports::wayland_server::Resource;
use smithay::reexports::wayland_server::protocol::wl_keyboard;
use smithay::reexports::wayland_server::protocol::wl_surface::WlSurface;
use smithay::utils::SERIAL_COUNTER;

use super::super::RuntimeState;
use super::input::{VOLUME_KEYS, phone_panel_dark};
use super::input_timestamps::{self, InputDevice};

/// Where a held volume key went, so its release goes there too.
#[derive(Debug)]
pub(crate) enum HeldVolumeKey {
    /// Nowhere: its press quietened an alarm.
    Taken,
    /// To the camera. `entered` says that it got the keyboard for this key.
    Shutter { camera: WlSurface, entered: bool },
}

/// Whether the camera's viewfinder in front takes the volume keys. During a call and on a
/// dark screen they stay the volume, and so they do under a page that hides
/// the camera.
const fn is_shutter(viewfinder: bool, call: bool, dark: bool, page: bool) -> bool {
    viewfinder && !call && !dark && !page
}

/// True when the key goes nowhere else.
pub(super) fn take(
    state: &mut RuntimeState,
    keycode: Keycode,
    key_state: KeyState,
    time: InputTime,
) -> bool {
    if !VOLUME_KEYS.contains(&keycode.raw()) {
        return false;
    }
    if key_state == KeyState::Released {
        let Some(held) = state.held_volume_keys.remove(&keycode.raw()) else {
            return false;
        };
        release(state, keycode, held, time);
        return true;
    }
    let held = if state.quieten_alarm() {
        HeldVolumeKey::Taken
    } else {
        let camera = state
            .wayland
            .as_ref()
            .and_then(|frontend| frontend.viewfinder_in_front());
        if !is_shutter(
            camera.is_some(),
            !state.call_notifications.is_empty(),
            phone_panel_dark(state),
            state.phone_page_open,
        ) {
            return false;
        }
        let Some(camera) = camera else {
            return false;
        };
        let entered = press_shutter(state, &camera, keycode, time);
        HeldVolumeKey::Shutter { camera, entered }
    };
    state.held_volume_keys.insert(keycode.raw(), held);
    true
}

/// Balances every key still held, before the input devices are reset.
pub(super) fn release_all(state: &mut RuntimeState) {
    let held = std::mem::take(&mut state.held_volume_keys);
    for (keycode, held) in held {
        release(state, keycode.into(), held, InputTime::now());
    }
}

/// Only these two keys reach the camera this way. Over the lock screen the
/// seat's keyboard stays with the lock screen, so the camera is told of the
/// keyboard for the length of the press, and of no other key.
fn press_shutter(
    state: &mut RuntimeState,
    camera: &WlSurface,
    keycode: Keycode,
    time: InputTime,
) -> bool {
    let frontend = state.frontend();
    let (Some(keyboard), Some(client)) = (frontend.seat.get_keyboard(), camera.client()) else {
        return false;
    };
    let entered = !keyboard.client_of_object_has_focus(&camera.id());
    if entered {
        let modifiers = keyboard.modifier_state().serialized;
        for device in keyboard.client_keyboards(&client) {
            let serial = SERIAL_COUNTER.next_serial().into();
            device.enter(serial, camera, Vec::new());
            device.modifiers(serial, 0, 0, modifiers.locked, modifiers.layout_effective);
        }
    }
    send_key(state, camera, keycode, wl_keyboard::KeyState::Pressed, time);
    entered
}

fn release(state: &mut RuntimeState, keycode: Keycode, held: HeldVolumeKey, time: InputTime) {
    let HeldVolumeKey::Shutter { camera, entered } = held else {
        return;
    };
    if !camera.is_alive() {
        return;
    }
    send_key(
        state,
        &camera,
        keycode,
        wl_keyboard::KeyState::Released,
        time,
    );
    let frontend = state.frontend();
    if entered
        && let Some(keyboard) = frontend.seat.get_keyboard()
        && let Some(client) = camera.client()
        // It may have the keyboard for real by now.
        && !keyboard.client_of_object_has_focus(&camera.id())
    {
        for device in keyboard.client_keyboards(&client) {
            device.leave(SERIAL_COUNTER.next_serial().into(), &camera);
        }
    }
}

fn send_key(
    state: &RuntimeState,
    camera: &WlSurface,
    keycode: Keycode,
    key_state: wl_keyboard::KeyState,
    time: InputTime,
) {
    let frontend = state.frontend();
    let (Some(keyboard), Some(client)) = (frontend.seat.get_keyboard(), camera.client()) else {
        return;
    };
    input_timestamps::send(state, &frontend.seat, InputDevice::Keyboard, camera, time);
    for device in keyboard.client_keyboards(&client) {
        device.key(
            SERIAL_COUNTER.next_serial().into(),
            time.millis(),
            keycode.raw() - 8,
            key_state,
        );
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_volume_keys_are_the_shutter_only_of_a_lit_camera_without_a_call() {
        assert!(is_shutter(true, false, false, false));
        assert!(!is_shutter(false, false, false, false));
        assert!(!is_shutter(true, true, false, false));
        assert!(!is_shutter(true, false, true, false));
        assert!(!is_shutter(true, false, false, true));
    }
}
