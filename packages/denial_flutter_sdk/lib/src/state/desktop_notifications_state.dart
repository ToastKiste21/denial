import 'package:meta/meta.dart';

import '../models/desktop_notification.dart';
import '../models/notification_policy.dart';

/// One notification in history. History holds exactly the notifications
/// deniald still has; a closed one leaves it.
@immutable
class DesktopNotificationRecord {
  const DesktopNotificationRecord({
    required this.notification,
    required this.sequence,
    required this.unread,
  });

  final DesktopNotification notification;
  final int sequence;
  final bool unread;

  DesktopNotificationRecord copyWith({
    DesktopNotification? notification,
    bool? unread,
  }) {
    return DesktopNotificationRecord(
      notification: notification ?? this.notification,
      sequence: sequence,
      unread: unread ?? this.unread,
    );
  }
}

/// Notifications that belong together, as history shows them. deniald keeps
/// group keys inside one app; without a sender group, the app is the group.
@immutable
class DesktopNotificationGroup {
  const DesktopNotificationGroup({
    required this.key,
    required this.members,
    this.summary,
  });

  final String key;

  /// Newest first. A group the sender only summarized shows its summary.
  final List<DesktopNotificationRecord> members;

  /// The sender's own stand-in for the group, when it posted one.
  final DesktopNotificationRecord? summary;

  /// Two or more members stack into one card.
  bool get stacked => members.length >= 2;

  DesktopNotificationRecord get newest => members.first;

  bool get unread => members.any((record) => record.unread);

  /// Whether a swipe or Clear all can remove anything from it.
  bool get clearable =>
      members.any((record) => record.notification.clearable) ||
      (summary?.notification.clearable ?? false);

  /// [DesktopNotification.lockPreview] for the one card of the whole group.
  NotificationPreviewMode lockPreview(NotificationPreviewMode preview) =>
      records.fold(
        preview,
        (preview, record) => record.notification.lockPreview(preview),
      );

  /// Every notification of the group, summary included.
  Iterable<DesktopNotificationRecord> get records sync* {
    yield* members;
    final summary = this.summary;
    if (summary != null && !members.contains(summary)) yield summary;
  }
}

@immutable
class DesktopNotificationsState {
  const DesktopNotificationsState({
    this.active = const <int, DesktopNotification>{},
    this.history = const <DesktopNotificationRecord>[],
    this.bannerQueue = const <int>[],
    this.pendingDismissals = const <int>{},
    this.cleared = const <DesktopNotificationRecord>[],
    this.doNotDisturb = false,
    this.lockPreview = NotificationPreviewMode.full,
    this.lastEvent,
  });

  static const int maxVisibleBanners = 3;

  final Map<int, DesktopNotification> active;
  final List<DesktopNotificationRecord> history;
  final List<int> bannerQueue;
  final Set<int> pendingDismissals;

  /// What Clear all took out of [history] and can still bring back: deniald
  /// has not been told to close it yet.
  final List<DesktopNotificationRecord> cleared;
  final bool doNotDisturb;
  final NotificationPreviewMode lockPreview;
  final DesktopNotificationEvent? lastEvent;

  List<DesktopNotification> get bannerNotifications => _banners();

  /// The banners a lock screen may show.
  List<DesktopNotification> get lockedBannerNotifications =>
      _banners(locked: true);

  List<DesktopNotification> _banners({bool locked = false}) {
    final visible = <DesktopNotification>[];
    for (final id in bannerQueue) {
      final notification = active[id];
      if (notification == null ||
          pendingDismissals.contains(id) ||
          (locked && notification.toast) ||
          !notification.showsBanner(doNotDisturb: doNotDisturb)) {
        continue;
      }
      visible.add(notification);
      if (visible.length == maxVisibleBanners) {
        break;
      }
    }
    return List<DesktopNotification>.unmodifiable(visible);
  }

  DesktopNotification? get bannerNotification {
    final notifications = bannerNotifications;
    return notifications.isEmpty ? null : notifications.first;
  }

  /// History as groups, newest first; derived once per history.
  List<DesktopNotificationGroup> get groups =>
      _groups[history] ??= _groupHistory(history);

  /// The same history with one group per app, newest first: what a lock
  /// screen shows that says no more than the app and its count.
  List<DesktopNotificationGroup> get appGroups =>
      _appGroups[history] ??= _groupByApp(history, groups);

  /// The group with this key in [groups] or [appGroups]. An app with a single
  /// group is that group.
  DesktopNotificationGroup? groupFor(String key) {
    for (final group in groups) {
      if (group.key == key) return group;
    }
    for (final app in appGroups) {
      if (app.key != key) continue;
      final own = groups.where(
        (group) => _appGroupKey(group.newest.notification) == key,
      );
      return own.length == 1 ? own.single : app;
    }
    return null;
  }

  int get unreadCount {
    var count = 0;
    for (final record in history) {
      if (record.unread) {
        count += 1;
      }
    }
    return count;
  }

  /// How many unread notifications wait for the user. What is going on, such
  /// as a download or music, does not wait, and a summary is not counted
  /// beside what it sums up.
  int get waitingCount {
    var count = 0;
    for (final group in groups) {
      for (final record in group.members) {
        if (record.unread && !record.notification.historyOnly) count += 1;
      }
    }
    return count;
  }

  static final _groups = Expando<List<DesktopNotificationGroup>>();
  static final _appGroups = Expando<List<DesktopNotificationGroup>>();

  /// No group key of deniald's has a NUL after `app`.
  static String _appGroupKey(DesktopNotification notification) =>
      'app\u0000${notification.appKey}';

  static List<DesktopNotificationGroup> _groupByApp(
    List<DesktopNotificationRecord> history,
    List<DesktopNotificationGroup> groups,
  ) {
    // A summary stands for the members beside it and is not counted again.
    final counted = Set<DesktopNotificationRecord>.identity()
      ..addAll(groups.expand((group) => group.members));
    final apps = <String, List<DesktopNotificationRecord>>{};
    for (final record in history) {
      if (!counted.contains(record)) continue;
      (apps[_appGroupKey(record.notification)] ??= []).add(record);
    }
    return List<DesktopNotificationGroup>.unmodifiable([
      for (final MapEntry(:key, value: records) in apps.entries)
        DesktopNotificationGroup(
          key: key,
          members: List<DesktopNotificationRecord>.unmodifiable(records),
        ),
    ]);
  }

  static List<DesktopNotificationGroup> _groupHistory(
    List<DesktopNotificationRecord> history,
  ) {
    final members = <String, List<DesktopNotificationRecord>>{};
    final summaries = <String, List<DesktopNotificationRecord>>{};
    for (final record in history) {
      final notification = record.notification;
      final key = notification.groupingKey;
      members.putIfAbsent(key, () => []);
      summaries.putIfAbsent(key, () => []);
      if (notification.groupSummary) {
        summaries[key]!.add(record);
      } else {
        members[key]!.add(record);
      }
    }
    return List<DesktopNotificationGroup>.unmodifiable([
      for (final MapEntry(:key, value: records) in members.entries)
        DesktopNotificationGroup(
          key: key,
          members: List<DesktopNotificationRecord>.unmodifiable(
            records.isEmpty ? summaries[key]! : records,
          ),
          summary: summaries[key]!.firstOrNull,
        ),
    ]);
  }

  DesktopNotificationsState copyWith({
    Map<int, DesktopNotification>? active,
    List<DesktopNotificationRecord>? history,
    List<int>? bannerQueue,
    Set<int>? pendingDismissals,
    List<DesktopNotificationRecord>? cleared,
    bool? doNotDisturb,
    NotificationPreviewMode? lockPreview,
    DesktopNotificationEvent? lastEvent,
  }) {
    return DesktopNotificationsState(
      active: active ?? this.active,
      history: history ?? this.history,
      bannerQueue: bannerQueue ?? this.bannerQueue,
      pendingDismissals: pendingDismissals ?? this.pendingDismissals,
      cleared: cleared ?? this.cleared,
      doNotDisturb: doNotDisturb ?? this.doNotDisturb,
      lockPreview: lockPreview ?? this.lockPreview,
      lastEvent: lastEvent ?? this.lastEvent,
    );
  }
}
