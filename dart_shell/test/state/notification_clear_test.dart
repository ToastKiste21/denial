import 'dart:async';

import 'package:denial_desktop/src/widgets/shade/mobile_notification_history.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/src/state/authentication.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/notification_event_fixtures.dart';

class _Bridge extends DenialBridge {
  final events = StreamController<DesktopNotificationEvent>.broadcast(
    sync: true,
  );
  final dismissed = <int>[];

  @override
  Stream<DesktopNotificationEvent> get notificationEvents => events.stream;

  @override
  bool dismissNotification(int notificationId) {
    dismissed.add(notificationId);
    return true;
  }
}

class _Settings implements SettingsStore {
  @override
  Future<ShellSettings?> read() async => const ShellSettings();
  @override
  Future<void> write(ShellSettings settings) async {}
}

class _Authentication extends AuthenticationController {
  @override
  AuthenticationState build() => const AuthenticationState.initial();

  void set({required bool locked}) => state = state.copyWith(locked: locked);
}

void main() {
  late _Bridge bridge;
  late ProviderContainer container;

  void start() {
    bridge = _Bridge();
    container = ProviderContainer(
      overrides: [
        denialBridgeProvider.overrideWithValue(bridge),
        settingsStoreProvider.overrideWithValue(_Settings()),
        authenticationProvider.overrideWith(_Authentication.new),
        mediaPlaybackProvider.overrideWith((ref) => const Stream.empty()),
      ],
    );
    addTearDown(container.dispose);
    container.listen(desktopNotificationsProvider, (_, _) {});
    for (var id = 1; id <= 3; id++) {
      bridge.events.add(notificationEvent(id, clearable: id != 2));
    }
  }

  DesktopNotificationsController controller() =>
      container.read(desktopNotificationsProvider.notifier);
  List<int> history() => [
    for (final record in container.read(desktopNotificationsProvider).history)
      record.notification.id,
  ];
  void lock({required bool locked}) =>
      (container.read(authenticationProvider.notifier) as _Authentication).set(
        locked: locked,
      );

  testWidgets('clearing all can be taken back for a while', (tester) async {
    start();
    controller().clearAllForNow();
    expect(history(), [2]);
    expect(
      container
          .read(desktopNotificationsProvider)
          .bannerNotifications
          .map((shown) => shown.id),
      [2],
    );
    await tester.pump(const Duration(seconds: 5));
    expect(bridge.dismissed, isEmpty);
    controller().undoClear();
    expect(history(), [3, 2, 1]);
    await tester.pump(const Duration(seconds: 10));
    expect(bridge.dismissed, isEmpty);

    controller().clearAllForNow();
    await tester.pump(const Duration(seconds: 6));
    expect(bridge.dismissed, [3, 1]);
    controller().undoClear();
    expect(history(), [2]);
  });

  testWidgets('what comes meanwhile is not cleared', (tester) async {
    start();
    controller().clearAllForNow();
    // One gone by itself, one with news, one with none, one new.
    bridge.events
      ..add(closeNotification(1))
      ..add(notificationEvent(3, kind: DesktopNotificationEventKind.replaced))
      ..add(notificationEvent(4));
    expect(history(), [4, 3, 2]);
    controller().clearAllForNow();
    bridge.events.add(
      notificationEvent(
        4,
        progress: 50,
        alert: false,
        kind: DesktopNotificationEventKind.replaced,
      ),
    );
    expect(history(), [2]);
    controller().finishClear();
    expect(bridge.dismissed, [4, 3]);
    await tester.pump(const Duration(seconds: 6));
    expect(bridge.dismissed, [4, 3]);
  });

  testWidgets('a locked phone closes them once it is unlocked', (tester) async {
    start();
    controller().clearAllForNow();
    lock(locked: true);
    await tester.pump(const Duration(seconds: 7));
    // deniald would not have done it, and the shell would think it had.
    expect(bridge.dismissed, isEmpty);
    expect(history(), [2]);
    lock(locked: false);
    await tester.pump();
    expect(bridge.dismissed, [3, 1]);
  });

  testWidgets('the shade offers to undo until it closes', (tester) async {
    final words = lookupAppLocalizations(const Locale('en'));
    final progress = AnimationController(vsync: tester, value: 1);
    addTearDown(progress.dispose);
    start();
    Future<void> show({required bool closed}) async {
      progress.value = closed ? 0 : 1;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Localizations(
            locale: const Locale('en'),
            delegates: AppLocalizations.localizationsDelegates,
            child: ShellTheme(
              data: const ShellThemeData(),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: MobileNotificationHistory(
                  progress: progress,
                  closed: closed,
                  active: !closed,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    await show(closed: false);
    final clear = find.byIcon(Icons.clear_all_rounded);
    await tester.tap(clear);
    await tester.pump();
    expect(find.text(words.notificationsCleared), findsOneWidget);
    expect(find.text('Notification 1'), findsNothing);
    await tester.tap(find.text(words.notificationsClearUndo));
    await tester.pump();
    expect(find.text('Notification 1'), findsOneWidget);
    expect(find.text(words.notificationsCleared), findsNothing);

    await tester.tap(clear);
    await tester.pump();
    expect(bridge.dismissed, isEmpty);
    await show(closed: true);
    expect(bridge.dismissed, [3, 1]);
  });
}
