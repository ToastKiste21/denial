import 'dart:async';

import 'package:denial_desktop/src/widgets/notification_banner.dart';
import 'package:denial_desktop/src/widgets/shade/mobile_notification_history.dart';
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

  @override
  Stream<DesktopNotificationEvent> get notificationEvents => events.stream;

  @override
  void requestDisplayOn() {}
}

/// A code in a message: what a locked phone shows of it although the user
/// left the lock screen on "in full", as it is from the start.
void main() {
  final words = lookupAppLocalizations(const Locale('en'));

  /// Everything that must not show starts with "secret".
  DesktopNotificationEvent code(
    int id, {
    bool sensitive = true,
    String category = '',
    String group = '',
  }) => notificationEvent(
    id,
    appName: 'Bank',
    desktopEntry: 'bank.desktop',
    summary: 'secret sender',
    body: 'secret code $id',
    category: category,
    groupKey: group,
    sensitive: sensitive,
    urgency: DesktopNotificationUrgency.critical,
    actions: const [
      DesktopNotificationAction(key: 'default', label: 'secret'),
      DesktopNotificationAction(key: 'copy', label: 'secret button'),
      DesktopNotificationAction(key: 'action-0', label: 'Answer'),
    ],
  );
  final other = notificationEvent(
    9,
    appName: 'Mail',
    summary: 'Lunch',
    body: 'At noon?',
  );

  void hidden(WidgetTester tester) {
    expect(find.textContaining('secret'), findsNothing);
    // What a screen reader says.
    expect(find.bySemanticsLabel(RegExp('secret')), findsNothing);
  }

  Future<(PinPadPhone, _Bridge)> lock(WidgetTester tester) async {
    final bridge = _Bridge();
    final phone = PinPadPhone(
      tester,
      shuffled: false,
      bridge: bridge,
      notifications: DesktopNotificationsController.new,
    );
    await phone.start();
    await phone.settle();
    return (phone, bridge);
  }

  testWidgets('the lock screen names its app, and shows the others in full', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final (phone, bridge) = await lock(tester);
    bridge.events
      ..add(code(1))
      ..add(other);
    await phone.settle();
    expect(find.text('Bank'), findsOneWidget);
    expect(find.text(words.notificationsCount(1)), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    hidden(tester);

    // One is enough for the card of its group, wherever it stands there.
    bridge.events
      ..add(code(2, group: 'chat'))
      ..add(code(3, group: 'chat', sensitive: false));
    await phone.settle();
    expect(find.text(words.notificationsCount(2)), findsOneWidget);
    hidden(tester);

    // The sender may take it back.
    bridge.events.add(closeNotification(2));
    await phone.settle();
    expect(find.text('secret sender'), findsOneWidget);
    semantics.dispose();
    await phone.close();
  });

  testWidgets('a call that rings says only that', (tester) async {
    final semantics = tester.ensureSemantics();
    final (phone, bridge) = await lock(tester);
    bridge.events.add(code(1, category: 'call.incoming'));
    await phone.settle();
    expect(find.text(words.notificationIncomingCall), findsOneWidget);
    expect(find.text('Answer'), findsOneWidget);
    hidden(tester);
    semantics.dispose();
    await phone.close();
  });

  /// [child] on a phone that is locked or not.
  Future<(PinPadPhone, _Bridge)> alone(
    WidgetTester tester,
    Widget child, {
    required bool locked,
  }) async {
    final bridge = _Bridge();
    final phone = PinPadPhone(
      tester,
      shuffled: false,
      locked: locked,
      bridge: bridge,
      notifications: DesktopNotificationsController.new,
      alone: child,
    );
    await phone.start();
    await phone.settle();
    return (phone, bridge);
  }

  for (final locked in [true, false]) {
    for (final mobile in [true, false]) {
      testWidgets('its banner, locked: $locked, phone: $mobile', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final (phone, bridge) = await alone(
          tester,
          NotificationBannerLayer(mobile: mobile),
          locked: locked,
        );
        bridge.events.add(code(1));
        if (!mobile) bridge.events.add(other);
        await phone.settle();
        if (!mobile) expect(find.text('Lunch'), findsOneWidget);
        expect(
          find.text(words.notificationNew),
          locked ? findsOneWidget : findsNothing,
        );
        if (locked) {
          expect(find.text('Bank'), findsOneWidget);
          hidden(tester);
        } else {
          expect(find.text('secret sender'), findsOneWidget);
          expect(find.text('secret code 1'), findsOneWidget);
        }
        semantics.dispose();
        await phone.close();
      });
    }

    testWidgets('its row in the shade, locked: $locked', (tester) async {
      final semantics = tester.ensureSemantics();
      final (phone, bridge) = await alone(
        tester,
        const MobileNotificationHistory(
          progress: kAlwaysCompleteAnimation,
          closed: false,
        ),
        locked: locked,
      );
      bridge.events
        ..add(code(1, group: 'chat'))
        ..add(code(2, group: 'chat', sensitive: false))
        ..add(code(3))
        ..add(other);
      await phone.settle();
      expect(find.text('Lunch'), findsOneWidget);
      if (locked) {
        expect(find.text('Bank'), findsNWidgets(2));
        hidden(tester);
      } else {
        expect(find.text('secret sender'), findsWidgets);
        expect(find.text('secret code 3'), findsOneWidget);
      }
      semantics.dispose();
      await phone.close();
    });
  }
}
