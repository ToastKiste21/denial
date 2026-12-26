import 'package:denial_desktop/src/state/notification_groups.dart';
import 'package:denial_flutter_sdk/applications.dart';
import 'package:denial_flutter_sdk/models.dart' show DesktopNotificationAction;
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pin_pad_fixtures.dart';

class _Torch extends FlashlightController {
  _Torch(this.available);

  final bool available;

  @override
  FlashlightState build() => FlashlightState(
    available: available,
    on: false,
    level: 0.5,
    loaded: true,
  );

  @override
  void toggle() => state = state.copyWith(on: !state.on);
}

class _Launcher implements AppLauncher {
  final started = <String>[];

  @override
  Future<bool> launch(DesktopApp app, {int? launchRequestId}) async {
    started.add(app.id);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Apps implements DesktopAppsRepository {
  _Apps({required this.lockedCamera});

  /// The camera has a mode for the lock screen.
  final bool lockedCamera;

  @override
  Future<DesktopApp?> loadUnlistedApplication(String desktopEntry) async =>
      lockedCamera && desktopEntry == 'org.denialwm.Camera.Locked'
      ? const DesktopApp(
          id: 'org.denialwm.Camera.Locked.desktop',
          name: 'Camera',
          exec: 'camera --locked',
          desktopPath: '/apps/org.denialwm.Camera.Locked.desktop',
          categories: <String>[],
        )
      : null;

  @override
  Future<DesktopApp?> loadApplication(String desktopEntry) async =>
      desktopEntry == 'org.denialwm.Camera.desktop'
      ? const DesktopApp(
          id: 'org.denialwm.Camera.desktop',
          name: 'Camera',
          exec: 'camera',
          desktopPath: '/apps/org.denialwm.Camera.desktop',
          categories: <String>[],
        )
      : null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final words = PinPadPhone.words;
  final left = find.byKey(const ValueKey('lock-shortcut-left'));
  final right = find.byKey(const ValueKey('lock-shortcut-right'));

  Future<PinPadPhone> phone(
    WidgetTester tester, {
    ShellLockScreenSettings lockScreen = const ShellLockScreenSettings(),
    bool torch = true,
    bool finger = false,
    _Launcher? lockedCamera,
  }) async {
    final phone = PinPadPhone(
      tester,
      shuffled: false,
      lockScreen: lockScreen,
      finger: finger,
      more: [
        flashlightProvider.overrideWith(() => _Torch(torch)),
        desktopAppsRepositoryProvider.overrideWithValue(
          _Apps(lockedCamera: lockedCamera != null),
        ),
        if (lockedCamera != null)
          appLauncherProvider.overrideWithValue(lockedCamera),
      ],
    );
    await phone.start();
    await phone.settle();
    return phone;
  }

  bool lit(PinPadPhone phone) => phone.container.read(flashlightProvider).on;
  String? wanted(PinPadPhone phone) =>
      phone.container.read(lockNotificationOpenProvider);
  final camera = lockAppOpenKey('org.denialwm.Camera.desktop');

  testWidgets('holding the flashlight switches it without unlocking', (
    tester,
  ) async {
    final it = await phone(tester);
    await tester.longPress(left);
    await it.settle();
    expect(lit(it), isTrue);
    expect(find.text(words.lockEnterPin), findsNothing);
    await tester.longPress(left);
    await it.settle();
    expect(lit(it), isFalse);
    expect(it.authentication.state.locked, isTrue);
    await it.close();
  });

  testWidgets('a tap only says to hold', (tester) async {
    final it = await phone(tester);
    for (final corner in [left, right]) {
      await tester.tap(corner);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(words.lockShortcutHold), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await it.settle();
      expect(find.text(words.lockShortcutHold), findsNothing);
    }
    expect(lit(it), isFalse);
    expect(wanted(it), isNull);
    expect(find.text(words.lockEnterPin), findsNothing);
    await it.close();
  });

  testWidgets('an app asks for the PIN first, and giving up forgets it', (
    tester,
  ) async {
    final it = await phone(tester);
    await tester.longPress(right);
    await it.settle();
    expect(find.text(words.lockEnterPin), findsOneWidget);
    expect(wanted(it), camera);
    // The corners are gone while the PIN is asked for.
    expect(left, findsNothing);
    expect(right, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await it.settle();
    expect(wanted(it), isNull);
    expect(right, findsOneWidget);
    await it.close();
  });

  testWidgets('with a reader the face stays for the finger, for a while', (
    tester,
  ) async {
    final it = await phone(tester, finger: true);
    await tester.longPress(right);
    await it.settle();
    expect(find.text(words.lockShortcutUnlock('Camera')), findsOneWidget);
    expect(find.text(words.lockEnterPin), findsNothing);
    expect(wanted(it), camera);
    // A tap meanwhile gives nothing up.
    await tester.tap(left);
    await it.settle();
    expect(wanted(it), camera);
    await tester.pump(const Duration(seconds: 10));
    await it.settle();
    expect(find.text(words.lockShortcutUnlock('Camera')), findsNothing);
    expect(wanted(it), isNull);
    // Going on to the PIN keeps it.
    await tester.longPress(right);
    await it.settle();
    await it.openPad();
    await tester.pump(const Duration(seconds: 11));
    expect(find.text(words.lockEnterPin), findsOneWidget);
    expect(wanted(it), camera);
    await it.close();
  });

  testWidgets('a call that rings asks for the finger or the PIN', (
    tester,
  ) async {
    final answer = lockCallKey(
      5,
      const DesktopNotificationAction(key: 'action-0', label: 'Answer'),
    );
    void tap(PinPadPhone phone) => phone.container
        .read(lockNotificationOpenProvider.notifier)
        .request(answer);

    final it = await phone(tester);
    tap(it);
    await it.settle();
    expect(find.text(words.lockEnterPin), findsOneWidget);
    expect(wanted(it), answer);
    expect(it.authentication.state.locked, isTrue);
    // Giving up answers nothing later.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await it.settle();
    expect(wanted(it), isNull);
    await it.close();

    final reader = await phone(tester, finger: true);
    tap(reader);
    await reader.settle();
    expect(find.text(words.lockCallUnlock), findsOneWidget);
    expect(find.text(words.lockEnterPin), findsNothing);
    expect(wanted(reader), answer);
    await tester.pump(const Duration(seconds: 10));
    await reader.settle();
    expect(find.text(words.lockCallUnlock), findsNothing);
    expect(wanted(reader), isNull);
    await reader.close();
  });

  testWidgets('a camera made for it opens over the lock screen', (
    tester,
  ) async {
    final launcher = _Launcher();
    final it = await phone(tester, lockedCamera: launcher);
    await tester.tap(right);
    await it.settle();
    expect(launcher.started, isEmpty);
    await tester.pump(const Duration(seconds: 2));
    await tester.longPress(right);
    await it.settle();
    expect(launcher.started, ['org.denialwm.Camera.Locked.desktop']);
    // Nothing waits for the phone to unlock, and it stays locked.
    expect(wanted(it), isNull);
    expect(find.text(words.lockEnterPin), findsNothing);
    expect(it.authentication.state.locked, isTrue);
    await it.close();
  });

  testWidgets('an empty corner, a missing app and no lamp show nothing', (
    tester,
  ) async {
    final it = await phone(
      tester,
      torch: false,
      lockScreen: const ShellLockScreenSettings(rightShortcut: 'gone.desktop'),
    );
    for (final corner in [left, right]) {
      expect(
        find.descendant(of: corner, matching: find.byType(GestureDetector)),
        findsNothing,
      );
    }
    await it.close();
    final bare = await phone(
      tester,
      lockScreen: const ShellLockScreenSettings(
        leftShortcut: '',
        rightShortcut: '',
      ),
    );
    expect(left, findsNothing);
    expect(right, findsNothing);
    // "Emergency call" has its corner back.
    expect(tester.getTopLeft(find.text(words.emergencyCall)).dx, lessThan(80));
    await bare.close();
  });

  testWidgets('nothing lies over another on a narrow phone', (tester) async {
    for (final width in [360.0, 411.0, 617.0]) {
      final it = await phone(tester);
      tester.view.physicalSize = Size(width * 1.75, 2400);
      await it.settle();
      final call = tester.getRect(find.text(words.emergencyCall));
      expect(call.overlaps(tester.getRect(left)), isFalse, reason: '$width');
      expect(call.overlaps(tester.getRect(right)), isFalse, reason: '$width');
      expect(call.center.dx, moreOrLessEquals(width / 2, epsilon: 20));
      await it.close();
    }
  });
}
