import 'dart:async';
import 'dart:io';

import 'package:denial_desktop/src/state/emergency_call.dart';
import 'package:denial_desktop/src/state/phone_page.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/emergency_call_fixtures.dart';
import '../support/sim_pin_fixtures.dart';

/// One phone, with what it says about its modem in a folder of the test's.
class _Phone {
  _Phone({
    bool there = true,
    String? modem,
    ModemStart start = ModemStart.ready,
    bool locked = true,
  }) : service = FakeEmergency(there: there),
       folder = Directory.systemTemp.createTempSync('modem') {
    if (modem != null) says(modem);
    sim = SimPinPhone(
      start: start,
      locked: locked,
      environment: {'DENIAL_MODEM_START_DIR': folder.path},
    );
    container = ProviderContainer(
      overrides: [
        ...sim.overrides,
        emergencyCallServiceProvider.overrideWithValue(service),
        emergencyQuietProvider.overrideWithValue(quiet),
      ],
    );
    container.listen(emergencyPageProvider, (_, next) => seen.add(next));
    page;
    addTearDown(() {
      container.dispose();
      folder.deleteSync(recursive: true);
    });
  }

  final FakeEmergency service;
  final FakeQuiet quiet = FakeQuiet();
  final Directory folder;
  late final SimPinPhone sim;
  late final ProviderContainer container;
  final List<EmergencyPageState> seen = [];

  void says(String word) =>
      File('${folder.path}/state').writeAsStringSync('version=1\nstate=$word\n');

  EmergencyPageState get page => container.read(emergencyPageProvider);
  EmergencyPageController get act =>
      container.read(emergencyPageProvider.notifier);

  void type(String digits) {
    for (final digit in digits.split('')) {
      act.press(int.parse(digit));
    }
  }
}

void main() {
  void onPhone(_Phone Function() make, void Function(FakeAsync, _Phone) body) =>
      fakeAsync((time) => body(time, make()));

  test('the lock screen stays lit for as long as the page is open', () {
    fakeAsync((time) {
      final container = ProviderContainer(
        overrides: [
          ...SimPinPhone(asks: false).overrides,
          emergencyCallServiceProvider.overrideWithValue(FakeEmergency()),
          emergencyQuietProvider.overrideWithValue(FakeQuiet()),
        ],
      );
      final open = <bool>[];
      container.listen(phonePageProvider, (_, next) => open.add(next));
      expect(container.read(phonePageProvider), isFalse);
      final page = container.read(emergencyPageProvider.notifier)..open();
      time.elapse(Duration.zero);
      expect(open, [true]);
      page.close();
      time.elapse(Duration.zero);
      expect(open, [true, false]);
      container.dispose();
    });
  });

  test('dials only with the call button, and only emergency numbers', () {
    onPhone(_Phone.new, (time, phone) {
      phone.act.open();
      expect(phone.page.shown, isTrue);
      phone.type('112');
      time.elapse(const Duration(seconds: 5));
      expect(phone.service.asked, isEmpty);
      phone.act.call();
      // From the press on it is a call, not a page that waits for a press.
      expect(phone.page.asking, isTrue);
      expect(phone.page.underWay, isTrue);
      time.flushMicrotasks();
      expect(phone.service.asked, ['dial 112']);
      phone.act.call();
      phone.act.redial();
      time.flushMicrotasks();
      expect(phone.service.asked, ['dial 112']);
      phone.service.say(EmergencyCallPhase.preparing);
      expect(phone.page.asking, isFalse);
      phone.service.say(EmergencyCallPhase.ended);

      phone.act.again();
      phone.type('0301234567');
      phone.act.call();
      time.flushMicrotasks();
      expect(phone.service.asked, ['dial 112']);
      expect(phone.page.ordinary, isTrue);
      phone.act.fill('110');
      expect(phone.page.ordinary, isFalse);
      phone.act.call();
      time.flushMicrotasks();
      expect(phone.service.asked, ['dial 112', 'dial 110']);
    });
  });

  test('a call nobody can place is said at once', () {
    for (final (word, trouble) in const [
      ('off', EmergencyTrouble.off),
      ('blocked', EmergencyTrouble.blocked),
      ('failed', EmergencyTrouble.failed),
      ('stopped', EmergencyTrouble.failed),
    ]) {
      onPhone(
        () => _Phone(
          there: false,
          modem: word,
          start: ModemStart.unavailable,
        ),
        (time, phone) {
          phone.act.open();
          phone.type('112');
          phone.act.call();
          time.flushMicrotasks();
          expect(phone.page.trouble, trouble, reason: word);
          expect(phone.page.underWay, isFalse);
          // It can be tried again all the same.
          phone.act.redial();
          time.flushMicrotasks();
          expect(phone.page.trouble, trouble);
        },
      );
    }
  });

  test('waits for a modem that starts, and dials the moment it is there', () {
    onPhone(
      () => _Phone(
        there: false,
        modem: 'starting',
        start: ModemStart.starting,
      ),
      (time, phone) {
        phone.act.open();
        phone.type('112');
        phone.act.call();
        time.flushMicrotasks();
        expect(phone.page.trouble, EmergencyTrouble.starting);
        expect(phone.page.underWay, isTrue);
        expect(phone.service.awake, isTrue);
        time.elapse(const Duration(seconds: 40));
        expect(phone.service.asked, isEmpty);
        phone.service.appear();
        time.flushMicrotasks();
        expect(phone.service.asked, ['dial 112']);
        expect(phone.page.trouble, EmergencyTrouble.none);
        time.elapse(const Duration(seconds: 5));
        expect(phone.service.asked, ['dial 112']);
      },
    );
  });

  test('says so when the modem that was starting fails', () {
    onPhone(
      () => _Phone(
        there: false,
        modem: 'starting',
        start: ModemStart.starting,
      ),
      (time, phone) {
        phone.act.open();
        phone.type('112');
        phone.act.call();
        time.flushMicrotasks();
        phone.says('failed');
        time.elapse(const Duration(seconds: 2));
        expect(phone.page.trouble, EmergencyTrouble.failed);
      },
    );
    onPhone(
      () => _Phone(there: false, start: ModemStart.unknown),
      (time, phone) {
        phone.act.open();
        phone.type('112');
        phone.act.call();
        time.elapse(const Duration(seconds: 25));
        expect(phone.page.trouble, EmergencyTrouble.starting);
        time.elapse(const Duration(seconds: 10));
        expect(phone.page.trouble, EmergencyTrouble.failed);
      },
    );
  });

  test('a waiting call can be taken back', () {
    onPhone(
      () => _Phone(
        there: false,
        modem: 'starting',
        start: ModemStart.starting,
      ),
      (time, phone) {
        phone.act.open();
        phone.type('112');
        phone.act.call();
        time.flushMicrotasks();
        phone.act.end();
        expect(phone.page.underWay, isFalse);
        phone.service.appear();
        time.elapse(const Duration(minutes: 4));
        expect(phone.service.asked, isEmpty);
        expect(phone.service.awake, isFalse);
      },
    );
  });

  test('a call taken back is taken back at a service that hangs too', () {
    onPhone(_Phone.new, (time, phone) {
      // No answer in time: the ask may be waiting there all the same.
      phone.service.refusal = TimeoutException('no answer');
      phone.act.open();
      phone.type('112');
      phone.act.call();
      time.flushMicrotasks();
      expect(phone.page.trouble, EmergencyTrouble.starting);
      phone.act.end();
      time.flushMicrotasks();
      expect(phone.page.underWay, isFalse);
      expect(phone.service.asked, ['dial 112', 'end']);
      time.elapse(const Duration(minutes: 4));
      expect(phone.service.asked, ['dial 112', 'end']);
    });
  });

  test('a call taken back stays so, whatever its ask still comes to', () {
    for (final (Object? refusal, followed) in [
      (TimeoutException('no answer'), true),
      (const EmergencyCallsUnsupported(), true),
      (null, true),
      (null, false),
    ]) {
      // The first ask is on its way, or one of those that follow.
      for (final again in [false, true]) {
        onPhone(_Phone.new, (time, phone) {
          phone.act.open();
          phone.type('112');
          if (again) {
            phone.service.refusal = StateError('no');
            phone.act.call();
            time.flushMicrotasks();
          }
          phone.service
            ..delay = const Duration(seconds: 5)
            ..refusal = refusal
            ..followed = followed;
          if (!again) phone.act.call();
          time.elapse(const Duration(milliseconds: 1500));
          phone.act.end();
          time.flushMicrotasks();
          final asked = ['dial 112', if (again) 'dial 112', 'end'];
          expect(phone.service.asked, asked);
          phone.seen.clear();
          time.elapse(const Duration(seconds: 50));
          expect(phone.service.asked, asked);
          expect(phone.seen.where((page) => page.underWay), isEmpty);
          expect(phone.page.trouble, EmergencyTrouble.none);
          expect(phone.page.dialler, isTrue);
          expect(phone.page.shown, isTrue);
        });
      }
    }
  });

  test('a new press dials at once, although the old ask still hangs', () {
    onPhone(_Phone.new, (time, phone) {
      phone.service
        ..delay = const Duration(seconds: 5)
        ..refusal = TimeoutException('no answer');
      phone.act.open();
      phone.type('112');
      phone.act.call();
      time.elapse(const Duration(seconds: 1));
      phone.act.end();
      phone.service.refusal = null;
      phone.act.call();
      time.flushMicrotasks();
      expect(phone.service.asked, ['dial 112', 'end', 'dial 112']);
      // The end of the old ask is not that of the new one.
      time.elapse(const Duration(milliseconds: 4500));
      expect(phone.page.asking, isTrue);
      expect(phone.page.trouble, EmergencyTrouble.none);
      time.elapse(const Duration(seconds: 1));
      phone.service.say(EmergencyCallPhase.connected, connected: 5);
      time.elapse(const Duration(seconds: 50));
      expect(phone.service.asked, ['dial 112', 'end', 'dial 112']);
      expect(phone.page.underWay, isTrue);
    });
  });

  test('the end of an old ask does not double a new one', () {
    onPhone(_Phone.new, (time, phone) {
      final hangs = TimeoutException('no answer');
      phone.service
        ..delay = const Duration(seconds: 5)
        ..refusal = hangs;
      phone.act.open();
      phone.type('112');
      phone.act.call();
      time.elapse(const Duration(seconds: 1));
      phone.act.end();
      phone.service
        ..delay = Duration.zero
        ..refusal = StateError('no');
      phone.act.call();
      time.flushMicrotasks();
      phone.service
        ..delay = const Duration(seconds: 5)
        ..refusal = hangs;
      // Asked again at 2 s and until 7 s; the very first ask ends at 5 s.
      time.elapse(const Duration(milliseconds: 5500));
      expect(phone.service.asked, ['dial 112', 'end', 'dial 112', 'dial 112']);
    });
  });

  test('a call given up for lack of an answer takes a new press', () {
    onPhone(_Phone.new, (time, phone) {
      phone.service
        ..delay = const Duration(seconds: 5)
        ..refusal = TimeoutException('no answer');
      phone.act.open();
      phone.type('112');
      phone.act.call();
      time.elapse(const Duration(seconds: 36));
      expect(phone.page.trouble, EmergencyTrouble.failed);
      final asked = phone.service.asked.length;
      time.elapse(const Duration(seconds: 50));
      expect(phone.page.trouble, EmergencyTrouble.failed);
      expect(phone.service.asked, hasLength(asked));
      phone.act.redial();
      time.flushMicrotasks();
      expect(phone.service.asked, hasLength(asked + 1));
    });
  });

  test('a refusal or a hanging service is asked again, not taken', () {
    onPhone(_Phone.new, (time, phone) {
      phone.service.refusal = StateError('no');
      phone.act.open();
      phone.type('112');
      phone.act.call();
      time.elapse(const Duration(seconds: 3));
      expect(phone.service.asked.length, greaterThanOrEqualTo(3));
      phone.service.refusal = null;
      time.elapse(const Duration(seconds: 2));
      final asked = phone.service.asked.length;
      expect(phone.page.trouble, EmergencyTrouble.none);
      time.elapse(const Duration(seconds: 5));
      expect(phone.service.asked.length, asked);
    });
  });

  test('a service that says nothing after all is no call', () {
    onPhone(_Phone.new, (time, phone) {
      phone.act.open();
      phone.type('112');
      phone.act.call();
      time.elapse(const Duration(seconds: 2));
      expect(phone.page.underWay, isTrue);
      expect(phone.service.awake, isTrue);
      time.elapse(const Duration(seconds: 2));
      expect(phone.page.trouble, EmergencyTrouble.unsupported);
      expect(phone.page.underWay, isFalse);
      // Taken back in that time: dmail hears of it, whatever it does.
      phone.act.again();
      phone.type('112');
      phone.act.call();
      time.flushMicrotasks();
      phone.act.end();
      time.flushMicrotasks();
      expect(phone.service.asked.last, 'end');
      expect(phone.page.dialler, isTrue);
      time.elapse(const Duration(seconds: 20));
      expect(phone.page.trouble, EmergencyTrouble.none);
      // The same failure in the same second looks like nothing new.
      phone.service.say(EmergencyCallPhase.failed);
      phone.act.again();
      phone.type('112');
      phone.act.call();
      time.flushMicrotasks();
      phone.service.say(EmergencyCallPhase.failed);
      expect(phone.page.asking, isFalse);
      expect(phone.page.trouble, EmergencyTrouble.none);
    });
  });

  test('leaves the call of an older service to the calls app', () {
    onPhone(_Phone.new, (time, phone) {
      phone.service.followed = false;
      phone.act.open();
      phone.type('112');
      phone.act.call();
      time.elapse(const Duration(seconds: 20));
      expect(phone.service.asked, ['dial 112']);
      expect(phone.page.page, isFalse);
      expect(phone.service.awake, isFalse);
    });
  });

  test('a service without emergency calls is said at once', () {
    onPhone(_Phone.new, (time, phone) {
      phone.service.refusal = const EmergencyCallsUnsupported();
      phone.act.open();
      phone.type('112');
      phone.act.call();
      time.flushMicrotasks();
      expect(phone.page.trouble, EmergencyTrouble.unsupported);
    });
  });

  test('a call from elsewhere comes on the screen, and stays there', () {
    onPhone(_Phone.new, (time, phone) {
      expect(phone.page.page, isFalse);
      phone.service.say(EmergencyCallPhase.preparing);
      expect(phone.page.shown, isTrue);
      expect(phone.page.dialler, isFalse);
      expect(phone.service.awake, isTrue);
      expect(phone.quiet.quiet, isTrue);
      phone.act.close();
      expect(phone.page.shown, isTrue);
      expect(phone.act.press(1), isFalse);
      time.elapse(const Duration(minutes: 30));
      expect(phone.page.shown, isTrue);
      phone.act.end();
      time.flushMicrotasks();
      expect(phone.service.asked, ['end']);
      phone.service.say(
        EmergencyCallPhase.ended,
        reason: EmergencyCallReason.byUser,
      );
      expect(phone.service.awake, isFalse);
      expect(phone.quiet.quiet, isFalse);
      expect(phone.page.shown, isTrue);
      time.elapse(EmergencyPageController.farewell);
      expect(phone.page.page, isFalse);
    });
  });

  test('left alone without a call it closes', () {
    onPhone(_Phone.new, (time, phone) {
      phone.act.open();
      phone.type('1');
      time.elapse(const Duration(seconds: 50));
      phone.type('1');
      time.elapse(const Duration(seconds: 50));
      expect(phone.page.page, isTrue);
      time.elapse(const Duration(seconds: 11));
      expect(phone.page.page, isFalse);
      expect(phone.page.digits, isEmpty);
      expect(phone.service.asked, isEmpty);
      expect(phone.service.awake, isFalse);
    });
  });

  test('makes room for the SIM PIN and comes back by itself', () {
    onPhone(_Phone.new, (time, phone) {
      phone.container.read(emergencyPageProvider);
      phone.sim.modem.say(dmail('locked', retries: 3));
      time.elapse(const Duration(milliseconds: 5));
      phone.service.say(
        EmergencyCallPhase.again,
        reason: EmergencyCallReason.simLocked,
        attempt: 2,
      );
      expect(phone.page.shown, isTrue);
      phone.act.enterSimPin();
      expect(phone.page.aside, isTrue);
      expect(phone.page.page, isTrue);
      phone.act.resume();
      expect(phone.page.shown, isTrue);
      phone.act.stepAside();
      // A connection does not hide behind it either: a new call does not.
      phone.service.say(EmergencyCallPhase.ended);
      expect(phone.page.aside, isFalse);
    });
  });

  test('the control centre calls back', () {
    onPhone(_Phone.new, (time, phone) {
      const incoming = IncomingCall(id: 1, number: '0301234567');
      // Any other time an incoming call is the calls app's.
      phone.service.say(EmergencyCallPhase.idle, incoming: incoming);
      expect(phone.page.page, isFalse);
      phone.service.say(EmergencyCallPhase.ended, connected: 5, callback: 900);
      phone.service.say(
        EmergencyCallPhase.ended,
        connected: 5,
        callback: 900,
        incoming: incoming,
      );
      expect(phone.page.shown, isTrue);
      time.elapse(const Duration(minutes: 10));
      expect(phone.page.shown, isTrue);
      phone.act.answer();
      time.flushMicrotasks();
      expect(phone.service.asked, ['answer 1']);
      phone.service.say(
        EmergencyCallPhase.ended,
        connected: 5,
        callback: 900,
        answered: incoming,
      );
      expect(phone.service.awake, isTrue);
      expect(phone.page.talking, isTrue);

      // Nothing but hanging up ends it, and nothing dials beside it.
      phone.act.redial();
      phone.act.close();
      time.elapse(const Duration(minutes: 10));
      expect(phone.page.shown, isTrue);
      expect(phone.service.asked, ['answer 1']);
      phone.act.end();
      time.flushMicrotasks();
      expect(phone.service.asked, ['answer 1', 'hang up 1']);

      // Over, wherever the page was meanwhile: a new press dials again.
      phone.act.stepAside();
      phone.service.say(EmergencyCallPhase.ended, connected: 5, callback: 900);
      expect(phone.page.shown, isTrue);
      expect(phone.service.awake, isFalse);
      phone.act.redial();
      time.flushMicrotasks();
      expect(phone.service.asked.last, 'dial 112');
    });
  });

  test('a call back finds its buttons, not the keypad', () {
    const incoming = IncomingCall(id: 1, number: '0301234567');
    for (final left in <void Function(FakeAsync, _Phone)>[
      (_, phone) => phone.act.close(),
      (time, _) => time.elapse(EmergencyPageController.farewell),
      (_, phone) {
        phone.act.again();
        phone.type('11');
      },
    ]) {
      onPhone(_Phone.new, (time, phone) {
        phone.service.say(EmergencyCallPhase.connected, connected: 5);
        phone.service.say(
          EmergencyCallPhase.ended,
          connected: 5,
          callback: 900,
        );
        left(time, phone);
        expect(phone.page.dialler, isTrue);
        phone.service.say(
          EmergencyCallPhase.ended,
          connected: 5,
          callback: 900,
          incoming: incoming,
        );
        expect(phone.page.shown, isTrue);
        expect(phone.page.dialler, isFalse);
        expect(phone.page.digits, isEmpty);
      });
    }
  });

  test('beside an ordinary call the keypad dials and closes', () {
    onPhone(_Phone.new, (time, phone) {
      const friend = IncomingCall(id: 1, number: '0301234567');
      phone.act.open();
      phone.type('11');
      phone.service.say(EmergencyCallPhase.idle, incoming: friend);
      expect(phone.page.dialler, isTrue);
      expect(phone.page.digits, '11');
      phone.service.say(EmergencyCallPhase.idle, answered: friend);
      expect(phone.page.talking, isFalse);
      phone.act.close();
      expect(phone.page.page, isFalse);
      phone.act.open();
      phone.type('112');
      phone.act.call();
      time.flushMicrotasks();
      expect(phone.service.asked, ['dial 112']);
    });
  });

  test('the loudspeaker button tells the truth', () {
    onPhone(_Phone.new, (time, phone) {
      phone.service.say(EmergencyCallPhase.connected, connected: 5);
      phone.act.toggleSpeaker();
      time.flushMicrotasks();
      expect(phone.page.speaker, isTrue);
      phone.service.speakerWorks = false;
      phone.act.toggleSpeaker();
      time.flushMicrotasks();
      expect(phone.page.speaker, isTrue);
      phone.service.say(EmergencyCallPhase.ended);
      expect(phone.page.speaker, isFalse);
    });
  });

  test('mutes what plays, what starts to play, and nothing for good', () {
    fakeAsync((time) {
      AppAudioStream stream(int id, {bool muted = false}) =>
          AppAudioStream(id: id, name: 'app', level: 1, muted: muted);
      final audio = FakeAudio();
      final quiet = EmergencyQuiet(audio)..impose();
      expect(audio.looked, 1);
      audio.streams.add([stream(1), stream(2, muted: true)]);
      time.elapse(const Duration(seconds: 4));
      expect(audio.looked, 3);
      audio.streams.add([stream(1, muted: true), stream(3)]);
      // Turned up again by hand: that is the person's will.
      audio.streams.add([stream(1)]);
      expect(audio.muted, {1: true, 3: true});
      quiet.lift();
      expect(audio.muted, {1: false, 3: false});
      audio.streams.add([stream(4)]);
      time.elapse(const Duration(seconds: 10));
      expect(audio.muted.containsKey(4), isFalse);
      expect(audio.looked, 3);
    });
  });

  test('never redials a rehearsal as an emergency', () {
    onPhone(_Phone.new, (time, phone) {
      phone.service.say(
        EmergencyCallPhase.ended,
        rehearsal: true,
        number: '0301234567',
      );
      phone.act.redial();
      time.flushMicrotasks();
      expect(phone.service.asked, isEmpty);
    });
  });
}
