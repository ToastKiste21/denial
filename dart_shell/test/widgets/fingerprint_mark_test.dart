import 'package:denial_desktop/src/state/over_lock_window.dart';
import 'package:denial_desktop/src/widgets/fingerprint_mark.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons;

class _Authentication extends AuthenticationController {
  _Authentication(this.sensor);

  final Rect? sensor;

  @override
  AuthenticationState build() => const AuthenticationState.initial().copyWith(
    synchronized: true,
    locked: true,
    available: true,
    fingerprintAvailable: true,
    fingerprintReader: true,
    fingerprintWanted: true,
    fingerprintSensor: sensor,
  );
}

final _window = StateProvider<DenialWindow?>((ref) => null);

DenialWindow _app(String appId) => DenialWindow(
  objectId: 1,
  objectKind: 'root_surface',
  surfaceId: 1,
  windowId: 1,
  textureId: 1,
  title: '',
  appId: appId,
  width: 100,
  height: 80,
  surfaceX: 0,
  surfaceY: 0,
  surfaceWidth: 100,
  surfaceHeight: 80,
  textureSourceX: 0,
  textureSourceY: 0,
  textureSourceWidth: 100,
  textureSourceHeight: 80,
  geometryX: 0,
  geometryY: 0,
  geometryWidth: 100,
  geometryHeight: 80,
  monitorId: 1,
  transform: 0,
  scale120: 120,
);

void main() {
  Future<ProviderContainer> show(WidgetTester tester, {Rect? sensor}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationProvider.overrideWith(() => _Authentication(sensor)),
          overLockWindowProvider.overrideWith((ref) => ref.watch(_window)),
        ],
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: FingerprintMark(),
        ),
      ),
    );
    return ProviderScope.containerOf(
      tester.element(find.byType(FingerprintMark)),
    );
  }

  testWidgets('the lock icon leaves for what shows over the lock screen', (
    tester,
  ) async {
    final container = await show(tester);
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    for (final app in [lockedCameraApp, 'org.denialwm.Phone']) {
      container.read(_window.notifier).state = _app(app);
      await tester.pump();
      expect(find.byIcon(Icons.lock_rounded), findsNothing, reason: app);
    }
    container.read(_window.notifier).state = null;
    await tester.pump();
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
  });

  testWidgets('the ring stays on a sensor that still listens', (tester) async {
    final container = await show(
      tester,
      sensor: const Rect.fromLTWH(0.4, 0.8, 0.2, 0.1),
    );
    final ring = find.descendant(
      of: find.byType(FingerprintMark),
      matching: find.byType(CustomPaint),
    );
    expect(ring, findsOneWidget);
    container.read(_window.notifier).state = _app('org.denialwm.Phone');
    await tester.pump();
    expect(ring, findsOneWidget);
    // Under the camera the reader rests.
    container.read(_window.notifier).state = _app(lockedCameraApp);
    await tester.pump();
    expect(ring, findsNothing);
  });
}
