//! What follows a realtime overrun. The SIGXCPU handler can only take the
//! threads' realtime scheduling away and leaves them no better than any app;
//! this worker then gives them the high-priority normal scheduling that hosts
//! without realtime use, and realtime itself back once things have been
//! quiet. A real runaway holds a CPU for at most the soft limit each time,
//! and only a few times an hour.

use std::sync::atomic::{AtomicI32, Ordering};
use std::time::{Duration, Instant};

use tracing::{info, warn};

use super::*;

/// How long no overrun may happen before realtime is tried again.
const QUIET: Duration = Duration::from_secs(30);
const RETURN_WINDOW: Duration = Duration::from_secs(60 * 60);
const RETURNS_PER_WINDOW: usize = 3;

/// The handler counts overruns up here; -1 until the worker runs.
static OVERRUNS: AtomicI32 = AtomicI32::new(-1);

/// When realtime may come back.
#[derive(Debug, Default)]
struct Returns {
    /// The last overrun, until realtime is back.
    overrun: Option<Instant>,
    /// The latest returns, oldest first.
    returned: [Option<Instant>; RETURNS_PER_WINDOW],
}

impl Returns {
    fn overrun(&mut self, now: Instant) {
        self.overrun = Some(now);
    }

    fn due(&self) -> Option<Instant> {
        let quiet = self.overrun? + QUIET;
        // Every place taken: the oldest return has to be a window ago.
        Some(self.returned[0].map_or(quiet, |oldest| quiet.max(oldest + RETURN_WINDOW)))
    }

    /// Whether realtime comes back now; counts it.
    fn take(&mut self, now: Instant) -> bool {
        if self.due().is_none_or(|due| now < due) {
            return false;
        }
        self.overrun = None;
        self.returned.rotate_left(1);
        self.returned[RETURNS_PER_WINDOW - 1] = Some(now);
        true
    }
}

/// Starts the worker before the first thread can run past its budget.
pub(super) fn start() {
    // SAFETY: eventfd has no pointer arguments.
    let descriptor = unsafe { libc::eventfd(0, libc::EFD_CLOEXEC | libc::EFD_NONBLOCK) };
    if descriptor < 0 {
        warn!(error = %io::Error::last_os_error(), "could not follow realtime overruns");
        return;
    }
    let spawned = std::thread::Builder::new()
        .name("denial-priority-restore".into())
        .spawn(move || {
            normalize_current_worker("priority-restore");
            run(descriptor);
        });
    match spawned {
        // It stays open for the life of the process, as the handler does.
        Ok(_) => OVERRUNS.store(descriptor, Ordering::SeqCst),
        Err(error) => {
            // SAFETY: nobody else knows the descriptor.
            unsafe { libc::close(descriptor) };
            warn!(%error, "could not follow realtime overruns");
        }
    }
}

/// Wakes the worker. Async-signal-safe.
pub(super) fn notify_raw() {
    let descriptor = OVERRUNS.load(Ordering::SeqCst);
    if descriptor >= 0 {
        let one = 1_u64;
        // SAFETY: write is async-signal-safe and reads eight valid bytes.
        let _ = unsafe { libc::write(descriptor, (&raw const one).cast(), 8) };
    }
}

/// Whether an overrun came before `deadline`; without one it waits for ever.
fn wait(descriptor: libc::c_int, deadline: Option<Instant>) -> bool {
    let timeout = deadline.map_or(-1, |deadline| {
        // Rounded up, so that it does not spin through the last millisecond.
        let left = deadline.saturating_duration_since(Instant::now());
        libc::c_int::try_from(left.as_micros().div_ceil(1000)).unwrap_or(libc::c_int::MAX)
    });
    let mut events = libc::pollfd {
        fd: descriptor,
        events: libc::POLLIN,
        revents: 0,
    };
    // SAFETY: `events` is one valid pollfd.
    if unsafe { libc::poll(&mut events, 1, timeout) } <= 0 {
        return false;
    }
    let mut count = 0_u64;
    // SAFETY: `count` is writable for the eight bytes an eventfd gives.
    unsafe { libc::read(descriptor, (&raw mut count).cast(), 8) == 8 }
}

fn run(descriptor: libc::c_int) {
    let mut returns = Returns::default();
    loop {
        if wait(descriptor, returns.due()) {
            returns.overrun(Instant::now());
            raise_registered();
        } else if returns.take(Instant::now()) {
            return_to_realtime();
        }
    }
}

fn raise_registered() {
    let (raised, failed) = for_registered(|tid| match raise_thread_priority(tid) {
        Ok(_) => true,
        Err(error) => {
            warn!(tid, %error, "a latency-critical thread has ordinary priority after an overrun");
            false
        }
    });
    if raised > 0 {
        info!(
            raised,
            failed, "latency-critical threads went on with high-priority normal scheduling"
        );
    }
}

/// Elevates each registered thread; how many it did and did not. A thread
/// that ended meanwhile may have left its number to a worker, which then
/// keeps nothing of it.
fn for_registered(elevate: impl Fn(libc::pid_t) -> bool) -> (usize, usize) {
    let mut outcome = (0, 0);
    for slot in &PRIORITY_THREAD_IDS {
        let tid = slot.load(Ordering::Acquire);
        if tid <= 0 {
            continue;
        }
        let elevated = elevate(tid);
        if slot.load(Ordering::Acquire) != tid {
            demote_scheduler_raw(tid);
            set_nice_raw(tid, 0);
        } else if elevated {
            outcome.0 += 1;
        } else {
            outcome.1 += 1;
        }
    }
    outcome
}

fn return_to_realtime() {
    // SAFETY: sched_get_priority_min has no pointer arguments or side effects.
    let priority = unsafe { libc::sched_get_priority_min(libc::SCHED_RR) };
    // The kernel moved the soft limit up by a second with its signal.
    let limit = RealtimeLimit {
        soft: DEFAULT_RT_TIME_SOFT_US,
        hard: libc::RLIM_INFINITY,
    };
    let contained = current_rt_time_limit()
        .is_ok_and(|current| safe_realtime_limit(current).is_some())
        && set_rt_time_limit(limit).is_ok()
        && current_rt_time_limit().is_ok_and(|current| {
            current.rlim_cur == limit.soft && current.rlim_max == libc::RLIM_INFINITY
        });
    if priority <= 0 || !contained {
        warn!("realtime CPU scheduling stays off: its limit could not be set again");
        return;
    }
    RT_BUDGET_EXCEEDED.store(false, Ordering::SeqCst);
    RT_PRIORITY.store(priority, Ordering::SeqCst);
    let (raised, failed) = for_registered(|tid| {
        !RT_BUDGET_EXCEEDED.load(Ordering::SeqCst)
            && set_scheduler(tid, libc::SCHED_RR | libc::SCHED_RESET_ON_FORK, priority).is_ok()
    });
    if RT_BUDGET_EXCEEDED.load(Ordering::SeqCst) {
        // An overrun in between: its handler may have missed the thread that
        // was elevated just then. The worker hears of it next.
        for_registered(|tid| demote_scheduler_raw(tid));
        return;
    }
    info!(raised, failed, "realtime CPU scheduling is back");
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn realtime_comes_back_after_quiet_and_three_times_an_hour() {
        const SECOND: Duration = Duration::from_secs(1);
        let start = Instant::now();
        let mut returns = Returns::default();
        assert_eq!(returns.due(), None);
        assert!(!returns.take(start));

        let mut now = start;
        for _ in 0..RETURNS_PER_WINDOW {
            returns.overrun(now);
            // Another overrun starts the quiet time again.
            now += 10 * SECOND;
            returns.overrun(now);
            assert_eq!(returns.due(), Some(now + QUIET));
            assert!(!returns.take(now + QUIET - SECOND));
            now += QUIET;
            assert!(returns.take(now));
            // Realtime is there: nothing to come back.
            assert_eq!(returns.due(), None);
            assert!(!returns.take(now + RETURN_WINDOW));
        }
        returns.overrun(now + SECOND);
        let first = start + 10 * SECOND + QUIET;
        assert_eq!(returns.due(), Some(first + RETURN_WINDOW));
        assert!(!returns.take(now + SECOND + QUIET));
        assert!(returns.take(first + RETURN_WINDOW));
    }

    #[test]
    fn an_overrun_wakes_the_worker_from_the_signal_handler() {
        // SAFETY: eventfd has no pointer arguments.
        let descriptor = unsafe { libc::eventfd(0, libc::EFD_CLOEXEC | libc::EFD_NONBLOCK) };
        assert!(descriptor >= 0);
        assert!(!wait(descriptor, Some(Instant::now())));
        OVERRUNS.store(descriptor, Ordering::SeqCst);
        // SAFETY: outside a signal the handler only lowers this test's thread
        // to the ordinary scheduling it has.
        unsafe { handle_sigxcpu(libc::SIGXCPU) };
        OVERRUNS.store(-1, Ordering::SeqCst);
        assert!(wait(
            descriptor,
            Some(Instant::now() + Duration::from_secs(5))
        ));
        assert!(!wait(descriptor, Some(Instant::now())));
        // SAFETY: the test opened it, and the handler no longer knows it.
        unsafe { libc::close(descriptor) };
    }

    #[test]
    fn only_registered_threads_are_elevated() {
        std::thread::spawn(|| {
            let tid = register_current_thread(PriorityRole::Compositor).unwrap();
            let seen = RefCell::new(Vec::new());
            for_registered(|tid| {
                seen.borrow_mut().push(tid);
                true
            });
            assert!(seen.borrow().contains(&tid));

            // It ended while it was elevated.
            let counted = for_registered(|other| {
                if other == tid {
                    release_current_registration();
                }
                other == tid
            });
            assert_eq!(counted.0, 0);
            for_registered(|other| {
                assert_ne!(other, tid);
                false
            });
        })
        .join()
        .unwrap();
    }
}
