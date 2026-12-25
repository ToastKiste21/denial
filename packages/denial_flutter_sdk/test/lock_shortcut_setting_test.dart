import 'package:denial_flutter_sdk/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the flashlight and Camera until set, and a save keeps the choice', () {
    final fresh = ShellSettings.fromJson(<String, dynamic>{}).lockScreen;
    expect(fresh.leftShortcut, ShellLockScreenSettings.flashlightShortcut);
    expect(fresh.rightShortcut, 'org.denialwm.Camera.desktop');

    const chosen = ShellSettings(
      lockScreen: ShellLockScreenSettings(
        leftShortcut: '',
        rightShortcut: 'firefox.desktop',
      ),
    );
    final read = ShellSettings.fromJson(chosen.toJson());
    expect(read, chosen);
    expect(read.hashCode, chosen.hashCode);
    expect(chosen.differenceFrom(const ShellSettings()), <String, Object?>{
      'lockScreen': <String, Object?>{
        'leftShortcut': '',
        'rightShortcut': 'firefox.desktop',
      },
    });
    expect(chosen.lockScreen.copyWith(dimAmount: 0.5).leftShortcut, isEmpty);
  });

  test('a value of another kind is the default', () {
    for (final value in <Object?>[1, true, null, const <String>[]]) {
      final read = ShellSettings.fromJson(<String, dynamic>{
        'lockScreen': <String, dynamic>{'leftShortcut': value},
      });
      expect(
        read.lockScreen.leftShortcut,
        ShellLockScreenSettings.flashlightShortcut,
      );
    }
  });
}
