//! Tells the shell when memory runs short.
//!
//! Android asks its applications to drop their caches when memory runs short,
//! and Denial does the same for its shell. The kernel's pressure stall
//! information (PSI) says when tasks wait for memory: a trigger on
//! `/proc/pressure/memory` wakes a thread of Denial's once tasks stalled for
//! long enough within a window, and the thread wakes the event loop. Nothing
//! runs while there is memory enough. The loop then lets Flutter drop what it
//! can build again, such as decoded images, and gives freed heap back to the
//! kernel.
//!
//! Without PSI, which some kernels leave out or switch off, Denial runs as
//! before.

use std::fs::OpenOptions;
use std::io::{self, Write};
use std::os::fd::{AsFd, AsRawFd, BorrowedFd, OwnedFd};
use std::path::Path;
use std::sync::Once;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::Duration;

use tracing::{info, warn};

/// The pressure of the whole system.
const SYSTEM_PRESSURE: &str = "/proc/pressure/memory";

/// Some task waited for memory for 150 ms within 2 s, 7.5 % of the time.
/// Android's lmkd begins to reclaim at 70 ms within 1 s. Without
/// CAP_SYS_RESOURCE a process may only watch whole multiples of 2 s.
const TRIGGER: &[u8] = b"some 150000 2000000\0";

/// The least time between two reports. Flutter decodes what it dropped again
/// when it next draws it; dropping it again right away would only cost time.
const COOLDOWN: Duration = Duration::from_secs(60);

static REPORTED: AtomicBool = AtomicBool::new(false);

/// Starts watching the system's memory pressure, once per process.
pub(super) fn watch() {
    static WATCH: Once = Once::new();
    WATCH.call_once(|| {
        if let Err(error) = start(Path::new(SYSTEM_PRESSURE)) {
            info!(%error, "memory pressure is not passed on to the shell");
        }
    });
}

/// Whether memory ran short since the last call.
pub(super) fn take_report() -> bool {
    REPORTED.swap(false, Ordering::AcqRel)
}

fn start(pressure: &Path) -> io::Result<()> {
    let trigger = arm(pressure, TRIGGER)?;
    std::thread::Builder::new()
        .name("denial-pressure".to_owned())
        .spawn(move || report(&trigger))?;
    Ok(())
}

/// Sets a trigger on a pressure file. It lasts as long as the descriptor.
fn arm(pressure: &Path, trigger: &[u8]) -> io::Result<OwnedFd> {
    let mut file = OpenOptions::new().read(true).write(true).open(pressure)?;
    file.write_all(trigger)?;
    Ok(file.into())
}

/// Reports each time the trigger fires, at most once per cooldown, until the
/// trigger goes away. A stall during the cooldown is reported right after it.
fn report(trigger: &OwnedFd) {
    loop {
        if let Err(error) = wait(trigger.as_fd()) {
            warn!(%error, "memory pressure is no longer passed on to the shell");
            return;
        }
        REPORTED.store(true, Ordering::Release);
        crate::loop_wake::wake();
        std::thread::sleep(COOLDOWN);
    }
}

/// Waits until the trigger fires.
fn wait(trigger: BorrowedFd<'_>) -> io::Result<()> {
    loop {
        let mut entry = libc::pollfd {
            fd: trigger.as_raw_fd(),
            events: libc::POLLPRI,
            revents: 0,
        };
        // SAFETY: one valid entry, which outlives the call.
        if unsafe { libc::poll(&mut entry, 1, -1) } < 0 {
            let error = io::Error::last_os_error();
            if error.kind() == io::ErrorKind::Interrupted {
                continue;
            }
            return Err(error);
        }
        // The kernel reports an error once the trigger is gone, as with the
        // control group it watched.
        if entry.revents & (libc::POLLERR | libc::POLLHUP | libc::POLLNVAL) != 0 {
            return Err(io::Error::other("the pressure trigger is gone"));
        }
        if entry.revents & libc::POLLPRI != 0 {
            return Ok(());
        }
    }
}

#[cfg(test)]
mod tests {
    use std::sync::mpsc;
    use std::time::Instant;

    use super::*;

    #[test]
    fn the_trigger_is_one_the_kernel_takes_from_any_process() {
        let text = std::str::from_utf8(TRIGGER.strip_suffix(b"\0").unwrap()).unwrap();
        let fields: Vec<&str> = text.split(' ').collect();
        let [kind, stall, window] = fields[..] else {
            panic!("unexpected trigger {text}");
        };
        let stall: u64 = stall.parse().unwrap();
        let window: u64 = window.parse().unwrap();
        assert_eq!(kind, "some");
        assert!(0 < stall && stall < window);
        assert_eq!(window % 2_000_000, 0);
        assert!(window <= 10_000_000);
    }

    #[test]
    fn a_kernel_without_pressure_files_starts_no_thread() {
        assert!(start(Path::new("/nonexistent/pressure/memory")).is_err());
    }

    #[test]
    fn the_kernel_accepts_the_trigger() {
        if !Path::new(SYSTEM_PRESSURE).exists() {
            return;
        }
        match arm(Path::new(SYSTEM_PRESSURE), TRIGGER) {
            Ok(_) => {}
            // Kernels before 6.5 let only CAP_SYS_RESOURCE set triggers.
            Err(error) if error.kind() == io::ErrorKind::PermissionDenied => {}
            Err(error) => panic!("the kernel refused {TRIGGER:?}: {error}"),
        }
    }

    /// The pressure file that `DENIAL_PSI_TEST_PRESSURE` names. It has to be
    /// under load, such as the `memory.pressure` of a scope with a small
    /// `MemoryHigh=` that a program fills.
    fn loaded_pressure_file() -> std::ffi::OsString {
        std::env::var_os("DENIAL_PSI_TEST_PRESSURE")
            .expect("DENIAL_PSI_TEST_PRESSURE names a pressure file under load")
    }

    #[test]
    #[ignore = "requires a pressure file under load in DENIAL_PSI_TEST_PRESSURE"]
    fn a_stall_fires_the_trigger() {
        let pressure = loaded_pressure_file();
        let trigger = arm(Path::new(&pressure), b"some 10000 2000000\0").unwrap();
        let (fired, fires) = mpsc::channel();
        std::thread::spawn(move || fired.send(wait(trigger.as_fd()).is_ok()));
        assert_eq!(fires.recv_timeout(Duration::from_secs(30)), Ok(true));
    }

    #[test]
    #[ignore = "requires a pressure file under load in DENIAL_PSI_TEST_PRESSURE"]
    fn a_stall_is_reported_to_the_loop() {
        let pressure = loaded_pressure_file();
        start(Path::new(&pressure)).unwrap();
        let deadline = Instant::now() + Duration::from_secs(30);
        while !take_report() {
            assert!(Instant::now() < deadline, "no report within 30 s");
            std::thread::sleep(Duration::from_millis(50));
        }
    }
}
