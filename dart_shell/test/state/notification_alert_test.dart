import 'dart:async';

import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/src/models/notification_policy.dart';
import 'package:denial_flutter_sdk/src/services/notification_alert_service.dart';
import 'package:denial_flutter_sdk/src/settings/shell_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Bridge extends DenialBridge {
  final events = StreamController<DesktopNotificationEvent>.broadcast(
    sync: true,
  );

  @override
  Stream<DesktopNotificationEvent> get notificationEvents => events.stream;

  int lit = 0;

  @override
  void requestDisplayOn() => lit++;
}

class _Alerts implements NotificationAlertService {
  final List<(NotificationSound, double)> given = [];

  @override
  void alert({required NotificationSound sound, required double strength}) =>
      given.add((sound, strength));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Settings implements SettingsStore {
  _Settings(this.settings);
  final ShellSettings settings;

  @override
  Future<ShellSettings?> read() async => settings;
  @override
  Future<void> write(ShellSettings settings) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Bridge bridge;
  late _Alerts alerts;
  late ProviderContainer container;
  var id = 0;

  Future<void> start([
    ShellNotificationSettings notifications = const ShellNotificationSettings(),
    ShellSoundSettings sound = const ShellSoundSettings(),
  ]) async {
    bridge = _Bridge();
    alerts = _Alerts();
    container = ProviderContainer(
      overrides: [
        denialBridgeProvider.overrideWithValue(bridge),
        notificationAlertServiceProvider.overrideWithValue(alerts),
        settingsStoreProvider.overrideWithValue(
          _Settings(ShellSettings(notifications: notifications, sound: sound)),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(desktopNotificationsProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect(container.read(shellSettingsProvider).notifications, notifications);
  }

  void post({
    bool alert = true,
    bool suppressSound = false,
    bool resident = false,
    String category = 'im.received',
    DesktopNotificationUrgency urgency = DesktopNotificationUrgency.normal,
  }) {
    id++;
    bridge.events.add(
      DesktopNotificationEvent(
        kind: DesktopNotificationEventKind.added,
        notificationId: id,
        closeReason: 0,
        notification: DesktopNotification(
          id: id,
          sender: ':1.5',
          appName: 'Messages',
          appIcon: '',
          summary: 'Title',
          body: 'Text',
          actions: const [],
          urgency: urgency,
          category: category,
          desktopEntry: '',
          imagePath: '',
          imageData: null,
          resident: resident,
          transient: false,
          suppressSound: suppressSound,
          actionIcons: false,
          soundName: '',
          soundFile: '',
          x: 0,
          y: 0,
          hasPosition: false,
          progress: 0,
          hasProgress: false,
          expireTimeoutMs: -1,
          alert: alert,
        ),
      ),
    );
  }

  test('a notification that pops up is heard and felt, once', () async {
    await start();
    post();
    expect(alerts.given, [(NotificationSound.denial, 1.0)]);
    // A quiet update, one for the list alone, and an app with its own sound.
    post(alert: false);
    post(resident: true);
    post(suppressSound: true);
    post(suppressSound: true, urgency: DesktopNotificationUrgency.critical);
    expect(alerts.given, hasLength(1));
  });

  test('do not disturb silences the critical ones that show, too', () async {
    await start(const ShellNotificationSettings(doNotDisturb: true));
    post();
    post(urgency: DesktopNotificationUrgency.critical);
    expect(alerts.given, isEmpty);
  });

  test('calls and alarms ring by themselves, undisturbed', () async {
    await start();
    for (final category in ['call.incoming', 'alarm.ringing']) {
      post(category: category, urgency: DesktopNotificationUrgency.critical);
      final ringing = id;
      post();
      expect(alerts.given, isEmpty, reason: category);
      bridge.events.add(
        DesktopNotificationEvent(
          kind: DesktopNotificationEventKind.closed,
          notificationId: ringing,
          closeReason: 3,
        ),
      );
    }
    // During a call the phone is at an ear.
    post(category: 'call', resident: true);
    post();
    expect(alerts.given, [(NotificationSound.none, 1.0)]);
  });

  test('an alarm of the clock shows through do not disturb', () async {
    List<int> shown() => [
      for (final notification
          in container.read(desktopNotificationsProvider).bannerNotifications)
        notification.id,
    ];
    // As denial-clockd posts it. The alarm sound is the clock's own.
    void ring() => post(
      category: 'alarm.ringing',
      urgency: DesktopNotificationUrgency.critical,
      suppressSound: true,
    );
    await start(const ShellNotificationSettings(doNotDisturb: true));
    post();
    expect(shown(), isEmpty);
    ring();
    expect(shown(), [id]);
    expect(alerts.given, isEmpty);

    // Nor does it go when the quiet begins while it rings.
    await start();
    ring();
    final alarm = id;
    post();
    expect(shown(), [alarm, id]);
    container.read(shellSettingsProvider.notifier).setDoNotDisturb(true);
    await Future<void>.delayed(Duration.zero);
    expect(shown(), [alarm]);
  });

  test('what rings has a banner that stays and lights the screen', () async {
    DesktopNotification? banner() =>
        container.read(desktopNotificationsProvider).bannerNotification;
    for (final category in ['call.incoming', 'alarm.ringing']) {
      await start(const ShellNotificationSettings(wakeScreen: false));
      post();
      expect(bridge.lit, 0);
      // Android marks a call as ongoing from its first ring.
      post(category: category, resident: true);
      expect(banner()?.id, id, reason: category);
      expect(banner()?.bannerDuration, isNull);
      expect(bridge.lit, 1);
      // Once answered it is an ongoing call like any other.
      post(category: 'call', resident: true);
      expect(banner()?.id, isNot(id));
      expect(bridge.lit, 1);
    }
    await start(
      const ShellNotificationSettings(wakeScreen: false, doNotDisturb: true),
    );
    post(category: 'call.incoming', resident: true);
    expect(banner(), isNull);
    post(
      category: 'call.incoming',
      urgency: DesktopNotificationUrgency.critical,
    );
    expect(banner()?.id, id);
    expect(bridge.lit, 0);
  });

  test('do not disturb darkens a call, not an alarm', () async {
    for (final (category, doNotDisturb, lit) in [
      ('call.incoming', false, 1),
      ('call.incoming', true, 0),
      ('alarm.ringing', false, 1),
      ('alarm.ringing', true, 1),
    ]) {
      await start(
        ShellNotificationSettings(
          wakeScreen: false,
          doNotDisturb: doNotDisturb,
        ),
      );
      post(
        category: category,
        urgency: DesktopNotificationUrgency.critical,
        suppressSound: true,
      );
      expect(bridge.lit, lit, reason: '$category, quiet: $doNotDisturb');
      expect(alerts.given, isEmpty);
    }
  });

  test('a screenshot is told of without a sound', () async {
    await start();
    // As deniald posts it: the category alone would not keep it silent.
    post(category: 'x-denial.screenshot', suppressSound: true);
    expect(
      container.read(desktopNotificationsProvider).bannerNotification?.id,
      id,
    );
    expect(alerts.given, isEmpty);
    post(category: 'x-denial.screenshot');
    expect(alerts.given, hasLength(1));
  });

  test('a toast lights and sounds nothing', () async {
    for (final doNotDisturb in [false, true]) {
      await start(
        ShellNotificationSettings(wakeScreen: true, doNotDisturb: doNotDisturb),
      );
      post(category: 'x-denial.toast');
      expect(
        container.read(desktopNotificationsProvider).bannerNotification?.id,
        id,
      );
      expect(bridge.lit, 0);
      expect(alerts.given, isEmpty);
    }
  });

  test('the choices of the user are kept', () async {
    await start(
      const ShellNotificationSettings(sound: NotificationSound.pulse),
      const ShellSoundSettings(vibrationStrength: 0.5),
    );
    post();
    expect(alerts.given, [(NotificationSound.pulse, 0.5)]);
    await start(const ShellNotificationSettings(vibrate: false));
    post();
    expect(alerts.given, [(NotificationSound.denial, 0.0)]);
    await start(
      const ShellNotificationSettings(sound: NotificationSound.none),
      const ShellSoundSettings(vibration: false),
    );
    post();
    expect(alerts.given, [(NotificationSound.none, 0.0)]);
  });
}
