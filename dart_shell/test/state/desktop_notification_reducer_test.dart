import 'package:denial_flutter_sdk/src/state/desktop_notification_reducer.dart'
    show DesktopNotificationReducer;

import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/notification_event_fixtures.dart';

void main() {
  // History must hold exactly what deniald still holds: a card for a closed
  // notification would offer actions nobody can answer.
  test('history follows the notifications deniald holds', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState();
    DesktopNotificationsState apply(DesktopNotificationEvent event) =>
        state = reducer.apply(state, event).state;
    List<int> history() => [
      for (final record in state.history) record.notification.id,
    ];

    apply(notificationEvent(1));
    apply(notificationEvent(2));
    expect(history(), [2, 1]);

    apply(
      notificationEvent(
        1,
        progress: 50,
        kind: DesktopNotificationEventKind.replaced,
      ),
    );
    expect(history(), [2, 1]);
    expect(state.history.last.notification.progress, 50);

    for (final reason in [1, 2, 3, 4]) {
      apply(notificationEvent(10 + reason));
      apply(closeNotification(10 + reason, reason: reason));
      expect(history(), [2, 1]);
    }

    apply(closeNotification(2));
    expect(history(), [1]);
    expect(state.active.keys, [1]);
  });

  test('evicting the oldest notification drops its card', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState();
    for (
      var id = 1;
      id <= DesktopNotificationReducer.maxActiveNotifications;
      id++
    ) {
      state = reducer.apply(state, notificationEvent(id)).state;
    }
    final result = reducer.apply(state, notificationEvent(1000));
    expect(result.evictedId, 1);
    expect(
      result.state.history.map((record) => record.notification.id),
      isNot(contains(1)),
    );
    expect(
      result.state.history.length,
      DesktopNotificationReducer.maxActiveNotifications,
    );
  });

  test('quiet updates neither raise a banner nor mark the card unread', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState();
    DesktopNotificationsState apply(DesktopNotificationEvent event) =>
        state = reducer.apply(state, event).state;

    apply(notificationEvent(1));
    apply(notificationEvent(2));
    expect(state.bannerQueue, [2, 1]);

    apply(
      notificationEvent(
        1,
        progress: 60,
        alert: false,
        kind: DesktopNotificationEventKind.replaced,
      ),
    );
    expect(state.bannerQueue, [2, 1]);
    expect(state.active[1]!.progress, 60);

    apply(notificationEvent(3, alert: false));
    expect(state.bannerQueue, [2, 1]);
    expect(state.history.first.notification.id, 3);
  });

  test('an alert takes over its group banner', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState();
    DesktopNotificationsState apply(DesktopNotificationEvent event) =>
        state = reducer.apply(state, event).state;

    apply(notificationEvent(1, groupKey: 'mail'));
    apply(notificationEvent(2, groupKey: 'chat'));
    apply(notificationEvent(3, groupKey: 'mail'));
    expect(state.bannerQueue, [3, 2]);

    // A quiet post leaves the group's banner alone.
    apply(notificationEvent(4, groupKey: 'chat', alert: false));
    expect(state.bannerQueue, [3, 2]);

    // Notifications without a key never share a banner.
    apply(notificationEvent(5));
    apply(notificationEvent(6));
    expect(state.bannerQueue, [6, 5, 3, 2]);
  });

  test('nothing takes the banner of a ringing call', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState();
    DesktopNotificationsState apply(DesktopNotificationEvent event) =>
        state = reducer.apply(state, event).state;
    List<int> shown() => [
      for (final notification in state.bannerNotifications) notification.id,
    ];
    DesktopNotificationEvent call(
      int id, {
      DesktopNotificationEventKind kind = DesktopNotificationEventKind.added,
    }) => notificationEvent(
      id,
      kind: kind,
      groupKey: 'chat',
      category: 'call.incoming',
      urgency: DesktopNotificationUrgency.critical,
    );
    DesktopNotificationEvent toast(int id) => notificationEvent(
      id,
      groupKey: 'chat',
      category: 'x-denial.toast',
      transient: true,
      timeout: 2000,
    );

    // Neither a toast nor a message without a group of its own, nor another
    // app: they wait behind it and leave it standing.
    apply(call(1));
    apply(toast(2));
    expect(shown(), [1, 2]);
    apply(closeNotification(2, reason: 1));
    expect(shown(), [1]);
    apply(notificationEvent(3, groupKey: 'chat'));
    expect(shown(), [1, 3]);
    apply(notificationEvent(4, groupKey: 'mail'));
    expect(shown(), [1, 4, 3]);

    // Not even a second call, or the first one ringing on.
    apply(call(5));
    expect(shown(), [1, 5, 4]);
    apply(call(1, kind: DesktopNotificationEventKind.replaced));
    apply(call(5, kind: DesktopNotificationEventKind.replaced));
    expect(shown(), [1, 5, 4]);
    apply(closeNotification(5));

    // Answered or gone, it leaves; the others have their turn.
    apply(closeNotification(1));
    expect(shown(), [4, 3]);
    apply(closeNotification(4));
    expect(shown(), [3]);
  });

  test('a call goes before an alarm, and a full queue keeps both', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState();
    void ring(int id, String category) => state = reducer
        .apply(
          state,
          notificationEvent(
            id,
            category: category,
            urgency: DesktopNotificationUrgency.critical,
          ),
        )
        .state;

    ring(1, 'alarm.ringing');
    ring(2, 'call.incoming');
    for (var id = 3; id < 40; id++) {
      state = reducer.apply(state, notificationEvent(id)).state;
    }
    expect(state.bannerQueue, hasLength(24));
    expect(state.bannerQueue.take(3), [2, 1, 39]);
  });

  test('the warnings that stay wait behind a ringing call', () {
    for (final category in ['device.battery', 'network.error']) {
      final reducer = DesktopNotificationReducer();
      var state = const DesktopNotificationsState();
      DesktopNotificationEvent critical(int id, String category) =>
          notificationEvent(
            id,
            category: category,
            urgency: DesktopNotificationUrgency.critical,
            timeout: -1,
          );
      int? front() => state.bannerNotification?.id;

      // The call rings already, or starts to under the warning.
      state = reducer.apply(state, critical(1, 'call.incoming')).state;
      state = reducer.apply(state, critical(2, category)).state;
      expect(front(), 1, reason: category);
      state = reducer.apply(state, closeNotification(1)).state;
      expect(front(), 2);
      expect(state.bannerNotification!.bannerDuration, isNull);
      state = reducer.apply(state, critical(3, 'call.incoming')).state;
      expect(front(), 3, reason: category);
    }
  });

  test('a toast takes no banner and shows whatever is quiet', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState(doNotDisturb: true);
    DesktopNotificationsState apply(DesktopNotificationEvent event) =>
        state = reducer.apply(state, event).state;
    List<int> shown() => [
      for (final notification in state.bannerNotifications) notification.id,
    ];
    DesktopNotificationEvent toast(int id) => notificationEvent(
      id,
      groupKey: 'chat',
      category: 'x-denial.toast',
      transient: true,
      timeout: 2000,
    );

    apply(notificationEvent(1, groupKey: 'chat'));
    apply(toast(2));
    expect(shown(), [2]);
    expect(state.history.map((record) => record.notification.id), [1]);

    // It can hold a code: never on the lock screen.
    expect(state.lockedBannerNotifications, isEmpty);

    // Its app's message comes back once it is gone.
    state = const DesktopNotificationsState();
    apply(notificationEvent(3, groupKey: 'chat'));
    apply(toast(4));
    expect(shown(), [4, 3]);
    expect(state.lockedBannerNotifications.map((shown) => shown.id), [3]);
    apply(closeNotification(4, reason: 1));
    expect(shown(), [3]);
    // A message leaves a toast its time.
    apply(toast(5));
    apply(notificationEvent(6, groupKey: 'chat'));
    expect(shown(), [6, 5]);
  });

  test('groups stack from two members, newest first', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState();
    DesktopNotificationsState apply(DesktopNotificationEvent event) =>
        state = reducer.apply(state, event).state;
    List<List<int>> groups() => [
      for (final group in state.groups)
        [for (final record in group.members) record.notification.id],
    ];

    apply(notificationEvent(1, groupKey: 'mail'));
    apply(notificationEvent(2, groupKey: 'chat', groupSummary: true));
    apply(notificationEvent(3));
    expect(groups(), [
      [3],
      [2],
      [1],
    ]);
    expect(state.groups.map((group) => group.stacked), [false, false, false]);

    // Once the group has members, its summary stands aside.
    apply(notificationEvent(4, groupKey: 'chat'));
    apply(notificationEvent(5, groupKey: 'mail'));
    expect(groups(), [
      [5, 1],
      [4],
      [3],
    ]);
    expect(state.groups[0].stacked, isTrue);
    expect(state.groups[1].summary?.notification.id, 2);
    expect(state.groups[1].records.map((record) => record.notification.id), [
      4,
      2,
    ]);
    expect(identical(state.groups, state.groups), isTrue);
  });

  test('only what the user has not seen waits', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState();
    DesktopNotificationsState apply(DesktopNotificationEvent event) =>
        state = reducer.apply(state, event).state;

    expect(state.waitingCount, 0);
    // A download, music and a toast come and go by themselves.
    apply(notificationEvent(1, resident: true));
    apply(notificationEvent(2, timeout: 0));
    apply(notificationEvent(3, category: 'x-denial.toast', transient: true));
    expect(state.waitingCount, 0);
    apply(notificationEvent(4, groupKey: 'chat', groupSummary: true));
    expect(state.waitingCount, 1);
    apply(notificationEvent(5, groupKey: 'chat'));
    apply(notificationEvent(6, groupKey: 'chat'));
    expect(state.waitingCount, 2);
    apply(notificationEvent(7));
    expect(state.waitingCount, 3);
    apply(closeNotification(7));
    state = state.copyWith(
      history: [
        for (final record in state.history) record.copyWith(unread: false),
      ],
    );
    expect(state.waitingCount, 0);
  });

  test('an app is one group on a lock screen that shows only the count', () {
    final reducer = DesktopNotificationReducer();
    var state = const DesktopNotificationsState();
    DesktopNotificationsState apply(DesktopNotificationEvent event) =>
        state = reducer.apply(state, event).state;
    List<List<int>> apps() => [
      for (final group in state.appGroups)
        [for (final record in group.members) record.notification.id],
    ];

    apply(notificationEvent(1, appName: 'Chat', groupKey: 'anna'));
    apply(notificationEvent(2, appName: 'Mail', groupKey: 'inbox'));
    apply(notificationEvent(3, appName: 'Chat', groupKey: 'bernd'));
    apply(
      notificationEvent(
        4,
        appName: 'Chat',
        groupKey: 'anna',
        groupSummary: true,
      ),
    );
    apply(notificationEvent(5, appName: 'Mail', groupKey: 'inbox'));
    apply(notificationEvent(6, appName: 'Mail', desktopEntry: 'other'));
    // The summary stands for Anna's message and is not counted again.
    expect(apps(), [
      [6],
      [5, 2],
      [3, 1],
    ]);

    // A tap opens what it can name: an app with one group is that group.
    final mail = state.groupFor(state.appGroups[1].key)!;
    expect(mail.key, 'inbox');
    final chat = state.groupFor(state.appGroups[2].key)!;
    expect(state.groups.contains(chat), isFalse);
    expect(chat.members, hasLength(2));
    expect(state.groupFor('gone'), isNull);
  });
}
