//! The media keys of a wired headset or a keyboard. They steer what plays,
//! whichever app is in front, also under the lock screen.

use std::collections::HashSet;

use smithay::backend::input::Keycode;

use super::super::wire::MediaKey;

/// More than anyone presses between two rounds of the event loop.
const MAX_PENDING: usize = 16;

/// The only keys a locked session acts on this way.
const fn media_key(evdev_keycode: u32) -> Option<MediaKey> {
    Some(match evdev_keycode {
        163 => MediaKey::Next,
        164 => MediaKey::PlayPause,
        165 => MediaKey::Previous,
        166 => MediaKey::Stop,
        200 => MediaKey::Play,
        201 => MediaKey::Pause,
        _ => return None,
    })
}

pub(super) fn is_media_key(keycode: Keycode) -> bool {
    keycode.raw().checked_sub(8).and_then(media_key).is_some()
}

#[derive(Debug, Default)]
pub(crate) struct MediaKeys {
    pending: Vec<MediaKey>,
    /// Keys whose press was taken, so that no app gets a release alone.
    held: HashSet<u32>,
}

impl MediaKeys {
    /// Whether the key goes nowhere else. A press is taken when `free`: no
    /// shortcut of the user has it, and no app holds the shortcuts.
    pub(super) fn take(&mut self, evdev_keycode: u32, pressed: bool, free: bool) -> bool {
        if !pressed {
            return self.held.remove(&evdev_keycode);
        }
        let Some(key) = media_key(evdev_keycode).filter(|_| free) else {
            return false;
        };
        // A second device may repeat the press of a key still held.
        if self.held.insert(evdev_keycode) && self.pending.len() < MAX_PENDING {
            self.pending.push(key);
        }
        true
    }

    pub(super) fn release_all(&mut self) {
        self.held.clear();
    }

    pub(crate) fn pending(&self) -> bool {
        !self.pending.is_empty()
    }

    pub(crate) fn take_pending(&mut self) -> Vec<MediaKey> {
        std::mem::take(&mut self.pending)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_six_media_keys_are_taken() {
        let mut keys = MediaKeys::default();
        let taken = (0..=767)
            .filter(|code| keys.take(*code, true, true))
            .collect::<Vec<_>>();
        assert_eq!(taken, [163, 164, 165, 166, 200, 201]);
        assert_eq!(
            keys.take_pending(),
            [
                MediaKey::Next,
                MediaKey::PlayPause,
                MediaKey::Previous,
                MediaKey::Stop,
                MediaKey::Play,
                MediaKey::Pause,
            ]
        );
        assert!(!keys.pending());
    }

    #[test]
    fn a_press_counts_once_and_its_release_stays_here() {
        let mut keys = MediaKeys::default();
        assert!(keys.take(164, true, true));
        assert!(keys.take(164, true, true));
        // Released after an app took hold of the shortcuts.
        assert!(keys.take(164, false, false));
        assert_eq!(keys.take_pending(), [MediaKey::PlayPause]);
        assert!(!keys.take(164, false, true));
    }

    #[test]
    fn a_key_with_a_shortcut_or_for_an_app_is_left_alone() {
        let mut keys = MediaKeys::default();
        assert!(!keys.take(163, true, false));
        assert!(!keys.take(163, false, true));
        assert!(!keys.pending());
    }
}
