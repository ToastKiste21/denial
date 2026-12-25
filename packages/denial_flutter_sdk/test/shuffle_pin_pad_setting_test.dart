import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements SettingsStore {
  _Store(this.settings);

  final ShellSettings settings;

  @override
  Future<ShellSettings?> read() async => settings;
  @override
  Future<void> write(ShellSettings settings) async {}
}

void main() {
  const off = ShellSettings();
  const on = ShellSettings(
    lockScreen: ShellLockScreenSettings(shufflePinPad: true),
  );

  test('off until set, and a save keeps it', () {
    expect(
      ShellSettings.fromJson(<String, dynamic>{}).lockScreen.shufflePinPad,
      isFalse,
    );
    for (final settings in [off, on]) {
      final read = ShellSettings.fromJson(settings.toJson());
      expect(read, settings);
      expect(read.hashCode, settings.hashCode);
    }
    expect(on, isNot(off));
    expect(on.differenceFrom(off), <String, Object?>{
      'lockScreen': <String, Object?>{'shufflePinPad': true},
    });
    expect(on.lockScreen.copyWith(dimAmount: 0.5).shufflePinPad, isTrue);
  });

  test('a value of another kind is off and harms nothing else', () {
    for (final value in <Object?>['true', 1, null, const <String, Object?>{}]) {
      final read = ShellSettings.fromJson(<String, dynamic>{
        'lockScreen': <String, dynamic>{
          'shufflePinPad': value,
          'fingerprintUnlock': false,
        },
      });
      expect(read.lockScreen.shufflePinPad, isFalse);
      expect(read.lockScreen.fingerprintUnlock, isFalse);
    }
  });

  test('resetting how the lock screen looks keeps it', () async {
    final container = ProviderContainer(
      overrides: [
        startupEnvironmentProvider.overrideWithValue(
          const StartupEnvironment.empty(),
        ),
        settingsStoreProvider.overrideWithValue(
          _Store(
            on.copyWith(lockScreen: on.lockScreen.copyWith(dimAmount: 0.5)),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(shellSettingsProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect(container.read(shellSettingsProvider).lockScreen.dimAmount, 0.5);
    container.read(shellSettingsProvider.notifier).resetLockScreen();
    expect(container.read(shellSettingsProvider).lockScreen, on.lockScreen);
  });
}
