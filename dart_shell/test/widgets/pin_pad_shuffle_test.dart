import 'dart:io';

import 'package:denial_desktop/src/state/emergency_call.dart';
import 'package:denial_desktop/src/state/pin_pad_order.dart';
import 'package:denial_desktop/src/state/sim_pin_entry.dart';
import 'package:denial_desktop/src/widgets/lock/encrypted_home_unlock.dart';
import 'package:denial_desktop/src/widgets/lock/lock_screen_layer.dart';
import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/glass_configuration.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/platform.dart' show AuthenticationUnjudged;
import 'package:denial_flutter_sdk/rendering.dart' show FadeSnapshot;
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/state.dart' show authenticationProvider;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../support/pin_pad_fixtures.dart';
import '../support/sim_pin_fixtures.dart';

const usual = [1, 2, 3, 4, 5, 6, 7, 8, 9, 0];

/// The letters below each digit on every phone.
const letters = <int, String>{
  2: 'ABC',
  3: 'DEF',
  4: 'GHI',
  5: 'JKL',
  6: 'MNO',
  7: 'PQRS',
  8: 'TUV',
  9: 'WXYZ',
};

const keyboard = <LogicalKeyboardKey>[
  LogicalKeyboardKey.digit0,
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.numpad5,
  LogicalKeyboardKey.numpad6,
  LogicalKeyboardKey.numpad7,
  LogicalKeyboardKey.numpad8,
  LogicalKeyboardKey.numpad9,
];

void main() {
  final words = PinPadPhone.words;

  /// A runtime directory with deniald's copy of the settings.
  Directory publish(WidgetTester tester, {required bool shuffled}) {
    final runtime = Directory.systemTemp.createTempSync('pin-pad-');
    addTearDown(() => runtime.deleteSync(recursive: true));
    File('${runtime.path}/denial/settings.json')
      ..parent.createSync()
      ..writeAsStringSync('{"lockScreen": {"shufflePinPad": $shuffled}}');
    return runtime;
  }

  Future<PinPadPhone> pad(
    WidgetTester tester, {
    bool shuffled = true,
    ShellTransparencyMode transparency = ShellTransparencyMode.off,
    bool promptAtOnce = true,
  }) async {
    final phone = PinPadPhone(
      tester,
      shuffled: shuffled,
      transparency: transparency,
      promptAtOnce: promptAtOnce,
    );
    await phone.start();
    await phone.settle();
    await phone.openPad();
    await phone.settle();
    expect(find.text(words.lockEnterPin), findsOneWidget);
    return phone;
  }

  Future<PinPadPhone> simPage(
    WidgetTester tester, {
    bool shuffled = true,
    bool locked = true,
  }) async {
    final phone = PinPadPhone(
      tester,
      shuffled: shuffled,
      locked: locked,
      simAsks: true,
      runtime: publish(tester, shuffled: shuffled),
    );
    await phone.start();
    phone.sim.modem.say(dmail('locked', retries: 3));
    await phone.settle();
    expect(find.text(words.simPinTitle), findsOneWidget);
    return phone;
  }

  /// The pad shows another order than [before], and each digit once.
  List<int> renewed(PinPadPhone phone, List<int> before) {
    final now = phone.digits;
    expect(now, hasLength(10));
    expect(now.toSet(), usual.toSet());
    expect(now, isNot(before));
    return now;
  }

  group('off', () {
    testWidgets('the lock screen pad is as it always was', (tester) async {
      final phone = await pad(tester, shuffled: false);
      expect(phone.digits, usual);
      // Begun digits outlast a dark screen, as before.
      await phone.tapAll([1, 2, 3]);
      await phone.darken();
      expect(phone.digits, usual);
      expect(PinPadPhone.dots(3), findsOne);
      await phone.tapAll([4, 5, 6, 7, 8, 9, 0]);
      expect(phone.authentication.sent, ['1234567890']);
      phone.authentication.refuse();
      await phone.settle();
      expect(phone.digits, usual);
      await phone.tapAll(usual);
      phone.authentication.expire();
      await phone.settle();
      expect(phone.digits, usual);
      expect(phone.draws.count, 0);
      await phone.close();
    });

    testWidgets('so are the SIM page and the sheet', (tester) async {
      final sim = await simPage(tester, shuffled: false);
      await sim.tapAll([1, 2, 3]);
      await sim.darken();
      expect(sim.simState.filled, 0);
      expect(sim.digits, usual);
      await sim.tapAll([0, 0, 0, 0]);
      await tester.tap(find.byIcon(Icons.check_rounded));
      sim.sim.modem.refuse(left: 2);
      await sim.settle();
      expect(sim.digits, usual);
      expect(sim.draws.count, 0);
      await sim.close();

      final sheet = PinPadPhone(tester, shuffled: false, locked: false);
      await sheet.start();
      sheet.bridge.ask(1);
      await sheet.settle();
      expect(sheet.digits, usual);
      await sheet.tapAll([1, 2]);
      await sheet.darken();
      expect(PinPadPhone.dots(2), findsOne);
      expect(sheet.draws.count, 0);
      await sheet.close();
    });
  });

  group('the device PIN', () {
    testWidgets('keeps its order while it is typed and checked', (
      tester,
    ) async {
      final phone = await pad(tester);
      final order = renewed(phone, usual);
      final drawn = phone.draws.count;
      await phone.tapAll([5, 0]);
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();
      await tester.longPress(find.byIcon(Icons.backspace_outlined));
      await phone.settle();
      expect(find.byIcon(Icons.backspace_outlined), findsNothing);
      expect(phone.digits, order);
      await phone.tap(1);
      await tester.pump(const Duration(minutes: 2));
      expect(phone.digits, order);
      await phone.tapAll([2, 3, 4, 5, 6, 7, 8, 9, 0]);
      expect(phone.authentication.sent, ['1234567890']);
      // On its way to deniald it survives a dark screen, too.
      await phone.darken();
      expect(phone.digits, order);
      expect(PinPadPhone.dots(10), findsOne);
      phone.authentication.accept();
      await phone.settle();
      expect(phone.digits, order);
      expect(phone.draws.count, drawn);
      await phone.close();
    });

    testWidgets('has a new order after a wrong PIN, before a key works', (
      tester,
    ) async {
      final phone = await pad(tester);
      var order = phone.digits;
      for (var attempt = 1; attempt <= 3; attempt++) {
        await phone.tapAll(usual);
        phone.authentication.refuse();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text(words.lockWrongPin), findsOneWidget);
        order = renewed(phone, order);
        // Still shaking: there is time to look, and a key does nothing.
        expect(PinPadPhone.dots(10), findsOne);
        await phone.tap(1);
        expect(PinPadPhone.dots(10), findsOne);
        await phone.settle();
        expect(find.text(words.lockWrongPin), findsOneWidget);
        expect(PinPadPhone.dots(0), findsOne);
        expect(phone.digits, order);
      }
      await phone.close();
    });

    testWidgets('never calls a PIN wrong that waited for its check', (
      tester,
    ) async {
      final phone = await pad(tester);
      await phone.tapAll(usual);
      phone.authentication.leaveUnjudged(
        AuthenticationUnjudged.waiting,
        const Duration(minutes: 7, seconds: 5),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(words.lockWrongPin), findsNothing);
      expect(find.text('Try again in 8 min'), findsOneWidget);
      expect(PinPadPhone.dots(0), findsOne);
      // No key works before the wait is over, and no PIN is sent.
      await phone.tapAll(usual);
      expect(phone.authentication.sent, hasLength(1));
      phone.authentication.endCooldown();
      await phone.settle();
      expect(find.text(words.lockWrongPin), findsNothing);
      await phone.tapAll(usual);
      expect(phone.authentication.sent, hasLength(2));
      await phone.close();
    });

    testWidgets('says that a PIN answered with a wait did not count', (
      tester,
    ) async {
      final phone = await pad(tester);
      await phone.tapAll(usual);
      phone.authentication.leaveUnjudged(
        AuthenticationUnjudged.declined,
        const Duration(seconds: 30),
      );
      await phone.settle();
      expect(find.text(words.lockWrongPin), findsNothing);
      expect(
        find.text('${words.lockPinNotAccepted}\nTry again in 30 s'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      // It stands after the wait: the next PIN should be thought about.
      phone.authentication.endCooldown();
      await phone.settle();
      expect(find.text(words.lockPinNotAccepted), findsOneWidget);
      await phone.tap(1);
      expect(find.text(words.lockPinNotAccepted), findsNothing);
      await phone.close();
    });

    testWidgets('says when the check of the PIN did not answer', (
      tester,
    ) async {
      final phone = await pad(tester);
      await phone.tapAll(usual);
      phone.authentication.leaveUnjudged(
        AuthenticationUnjudged.unanswered,
        const Duration(seconds: 45),
      );
      await phone.settle();
      expect(find.text(words.lockWrongPin), findsNothing);
      expect(
        find.text('${words.lockCheckUnanswered}\nTry again in 45 s'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      phone.authentication.endCooldown();
      await phone.settle();
      expect(find.text(words.lockCheckUnanswered), findsOneWidget);
      await phone.tap(1);
      expect(find.text(words.lockCheckUnanswered), findsNothing);
      await phone.close();
    });

    testWidgets('has a new order when the screen goes dark in the shake', (
      tester,
    ) async {
      final phone = await pad(tester);
      await phone.tapAll(usual);
      phone.authentication.refuse();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final order = phone.digits;
      await phone.darken();
      renewed(phone, order);
      await phone.settle();
      expect(PinPadPhone.dots(0), findsOne);
      await phone.close();
    });

    testWidgets('is as good as new when it locks again on its way out', (
      tester,
    ) async {
      final phone = await pad(tester);
      final order = phone.digits;
      await phone.tapAll(usual);
      phone.authentication.accept();
      await tester.pump();
      phone.authentication.lockAgain();
      await tester.pump();
      renewed(phone, order);
      expect(PinPadPhone.dots(0), findsOne);
      await phone.tapAll(usual);
      expect(phone.authentication.sent, ['1234567890', '1234567890']);
      await phone.close();
    });

    testWidgets('has a new order when an attempt ends unanswered', (
      tester,
    ) async {
      final phone = await pad(tester);
      final order = phone.digits;
      await phone.tapAll(usual);
      phone.authentication.expire();
      await tester.pump();
      renewed(phone, order);
      await phone.close();
    });

    testWidgets('has a new order, and is empty, when the screen lights up', (
      tester,
    ) async {
      final phone = await pad(tester);
      final first = phone.digits;
      await phone.darken();
      final second = renewed(phone, first);
      await phone.tapAll([1, 2, 3]);
      await phone.darken();
      renewed(phone, second);
      expect(PinPadPhone.dots(0), findsOne);
      await phone.tapAll(usual);
      expect(phone.authentication.sent, ['1234567890']);
      await phone.close();
    });

    testWidgets(
      'a PIN that waits for its prompt goes out, one begun does not',
      (tester) async {
        final phone = await pad(tester, promptAtOnce: false);
        final order = phone.digits;
        await phone.tapAll(usual);
        expect(phone.authentication.sent, isEmpty);
        await phone.darken();
        expect(phone.digits, order);
        phone.authentication.prompt();
        await tester.pump();
        expect(phone.authentication.sent, ['1234567890']);
        phone.authentication.refuse();
        await phone.settle();

        await phone.tapAll(usual);
        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump();
        await phone.darken();
        phone.authentication.prompt();
        await phone.settle();
        expect(phone.authentication.sent, hasLength(1));
        await phone.close();
      },
    );

    testWidgets('a digit taken back is not sent as a short PIN', (
      tester,
    ) async {
      for (final shuffled in [true, false]) {
        final phone = await pad(
          tester,
          shuffled: shuffled,
          promptAtOnce: false,
        );
        await phone.tapAll(usual);
        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump();
        phone.authentication.prompt();
        await phone.settle();
        expect(phone.authentication.sent, isEmpty);
        await phone.tap(0);
        expect(phone.authentication.sent, ['1234567890']);
        await phone.close();
      }
    });

    testWidgets('has a new order each time the pad comes up', (tester) async {
      final phone = await pad(tester);
      var order = phone.digits;
      await tester.tap(find.text(words.commonCancel));
      await phone.settle();
      expect(phone.digits, isEmpty);
      await phone.openPad();
      await phone.settle();
      order = renewed(phone, order);
      // Called back while it is still fading out.
      await tester.tap(find.text(words.commonCancel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final drawn = phone.draws.count;
      await phone.openPad();
      expect(phone.draws.count, drawn + 1);
      await phone.settle();
      renewed(phone, order);
      await phone.close();
    });
  });

  group('a key types what it shows', () {
    for (final transparency in ShellTransparencyMode.values) {
      testWidgets('in ${transparency.name}, by touch', (tester) async {
        final phone = await pad(tester, transparency: transparency);
        for (var attempt = 1; attempt <= 3; attempt++) {
          final order = phone.digits;
          await phone.tapAll(order);
          expect(phone.authentication.sent.last, order.join());
          phone.authentication.refuse();
          await phone.settle();
        }
        await phone.close();
      });
    }

    testWidgets('while the pad still fades in, and after a new order', (
      tester,
    ) async {
      final phone = PinPadPhone(tester, shuffled: true);
      await phone.start();
      await phone.settle();
      for (var time = 1; time <= 4; time++) {
        await phone.openPad();
        await tester.pump();
        await tester.pump(Duration(milliseconds: 60 * time));
        // What the pad paints now is what it types: no snapshot of an older
        // order stands in for the keys.
        final order = phone.digits;
        await phone.tapAll(order);
        expect(phone.authentication.sent.last, order.join());
        phone.authentication.refuse();
        await phone.settle();
        await tester.tap(find.text(words.commonCancel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
      }
      await phone.close();
    });

    testWidgets('and shows it: no order fades by the picture of another', (
      tester,
    ) async {
      final phone = await pad(tester);
      RenderObject face() => tester.renderObject(
        find
            .ancestor(
              of: find.text('5').hitTestable(),
              matching: find.byType(FadeSnapshot),
            )
            .first,
      );
      final first = face();
      await phone.tapAll([5, 5]);
      expect(face(), same(first));
      await phone.darken();
      expect(face(), isNot(same(first)));
      await phone.close();
    });

    testWidgets('on a keyboard, the digits of the keyboard', (tester) async {
      final phone = await pad(tester);
      expect(phone.digits, isNot(usual));
      for (final digit in usual) {
        await tester.sendKeyEvent(keyboard[digit]);
        await tester.pump();
      }
      expect(phone.authentication.sent, ['1234567890']);
      await phone.close();
    });

    testWidgets('to a screen reader, with its own letters below', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final phone = await pad(tester);
      void check() {
        for (var digit = 0; digit < 10; digit++) {
          final key = find.semantics.byLabel('$digit');
          expect(key, findsOne);
          final node = key.evaluate().single;
          // The node lies on the key: the same place as the digit's text.
          final box = tester.getRect(find.text('$digit').hitTestable());
          final spoken = tester.getSemantics(find.text('$digit').hitTestable());
          expect(spoken.id, node.id);
          if (letters[digit] case final under?) {
            final text = tester.getRect(find.text(under).hitTestable());
            expect(text.center.dx, moreOrLessEquals(box.center.dx, epsilon: 2));
            expect(text.top, greaterThan(box.center.dy));
            expect(text.top - box.bottom, lessThan(12));
          }
        }
      }

      check();
      final order = phone.digits;
      tester.semantics.tap(find.semantics.byLabel('7'));
      await tester.pump();
      await phone.tapAll([1, 2, 3, 4, 5, 6, 8, 9, 0]);
      expect(phone.authentication.sent, ['7123456890']);
      phone.authentication.refuse();
      await phone.settle();
      renewed(phone, order);
      check();
      await phone.close();
      handle.dispose();
    });
  });

  testWidgets('only the digits move', (tester) async {
    final places = <List<Rect>>[];
    for (final shuffled in [false, true, true]) {
      final phone = await pad(tester, shuffled: shuffled);
      if (places.length == 2) await phone.darken();
      // A key's box, not its text: the digits differ in width.
      final keys = [
        for (final digit in phone.digits)
          tester.getRect(
            find
                .ancestor(
                  of: find.text('$digit').hitTestable(),
                  matching: find.byType(RepaintBoundary),
                )
                .first,
          ),
      ];
      expect(keys.map((key) => key.size).toSet(), hasLength(1));
      places.add([
        ...keys,
        tester.getRect(find.text(words.lockEnterPin)),
        tester.getRect(find.text(words.commonCancel)),
        tester.getRect(find.text(words.emergencyCall)),
        tester.getRect(find.text(words.lockUsePassword)),
      ]);
      await phone.tap(1);
      places.last.add(tester.getRect(find.byIcon(Icons.backspace_outlined)));
      await phone.close();
    }
    expect(places[1], places[0]);
    expect(places[2], places[0]);
  });

  group('the SIM PIN', () {
    testWidgets('is shuffled from the first picture on', (tester) async {
      final phone = PinPadPhone(
        tester,
        shuffled: true,
        simAsks: true,
        runtime: publish(tester, shuffled: true),
        settingsAnswer: false,
      );
      await phone.start();
      expect(
        phone.container.read(shellSettingsSyncStatusProvider).phase,
        ShellSettingsSyncPhase.loading,
      );
      final order = renewed(phone, usual);
      await phone.settle();
      expect(phone.digits, order);
      await phone.close();
    });

    testWidgets('a settings copy that cannot be read keeps nobody out', (
      tester,
    ) async {
      final phone = PinPadPhone(
        tester,
        shuffled: true,
        simAsks: true,
        runtime: Directory('/nonexistent/pin-pad'),
      );
      await phone.start();
      expect(phone.digits, usual);
      phone.sim.modem.say(dmail('locked', retries: 3));
      await phone.settle();
      expect(phone.digits, usual);
      await phone.tapAll([0, 0, 0, 0]);
      await tester.tap(find.byIcon(Icons.check_rounded));
      await phone.settle();
      expect(phone.sim.modem.sent, ['0000']);
      phone.sim.modem.accept();
      await phone.settle();
      await phone.close();
    });

    testWidgets('has a new order after a wrong PIN and after no answer', (
      tester,
    ) async {
      final phone = await simPage(tester);
      var order = renewed(phone, usual);
      for (final (index, end) in [
        () => phone.sim.modem.refuse(left: 2),
        phone.sim.modem.fail,
      ].indexed) {
        final typed = order.take(5 + index).toList();
        await phone.tapAll(typed);
        await tester.tap(find.byIcon(Icons.check_rounded));
        await phone.settle();
        expect(phone.simState.checking, isTrue);
        expect(phone.sim.modem.sent.last, typed.join());
        await phone.darken();
        expect(phone.digits, order);
        end();
        await phone.settle();
        order = renewed(phone, order);
      }
      await phone.close();
    });

    testWidgets('has a new order when typed digits went away', (tester) async {
      final phone = await simPage(tester);
      var order = phone.digits;
      // Taken back by hand they went nowhere.
      await phone.tapAll([1, 2]);
      await tester.longPress(find.byIcon(Icons.backspace_outlined));
      await phone.settle();
      expect(phone.simState.filled, 0);
      expect(phone.digits, order);

      await phone.tapAll([1, 2]);
      await tester.pump(
        SimPinController.idleLimit - const Duration(seconds: 1),
      );
      expect(phone.digits, order);
      await tester.pump(const Duration(seconds: 2));
      await phone.settle();
      expect(phone.simState.filled, 0);
      order = renewed(phone, order);

      await phone.tapAll([1, 2]);
      await phone.darken();
      expect(phone.simState.filled, 0);
      order = renewed(phone, order);

      await phone.darken();
      order = renewed(phone, order);

      await phone.tapAll([1, 2]);
      phone.sim.modem.say(dmail('locked', retries: 1));
      await phone.settle();
      expect(find.text(words.simPinLastTry), findsOneWidget);
      expect(phone.simState.filled, 0);
      renewed(phone, order);
      await phone.close();
    });

    testWidgets('over the unlocked shell too', (tester) async {
      final phone = await simPage(tester, locked: false);
      final order = renewed(phone, usual);
      await phone.tapAll(order.take(4));
      expect(phone.simState.filled, 4);
      expect(phone.digits, order);
      await phone.darken();
      renewed(phone, order);
      await phone.close();
    });
  });

  testWidgets('the sheet of an app that asks for the PIN', (tester) async {
    final phone = PinPadPhone(tester, shuffled: true, locked: false);
    await phone.start();
    await phone.settle();
    phone.bridge.ask(1);
    await phone.settle();
    var order = renewed(phone, usual);
    await phone.tapAll(order);
    expect(phone.bridge.sent, [order.join()]);
    await phone.darken();
    expect(phone.digits, order);
    phone.bridge.refuse(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    order = renewed(phone, order);
    await phone.settle();
    expect(phone.digits, order);

    await phone.tapAll([1, 2]);
    expect(phone.digits, order);
    await phone.darken();
    expect(PinPadPhone.dots(0), findsOne);
    order = renewed(phone, order);

    await tester.tap(find.text(words.lockUsePassword));
    await phone.settle();
    await tester.tap(find.text(words.lockUsePin));
    await phone.settle();
    order = renewed(phone, order);

    phone.bridge.ask(2);
    await phone.settle();
    order = renewed(phone, order);

    // Behind the lock screen it is out of sight.
    await phone.tapAll([1, 2]);
    phone.lock(locked: true);
    await phone.settle();
    phone.lock(locked: false);
    await phone.settle();
    expect(PinPadPhone.dots(0), findsOne);
    renewed(phone, order);
    await phone.close();
  });

  group('the first PIN of an encrypted home', () {
    Future<(ProviderContainer, PadAuthentication, PadDraws)> unlock(
      WidgetTester tester,
      Directory runtime,
    ) async {
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      final authentication = PadAuthentication();
      final draws = PadDraws();
      final container = ProviderContainer(
        overrides: [
          startupEnvironmentProvider.overrideWithValue(
            StartupEnvironment({'XDG_RUNTIME_DIR': runtime.path}),
          ),
          authenticationProvider.overrideWith(() => authentication),
          pinPadRandomProvider.overrideWithValue(draws.next),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(size: Size(432, 960)),
              child: Localizations(
                locale: const Locale('en'),
                delegates: AppLocalizations.localizationsDelegates,
                child: EncryptedHomeUnlock(unlocked: () {}),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return (container, authentication, draws);
    }

    testWidgets('is shuffled without a look at the settings', (tester) async {
      final phone = PinPadPhone(tester, shuffled: true);
      final (container, authentication, _) = await unlock(
        tester,
        publish(tester, shuffled: true),
      );
      var order = renewed(phone, usual);
      await phone.tapAll(order);
      expect(authentication.sent, [order.join()]);
      await phone.darken();
      expect(phone.digits, order);
      authentication.refuse();
      await tester.pump();
      order = renewed(phone, order);
      await phone.tapAll([1, 2]);
      expect(phone.digits, order);
      await phone.darken();
      order = renewed(phone, order);
      await phone.tapAll(order);
      expect(authentication.sent.last, order.join());
      expect(container.exists(shellSettingsProvider), isFalse);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('never calls a PIN wrong that nobody judged', (tester) async {
      final phone = PinPadPhone(tester, shuffled: false);
      final (_, authentication, _) = await unlock(
        tester,
        publish(tester, shuffled: false),
      );
      const retry = 'Try again in 2 min';
      for (final (unjudged, waiting, text) in [
        (AuthenticationUnjudged.waiting, retry, words.lockPinAfterRestart),
        (
          AuthenticationUnjudged.declined,
          '${words.lockPinNotAccepted}\n$retry',
          words.lockPinNotAccepted,
        ),
        (AuthenticationUnjudged.unanswered, retry, words.lockCheckUnanswered),
      ]) {
        await phone.tapAll(usual);
        authentication.leaveUnjudged(unjudged, const Duration(minutes: 2));
        await tester.pump();
        expect(find.text(waiting), findsOneWidget);
        authentication.endCooldown();
        await tester.pump();
        expect(find.text(words.lockWrongPin), findsNothing);
        expect(find.text(text), findsOneWidget);
      }
      expect(authentication.sent, hasLength(3));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('is as it always was when off or unknown', (tester) async {
      final phone = PinPadPhone(tester, shuffled: false);
      for (final runtime in [
        publish(tester, shuffled: false),
        Directory('/nonexistent/pin-pad'),
      ]) {
        final (_, authentication, draws) = await unlock(tester, runtime);
        expect(phone.digits, usual);
        await phone.tapAll([1, 2, 3]);
        await phone.darken();
        await phone.tapAll([4, 5, 6, 7, 8, 9, 0]);
        expect(authentication.sent, ['1234567890']);
        authentication.refuse();
        await tester.pump();
        expect(phone.digits, usual);
        expect(draws.count, 0);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('never shuffled:', () {
    testWidgets('the emergency page, from wherever it opens', (tester) async {
      Future<void> check(PinPadPhone phone) async {
        // On the lock face a tap waits for a second one first.
        await phone.settle();
        expect(phone.container.read(emergencyPageProvider).shown, isTrue);
        // The page's own keys: what is beneath is out of reach.
        expect(phone.digits, usual);
        await phone.tapAll([1, 1, 2]);
        expect(phone.container.read(emergencyPageProvider).digits, '112');
        await phone.darken();
        expect(phone.container.read(emergencyPageProvider).digits, '112');
        phone.container.read(emergencyPageProvider.notifier)
          ..clear()
          ..close();
        await phone.settle();
      }

      // The lock screen's mark, the PIN pad and the password.
      var phone = PinPadPhone(tester, shuffled: true);
      await phone.start();
      await phone.settle();
      await tester.tap(find.byIcon(Icons.sos_rounded));
      await check(phone);
      await phone.openPad();
      await phone.settle();
      expect(phone.digits, isNot(usual));
      await tester.tap(find.text(words.emergencyCall));
      await check(phone);
      expect(phone.digits, isNot(usual));
      await tester.tap(find.text(words.lockUsePassword));
      await phone.settle();
      await tester.tap(find.text(words.emergencyCall));
      await check(phone);
      // As the power menu opens it.
      phone.container.read(emergencyPageProvider.notifier).open();
      await check(phone);
      await phone.close();

      for (final locked in [true, false]) {
        phone = await simPage(tester, locked: locked);
        expect(phone.digits, isNot(usual));
        final order = phone.digits;
        await phone.tapAll([1, 2]);
        await tester.tap(find.text(words.emergencyCall));
        await check(phone);
        expect(phone.digits, isNot(usual));
        // Digits stand only under the order they were typed in.
        expect(
          phone.simState.filled,
          phone.digits.join() == order.join() ? 2 : 0,
        );
        await phone.close();
      }
    });

    testWidgets('a pad that says nothing about it, such as setup', (
      tester,
    ) async {
      final phone = PinPadPhone(tester, shuffled: true);
      final typed = <int>[];
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Localizations(
            locale: const Locale('en'),
            delegates: AppLocalizations.localizationsDelegates,
            child: MediaQuery(
              data: const MediaQueryData(),
              child: Center(
                child: PinKeypad(
                  length: 6,
                  filled: 0,
                  ink: const Color(0xffffffff),
                  deleteLabel: words.lockPinDelete,
                  onDigit: typed.add,
                  onDelete: () {},
                  onClear: () {},
                ),
              ),
            ),
          ),
        ),
      );
      expect(phone.digits, usual);
      await phone.tapAll(usual);
      expect(typed, usual);
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
