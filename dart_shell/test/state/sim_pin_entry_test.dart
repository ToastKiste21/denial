import 'package:denial_desktop/src/state/reference_shell_profile.dart';
import 'package:denial_desktop/src/state/sim_pin_entry.dart';
import 'package:denial_desktop/src/state/sim_pin_record.dart';
import 'package:denial_flutter_sdk/src/services/mobile_network_snapshot.dart';
import 'package:denial_flutter_sdk/src/state/authentication.dart'
    show AuthenticationState;
import 'package:denial_flutter_sdk/system_services.dart' show ModemStart;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sim_pin_fixtures.dart';

void main() {
  /// Runs [body] on a phone, in fake time.
  void phone(
    String description,
    void Function(SimPinPhone phone, FakeAsync time) body, {
    SimPinPhone Function() make = SimPinPhone.new,
  }) {
    test(description, () {
      fakeAsync((time) {
        final phone = make();
        phone.container;
        time.flushMicrotasks();
        body(phone, time);
        phone.container.dispose();
        time.flushMicrotasks();
      });
    });
  }

  group('a phone whose SIM asked at the last start', () {
    phone('has the page from the first state on', (phone, time) {
      expect(phone.seen.first.page, isTrue);
      expect(phone.seen.first.phase, SimPinPhase.starting);
      expect(phone.sim.accepts, isTrue);
      expect(phone.sim.canSubmit, isFalse);
    });

    phone('sends an early PIN once, when the SIM asks', (phone, time) {
      phone.typeAndConfirm();
      expect(phone.sim.page, isFalse, reason: 'on to the lock screen');
      expect(phone.sim.held, isTrue);
      expect(phone.sim.notice, SimPinNotice.unlocking);
      expect(phone.sim.filled, 0);

      phone.start(ModemStart.ready);
      time.elapse(const Duration(seconds: 1));
      phone.say(time, dmail('starting'));
      time.elapse(const Duration(seconds: 2));
      expect(phone.modem.sent, isEmpty);

      phone.say(time, dmail('locked', retries: 3));
      expect(phone.modem.sent, ['0000']);
      expect(phone.sim.page, isFalse);

      phone.modem.accept();
      time.flushMicrotasks();
      expect(phone.sim.notice, SimPinNotice.unlocking);
      phone.say(time, dmail('starting'));
      phone.say(time, dmail('searching'));
      time.elapse(const Duration(minutes: 10));
      expect(phone.modem.sent, hasLength(1));
      expect(phone.sim.page, isFalse);
      expect(phone.sim.notice, SimPinNotice.none);
      expect(phone.records.record.asks, isTrue, reason: 'for the next start');
    });

    phone('lets the user go on while the SIM checks the PIN', (phone, time) {
      phone.say(time, dmail('locked', retries: 3));
      phone.typeAndConfirm();
      time.elapse(const Duration(seconds: 1));
      expect(phone.sim.checking, isTrue);
      expect(phone.sim.page, isTrue);
      phone.entry.later();
      expect(phone.sim.page, isFalse);
      expect(phone.sim.notice, SimPinNotice.unlocking);
      phone.entry.open();
      expect(phone.sim.page, isFalse, reason: 'no second PIN meanwhile');
      phone.modem.fail();
      time.elapse(const Duration(minutes: 1));
      expect(phone.modem.sent, hasLength(1));
      expect(phone.sim.page, isFalse, reason: 'put off, so only by hand');
      expect(phone.sim.notice, SimPinNotice.locked);
      phone.entry.open();
      expect(phone.sim.accepts, isTrue);
    });

    phone('brings a wrong early PIN back before the unlock', (phone, time) {
      phone.typeAndConfirm();
      phone.say(time, dmail('locked', retries: 3));
      phone.modem.refuse(left: 2);
      time.elapse(const Duration(seconds: 2));
      expect(phone.sim.page, isTrue);
      expect(phone.sim.result, SimPinResult.wrong);
      expect(phone.sim.retries, 2);
      expect(phone.modem.sent, hasLength(1), reason: 'never again by itself');

      phone.typeAndConfirm([1, 1, 1, 1]);
      time.flushMicrotasks();
      expect(phone.sim.page, isTrue, reason: 'the SIM answers at once now');
      expect(phone.sim.checking, isTrue);
      phone.modem.accept();
      time.flushMicrotasks();
      expect(phone.sim.page, isFalse);
      expect(phone.modem.sent, ['0000', '1111']);
    });

    phone('only notes a wrong early PIN once unlocked', (phone, time) {
      phone.typeAndConfirm();
      final early = phone.seen.length;
      phone.lock(locked: false);
      phone.say(time, dmail('locked', retries: 3));
      expect(phone.modem.sent, hasLength(1));
      phone.modem.refuse(left: 2);
      time.elapse(const Duration(minutes: 1));
      phone.lock(locked: true);
      time.elapse(const Duration(minutes: 1));
      expect(
        phone.seen.skip(early).any((sim) => sim.page),
        isFalse,
        reason: 'nothing comes up in use',
      );
      expect(phone.sim.notice, SimPinNotice.wrong);
      expect(phone.modem.sent, hasLength(1));
    });

    phone('does not spend the last attempt on an early PIN', (phone, time) {
      phone.typeAndConfirm();
      phone.say(time, dmail('locked', retries: 1));
      time.elapse(const Duration(seconds: 1));
      expect(phone.modem.sent, isEmpty);
      expect(phone.sim.held, isFalse);
      expect(phone.sim.page, isTrue);
      expect(phone.sim.lastTry, isTrue);

      phone.typeAndConfirm();
      time.flushMicrotasks();
      expect(phone.modem.sent, hasLength(1), reason: 'typed knowing it');
      phone.modem.refuse(left: 0);
      time.elapse(const Duration(milliseconds: 100));
      expect(phone.sim.phase, SimPinPhase.puk);
      expect(phone.sim.leaving, isTrue);
      expect(phone.sim.accepts, isFalse);
      time.elapse(SimPinController.farewell * 2);
      expect(phone.sim.page, isFalse, reason: 'no dead end');
      expect(phone.sim.notice, SimPinNotice.puk);
    });

    phone('drops unconfirmed digits when one attempt is left', (phone, time) {
      phone.type();
      expect(phone.sim.canSubmit, isTrue);
      phone.say(time, dmail('locked', retries: 1));
      expect(phone.sim.filled, 0);
      expect(phone.sim.canSubmit, isFalse);
      expect(phone.sim.page, isTrue);
    });

    phone('keeps digits while the modem comes up', (phone, time) {
      phone.type([1, 2]);
      phone.start(ModemStart.ready);
      phone.say(time, dmail('starting'));
      phone.say(time, dmail('locked', retries: 3));
      expect(phone.sim.filled, 2);
      expect(phone.sim.phase, SimPinPhase.pin);
      phone.type([3, 4]);
      phone.entry.submit();
      expect(phone.modem.sent, ['1234']);
    });

    phone('"Later" ends the asking for this boot', (phone, time) {
      phone.type([1, 2]);
      phone.entry.later();
      expect(phone.sim.page, isFalse);
      expect(phone.sim.filled, 0);
      phone.say(time, dmail('locked', retries: 3));
      time.elapse(const Duration(minutes: 1));
      expect(phone.sim.page, isFalse);
      expect(phone.sim.notice, SimPinNotice.locked);

      phone.entry.open();
      expect(phone.sim.page, isTrue);
      expect(phone.sim.byHand, isTrue);
      phone.typeAndConfirm();
      phone.modem.accept();
      time.flushMicrotasks();
      expect(phone.sim.page, isFalse);
    });

    phone('goes by itself without a SIM', (phone, time) {
      phone.type([1, 2]);
      phone.say(time, dmail('no-sim'));
      expect(phone.sim.page, isTrue);
      expect(phone.sim.leaving, isTrue);
      expect(phone.sim.phase, SimPinPhase.absent);
      expect(phone.sim.filled, 0);
      time.elapse(SimPinController.farewell);
      expect(phone.sim.page, isFalse);
      expect(phone.sim.notice, SimPinNotice.none);
      expect(phone.records.record.asks, isFalse, reason: 'no flash next time');
    });

    phone('goes at once when the SIM is open', (phone, time) {
      phone.say(time, dmail('searching'));
      expect(phone.sim.page, isFalse);
      expect(phone.sim.leaving, isFalse);
      expect(phone.records.record.asks, isFalse);
    });

    phone('goes by itself when the modem fails', (phone, time) {
      phone.start(ModemStart.unavailable);
      expect(phone.sim.phase, SimPinPhase.unavailable);
      expect(phone.sim.leaving, isTrue);
      time.elapse(SimPinController.farewell);
      expect(phone.sim.page, isFalse);
      expect(phone.records.record.asks, isTrue, reason: 'nobody said it');
    });

    phone('forgets an early PIN when the modem fails', (phone, time) {
      phone.typeAndConfirm();
      phone.start(ModemStart.ready);
      phone.say(time, dmail('failed'));
      expect(phone.sim.held, isFalse);
      phone.say(time, dmail('starting'));
      phone.say(time, dmail('locked', retries: 3));
      time.elapse(const Duration(seconds: 5));
      expect(phone.modem.sent, isEmpty, reason: 'typed anew after a failure');
      expect(phone.sim.page, isTrue);
      expect(phone.sim.result, SimPinResult.failed);
    });

    phone('gives up on a modem that never answers', (phone, time) {
      // The kernel had run for 9 s.
      time.elapse(const Duration(seconds: 50));
      expect(phone.sim.page, isTrue);
      expect(phone.sim.accepts, isTrue);
      time.elapse(const Duration(seconds: 1));
      expect(phone.sim.phase, SimPinPhase.unavailable);
      expect(phone.sim.leaving, isTrue);
      time.elapse(SimPinController.farewell);
      expect(phone.sim.page, isFalse);
      // The user has not touched the phone: the late question still comes
      // before the lock screen.
      phone.say(time, dmail('locked', retries: 3));
      expect(phone.sim.page, isTrue);
    });

    phone('gives up on a service that stays starting', (phone, time) {
      phone.start(ModemStart.ready);
      phone.say(time, dmail('starting'));
      time.elapse(const Duration(seconds: 14));
      expect(phone.sim.leaving, isFalse);
      time.elapse(const Duration(seconds: 2));
      expect(phone.sim.leaving, isTrue);
      time.elapse(SimPinController.farewell);
      expect(phone.sim.page, isFalse);
    });

    phone('does not leave while the user types', (phone, time) {
      time.elapse(const Duration(seconds: 49));
      phone.type([1, 2, 3]);
      time.elapse(const Duration(seconds: 10));
      expect(phone.sim.leaving, isFalse);
      expect(phone.sim.filled, 3);
      // Left alone, the digits go first and the page after them.
      time.elapse(const Duration(seconds: 25));
      expect(phone.sim.filled, 0);
      time.elapse(const Duration(seconds: 25));
      expect(phone.sim.page, isFalse);
    });

    phone('drops an early PIN nobody ever took', (phone, time) {
      phone.typeAndConfirm();
      time.elapse(SimPinController.holdLimit);
      expect(phone.sim.held, isFalse);
      phone.say(time, dmail('locked', retries: 3));
      time.elapse(const Duration(seconds: 5));
      expect(phone.modem.sent, isEmpty);
    });

    phone('keeps an early PIN for a modem that comes later', (phone, time) {
      phone.typeAndConfirm();
      phone.start(ModemStart.delayed);
      time.elapse(const Duration(minutes: 3));
      expect(phone.sim.held, isTrue);
      phone.start(ModemStart.ready);
      phone.say(time, dmail('locked', retries: 3));
      expect(phone.modem.sent, hasLength(1));
      phone.modem.accept();
    });

    phone('repeats nothing after an unknown outcome', (phone, time) {
      phone.typeAndConfirm();
      phone.say(time, dmail('locked', retries: 3));
      phone.modem.fail();
      time.elapse(const Duration(minutes: 2));
      expect(phone.modem.sent, hasLength(1));
      expect(phone.sim.result, SimPinResult.failed);
      expect(phone.sim.page, isTrue);
      expect(phone.sim.filled, 0);
    });

    phone('confirming twice is one attempt', (phone, time) {
      phone.say(time, dmail('locked', retries: 3));
      phone.typeAndConfirm();
      phone.entry.submit();
      phone.type();
      phone.entry.submit();
      time.flushMicrotasks();
      expect(phone.modem.sent, hasLength(1));
      phone.modem.accept();
    });

    phone('an unlock ends the page and the asking', (phone, time) {
      phone.say(time, dmail('locked', retries: 3));
      expect(phone.sim.page, isTrue);
      phone.type([1, 2]);
      phone.lock(locked: false);
      expect(phone.sim.page, isFalse);
      expect(phone.sim.filled, 0);
      phone.lock(locked: true);
      time.elapse(const Duration(minutes: 1));
      expect(phone.sim.page, isFalse);
      expect(phone.sim.notice, SimPinNotice.locked);
    });

    phone('shows the new number of attempts, not the old', (phone, time) {
      phone.say(time, dmail('locked', retries: 3));
      phone.typeAndConfirm();
      phone.modem.refuse(left: 2);
      time.elapse(const Duration(seconds: 2));
      final wrong = phone.seen.where((sim) => sim.result == SimPinResult.wrong);
      expect(wrong, isNotEmpty);
      expect(wrong.map((sim) => sim.retries).toSet(), {2});
    });
  });

  group('without a sign from the last start', () {
    phone('nothing flashes up; the page comes when the SIM asks', (
      phone,
      time,
    ) {
      phone.start(ModemStart.ready);
      phone.say(time, dmail('starting'));
      time.elapse(const Duration(seconds: 2));
      expect(phone.seen.any((sim) => sim.page), isFalse);
      phone.say(time, dmail('locked', retries: 3));
      expect(phone.sim.page, isTrue);
      expect(phone.records.record.asks, isTrue);
    }, make: () => SimPinPhone(asks: null));

    phone('a SIM without a PIN never shows anything', (phone, time) {
      phone.start(ModemStart.ready);
      phone.say(time, dmail('starting'));
      phone.say(time, dmail('searching'));
      phone.say(time, dmail('registered'));
      time.elapse(const Duration(minutes: 1));
      expect(phone.seen.any((sim) => sim.page), isFalse);
      expect(phone.seen.any((sim) => sim.notice != SimPinNotice.none), isFalse);
      expect(phone.records.record.asks, isFalse);
    }, make: () => SimPinPhone(asks: false));

    phone('a SIM that asks only after the unlock stays quiet', (phone, time) {
      phone.lock(locked: false);
      phone.say(time, dmail('locked', retries: 3));
      time.elapse(const Duration(minutes: 1));
      expect(phone.seen.any((sim) => sim.page), isFalse);
      phone.lock(locked: true);
      expect(phone.sim.page, isFalse);
      expect(phone.sim.notice, SimPinNotice.locked);
    }, make: () => SimPinPhone(asks: null));
  });

  for (final start in [ModemStart.unavailable, ModemStart.delayed]) {
    phone('no page at all when the modem is known to be ${start.name}', (
      phone,
      time,
    ) {
      time.elapse(const Duration(minutes: 1));
      expect(phone.seen.any((sim) => sim.page), isFalse);
    }, make: () => SimPinPhone(start: start));
  }

  test('one boot of the phone asks once, however often Denial starts', () {
    fakeAsync((time) {
      final records = FakeRecordStore(record: const SimPinRecord(asks: true));
      final first = SimPinPhone(records: records);
      expect(first.sim.page, isTrue);
      // Denial dies before the user has answered.
      first.container.dispose();

      final second = SimPinPhone(records: records);
      second.container;
      second.say(time, dmail('locked', retries: 3));
      time.elapse(const Duration(minutes: 1));
      expect(second.seen.any((sim) => sim.page), isFalse);
      expect(second.sim.notice, SimPinNotice.locked);
      second.entry.open();
      second.typeAndConfirm();
      second.modem.accept();
      second.say(time, dmail('searching'));
      second.container.dispose();

      // Open for the rest of this boot, which does not mean no PIN.
      final third = SimPinPhone(records: records);
      third.container;
      third.say(time, dmail('registered'));
      time.elapse(const Duration(seconds: 5));
      third.container.dispose();
      expect(records.record.asks, isTrue);

      records.boot = 'boot-2';
      final next = SimPinPhone(records: records);
      expect(next.sim.page, isTrue);
      next.container.dispose();
      time.flushMicrotasks();
    });
  });

  phone('DENIAL_NO_SIM_PIN keeps page and line away, not the way by hand', (
    phone,
    time,
  ) {
    phone.say(time, dmail('locked', retries: 3));
    time.elapse(const Duration(minutes: 1));
    expect(phone.seen.any((sim) => sim.page), isFalse);
    expect(phone.sim.notice, SimPinNotice.none);
    phone.entry.open();
    expect(phone.sim.page, isTrue);
  }, make: () => SimPinPhone(environment: const {'DENIAL_NO_SIM_PIN': '1'}));

  phone('a desktop asks nothing', (phone, time) {
    phone.say(time, dmail('locked', retries: 3));
    time.elapse(const Duration(minutes: 1));
    expect(phone.seen.any((sim) => sim.page), isFalse);
    expect(phone.records.record.turnBoot, isNull);
  }, make: () => SimPinPhone(profile: ReferenceShellProfile.desktop));

  phone('a phone that starts unlocked asks first thing', (phone, time) {
    expect(phone.sim.page, isTrue);
    phone.typeAndConfirm();
    expect(phone.sim.page, isFalse);
    phone.say(time, dmail('locked', retries: 3));
    phone.modem.refuse(left: 2);
    time.elapse(const Duration(seconds: 2));
    expect(phone.sim.page, isFalse, reason: 'the phone is in use by now');
    expect(phone.sim.notice, SimPinNotice.wrong);
  }, make: () => SimPinPhone(locked: false));

  phone(
    'an encrypted phone asks right after its first unlock',
    (phone, time) {
      // Started locked, as the environment says; the session is open by now.
      expect(phone.sim.page, isTrue);
      phone.lock(locked: false);
      expect(phone.sim.page, isTrue);
      phone.entry.later();
      phone.say(time, dmail('locked', retries: 3));
      expect(phone.sim.page, isFalse);
    },
    make: () => SimPinPhone(
      authentication: () => FakeAuthentication(
        const AuthenticationState.initial().copyWith(synchronized: true),
      ),
    ),
  );

  phone('a SIM that turns up during the farewell is asked at once', (
    phone,
    time,
  ) {
    phone.say(time, dmail('no-sim'));
    expect(phone.sim.leaving, isTrue);
    phone.say(time, dmail('locked', retries: 3));
    expect(phone.sim.leaving, isFalse);
    expect(phone.sim.accepts, isTrue);
  });

  test('the record survives a round trip and strange contents', () {
    final record = SimPinRecord.decode(
      const SimPinRecord(asks: true, turnBoot: 'a', askedBoot: 'b').encode(),
    );
    expect((record.asks, record.turnBoot, record.askedBoot), (true, 'a', 'b'));
    expect(SimPinRecord.decode('[]').asks, isNull);
    expect(SimPinRecord.decode('{"asks":"yes"}').asks, isNull);
  });
}
