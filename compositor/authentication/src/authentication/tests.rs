use super::*;
use std::sync::atomic::{AtomicUsize, Ordering};

struct FakeBackend {
    result: BackendResult,
    calls: Arc<AtomicUsize>,
}

impl AuthenticationBackend for FakeBackend {
    fn available(&self) -> bool {
        true
    }

    fn unavailable_reason(&self) -> String {
        String::new()
    }

    fn validate_account(&self) -> Result<(), String> {
        Ok(())
    }

    fn authenticate(
        &mut self,
        _username: &str,
        conversation: &mut dyn FnMut(PromptStyle, &str) -> Option<SecureString>,
        cancelled: &dyn Fn() -> bool,
    ) -> BackendResult {
        self.calls.fetch_add(1, Ordering::Relaxed);
        let Some(mut response) = conversation(PromptStyle::EchoOff, "Password:") else {
            return BackendResult::Cancelled;
        };
        let matches = response.as_bytes() == b"correct horse";
        response.clear();
        if cancelled() {
            BackendResult::Cancelled
        } else if self.result == BackendResult::Success && matches {
            BackendResult::Success
        } else {
            self.result
        }
    }
}

fn packet(kind: u8, attempt_id: u64, argument: u32, payload: &[u8]) -> Vec<u8> {
    let mut packet = vec![0u8; HEADER_SIZE + payload.len()];
    packet[..4].copy_from_slice(MAGIC);
    packet[4..6].copy_from_slice(&VERSION.to_le_bytes());
    packet[6] = kind;
    packet[8..16].copy_from_slice(&attempt_id.to_le_bytes());
    packet[16..20].copy_from_slice(&argument.to_le_bytes());
    packet[20..24].copy_from_slice(&(payload.len() as u32).to_le_bytes());
    packet[HEADER_SIZE..].copy_from_slice(payload);
    packet
}

fn wait_for_event(
    controller: &AuthenticationController,
    predicate: impl Fn(&AuthenticationEvent) -> bool,
) -> AuthenticationEvent {
    let deadline = Instant::now() + Duration::from_secs(2);
    loop {
        if let Some(event) = controller.try_event()
            && predicate(&event)
        {
            return event;
        }
        assert!(Instant::now() < deadline, "authentication event timed out");
        thread::yield_now();
    }
}

#[test]
fn protocol_rejects_malformed_metadata_and_moves_credentials() {
    let response_packet = packet(KIND_RESPOND, 7, 3, b"secret");
    let AuthenticationCommand::Respond {
        attempt_id,
        prompt_sequence,
        response,
    } = decode(&response_packet).unwrap()
    else {
        panic!("expected response command");
    };
    assert_eq!(attempt_id, 7);
    assert_eq!(prompt_sequence, 3);
    assert_eq!(response.as_bytes(), b"secret");
    assert_eq!(
        decode(&response_packet[..response_packet.len() - 1])
            .err()
            .unwrap(),
        AuthenticationDecodeError::InvalidPayloadLength(6)
    );
    assert_eq!(
        decode(&packet(KIND_LOCK, 1, 0, b"")).err().unwrap(),
        AuthenticationDecodeError::UnexpectedMetadata
    );
    assert_eq!(
        decode(&packet(KIND_RESPOND, 1, 1, b"a\0b")).err().unwrap(),
        AuthenticationDecodeError::EmbeddedNul
    );
}

#[test]
fn initial_lock_closes_the_security_gate_before_flutter_synchronizes() {
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls: Arc::new(AtomicUsize::new(0)),
        }),
        None,
        true,
    )
    .unwrap();

    assert!(controller.locked());
    assert!(controller.security_gate_locked());

    controller.synchronize();
    let state = controller
        .try_event()
        .expect("initial authentication state");
    assert!(matches!(state.kind, AuthenticationEventKind::State));
    assert!(state.state.locked);
}

#[test]
fn successful_current_conversation_unlocks_exactly_once() {
    let calls = Arc::new(AtomicUsize::new(0));
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls: Arc::clone(&calls),
        }),
        None,
        false,
    )
    .unwrap();
    controller.lock();
    controller.begin(false);
    let prompt = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Prompt { .. })
    });
    let AuthenticationEventKind::Prompt { sequence, .. } = prompt.kind else {
        unreachable!();
    };
    assert!(controller.respond(
        prompt.state.attempt_id,
        sequence,
        SecureString::new(b"correct horse")
    ));
    let result = wait_for_event(&controller, |event| {
        matches!(
            event.kind,
            AuthenticationEventKind::Result { success: true, .. }
        )
    });
    assert!(!result.state.locked);
    assert!(!controller.locked());
    assert!(controller.security_gate_locked());
    controller.acknowledge_unlocked_boundary();
    assert!(!controller.security_gate_locked());
    assert_eq!(calls.load(Ordering::Relaxed), 1);
    assert!(!controller.respond(
        prompt.state.attempt_id,
        sequence,
        SecureString::new(b"duplicate")
    ));
}

#[test]
fn failure_stays_locked_and_immediate_retry_is_rate_limited() {
    let calls = Arc::new(AtomicUsize::new(0));
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Failure,
            calls: Arc::clone(&calls),
        }),
        None,
        false,
    )
    .unwrap();
    controller.lock();
    controller.begin(false);
    let prompt = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Prompt { .. })
    });
    let AuthenticationEventKind::Prompt { sequence, .. } = prompt.kind else {
        unreachable!();
    };
    assert!(controller.respond(
        prompt.state.attempt_id,
        sequence,
        SecureString::new(b"wrong")
    ));
    let result = wait_for_event(&controller, |event| {
        matches!(
            event.kind,
            AuthenticationEventKind::Result {
                success: false,
                cancelled: false,
                unjudged: None,
            }
        )
    });
    assert!(result.state.locked);
    assert!(result.state.cooldown_ms > 0);
    controller.begin(false);
    assert_eq!(calls.load(Ordering::Relaxed), 1);
}

#[test]
fn cancellation_invalidates_late_success() {
    let calls = Arc::new(AtomicUsize::new(0));
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls,
        }),
        None,
        false,
    )
    .unwrap();
    controller.lock();
    controller.begin(false);
    let prompt = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Prompt { .. })
    });
    controller.cancel(prompt.state.attempt_id);
    let result = wait_for_event(&controller, |event| {
        matches!(
            event.kind,
            AuthenticationEventKind::Result {
                cancelled: true,
                ..
            }
        )
    });
    assert!(result.state.locked);
    assert!(controller.locked());
    assert!(controller.security_gate_locked());
}

#[test]
fn account_without_credentials_locks_and_unlocks_with_a_swipe() {
    let calls = Arc::new(AtomicUsize::new(0));
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls: Arc::clone(&calls),
        }),
        None,
        false,
    )
    .unwrap();
    lock_unpoisoned(&controller.shared.state).account_credential =
        lock_capability::Capability::Unavailable;
    assert!(controller.lock_automatically());
    assert!(controller.security_gate_locked());
    controller.begin(false);
    let result = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Result { .. })
    });
    assert!(matches!(
        result.kind,
        AuthenticationEventKind::Result { success: true, .. }
    ));
    assert!(!controller.locked());
    assert_eq!(calls.load(Ordering::Relaxed), 0);
}

#[test]
fn swipe_unlock_needs_an_established_absence_of_credentials() {
    for capability in [
        lock_capability::Capability::Pending,
        lock_capability::Capability::Unknown,
        lock_capability::Capability::Available,
    ] {
        let controller = AuthenticationController::with_backend(
            Box::new(FakeBackend {
                result: BackendResult::Success,
                calls: Arc::new(AtomicUsize::new(0)),
            }),
            None,
            false,
        )
        .unwrap();
        lock_unpoisoned(&controller.shared.state).account_credential = capability;
        assert!(controller.lock_automatically());
        controller.begin(false);
        wait_for_event(&controller, |event| {
            matches!(event.kind, AuthenticationEventKind::Prompt { .. })
        });
        assert!(controller.locked());
    }
}

#[test]
fn swipe_unlock_never_bypasses_a_pin_record() {
    for readable in [true, false] {
        let store = temporary_pin_store("swipe");
        write_quick_record(&store, "1234");
        if !readable {
            std::fs::write(store.path(), b"not a record").unwrap();
        }
        let path = store.path().to_owned();
        let controller = AuthenticationController::with_backend(
            Box::new(FakeBackend {
                result: BackendResult::Success,
                calls: Arc::new(AtomicUsize::new(0)),
            }),
            Some(store),
            false,
        )
        .unwrap();
        lock_unpoisoned(&controller.shared.state).account_credential =
            lock_capability::Capability::Unavailable;
        controller.lock();
        controller.begin(false);
        wait_for_event(&controller, |event| {
            matches!(event.kind, AuthenticationEventKind::Prompt { .. })
        });
        assert!(controller.locked());
        remove_pin_store(&pin::PinStore::at(path));
    }
}

#[test]
fn automatic_lock_requires_native_authentication() {
    let controller = AuthenticationController::with_backend(
        Box::new(UnavailableBackend {
            reason: "no PAM".into(),
        }),
        None,
        false,
    )
    .unwrap();
    lock_unpoisoned(&controller.shared.state).account_credential =
        lock_capability::Capability::Available;
    assert!(!controller.lock_automatically());
    assert!(!controller.locked());
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls: Arc::new(AtomicUsize::new(0)),
        }),
        None,
        false,
    )
    .unwrap();
    assert!(controller.lock_automatically());
    assert!(controller.security_gate_locked());
}

pub(super) fn temporary_pin_store(name: &str) -> pin::PinStore {
    let directory = std::env::temp_dir().join(format!(
        "deniald-pin-{name}-{}-{:?}",
        std::process::id(),
        Instant::now()
    ));
    pin::PinStore::at(directory.join("denial/lock-pin"))
}

/// A record hashed with minimal Argon2 cost, so debug-build attempts finish
/// well inside `wait_for_event`'s deadline. Verification reads the cost from
/// the record, exactly as it does for records Settings writes.
pub(super) fn write_quick_record(store: &pin::PinStore, pin: &str) {
    use argon2::password_hash::{PasswordHasher, SaltString};
    let params = argon2::Params::new(8, 1, 1, None).unwrap();
    let hash = argon2::Argon2::new(argon2::Algorithm::Argon2id, argon2::Version::V0x13, params)
        .hash_password(
            pin.as_bytes(),
            &SaltString::encode_b64(b"denial-test-salt").unwrap(),
        )
        .unwrap()
        .to_string();
    std::fs::create_dir_all(store.path().parent().unwrap()).unwrap();
    std::fs::write(
        store.path(),
        serde_json::json!({"version": 1, "length": pin.len(), "hash": hash}).to_string(),
    )
    .unwrap();
}

fn remove_pin_store(store: &pin::PinStore) {
    let _ = std::fs::remove_dir_all(store.path().parent().unwrap().parent().unwrap());
}

#[test]
fn begin_selects_the_password_only_on_request() {
    assert!(matches!(
        decode(&packet(KIND_BEGIN, 0, 0, b"")).unwrap(),
        AuthenticationCommand::Begin {
            password_only: false
        }
    ));
    assert!(matches!(
        decode(&packet(KIND_BEGIN, 0, BEGIN_PASSWORD, b"")).unwrap(),
        AuthenticationCommand::Begin {
            password_only: true
        }
    ));
    assert_eq!(
        decode(&packet(KIND_BEGIN, 0, 2, b"")).err().unwrap(),
        AuthenticationDecodeError::UnexpectedMetadata
    );
}

#[test]
fn pin_store_round_trips_private_records_and_rejects_bad_pins() {
    use std::os::unix::fs::PermissionsExt;
    let store = temporary_pin_store("store");
    assert!(store.load().unwrap().is_none());
    for invalid in [&b"123"[..], b"12a4", b"1234567890123", b""] {
        assert!(!pin::valid_pin(invalid));
        assert!(store.save(invalid).is_err());
    }
    // A PIN set before may have 4 to 12 digits; a new one has six.
    assert!(pin::valid_pin(b"1234") && store.save(b"1234").is_err());
    assert_eq!(store.save(b"482916").unwrap(), 6);
    let mode = std::fs::metadata(store.path())
        .unwrap()
        .permissions()
        .mode();
    assert_eq!(mode & 0o777, 0o600);
    let record = store.load().unwrap().expect("saved record");
    assert_eq!(record.length(), 6);
    assert_eq!(record.verify(b"482916"), pin::Verdict::Right);
    assert_eq!(record.verify(b"482917"), pin::Verdict::Wrong);
    assert_eq!(record.verify(b"4829160"), pin::Verdict::Wrong);
    store.clear().unwrap();
    assert!(store.load().unwrap().is_none());
    store.clear().unwrap();

    std::fs::write(
        store.path(),
        b"{\"version\":1,\"length\":6,\"hash\":\"plain\"}",
    )
    .unwrap();
    assert!(store.load().is_err());
    remove_pin_store(&store);
}

#[test]
fn pin_unlocks_without_the_password_backend_and_password_stays_available() {
    let store = temporary_pin_store("unlock");
    write_quick_record(&store, "2580");
    let calls = Arc::new(AtomicUsize::new(0));
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls: Arc::clone(&calls),
        }),
        Some(store.clone()),
        false,
    )
    .unwrap();
    controller.lock();
    let credential = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Credential { .. })
    });
    assert_eq!(
        credential.kind,
        AuthenticationEventKind::Credential { pin_length: 4 }
    );
    assert_eq!(credential.encode()[6], KIND_CREDENTIAL);

    // The password path ignores the PIN entirely.
    controller.begin(true);
    let prompt = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Prompt { .. })
    });
    assert!(matches!(
        prompt.kind,
        AuthenticationEventKind::Prompt {
            style: PromptStyle::EchoOff,
            ..
        }
    ));
    controller.cancel(prompt.state.attempt_id);
    wait_for_event(&controller, |event| {
        matches!(
            event.kind,
            AuthenticationEventKind::Result {
                cancelled: true,
                ..
            }
        )
    });
    assert_eq!(calls.load(Ordering::Relaxed), 1);

    controller.begin(false);
    let prompt = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Prompt { .. })
    });
    let AuthenticationEventKind::Prompt {
        style: PromptStyle::Pin,
        sequence,
    } = prompt.kind
    else {
        panic!("expected a PIN prompt, got {:?}", prompt.kind);
    };
    assert_eq!(
        prompt.encode()[7] >> PROMPT_STYLE_SHIFT,
        PromptStyle::Pin as u8
    );
    assert!(controller.respond(
        prompt.state.attempt_id,
        sequence,
        SecureString::new(b"2580")
    ));
    let result = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Result { .. })
    });
    assert_eq!(
        result.kind,
        AuthenticationEventKind::Result {
            success: true,
            cancelled: false,
            unjudged: None,
        }
    );
    assert!(!controller.locked());
    assert_eq!(calls.load(Ordering::Relaxed), 1);
    remove_pin_store(&store);
}

#[test]
fn wrong_pin_fails_and_rate_limits_like_a_wrong_password() {
    let store = temporary_pin_store("wrong");
    write_quick_record(&store, "2580");
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls: Arc::new(AtomicUsize::new(0)),
        }),
        Some(store.clone()),
        false,
    )
    .unwrap();
    controller.lock();
    controller.begin(false);
    let prompt = wait_for_event(&controller, |event| {
        matches!(
            event.kind,
            AuthenticationEventKind::Prompt {
                style: PromptStyle::Pin,
                ..
            }
        )
    });
    let AuthenticationEventKind::Prompt { sequence, .. } = prompt.kind else {
        unreachable!();
    };
    assert!(controller.respond(
        prompt.state.attempt_id,
        sequence,
        SecureString::new(b"0000")
    ));
    let result = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Result { .. })
    });
    assert_eq!(
        result.kind,
        AuthenticationEventKind::Result {
            success: false,
            cancelled: false,
            unjudged: None,
        }
    );
    assert!(result.state.locked);
    assert!(result.state.cooldown_ms > 0);
    remove_pin_store(&store);
}

#[test]
fn the_pin_check_confirms_only_the_pin() {
    let store = temporary_pin_store("check");
    let pin = |text: &str| SecureString::new(text.as_bytes());
    assert_eq!(
        pin::check_event(store.load().unwrap().as_ref(), &pin("482916")).unwrap()["event"],
        "wrong-pin"
    );
    write_quick_record(&store, "482916");
    let record = store.load().unwrap();
    for (attempt, event) in [
        ("482916", "confirmed"),
        ("482917", "wrong-pin"),
        ("4829", "wrong-pin"),
    ] {
        assert_eq!(
            pin::check_event(record.as_ref(), &pin(attempt)).unwrap()["event"],
            event
        );
    }
    remove_pin_store(&store);
}

#[test]
fn fingerprints_wait_for_the_first_typed_unlock_after_a_locked_start() {
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls: Arc::new(AtomicUsize::new(0)),
        }),
        None,
        true,
    )
    .unwrap();
    {
        let mut state = lock_unpoisoned(&controller.shared.state);
        state.fingerprint_enabled = true;
        state.pin_length = 4;
        assert!(!state.fingerprint_allowed());
        assert!(state.fingerprint_after_typed());
        let event = credential_event(&controller.shared, &state);
        assert!(event.message.contains("fingerprint_after_typed"));
        state.fingerprint_rejections = FINGERPRINT_LIMIT;
    }
    controller.begin(true);
    let prompt = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Prompt { .. })
    });
    let AuthenticationEventKind::Prompt { sequence, .. } = prompt.kind else {
        unreachable!();
    };
    assert!(controller.respond(
        prompt.state.attempt_id,
        sequence,
        SecureString::new(b"correct horse")
    ));
    wait_for_event(&controller, |event| {
        matches!(
            event.kind,
            AuthenticationEventKind::Result { success: true, .. }
        )
    });
    let mut state = lock_unpoisoned(&controller.shared.state);
    // The unlock re-read the PIN record, which this test has none of.
    state.pin_length = 4;
    assert!(state.fingerprint_allowed());
    assert!(!state.fingerprint_after_typed());
}

#[test]
fn a_session_started_unlocked_allows_fingerprints_at_once() {
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls: Arc::new(AtomicUsize::new(0)),
        }),
        None,
        false,
    )
    .unwrap();
    let mut state = lock_unpoisoned(&controller.shared.state);
    state.fingerprint_enabled = true;
    state.pin_length = 4;
    assert!(state.fingerprint_allowed());
}

/// Records the PINs passed on, and how the session stood then.
struct KeyringBackend {
    pins: Arc<Mutex<Vec<Vec<u8>>>>,
    /// Held by a test whose keyring hangs.
    hangs: Arc<Mutex<()>>,
}

impl AuthenticationBackend for KeyringBackend {
    fn available(&self) -> bool {
        true
    }

    fn unavailable_reason(&self) -> String {
        String::new()
    }

    fn validate_account(&self) -> Result<(), String> {
        Ok(())
    }

    fn authenticate(
        &mut self,
        _username: &str,
        _conversation: &mut dyn FnMut(PromptStyle, &str) -> Option<SecureString>,
        _cancelled: &dyn Fn() -> bool,
    ) -> BackendResult {
        BackendResult::Failure
    }

    fn pin_receiver(&self) -> Option<PinReceiver> {
        let (pins, hangs) = (Arc::clone(&self.pins), Arc::clone(&self.hangs));
        Some(Arc::new(move |_, pin| {
            pins.lock().unwrap().push(pin.as_bytes().to_vec());
            drop(hangs.lock());
        }))
    }
}

#[test]
fn only_a_pin_that_unlocks_is_passed_on() {
    let store = temporary_pin_store("passed-on");
    write_quick_record(&store, "2580");
    let pins = Arc::new(Mutex::new(Vec::new()));
    let controller = AuthenticationController::with_backend(
        Box::new(KeyringBackend {
            pins: Arc::clone(&pins),
            hangs: Arc::default(),
        }),
        Some(store.clone()),
        true,
    )
    .unwrap();
    for (typed, unlocks) in [(b"0000", false), (b"2580", true)] {
        // The wrong PIN's cooldown is not what this test is about.
        lock_unpoisoned(&controller.shared.state).cooldown_until = None;
        controller.begin(false);
        let prompt = wait_for_event(&controller, |event| {
            matches!(event.kind, AuthenticationEventKind::Prompt { .. })
        });
        let AuthenticationEventKind::Prompt { sequence, .. } = prompt.kind else {
            unreachable!();
        };
        assert!(controller.respond(prompt.state.attempt_id, sequence, SecureString::new(typed)));
        let result = wait_for_event(&controller, |event| {
            matches!(event.kind, AuthenticationEventKind::Result { .. })
        });
        assert_eq!(
            result.kind,
            AuthenticationEventKind::Result {
                success: unlocks,
                cancelled: false,
                unjudged: None,
            }
        );
    }
    wait_for_pins(&pins, 1);
    drop(controller);
    assert_eq!(*pins.lock().unwrap(), [b"2580".to_vec()]);
    remove_pin_store(&store);
}

/// The PIN is passed on by a thread of its own.
fn wait_for_pins(pins: &Mutex<Vec<Vec<u8>>>, count: usize) {
    let deadline = Instant::now() + Duration::from_secs(5);
    while pins.lock().unwrap().len() < count && Instant::now() < deadline {
        std::thread::sleep(Duration::from_millis(5));
    }
}

#[test]
fn a_keyring_that_hangs_does_not_keep_the_next_unlock_waiting() {
    let store = temporary_pin_store("hanging-keyring");
    write_quick_record(&store, "2580");
    let pins = Arc::new(Mutex::new(Vec::new()));
    let hangs = Arc::new(Mutex::new(()));
    let hanging = hangs.lock().unwrap();
    let controller = AuthenticationController::with_backend(
        Box::new(KeyringBackend {
            pins: Arc::clone(&pins),
            hangs: Arc::clone(&hangs),
        }),
        Some(store.clone()),
        true,
    )
    .unwrap();
    for _ in 0..2 {
        controller.lock();
        let result = try_pin(&controller, b"2580");
        assert!(matches!(
            result.kind,
            AuthenticationEventKind::Result { success: true, .. }
        ));
        wait_for_pins(&pins, 1);
    }
    // Ends although the keyring still hangs, and only one PIN waits for it.
    drop(controller);
    assert_eq!(pins.lock().unwrap().len(), 1);
    drop(hanging);
    remove_pin_store(&store);
}

/// Types `pin` at the lock screen and gives the attempt's result.
fn try_pin(controller: &AuthenticationController, pin: &[u8]) -> AuthenticationEvent {
    controller.begin(false);
    let prompt = wait_for_event(controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Prompt { .. })
    });
    let AuthenticationEventKind::Prompt { sequence, .. } = prompt.kind else {
        unreachable!();
    };
    assert!(controller.respond(prompt.state.attempt_id, sequence, SecureString::new(pin)));
    wait_for_event(controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Result { .. })
    })
}

fn native_pin_controller(name: &str, handle: &[u8]) -> (pin::PinStore, AuthenticationController) {
    let store = temporary_pin_store(name);
    let credential = gatekeeper::Credential {
        uid: gatekeeper::UID,
        sid: 7,
        handle: handle.to_vec(),
    };
    std::fs::create_dir_all(store.path().parent().unwrap()).unwrap();
    std::fs::write(
        store.path(),
        serde_json::json!({"version": 2, "length": 6, "gatekeeper": credential.encode()})
            .to_string(),
    )
    .unwrap();
    let controller = AuthenticationController::with_backend(
        Box::new(FakeBackend {
            result: BackendResult::Success,
            calls: Arc::new(AtomicUsize::new(0)),
        }),
        Some(store.clone()),
        false,
    )
    .unwrap();
    controller.lock();
    (store, controller)
}

#[test]
fn a_pin_answered_with_a_wait_is_neither_wrong_nor_free() {
    use gatekeeper::tests::script;
    let handle = b"waits";
    let (store, controller) = native_pin_controller("waits", handle);
    for _ in 0..5 {
        script(handle, Err(gatekeeper::Failure::Rejected));
        lock_unpoisoned(&controller.shared.state).cooldown_until = None;
        let result = try_pin(&controller, b"000000");
        assert_eq!(result.encode()[7] & (RESULT_WAITING | RESULT_UNANSWERED), 0);
    }

    // The provider's wait is the one shown. The PIN may have started it, so
    // the attempt counts without being called wrong.
    script(handle, Err(gatekeeper::Failure::Throttled(45_000)));
    lock_unpoisoned(&controller.shared.state).cooldown_until = None;
    let result = try_pin(&controller, b"482916");
    assert_eq!(
        result.kind,
        AuthenticationEventKind::Result {
            success: false,
            cancelled: false,
            unjudged: Some(Unjudged::Declined),
        }
    );
    assert_eq!(result.encode()[7] & RESULT_DECLINED, RESULT_DECLINED);
    assert!(result.state.locked);
    assert!((44_000..=45_000).contains(&result.state.cooldown_ms));
    assert_eq!(lock_unpoisoned(&controller.shared.state).failure_count, 6);

    // A shorter one than Denial's own does not shorten that.
    script(handle, Err(gatekeeper::Failure::Throttled(1)));
    lock_unpoisoned(&controller.shared.state).cooldown_until = None;
    let result = try_pin(&controller, b"482916");
    let own = cooldown_for(7).as_millis() as u32;
    assert!((own - 1_000..=own).contains(&result.state.cooldown_ms));
    assert!(own > cooldown_for(5).as_millis() as u32);

    // Until it is over the next attempt does not even begin, nor count.
    controller.begin(false);
    let result = wait_for_event(&controller, |event| {
        matches!(event.kind, AuthenticationEventKind::Result { .. })
    });
    assert_eq!(result.encode()[7] & RESULT_DECLINED, RESULT_WAITING);
    assert_eq!(lock_unpoisoned(&controller.shared.state).failure_count, 7);
    assert!(controller.locked());

    script(handle, Ok(vec![0; 69]));
    lock_unpoisoned(&controller.shared.state).cooldown_until = None;
    let result = try_pin(&controller, b"482916");
    assert!(matches!(
        result.kind,
        AuthenticationEventKind::Result { success: true, .. }
    ));
    assert!(!controller.locked());
    remove_pin_store(&store);
}

#[test]
fn a_provider_that_does_not_answer_never_unlocks_nor_blames_the_pin() {
    use gatekeeper::tests::script;
    for (at, failure) in [
        gatekeeper::Failure::Unavailable,
        gatekeeper::Failure::Protocol,
    ]
    .into_iter()
    .enumerate()
    {
        let handle = [b'n', at as u8];
        let (store, controller) = native_pin_controller("silent", &handle);
        script(&handle, Err(failure));
        let result = try_pin(&controller, b"482916");
        assert_eq!(result.encode()[7] & RESULT_DECLINED, RESULT_UNANSWERED);
        assert_eq!(result.encode()[7] & RESULT_SUCCESS, 0);
        assert!(controller.locked() && controller.security_gate_locked());
        // The wait grows as it does after a wrong PIN.
        assert!(result.state.cooldown_ms > 0);
        assert_eq!(lock_unpoisoned(&controller.shared.state).failure_count, 1);
        remove_pin_store(&store);
    }
}
