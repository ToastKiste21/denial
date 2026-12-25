import 'package:denial_desktop/src/state/sim_pin_entry.dart';
import 'package:denial_desktop/src/widgets/lock/lock_screen_layer.dart';
import 'package:denial_flutter_sdk/effects.dart' show ShellBackdropBlur;
import 'package:denial_flutter_sdk/glass_configuration.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/src/state/airplane_mode.dart';
import 'package:denial_flutter_sdk/src/state/authentication.dart';
import 'package:denial_flutter_sdk/src/state/bluetooth.dart';
import 'package:denial_flutter_sdk/src/state/desktop_notifications.dart';
import 'package:denial_flutter_sdk/src/state/system_status.dart';
import 'package:denial_flutter_sdk/src/launcher/controllers/home_grid_controller.dart'
    show weatherProvider;
import 'package:denial_flutter_sdk/state.dart'
    show
        NetworkConnectivityController,
        NetworkConnectivityState,
        denialBridgeProvider,
        networkConnectivityProvider;
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:denial_sdk/system.dart' show BatteryStatus;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sim_pin_fixtures.dart';

class _Settings implements SettingsStore {
  @override
  Future<ShellSettings?> read() async => ShellSettings();
  @override
  Future<void> write(ShellSettings settings) async {}
}

/// A phone with a device PIN, which nothing here ever answers.
class _Authentication extends AuthenticationController {
  int begun = 0;

  @override
  AuthenticationState build() => const AuthenticationState.initial().copyWith(
    synchronized: true,
    locked: true,
    available: true,
    pinLength: 6,
  );

  @override
  void begin({bool password = false}) => begun++;
  @override
  void cancel() {}
  @override
  void offerFingerprint(bool offered) {}
}

class _Wifi extends NetworkConnectivityController {
  @override
  NetworkConnectivityState build() => NetworkConnectivityState.initial();
}

class _Bluetooth extends BluetoothController {
  @override
  BluetoothState build() => BluetoothState.initial();
}

class _Airplane extends AirplaneModeController {
  @override
  AirplaneModeState build() => const AirplaneModeState(enabled: false);
}

class _Battery extends BatteryController {
  @override
  BatteryStatus build() => const BatteryStatus(capacity: 50, charging: false);
}

class _Notifications extends DesktopNotificationsController {
  @override
  DesktopNotificationsState build() => const DesktopNotificationsState();
}

void main() {
  late AppLocalizations words;

  Future<SimPinPhone> pumpLock(
    WidgetTester tester, {
    bool? asks = true,
    ShellThemeData theme = const ShellThemeData(),
  }) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final phone = SimPinPhone(asks: asks, authentication: _Authentication.new);
    words = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...phone.overrides,
          settingsStoreProvider.overrideWithValue(_Settings()),
          // Nothing of the test reaches the machine's own services.
          denialBridgeProvider.overrideWithValue(DenialBridge()),
          networkConnectivityProvider.overrideWith(_Wifi.new),
          bluetoothProvider.overrideWith(_Bluetooth.new),
          airplaneModeProvider.overrideWith(_Airplane.new),
          batteryProvider.overrideWith(_Battery.new),
          clockProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 1, 1, 12)),
          ),
          weatherProvider.overrideWith((ref) => const Stream.empty()),
          mediaPlaybackProvider.overrideWith((ref) => const Stream.empty()),
          desktopNotificationsProvider.overrideWith(_Notifications.new),
        ],
        child: Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: ShellTheme(
            data: theme,
            child: const Directionality(
              textDirection: TextDirection.ltr,
              child: _Lock(),
            ),
          ),
        ),
      ),
    );
    return phone;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Takes the lock screen away and lets its last timers run out.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  SimPinState sim(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(_Lock)))
          .read(simPinProvider);

  testWidgets('stands on the first frame, before the clock', (tester) async {
    await pumpLock(tester);
    expect(find.text(words.simPinTitle), findsOneWidget);
    expect(find.text(words.simPinStarting), findsOneWidget);
    expect(find.text(words.simPinLater), findsOneWidget);
    await settle(tester);
    await close(tester);
  });

  testWidgets('a hardware keyboard types and confirms, then the device PIN', (
    tester,
  ) async {
    final phone = await pumpLock(tester);
    await settle(tester);
    for (final key in [
      LogicalKeyboardKey.digit0,
      LogicalKeyboardKey.numpad0,
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.backspace,
      LogicalKeyboardKey.digit0,
      LogicalKeyboardKey.digit0,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }
    expect(sim(tester).filled, 4);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(sim(tester).held, isTrue);
    expect(find.text(words.simPinTitle), findsNothing);
    expect(find.text(words.lockEnterPin), findsOneWidget);
    phone.modem.say(dmail('locked', retries: 3));
    await settle(tester);
    expect(phone.modem.sent, ['0000']);
    phone.modem.accept();
    await settle(tester);
    await close(tester);
  });

  testWidgets('digits do not outlast the lit screen, a confirmed PIN does', (
    tester,
  ) async {
    final phone = await pumpLock(tester);
    await settle(tester);

    // What deniald tells when the last output goes off, and on again.
    Future<void> darken() async {
      for (final state in ['hidden', 'resumed']) {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.lifecycle.name,
          const StringCodec().encodeMessage('AppLifecycleState.$state'),
          (_) {},
        );
      }
      await settle(tester);
    }

    Future<void> type(int digits) async {
      for (var i = 0; i < digits; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
        await tester.pump();
      }
    }

    await type(3);
    expect(sim(tester).filled, 3);
    await darken();
    expect(sim(tester).filled, 0);
    expect(find.text(words.simPinTitle), findsOneWidget);
    await type(4);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await darken();
    expect(sim(tester).held, isTrue);
    phone.modem.say(dmail('locked', retries: 3));
    await settle(tester);
    expect(phone.modem.sent, ['0000']);
    phone.modem.accept();
    await settle(tester);
    await close(tester);
  });

  testWidgets('every key has glass of its own, or a share of one blur', (
    tester,
  ) async {
    // Glass filters of a group compare equal here, although each belongs to
    // one key: the engine then draws one of them for all.
    Future<List<ShellBackdropBlur>> keys(ShellTransparencyMode mode) async {
      await pumpLock(tester, theme: ShellThemeData(transparencyMode: mode));
      await settle(tester);
      final keys = tester
          .widgetList<ShellBackdropBlur>(find.byType(ShellBackdropBlur))
          .toList();
      await close(tester);
      return keys;
    }

    final glass = await keys(ShellTransparencyMode.glass);
    expect(glass, hasLength(10));
    expect(glass.where((key) => key.grouped), isEmpty);
    final blur = await keys(ShellTransparencyMode.blur);
    expect(blur, hasLength(10));
    expect(blur.where((key) => !key.grouped), isEmpty);
  });

  testWidgets('a modem that does not answer holds nobody on the page', (
    tester,
  ) async {
    final phone = await pumpLock(tester);
    phone.modem.say(dmail('locked', retries: 3));
    await settle(tester);
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pump();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(find.text(words.simPinChecking), findsOneWidget);
    expect(find.text(words.simPinLater), findsNothing);
    await tester.tap(find.text(words.fingerprintContinue));
    await settle(tester);
    expect(find.text(words.simPinTitle), findsNothing);
    expect(find.text(words.lockEnterPin), findsOneWidget);
    phone.modem.fail();
    await settle(tester);
    expect(find.text(words.lockEnterPin), findsOneWidget);
    expect(phone.modem.sent, hasLength(1));
    await close(tester);
  });

  testWidgets('a page that leaves by itself ends at the lock face', (
    tester,
  ) async {
    final phone = await pumpLock(tester);
    await settle(tester);
    phone.modem.say(dmail('no-sim'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text(words.simMissing), findsOneWidget);
    await tester.pump(SimPinController.farewell);
    await settle(tester);
    expect(find.text(words.simMissing), findsNothing);
    expect(find.text(words.lockEnterPin), findsNothing);
    await close(tester);
  });

  testWidgets('warns before the last attempt', (tester) async {
    final phone = await pumpLock(tester, asks: null);
    await settle(tester);
    expect(find.text(words.simPinTitle), findsNothing);
    phone.modem.say(dmail('locked', retries: 1));
    await settle(tester);
    expect(find.text(words.simPinTitle), findsOneWidget);
    expect(find.text(words.simPinLastTry), findsOneWidget);
    await close(tester);
  });
}

class _Lock extends ConsumerWidget {
  const _Lock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(simPinProvider);
    return const LockScreenLayer(unlockProgress: kAlwaysDismissedAnimation);
  }
}
