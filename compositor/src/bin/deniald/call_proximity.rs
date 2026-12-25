//! Keeps the phone's screen dark while it is at the ear during a call.
//!
//! The screen turns off without the lock and without the always-on clock, and
//! lights again when the phone leaves the ear or the call ends. Touches on a
//! dark screen reach nothing, so a cheek cannot press anything.
//!
//! Where the touchscreen is what senses the ear, the panel cannot turn off:
//! its touch controller would sleep with it and never tell that the phone left
//! the ear. Such a device has a root-owned profile,
//! `/etc/denial/call-proximity.json`, that names the panel's backlight:
//!
//! ```json
//! { "output": "DSI-1", "backlight": "/sys/class/backlight/lm36273-backlight" }
//! ```
//!
//! Then only the backlight goes off, through its `bl_power`, and the panel
//! stays on. `bl_power` also comes back on its own when the panel is next
//! turned off and on, whatever became of this process. The profile is read
//! when a call starts. The user of the session must be able to write
//! `bl_power`; where that fails, the screen stays lit during a call.

use std::fs::{self, File, OpenOptions};
use std::os::unix::fs::{FileExt, MetadataExt};
use std::path::{Path, PathBuf};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::thread;
use std::time::Instant;

use denial_core::topology::OutputId;
use serde::Deserialize;
use tracing::{info, warn};

use super::RuntimeState;
use super::kms_state::Scanout;
use super::output_policy;
use super::system_sensor::{ProxySensor, Reading, SystemSensor};

const PROFILE_PATH: &str = "/etc/denial/call-proximity.json";

/// Whether something is close to the screen.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub(super) struct Near(pub(super) bool);

impl Reading for Near {
    const SENSOR: &'static str = "proximity";
    const PRESENT: &'static str = "HasProximity";
    const PROPERTY: &'static str = "Near";
    const PROXY: ProxySensor = ProxySensor {
        claim: "ClaimProximity",
        release: "ReleaseProximity",
        present: "HasProximity",
        property: "ProximityNear",
        requires: None,
    };
    const NONE: Self = Self(false);
    // The last call may have ended at the ear.
    const STARTS_WITH_LAST: bool = false;

    type Value = bool;

    fn read(value: bool) -> Self {
        Self(value)
    }
}

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
struct Profile {
    output: String,
    backlight: PathBuf,
}

impl Profile {
    /// None without a profile: the panel turns off as usual.
    fn load(path: &Path) -> Option<Result<Self, String>> {
        let metadata = match fs::symlink_metadata(path) {
            Ok(metadata) => metadata,
            Err(error) if error.kind() == std::io::ErrorKind::NotFound => return None,
            Err(error) => return Some(Err(error.to_string())),
        };
        if !metadata.is_file()
            || metadata.uid() != 0
            || metadata.mode() & 0o022 != 0
            || metadata.len() > 4096
        {
            return Some(Err(
                "profile must be a root-owned, protected regular file".into()
            ));
        }
        Some(
            fs::read(path)
                .map_err(|error| error.to_string())
                .and_then(|bytes| {
                    serde_json::from_slice(&bytes).map_err(|error| error.to_string())
                }),
        )
    }
}

/// `FB_BLANK_UNBLANK` and `FB_BLANK_POWERDOWN`, as the kernel's `bl_power`
/// takes them.
const LIT: &[u8] = b"0";
const DARK: &[u8] = b"4";

/// A panel's backlight, switched on a thread of its own: the write waits for
/// a slow bus. The light is on again once this is dropped.
#[derive(Debug)]
struct Backlight {
    output: String,
    switch: Sender<bool>,
}

impl Backlight {
    fn open(profile: Profile) -> Result<Self, String> {
        let path = profile.backlight.join("bl_power");
        let file = OpenOptions::new()
            .write(true)
            .open(&path)
            .map_err(|error| format!("{}: {error}", path.display()))?;
        let (switch, switched) = channel();
        thread::Builder::new()
            .name("denial-backlight".into())
            .spawn(move || {
                crate::cpu_scheduling::normalize_current_worker("backlight");
                run_backlight(&file, &switched);
            })
            .map_err(|error| error.to_string())?;
        Ok(Self {
            output: profile.output,
            switch,
        })
    }

    fn set(&self, lit: bool) {
        // The thread only ends with the sender.
        let _ = self.switch.send(lit);
    }
}

fn run_backlight(file: &File, switched: &Receiver<bool>) {
    let write = |lit: bool| {
        if let Err(error) = file.write_all_at(if lit { LIT } else { DARK }, 0) {
            warn!(%error, lit, "could not switch the backlight for the ear");
        }
    };
    let mut now_lit = true;
    while let Ok(lit) = switched.recv() {
        write(lit);
        now_lit = lit;
    }
    if !now_lit {
        write(true);
    }
}

/// How the screen goes dark for the ear, settled when a call starts.
#[derive(Debug)]
enum Way {
    /// The panel turns off.
    Panel,
    /// Only the backlight does.
    Backlight(Backlight),
    /// The device has to use its backlight and cannot.
    Unable,
}

impl Way {
    fn of_device() -> Self {
        match Profile::load(Path::new(PROFILE_PATH))
            .map(|profile| profile.and_then(Backlight::open))
        {
            None => Self::Panel,
            Some(Ok(backlight)) => {
                info!(output = %backlight.output, "in calls the backlight goes off at the ear");
                Self::Backlight(backlight)
            }
            Some(Err(error)) => {
                warn!(%error, "the screen stays lit at the ear: call proximity profile rejected");
                Self::Unable
            }
        }
    }
}

#[derive(Default)]
pub(super) struct CallProximity {
    near: bool,
    /// The panel turned dark for the ear.
    dark: Option<OutputId>,
    /// `dark` is lit but for its backlight.
    covered: bool,
    way: Option<Way>,
    /// Whether an earlier process may have left the backlight off.
    checked: bool,
}

impl CallProximity {
    pub(super) fn note(&mut self, Near(near): Near) {
        self.near = near;
    }

    pub(super) fn keeps_dark(&self, output: OutputId) -> bool {
        self.dark == Some(output)
    }

    /// Whether `output` shows nothing although its panel is on: to the user it
    /// is dark, and so are its touches.
    pub(super) fn covers(&self, output: OutputId) -> bool {
        self.covered && self.dark == Some(output)
    }

    /// The output that `covers` is true for.
    pub(super) fn covered(&self) -> Option<OutputId> {
        self.dark.filter(|_| self.covered)
    }

    /// Lights a covered screen, for the power button too. It stays lit until
    /// the phone has left the ear and is back there.
    pub(super) fn uncover(&mut self) -> bool {
        if !std::mem::take(&mut self.covered) {
            return false;
        }
        if let Some(Way::Backlight(backlight)) = &self.way {
            backlight.set(true);
        }
        true
    }

    /// The panel's new state, if it changes: `panel` is the phone's
    /// panel while it is lit.
    fn turn(&mut self, on_call: bool, panel: Option<OutputId>) -> Option<(OutputId, bool)> {
        self.near &= on_call;
        match (self.near, self.dark) {
            (true, None) => {
                self.dark = panel;
                panel.map(|panel| (panel, false))
            }
            (false, Some(panel)) => {
                self.dark = None;
                Some((panel, true))
            }
            _ => None,
        }
    }
}

/// A process that ended at the ear left the light off, and the panel may have
/// stayed on since.
fn light_leftover(panel: &str) {
    let Some(Ok(profile)) = Profile::load(Path::new(PROFILE_PATH)) else {
        return;
    };
    let path = profile.backlight.join("bl_power");
    if profile.output != panel || fs::read(&path).is_ok_and(|power| power.trim_ascii() == LIT) {
        return;
    }
    match OpenOptions::new()
        .write(true)
        .open(&path)
        .and_then(|file| file.write_all_at(LIT, 0))
    {
        Ok(()) => info!("switched the backlight on that the ear had left off"),
        Err(error) => warn!(%error, "could not switch the backlight on"),
    }
}

pub(super) fn synchronize(sensor: &SystemSensor, scanouts: &[Scanout], events: &mut RuntimeState) {
    let on_call = events.phone_call_under_way();
    let panel = scanouts
        .iter()
        .find(|scanout| scanout.powered && output_policy::is_internal_panel(&scanout.output.name))
        .filter(|scanout| !events.ambient_display.covers(scanout.output.id));
    if let Some(panel) = panel
        && !std::mem::replace(&mut events.call_proximity.checked, true)
    {
        light_leftover(&panel.output.name);
    }
    if on_call && events.call_proximity.way.is_none() {
        events.call_proximity.way = Some(Way::of_device());
    }
    let panel = match &events.call_proximity.way {
        Some(Way::Backlight(backlight)) => {
            panel.filter(|panel| panel.output.name == backlight.output)
        }
        Some(Way::Unable) => None,
        Some(Way::Panel) | None => panel,
    }
    .map(|panel| panel.output.id);
    sensor.set_wanted(on_call && !matches!(events.call_proximity.way, Some(Way::Unable)));
    match events.call_proximity.turn(on_call, panel) {
        None => {}
        Some((output, true)) => {
            events.call_proximity.uncover();
            let request = events.idle_policy.wake_output_now(output, Instant::now());
            events.queue_idle_power_requests([request]);
            info!("lit the screen: the phone left the ear or the call ended");
        }
        Some((output, false)) => {
            let call = &mut events.call_proximity;
            if let Some(Way::Backlight(backlight)) = &call.way {
                backlight.set(false);
                call.covered = true;
                info!("switched the backlight off: the phone is at the ear");
            } else {
                events.output_power_requests.insert(output, false);
                info!("turned the screen off: the phone is at the ear");
            }
        }
    }
    if !on_call {
        events.call_proximity.way = None;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const PANEL: OutputId = OutputId(1);

    #[test]
    fn ear_turns_the_screen_off_once_and_back_on() {
        let mut call = CallProximity::default();
        assert_eq!(call.turn(true, Some(PANEL)), None);
        call.note(Near(true));
        assert_eq!(call.turn(true, Some(PANEL)), Some((PANEL, false)));
        assert!(call.keeps_dark(PANEL));
        assert_eq!(call.turn(true, None), None);
        call.note(Near(false));
        assert_eq!(call.turn(true, None), Some((PANEL, true)));
        assert!(!call.keeps_dark(PANEL));
    }

    #[test]
    fn hanging_up_at_the_ear_lights_the_screen() {
        let mut call = CallProximity::default();
        call.note(Near(true));
        call.turn(true, Some(PANEL));
        assert_eq!(call.turn(false, None), Some((PANEL, true)));
        assert_eq!(call.turn(true, Some(PANEL)), None);
    }

    #[test]
    fn a_dark_screen_stays_as_it_is() {
        let mut call = CallProximity::default();
        call.note(Near(true));
        assert_eq!(call.turn(true, None), None);
        call.note(Near(false));
        assert_eq!(call.turn(true, None), None);
    }

    /// A folder with a `bl_power` in it, as under `/sys/class/backlight`.
    fn backlight(name: &str) -> PathBuf {
        let folder =
            std::env::temp_dir().join(format!("denial-backlight-{name}-{}", std::process::id()));
        fs::create_dir_all(&folder).unwrap();
        fs::write(folder.join("bl_power"), LIT).unwrap();
        folder
    }

    fn becomes(folder: &Path, power: &[u8]) -> bool {
        (0..200).any(|_| {
            thread::sleep(std::time::Duration::from_millis(5));
            fs::read(folder.join("bl_power")).unwrap() == power
        })
    }

    #[test]
    fn the_power_button_lights_a_covered_screen_until_the_next_ear() {
        let folder = backlight("button");
        let mut call = CallProximity {
            way: Some(Way::Backlight(
                Backlight::open(Profile {
                    output: "DSI-1".into(),
                    backlight: folder.clone(),
                })
                .unwrap(),
            )),
            ..CallProximity::default()
        };
        call.note(Near(true));
        assert_eq!(call.turn(true, Some(PANEL)), Some((PANEL, false)));
        if let Some(Way::Backlight(backlight)) = &call.way {
            backlight.set(false);
        }
        call.covered = true;
        assert!(call.covers(PANEL) && becomes(&folder, DARK));
        assert!(call.uncover());
        assert!(!call.covers(PANEL) && becomes(&folder, LIT));
        // Still at the ear, and the panel is lit: it stays so.
        assert_eq!(call.turn(true, Some(PANEL)), None);
        assert!(!call.uncover());
        call.note(Near(false));
        assert_eq!(call.turn(true, Some(PANEL)), Some((PANEL, true)));
        call.note(Near(true));
        assert_eq!(call.turn(true, Some(PANEL)), Some((PANEL, false)));
        fs::remove_dir_all(folder).unwrap();
    }

    #[test]
    fn a_backlight_let_go_in_the_dark_lights() {
        let folder = backlight("drop");
        let light = Backlight::open(Profile {
            output: "DSI-1".into(),
            backlight: folder.clone(),
        })
        .unwrap();
        light.set(false);
        assert!(becomes(&folder, DARK));
        drop(light);
        assert!(becomes(&folder, LIT));
        fs::remove_dir_all(folder).unwrap();
    }

    #[test]
    fn a_profile_is_optional_but_must_be_right() {
        let path = std::env::temp_dir().join(format!("denial-call-{}.json", std::process::id()));
        assert!(Profile::load(&path).is_none());
        fs::write(&path, r#"{"output":"DSI-1","backlight":"/x"}"#).unwrap();
        // Not root's, so anybody could point the session at any file.
        assert!(matches!(Profile::load(&path), Some(Err(_))));
        fs::remove_file(&path).unwrap();
        assert!(serde_json::from_str::<Profile>(r#"{"output":"DSI-1"}"#).is_err());
        assert!(
            Backlight::open(Profile {
                output: "DSI-1".into(),
                backlight: "/nowhere".into(),
            })
            .is_err()
        );
    }
}
