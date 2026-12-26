import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/emergency_call_fixtures.dart';
import '../support/pin_pad_fixtures.dart';
import '../support/sim_pin_fixtures.dart';

/// What the emergency page shows, over the lock screen or the open phone. The
/// calls are the test's own; no bus and no modem anywhere.
void main() {
  final words = lookupAppLocalizations(const Locale('en'));
  const centre = IncomingCall(id: 1, number: '0301234567');
  late FakeEmergency service;

  Future<PinPadPhone> start(WidgetTester tester, {bool locked = true}) async {
    final phone = PinPadPhone(tester, shuffled: false, locked: locked);
    service = phone.emergency;
    await phone.start();
    await phone.settle();
    return phone;
  }

  void say({IncomingCall? incoming, IncomingCall? answered}) => service.say(
    EmergencyCallPhase.ended,
    connected: 5,
    callback: 900,
    incoming: incoming,
    answered: answered,
  );

  for (final locked in [true, false]) {
    testWidgets('a call back is answered and hung up, locked: $locked', (
      tester,
    ) async {
      final phone = await start(tester, locked: locked);
      service.say(EmergencyCallPhase.connected, connected: 5);
      say();
      await phone.settle();
      await tester.tap(find.text(words.emergencyClose));
      await phone.settle();
      expect(find.text(words.emergencyClose), findsNothing);

      say(incoming: centre);
      await phone.settle();
      expect(find.text(centre.number), findsOneWidget);
      expect(find.text(words.emergencyDecline), findsOneWidget);
      expect(find.text(words.emergencyDialButton), findsNothing);
      await tester.tap(find.text(words.emergencyAnswer));
      await phone.settle();
      expect(service.asked, ['answer 1']);

      say(answered: centre);
      await phone.settle();
      expect(find.text(words.emergencyConnected), findsOneWidget);
      expect(find.text(centre.number), findsOneWidget);
      expect(find.text(words.emergencySpeaker), findsOneWidget);
      expect(find.text(words.emergencyEnded), findsNothing);
      expect(find.text(words.emergencyCallAgain), findsNothing);
      expect(find.text(words.emergencyClose), findsNothing);
      // Only an open phone has something to go back to.
      expect(
        find.bySemanticsLabel(words.emergencyUsePhone),
        locked ? findsNothing : findsOneWidget,
      );

      // A second call that rings does not take the way to hang up.
      say(
        answered: centre,
        incoming: const IncomingCall(id: 2, number: '0307654321'),
      );
      await phone.settle();
      expect(find.text(words.emergencyDecline), findsNothing);

      // A touch is not enough, as with the emergency call itself.
      final button = find.text(words.emergencyHoldToEnd);
      await tester.tap(button);
      await phone.settle();
      expect(service.asked, ['answer 1']);
      final finger = await tester.startGesture(tester.getCenter(button));
      await phone.settle();
      await phone.settle();
      await finger.up();
      expect(service.asked, ['answer 1', 'hang up 1']);

      say();
      await phone.settle();
      expect(find.text(words.emergencyEnded), findsOneWidget);
      expect(find.text(words.emergencyCallAgain), findsOneWidget);
      await phone.close();
    });
  }

  // The SIM page was put off, or the SIM only asked under an open entry.
  for (final putOff in [true, false]) {
    testWidgets('the SIM PIN never lands in the PIN entry, put off: $putOff', (
      tester,
    ) async {
      final phone = PinPadPhone(tester, shuffled: false, simAsks: putOff);
      // The test's font is wide, and the bar that leads back is one line.
      await phone.start(size: const Size(1200, 2400));
      void simAsks() => phone.sim.modem.say(dmail('locked', retries: 3));
      if (putOff) {
        simAsks();
        await phone.settle();
        await tester.tap(find.text(words.simPinLater));
      } else {
        await phone.settle();
        await phone.openPad();
        await phone.settle();
        simAsks();
      }
      await phone.settle();
      final pad = find.byKey(const ValueKey('mobile-lock-pin-stage'));
      final sim = find.byKey(const ValueKey('mobile-sim-pin-stage'));
      expect(pad, findsOneWidget);
      expect(sim, findsNothing);

      await tester.tap(find.text(words.emergencyCall).hitTestable());
      phone.emergency.say(
        EmergencyCallPhase.again,
        reason: EmergencyCallReason.simLocked,
        attempt: 2,
      );
      await phone.settle();
      await tester.tap(find.text(words.simPinTitle).hitTestable());
      await phone.settle();
      expect(sim, findsOneWidget);
      expect(pad, findsNothing);
      expect(find.text(words.emergencyReturn), findsOneWidget);
      await phone.tapAll([0, 0, 0, 0]);
      expect(phone.simState.filled, 4);
      expect(phone.authentication.sent, isEmpty);
      expect(phone.authentication.state.busy, isFalse);
      await phone.close();
    });
  }
}
