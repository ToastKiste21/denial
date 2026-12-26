//! Copies of the settings file for the day it cannot be read: one of the
//! last that could, to go on with, and the unreadable ones, which the next
//! change would otherwise replace for good. The settings may hold apps'
//! environment variables, so the copies are as private as the file.

use std::ffi::OsString;
use std::time::{SystemTime, UNIX_EPOCH};

use super::super::notification_server::Notification;
use super::*;

const BROKEN_COPIES: usize = 3;
const NOTIFICATION_CATEGORY: &str = "x-denial.settings";

/// What the session started with in place of an unreadable settings file.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub(crate) enum SettingsRecovery {
    /// The settings of the last start that could read them.
    LastGood,
    Defaults,
}

fn beside(path: &Path, suffix: &str) -> PathBuf {
    let mut name = path.file_name().map(OsString::from).unwrap_or_default();
    name.push(suffix);
    path.with_file_name(name)
}

fn good_path(path: &Path) -> PathBuf {
    beside(path, ".good")
}

/// Keeps `bytes`, which were just read and understood. They change rarely.
pub(super) fn keep_good(path: &Path, bytes: &[u8]) {
    let good = good_path(path);
    if read_settings_file(&good).is_ok_and(|kept| kept.as_deref() == Some(bytes)) {
        return;
    }
    if let Err(error) = atomic_file::atomic_replace_file(&good, bytes, true) {
        warn!(%error, path = %good.display(), "could not keep a copy of the Denial settings");
    }
}

/// The user's part of the last settings that could be read.
pub(super) fn last_good(path: &Path) -> Option<Map<String, Value>> {
    let bytes = read_settings_file(&good_path(path)).ok()??;
    user_layer(&bytes).ok()
}

/// The copies of unreadable files with their numbers, oldest first.
fn broken_copies(path: &Path) -> Vec<(u64, PathBuf)> {
    let prefix = beside(path, ".broken-");
    let (Some(directory), Some(prefix)) = (prefix.parent(), prefix.file_name()) else {
        return Vec::new();
    };
    let prefix = prefix.to_string_lossy().into_owned();
    let mut copies = fs::read_dir(directory)
        .into_iter()
        .flatten()
        .flatten()
        .filter_map(|entry| {
            let name = entry.file_name();
            let number = name.to_str()?.strip_prefix(&prefix)?.parse().ok()?;
            Some((number, entry.path()))
        })
        .collect::<Vec<_>>();
    copies.sort_unstable();
    copies
}

/// Keeps a copy of the unreadable file, numbered by the time in seconds.
/// Whether there is one now: without it nothing may replace the file.
pub(super) fn keep_broken(path: &Path, bytes: &[u8]) -> bool {
    let copies = broken_copies(path);
    // Each start until the next change finds the same file.
    if copies
        .iter()
        .any(|(_, copy)| read_settings_file(copy).is_ok_and(|kept| kept.as_deref() == Some(bytes)))
    {
        return true;
    }
    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_or(0, |time| time.as_secs());
    // Past the newest, also when the clock went back.
    let number = copies
        .last()
        .map_or(now, |(newest, _)| now.max(newest.saturating_add(1)));
    let copy = beside(path, &format!(".broken-{number}"));
    if let Err(error) = atomic_file::atomic_replace_file(&copy, bytes, true) {
        warn!(%error, path = %copy.display(), "could not keep a copy of the unreadable Denial settings");
        return false;
    }
    let surplus = (copies.len() + 1).saturating_sub(BROKEN_COPIES);
    for (_, old) in copies.iter().take(surplus) {
        if let Err(error) = fs::remove_file(old) {
            warn!(%error, path = %old.display(), "could not remove an old copy of unreadable Denial settings");
        }
    }
    true
}

impl SettingsRecovery {
    /// Tells the user, in the language the session speaks.
    pub(crate) fn notification(self, language: Option<&str>) -> Notification {
        let (summary, body) = match (language, self) {
            (Some("de"), Self::LastGood) => (
                "Einstellungen wiederhergestellt",
                "Die Einstellungsdatei war beschädigt. Es gelten die Einstellungen vom letzten Start.",
            ),
            (Some("de"), Self::Defaults) => (
                "Einstellungen zurückgesetzt",
                "Die Einstellungsdatei ist nicht lesbar. Eine Kopie liegt daneben, es gelten die Vorgaben.",
            ),
            (Some("zh"), Self::LastGood) => {
                ("设置已恢复", "设置文件已损坏。现在使用上次启动时的设置。")
            }
            (Some("zh"), Self::Defaults) => (
                "设置已重置",
                "无法读取设置文件。其副本已保存在同一文件夹中，现在使用默认设置。",
            ),
            (_, Self::LastGood) => (
                "Settings restored",
                "The settings file was damaged. The settings of the last start apply.",
            ),
            (_, Self::Defaults) => (
                "Settings reset",
                "The settings file cannot be read. A copy lies beside it, and the defaults apply.",
            ),
        };
        Notification::own(NOTIFICATION_CATEGORY, summary, body.to_owned())
    }
}
