import 'dart:collection';

import 'package:flutter/foundation.dart' show listEquals;

import '../models/desktop_notification.dart';
import 'desktop_notifications_state.dart';

/// Applies native events without copying collections that the event leaves
/// untouched. Changed collections are owned by the resulting immutable state.
final class DesktopNotificationReducer {
  static const maxActiveNotifications = 256;
  static const maxBannerQueue = 24;

  int _nextSequence = 1;

  ({DesktopNotificationsState state, int? evictedId}) apply(
    DesktopNotificationsState state,
    DesktopNotificationEvent event,
  ) {
    var active = state.active;
    var history = state.history;
    var banners = state.bannerQueue;
    var pending = state.pendingDismissals;
    var cleared = state.cleared;
    int? evictedId;

    if (event.kind == DesktopNotificationEventKind.closed) {
      final id = event.notificationId;
      if (active.containsKey(id)) {
        active = UnmodifiableMapView({...active}..remove(id));
      }
      banners = _removeBanner(banners, id);
      pending = _removePending(pending, id);
      history = _removeHistory(history, id);
      cleared = _removeHistory(cleared, id);
    } else {
      final notification = event.notification!;
      final id = notification.id;
      final updatedActive = Map<int, DesktopNotification>.of(active);
      if (!active.containsKey(id) && active.length >= maxActiveNotifications) {
        evictedId = active.keys.first;
        updatedActive.remove(evictedId);
        banners = _removeBanner(banners, evictedId);
        pending = _removePending(pending, evictedId);
        history = _removeHistory(history, evictedId);
        cleared = _removeHistory(cleared, evictedId);
      }
      updatedActive[id] = notification;
      active = UnmodifiableMapView(updatedActive);
      pending = _removePending(pending, id);

      // A quiet update leaves a showing banner in place, with the new content.
      // An alert takes over its group's banner: one banner per group. What
      // rings and toasts stand apart from their group.
      if (!notification.showsBanner(doNotDisturb: state.doNotDisturb)) {
        banners = _removeBanner(banners, id);
      } else if (notification.alert) {
        final group = notification.groupingKey;
        bool apart(DesktopNotification it) => it.ringing || it.toast;
        bool sameGroup(int other) {
          final shown = active[other];
          return other != id &&
              shown != null &&
              !apart(notification) &&
              !apart(shown) &&
              shown.groupingKey == group;
        }

        final updated = List<int>.of(banners)
          ..removeWhere((other) => other == id || sameGroup(other));
        final rank = notification.bannerRank;
        // The newest comes first, except that what rings stays where it is
        // while others start to.
        var place = updated.indexWhere((other) {
          final otherRank = active[other]?.bannerRank ?? rank;
          return notification.ringing ? otherRank > rank : otherRank >= rank;
        });
        if (place < 0) place = updated.length;
        if (notification.ringing) {
          final kept = banners.indexOf(id);
          if (kept >= 0 && kept < place) place = kept;
        }
        updated.insert(place, id);
        if (updated.length > maxBannerQueue) updated.length = maxBannerQueue;
        if (!listEquals(updated, banners)) {
          banners = UnmodifiableListView(updated);
        }
      }

      final index = history.indexWhere(
        (record) => record.notification.id == id,
      );
      final clearedIndex = cleared.indexWhere(
        (record) => record.notification.id == id,
      );
      if (notification.transient && !notification.historyOnly) {
        history = _removeHistory(history, id);
        cleared = _removeHistory(cleared, id);
      } else if (index >= 0) {
        final record = history[index];
        final unread = record.unread || notification.alert;
        if (!identical(record.notification, notification) ||
            record.unread != unread) {
          history = UnmodifiableListView(
            List.of(history)
              ..[index] = record.copyWith(
                notification: notification,
                unread: unread,
              ),
          );
        }
      } else if (clearedIndex >= 0 && !notification.alert) {
        cleared = UnmodifiableListView(
          List.of(cleared)
            ..[clearedIndex] = cleared[clearedIndex].copyWith(
              notification: notification,
            ),
        );
      } else {
        // What was cleared and says something new is no longer cleared.
        cleared = _removeHistory(cleared, id);
        // History follows the active set, so its bound is the active bound.
        history = UnmodifiableListView(
          List<DesktopNotificationRecord>.of(history)..insert(
            0,
            DesktopNotificationRecord(
              notification: notification,
              sequence: _nextSequence++,
              unread: true,
            ),
          ),
        );
      }
    }

    return (
      state: state.copyWith(
        active: active,
        history: history,
        bannerQueue: banners,
        pendingDismissals: pending,
        cleared: cleared,
        lastEvent: event,
      ),
      evictedId: evictedId,
    );
  }

  List<int> _removeBanner(List<int> banners, int id) {
    final index = banners.indexOf(id);
    return index < 0
        ? banners
        : UnmodifiableListView(List.of(banners)..removeAt(index));
  }

  List<DesktopNotificationRecord> _removeHistory(
    List<DesktopNotificationRecord> history,
    int id,
  ) {
    final index = history.indexWhere((record) => record.notification.id == id);
    return index < 0
        ? history
        : UnmodifiableListView(List.of(history)..removeAt(index));
  }

  Set<int> _removePending(Set<int> pending, int id) => pending.contains(id)
      ? UnmodifiableSetView({...pending}..remove(id))
      : pending;
}
