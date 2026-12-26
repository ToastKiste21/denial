import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:denial_flutter_sdk/models.dart' show DesktopNotificationAction;
import 'package:denial_flutter_sdk/state.dart';

/// Stacked notification groups the user opened, by group key. The shade and
/// the notification center share it; a group that stops stacking folds.
final expandedNotificationGroupsProvider =
    NotifierProvider<ExpandedNotificationGroups, Set<String>>(
      ExpandedNotificationGroups.new,
    );

class ExpandedNotificationGroups extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.listen(desktopNotificationsProvider.select((state) => state.groups), (
      _,
      groups,
    ) {
      final stacked = {
        for (final group in groups)
          if (group.stacked) group.key,
      };
      if (!state.every(stacked.contains)) {
        state = Set.unmodifiable(state.where(stacked.contains));
      }
    });
    return const {};
  }

  void expand(String groupKey) =>
      state = Set.unmodifiable({...state, groupKey});

  void collapse(String groupKey) =>
      state = Set.unmodifiable({...state}..remove(groupKey));
}

/// The group a lock-screen tap asked to open once the session unlocks.
/// The lock-open request for the playing media's app, beside group keys.
/// No notification group key contains a NUL after `media`.
const mediaPlayerOpenKey = 'media\u0000player';

/// The lock-open request for the app a corner of the lock screen holds, by
/// its desktop entry.
String lockAppOpenKey(String desktopEntry) => '$_appOpenPrefix$desktopEntry';

/// The desktop entry [key] names, or null when it asks for something else.
String? lockAppOpenEntry(String key) => key.startsWith(_appOpenPrefix)
    ? key.substring(_appOpenPrefix.length)
    : null;

const _appOpenPrefix = 'app\u0000';

/// The lock-open request a ringing call's banner makes: the call's
/// notification, and the action whose button was tapped, or null to open it.
String lockCallKey(int notificationId, [DesktopNotificationAction? action]) => [
  'call',
  notificationId,
  if (action != null) ...[action.key, action.label],
].join('\u0000');

bool isLockCallKey(String key) => key.startsWith('call\u0000');

/// What [key] asks of a call that still rings, as [notifications] has it:
/// null once it has been answered or is gone. An ongoing call may use the
/// same key to hang up, so a button must also still say what it said.
({int id, String? action})? lockCallRequest(
  String key,
  DesktopNotificationsState notifications,
) {
  for (final notification in notifications.active.values) {
    if (!notification.incomingCall) continue;
    final id = notification.id;
    if (key == lockCallKey(id)) return (id: id, action: null);
    for (final action in notification.actions) {
      if (key == lockCallKey(id, action)) return (id: id, action: action.key);
    }
  }
  return null;
}

final lockNotificationOpenProvider =
    NotifierProvider<LockNotificationOpen, String?>(LockNotificationOpen.new);

class LockNotificationOpen extends Notifier<String?> {
  @override
  String? build() => null;

  void request(String groupKey) => state = groupKey;

  void clear() => state = null;
}
