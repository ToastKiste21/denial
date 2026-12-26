//! What a session that does not end leaves behind. The teardown waits for the
//! engine, the driver and other threads; when one of them never answers, the
//! screen stands still until the service manager kills the process, and
//! nothing says what it waited for. So a thread watches the teardown: when it
//! takes long, the log gets the step it is in and what every thread waits
//! for, and when it does not end at all, the process does.

use std::fs;
use std::sync::{Mutex, PoisonError};
use std::thread;
use std::time::Duration;

use tracing::{error, info, warn};

use super::{cpu_scheduling, lifecycle};

/// A teardown takes a fraction of a second.
const REPORT_AFTER: Duration = Duration::from_secs(3);
/// With the apps' [`super::session_end`] limit before it, this still comes
/// before the 15 seconds after which the service manager kills Denial, and
/// late enough for a phone that has to read its memory back from swap.
const END_AFTER: Duration = Duration::from_secs(8);

static STEP: Mutex<&'static str> = Mutex::new("");

/// The teardown goes on with `step`.
pub(super) fn step(step: &'static str) {
    info!(step, "ending the session");
    *STEP.lock().unwrap_or_else(PoisonError::into_inner) = step;
}

/// Watches from here to the end of the process.
pub(super) fn start() {
    watch(REPORT_AFTER, END_AFTER);
}

fn watch(report_after: Duration, end_after: Duration) {
    let spawned = thread::Builder::new()
        .name("denial-shutdown-watch".into())
        .spawn(move || {
            cpu_scheduling::normalize_current_worker("shutdown-watch");
            thread::sleep(report_after);
            warn!(
                step = current_step(),
                threads = threads_waiting(),
                "the session is slow to end"
            );
            thread::sleep(end_after.saturating_sub(report_after));
            error!(
                step = current_step(),
                threads = threads_waiting(),
                "the session does not end; leaving without the rest of its teardown"
            );
            let status = if lifecycle::restart_requested() {
                lifecycle::RESTART_EXIT_STATUS
            } else {
                0
            };
            // SAFETY: _exit ends the process at once. Destructors and exit
            // handlers could wait for what the teardown waits for.
            unsafe { libc::_exit(status) }
        });
    if let Err(error) = spawned {
        warn!(%error, "could not watch the end of the session");
    }
}

fn current_step() -> &'static str {
    *STEP.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Each thread's name, state, and the kernel function and system call it
/// waits in: `name:S:futex_do_wait:98`.
fn threads_waiting() -> String {
    let Ok(tasks) = fs::read_dir("/proc/self/task") else {
        return String::new();
    };
    let mut threads = tasks
        .flatten()
        .map(|task| {
            let read = |name: &str| {
                fs::read_to_string(task.path().join(name))
                    .map(|text| text.trim().to_owned())
                    .unwrap_or_default()
            };
            let stat = read("stat");
            let state = stat
                .rsplit_once(')')
                .and_then(|(_, rest)| rest.split_whitespace().next())
                .unwrap_or("?");
            // The first word is the number; the arguments may be addresses.
            let syscall = read("syscall");
            let syscall = syscall.split_whitespace().next().unwrap_or("?");
            format!("{}:{state}:{}:{syscall}", read("comm"), read("wchan"))
        })
        .collect::<Vec<_>>();
    threads.sort_unstable();
    threads.join(" ")
}

#[cfg(test)]
mod tests {
    use std::process::{Command, Stdio};
    use std::time::Instant;

    use super::*;

    const CHILD: &str = "DENIAL_TEST_HUNG_SHUTDOWN";

    /// Not a test by itself: the process the next one starts, whose teardown
    /// never ends.
    #[test]
    fn hung_teardown() {
        if std::env::var_os(CHILD).is_none() {
            return;
        }
        tracing_subscriber::fmt()
            .with_writer(std::io::stderr)
            .with_ansi(false)
            .init();
        step("the step that hangs");
        watch(Duration::from_millis(100), Duration::from_millis(300));
        loop {
            thread::park();
        }
    }

    #[test]
    fn a_teardown_that_hangs_is_reported_and_ends() {
        let mut child = Command::new(std::env::current_exe().unwrap())
            .args([
                "--exact",
                "--nocapture",
                "shutdown_watch::tests::hung_teardown",
            ])
            .env(CHILD, "1")
            .stdout(Stdio::null())
            .stderr(Stdio::piped())
            .spawn()
            .unwrap();
        let deadline = Instant::now() + Duration::from_secs(20);
        let status = loop {
            if let Some(status) = child.try_wait().unwrap() {
                break status;
            }
            if Instant::now() > deadline {
                child.kill().unwrap();
                child.wait().unwrap();
                panic!("the hung teardown never ended");
            }
            thread::sleep(Duration::from_millis(20));
        };
        assert_eq!(status.code(), Some(0));
        let mut log = String::new();
        std::io::Read::read_to_string(&mut child.stderr.take().unwrap(), &mut log).unwrap();
        for expected in [
            "the session is slow to end",
            "the session does not end",
            "step=\"the step that hangs\"",
            "denial-shutdown",
        ] {
            assert!(log.contains(expected), "{expected}: {log}");
        }
    }

    #[test]
    fn the_watch_ends_a_session_before_the_service_manager_does() {
        // TimeoutStopSec on the phone, less what the apps may take.
        assert!(END_AFTER + Duration::from_secs(4) < Duration::from_secs(15));
        assert!(REPORT_AFTER < END_AFTER);
    }
}
