import 'dart:async';

import 'package:denial_desktop/src/state/notification_groups.dart';
import 'package:denial_desktop/src/widgets/notification_banner.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/notification_event_fixtures.dart';
import '../support/pin_pad_fixtures.dart';

class _Bridge extends PadBridge {
  final events = StreamController<DesktopNotificationEvent>.broadcast(
    sync: true,
  );
  final asked = <String>[];

  @override
  Stream<DesktopNotificationEvent> get notificationEvents => events.stream;

  @override
  void requestDisplayOn() {}

  @override
  bool dismissNotification(int notificationId) {
    asked.add('dismiss $notificationId');
    return true;
  }

  @override
  bool invokeNotificationAction(int notificationId, String actionKey) {
    asked.add('$actionKey $notificationId');
    return true;
  }

  @override
  bool invokeDefaultNotificationAction(int notificationId) {
    asked.add('default $notificationId');
    return true;
  }
}

void main() {
  final words = lookupAppLocalizations(const Locale('en'));
  late _Bridge bridge;
  late PinPadPhone phone;

  /// Everything its app wrote about the caller starts with "secret".
  DesktopNotificationEvent call({
    String category = 'call.incoming',
    DesktopNotificationEventKind kind = DesktopNotificationEventKind.added,
    String first = 'Annehmen',
  }) => notificationEvent(
    5,
    kind: kind,
    appName: 'Chat',
    summary: 'secret name',
    body: 'secret text',
    category: category,
    urgency: DesktopNotificationUrgency.critical,
    actions: [
      const DesktopNotificationAction(key: 'default', label: 'secret'),
      DesktopNotificationAction(key: 'action-0', label: first),
      const DesktopNotificationAction(key: 'action-1', label: 'Ablehnen'),
      const DesktopNotificationAction(key: 'action-2', label: 'secret reply'),
    ],
  );

  Future<void> start(
    NotificationPreviewMode preview,
    WidgetTester tester,
  ) async {
    bridge = _Bridge();
    phone = PinPadPhone(
      tester,
      shuffled: false,
      bridge: bridge,
      notifications: DesktopNotificationsController.new,
      lockPreview: preview,
    );
    await phone.start();
    await phone.settle();
  }

  String? wanted() => phone.container.read(lockNotificationOpenProvider);
  final banner = find.byType(LockCallBanner);
  void ring() => bridge.events.add(call());

  testWidgets('app and count names no caller, only the call', (tester) async {
    final semantics = tester.ensureSemantics();
    await start(NotificationPreviewMode.count, tester);
    ring();
    await phone.settle();
    expect(
      find.descendant(of: banner, matching: find.text('Chat')),
      findsOneWidget,
    );
    expect(find.text(words.notificationIncomingCall), findsOneWidget);
    expect(find.text('Annehmen'), findsOneWidget);
    expect(find.text('Ablehnen'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('secret')), findsNothing);

    // A tap beside the buttons opens the call once unlocked, no more text.
    await tester.tap(find.text(words.notificationIncomingCall));
    await phone.settle();
    expect(wanted(), lockCallKey(5));
    expect(find.textContaining('secret'), findsNothing);
    expect(bridge.asked, isEmpty);
    openLockNotification(phone.ref);
    expect(bridge.asked, ['default 5']);
    semantics.dispose();
    await phone.close();
  });

  testWidgets('hidden stays hidden, and a message has no buttons', (
    tester,
  ) async {
    await start(NotificationPreviewMode.hidden, tester);
    ring();
    await phone.settle();
    expect(find.byType(NotificationCard), findsNothing);
    await phone.close();

    await start(NotificationPreviewMode.count, tester);
    bridge.events.add(call(category: 'im.received'));
    await phone.settle();
    // The list has it; the banner is for calls.
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Annehmen'), findsNothing);
    await phone.close();
  });

  testWidgets('a button does what it says after the phone is unlocked', (
    tester,
  ) async {
    for (final preview in [
      NotificationPreviewMode.count,
      NotificationPreviewMode.full,
    ]) {
      await start(preview, tester);
      ring();
      await phone.settle();
      // A swipe does not put a ringing call away.
      await tester.fling(find.text('Annehmen'), const Offset(300, 0), 2000);
      await phone.settle();
      await tester.tap(find.text('Annehmen'));
      await phone.settle();
      expect(find.text(words.lockEnterPin), findsOneWidget);
      expect(find.text('Annehmen'), findsNothing);
      expect(wanted(), isNotNull);
      // Locked, deniald hears nothing at all.
      expect(bridge.asked, isEmpty);

      openLockNotification(phone.ref);
      expect(bridge.asked, ['action-0 5']);
      expect(wanted(), isNull);
      openLockNotification(phone.ref);
      expect(bridge.asked, hasLength(1));
      await phone.close();
    }
  });

  testWidgets('a call answered elsewhere or gone is left alone', (
    tester,
  ) async {
    for (final meanwhile in [
      // The same key may hang up now.
      call(
        kind: DesktopNotificationEventKind.replaced,
        category: 'call',
        first: 'Auflegen',
      ),
      call(kind: DesktopNotificationEventKind.replaced, first: 'Auflegen'),
      closeNotification(5),
    ]) {
      await start(NotificationPreviewMode.count, tester);
      ring();
      await phone.settle();
      await tester.tap(find.text('Annehmen'));
      await phone.settle();
      expect(wanted(), isNotNull);
      bridge.events.add(meanwhile);
      openLockNotification(phone.ref);
      expect(bridge.asked, isEmpty);
      expect(wanted(), isNull);
      await phone.close();
    }
  });
}
