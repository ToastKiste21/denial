import 'dart:async';

import 'package:denial_desktop/src/core/denial_shell.dart';
import 'package:denial_desktop/src/state/system_level_hud.dart';
import 'package:denial_desktop/src/widgets/mobile_volume_hud.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/motion.dart';
import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/state.dart' show denialBridgeProvider;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/settings_fixtures.dart';

class _Hud extends SystemLevelHudController {
  @override
  SystemLevelHudState? build() => null;

  void press() => state = SystemLevelHudState(
    kind: SystemLevelHudKind.audio,
    level: 0.5,
    muted: false,
    limitReached: false,
    visible: true,
    revision: (state?.revision ?? 0) + 1,
  );
}

class _Store implements SettingsStore {
  const _Store(this.settings);

  final ShellSettings settings;

  @override
  Future<ShellSettings?> read() async => settings;
  @override
  Future<void> write(ShellSettings settings) async {}
}

void main() {
  tearDown(() => Motion.useReduced(false));

  Future<ProviderContainer> showHud(
    WidgetTester tester, {
    required bool longer,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          shellSettingsProvider.overrideWith(
            () => FixedSettings(
              ShellSettings(
                accessibility: ShellAccessibilitySettings(longerHints: longer),
              ),
            ),
          ),
          systemLevelHudProvider.overrideWith(_Hud.new),
          denialBridgeProvider.overrideWithValue(DenialBridge()),
        ],
        child: Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: ShellTheme(
            data: ShellThemeData(),
            // Reduced, the capsule comes and goes with its timer alone.
            child: const MediaQuery(
              data: MediaQueryData(
                size: Size(617, 1371),
                disableAnimations: true,
              ),
              child: MobileVolumeHud(),
            ),
          ),
        ),
      ),
    );
    return ProviderScope.containerOf(
      tester.element(find.byType(MobileVolumeHud)),
    );
  }

  for (final (longer, shown) in [
    (false, const Duration(milliseconds: 1500)),
    (true, const Duration(seconds: 4)),
  ]) {
    testWidgets('the volume shows for $shown', (tester) async {
      final container = await showHud(tester, longer: longer);
      final slider = find.bySemanticsLabel('Output volume');
      (container.read(systemLevelHudProvider.notifier) as _Hud).press();
      await tester.pump();
      expect(slider, findsOneWidget);
      await tester.pump(shown - const Duration(milliseconds: 100));
      expect(slider, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(slider, findsNothing);
    });
  }

  test('the whole shell asks for no animations with reduced motion', () {
    for (final (platform, setting, disabled) in [
      (false, false, false),
      (false, true, true),
      (true, false, true),
    ]) {
      final media = shellMediaQuery(
        MediaQueryData(disableAnimations: platform),
        brightness: Brightness.dark,
        reduceMotion: setting,
      );
      expect(media.disableAnimations, disabled);
      expect(media.platformBrightness, Brightness.dark);
    }
  });

  test('the setting reaches the motion of the shell', () async {
    final container = ProviderContainer(
      overrides: [
        settingsStoreProvider.overrideWithValue(
          const _Store(
            ShellSettings(
              accessibility: ShellAccessibilitySettings(reduceMotion: true),
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(shellSettingsProvider, (_, _) {});
    expect(Motion.reduced, isFalse);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(Motion.reduced, isTrue);
  });
}
