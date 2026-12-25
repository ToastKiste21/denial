import 'dart:async';

import 'package:denial_desktop/src/state/emergency_call.dart';
import 'package:denial_desktop/src/state/mobile_power_menu_state.dart';
import 'package:denial_desktop/src/widgets/session/mobile_power_menu.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/popups.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/emergency_call_fixtures.dart';
import '../support/sim_pin_fixtures.dart';

class _Bridge extends DenialBridge {
  final dark = StreamController<bool>.broadcast(sync: true);

  @override
  Stream<bool> get ambientDisplay => dark.stream;
}

class _Settings implements SettingsStore {
  @override
  Future<ShellSettings?> read() async => const ShellSettings();
  @override
  Future<void> write(ShellSettings settings) async {}
}

class _Session extends SessionPowerController {
  @override
  SessionPowerState build() => SessionPowerState.initial().copyWith(
    initialized: true,
    snapshot: LogindSnapshot(
      serviceAvailable: true,
      capabilities: {
        for (final action in LogindAction.values)
          action: LogindCapability.available,
      },
      inhibitors: const [],
    ),
  );

  @override
  Future<void> refresh() async {}
}

void main() {
  final words = lookupAppLocalizations(const Locale('en'));
  late _Bridge bridge;
  late FakeEmergency emergency;
  late WidgetRef ref;

  Future<void> show(WidgetTester tester, {required bool locked}) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 1.75;
    addTearDown(tester.view.reset);
    bridge = _Bridge();
    emergency = FakeEmergency();
    final phone = SimPinPhone(locked: locked, asks: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...phone.overrides,
          denialBridgeProvider.overrideWithValue(bridge),
          settingsStoreProvider.overrideWithValue(_Settings()),
          sessionPowerProvider.overrideWith(_Session.new),
          emergencyCallServiceProvider.overrideWithValue(emergency),
          emergencyQuietProvider.overrideWithValue(FakeQuiet()),
        ],
        child: Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: ShellTheme(
            data: const ShellThemeData(),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ShellPopupHost(
                child: Consumer(
                  builder: (context, consumer, _) {
                    ref = consumer;
                    consumer.watch(emergencyPageProvider);
                    return const SizedBox.expand();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    showMobilePowerMenu(ref);
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5));
  }

  testWidgets('it leads to the emergency page, locked or not, and dials '
      'nothing', (tester) async {
    for (final locked in [false, true]) {
      await show(tester, locked: locked);
      expect(ref.read(mobilePowerMenuOpenProvider), isTrue);
      await tester.tap(find.text(words.emergencyCall));
      await tester.pump();
      expect(ref.read(emergencyPageProvider).shown, isTrue);
      expect(ref.read(mobilePowerMenuOpenProvider), isFalse);
      expect(emergency.asked, isEmpty);
      await close(tester);
    }
  });

  testWidgets('locked it offers no way past the lock', (tester) async {
    await show(tester, locked: true);
    expect(find.text(words.powerActionRestartDenial), findsNothing);
    expect(find.text(words.powerActionLock), findsNothing);
    expect(find.text(words.powerActionPowerOff), findsOneWidget);
    await close(tester);
  });

  testWidgets('it goes with the light, its question too', (tester) async {
    await show(tester, locked: true);
    await tester.tap(find.text(words.powerActionPowerOff));
    await tester.pumpAndSettle();
    expect(find.text(words.mobilePowerTapToPowerOff), findsOneWidget);
    bridge.dark.add(true);
    await tester.pump();
    expect(find.text(words.powerActionPowerOff), findsNothing);
    showMobilePowerMenu(ref);
    await tester.pumpAndSettle();
    expect(find.text(words.mobilePowerTapToPowerOff), findsNothing);
    await close(tester);
  });
}
