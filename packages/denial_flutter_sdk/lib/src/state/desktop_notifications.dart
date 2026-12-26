import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/desktop_notification.dart';
import '../models/notification_policy.dart';
import '../platform/denial_bridge_provider.dart';
import '../services/notification_alert_service.dart';
import '../settings/settings_controller.dart';
import '../settings/shell_settings.dart';
import 'authentication.dart';
import 'desktop_notification_reducer.dart';
import 'desktop_notifications_state.dart';
import 'notifier_lifecycle.dart';

export 'desktop_notifications_state.dart';

final desktopNotificationLoggerProvider = Provider<void Function(String)?>(
  (ref) => null,
);

final desktopNotificationsProvider =
    NotifierProvider<DesktopNotificationsController, DesktopNotificationsState>(
      DesktopNotificationsController.new,
    );

class DesktopNotificationsController extends Notifier<DesktopNotificationsState>
    with NotifierLifecycle<DesktopNotificationsState> {
  @override
  DesktopNotificationsState build() {
    final bridge = ref.watch(denialBridgeProvider);
    _dismiss = bridge.dismissNotification;
    _invokeAction = bridge.invokeNotificationAction;
    _invokeDefaultAction = bridge.invokeDefaultNotificationAction;
    _lightDisplay = bridge.requestDisplayOn;
    _logger = ref.watch(desktopNotificationLoggerProvider);
    _invokedActions.clear();
    ref.onDispose(_stopClearing);
    _reducer = DesktopNotificationReducer();
    _buildGeneration = beginBuildGeneration();
    final generation = _buildGeneration;
    final subscription = bridge.notificationEvents.listen(
      (event) => _handleEvent(event, generation),
    );
    cancelOnDispose(subscription);
    // The policy lives in Denial's settings, which other programs edit too.
    ref.listen<ShellNotificationSettings>(
      shellSettingsProvider.select((settings) => settings.notifications),
      (_, policy) => _applyPolicy(policy),
    );
    final policy = ref.read(shellSettingsProvider).notifications;
    return DesktopNotificationsState(
      doNotDisturb: policy.doNotDisturb,
      lockPreview: policy.lockPreview,
    );
  }

  static const int maxActiveNotifications =
      DesktopNotificationReducer.maxActiveNotifications;
  static const int maxBannerQueue = DesktopNotificationReducer.maxBannerQueue;

  late void Function(String message)? _logger;
  late bool Function(int notificationId) _dismiss;
  late bool Function(int notificationId, String actionKey) _invokeAction;
  late bool Function(int notificationId) _invokeDefaultAction;
  late void Function() _lightDisplay;
  late int _buildGeneration;

  /// How long [clearAllForNow] can be taken back.
  static const Duration clearUndoTime = Duration(seconds: 6);

  Timer? _clearTimer;
  ProviderSubscription<bool>? _clearUnlock;

  final Map<int, Set<String>> _invokedActions = <int, Set<String>>{};
  late DesktopNotificationReducer _reducer;

  /// A notification the user can't clear only leaves its banner.
  bool dismiss(int notificationId) {
    final notification = state.active[notificationId];
    if (notification == null ||
        state.pendingDismissals.contains(notificationId)) {
      return false;
    }
    if (!notification.clearable) {
      hideBanner(notificationId);
      return true;
    }
    final summaries = _summariesLeftBy(notificationId);
    if (!_dismiss(notificationId)) {
      return false;
    }
    _markDismissalPending(notificationId);
    summaries.forEach(dismiss);
    return true;
  }

  bool dismissFromHistory(int notificationId) {
    if (state.active[notificationId]?.clearable == false) return false;
    final summaries = _summariesLeftBy(notificationId);
    final active = state.active.containsKey(notificationId);
    if (active &&
        !state.pendingDismissals.contains(notificationId) &&
        !_dismiss(notificationId)) {
      return false;
    }

    final pending = Set<int>.of(state.pendingDismissals);
    if (active) {
      pending.add(notificationId);
    }
    state = state.copyWith(
      history: List<DesktopNotificationRecord>.unmodifiable(
        state.history.where(
          (record) => record.notification.id != notificationId,
        ),
      ),
      bannerQueue: List<int>.unmodifiable(
        state.bannerQueue.where((id) => id != notificationId),
      ),
      pendingDismissals: Set<int>.unmodifiable(pending),
    );
    summaries.forEach(dismissFromHistory);
    return true;
  }

  /// A group's summary leaves with the group's last member.
  List<int> _summariesLeftBy(int notificationId) {
    final notification = state.active[notificationId];
    if (notification == null ||
        notification.groupSummary ||
        notification.groupKey.isEmpty) {
      return const [];
    }
    final rest = state.active.values.where(
      (other) =>
          other.id != notificationId &&
          other.groupKey == notification.groupKey &&
          !state.pendingDismissals.contains(other.id),
    );
    if (rest.any((other) => !other.groupSummary)) return const [];
    return [
      for (final summary in rest)
        if (summary.clearable) summary.id,
    ];
  }

  /// Dismisses what the user can clear of a group; true if anything left.
  bool dismissGroupFromHistory(String groupKey) {
    final group = state.groupFor(groupKey);
    if (group == null) return false;
    var dismissed = false;
    for (final record in group.records) {
      if (record.notification.clearable &&
          dismissFromHistory(record.notification.id)) {
        dismissed = true;
      }
    }
    return dismissed;
  }

  /// Clears what the user can clear, for [clearUndoTime] only from sight:
  /// [undoClear] brings it back until [finishClear] closes it for good.
  void clearAllForNow() {
    finishClear();
    final cleared = <DesktopNotificationRecord>[];
    final kept = <DesktopNotificationRecord>[];
    for (final record in state.history) {
      (record.notification.clearable ? cleared : kept).add(record);
    }
    if (cleared.isEmpty) return;
    final ids = {for (final record in cleared) record.notification.id};
    state = state.copyWith(
      history: List<DesktopNotificationRecord>.unmodifiable(kept),
      cleared: List<DesktopNotificationRecord>.unmodifiable([
        ...cleared,
        ...state.cleared,
      ]),
      bannerQueue: List<int>.unmodifiable(
        state.bannerQueue.where((id) => !ids.contains(id)),
      ),
    );
    _clearTimer = Timer(clearUndoTime, finishClear);
  }

  void undoClear() {
    _stopClearing();
    if (state.cleared.isEmpty) return;
    state = state.copyWith(
      history: _withRecords(state.cleared),
      cleared: const [],
    );
  }

  /// Closes what [clearAllForNow] took from sight. deniald does nothing the
  /// shell asks for while the session is locked, so then it waits.
  void finishClear() {
    _stopClearing();
    if (state.cleared.isEmpty) return;
    if (ref.read(authenticationProvider).locked) {
      _clearUnlock = ref.listen(
        authenticationProvider.select((state) => state.locked),
        (_, locked) {
          if (!locked) finishClear();
        },
      );
      return;
    }
    final pending = Set<int>.of(state.pendingDismissals);
    final failed = <DesktopNotificationRecord>[];
    for (final record in state.cleared) {
      final id = record.notification.id;
      if (pending.contains(id)) continue;
      if (record.notification.clearable && _dismiss(id)) {
        pending.add(id);
      } else {
        failed.add(record);
      }
    }
    state = state.copyWith(
      history: failed.isEmpty ? null : _withRecords(failed),
      cleared: const [],
      pendingDismissals: Set<int>.unmodifiable(pending),
    );
  }

  void _stopClearing() {
    _clearTimer?.cancel();
    _clearTimer = null;
    _clearUnlock?.close();
    _clearUnlock = null;
  }

  /// History with [records] back in their places, newest first.
  List<DesktopNotificationRecord> _withRecords(
    List<DesktopNotificationRecord> records,
  ) => List<DesktopNotificationRecord>.unmodifiable(
    [...state.history, ...records]
      ..sort((a, b) => b.sequence.compareTo(a.sequence)),
  );

  void clearAll() {
    undoClear();
    final pending = Set<int>.of(state.pendingDismissals);
    // Kept: dismissals that failed and notifications the user can't clear.
    final failed = <int>{};
    for (final MapEntry(key: id, value: notification) in state.active.entries) {
      if (pending.contains(id)) {
        continue;
      }
      if (!notification.clearable) {
        failed.add(id);
        continue;
      }
      if (_dismiss(id)) {
        pending.add(id);
      } else {
        failed.add(id);
      }
    }

    state = state.copyWith(
      history: List<DesktopNotificationRecord>.unmodifiable(
        state.history.where(
          (record) => failed.contains(record.notification.id),
        ),
      ),
      bannerQueue: List<int>.unmodifiable(
        state.bannerQueue.where(failed.contains),
      ),
      pendingDismissals: Set<int>.unmodifiable(pending),
    );
  }

  bool invokeAction(int notificationId, String actionKey) {
    final notification = state.active[notificationId];
    if (notification == null ||
        !notification.actions.any((action) => action.key == actionKey)) {
      return false;
    }
    return _invokeOnce(
      notificationId,
      actionKey,
      () => _invokeAction(notificationId, actionKey),
    );
  }

  bool invokeDefaultAction(int notificationId) {
    final notification = state.active[notificationId];
    if (notification == null ||
        !notification.actions.any((action) => action.key == 'default')) {
      return false;
    }
    return _invokeOnce(
      notificationId,
      'default',
      () => _invokeDefaultAction(notificationId),
    );
  }

  void setDoNotDisturb(bool enabled) {
    ref.read(shellSettingsProvider.notifier).setDoNotDisturb(enabled);
  }

  void toggleDoNotDisturb() => setDoNotDisturb(!state.doNotDisturb);

  void setLockPreview(NotificationPreviewMode mode) {
    ref.read(shellSettingsProvider.notifier).setLockPreview(mode);
  }

  void _applyPolicy(ShellNotificationSettings policy) {
    final queue = policy.doNotDisturb && !state.doNotDisturb
        ? state.bannerQueue.where((id) {
            final notification = state.active[id];
            return notification != null &&
                notification.showsBanner(doNotDisturb: true);
          })
        : state.bannerQueue;
    state = state.copyWith(
      doNotDisturb: policy.doNotDisturb,
      lockPreview: policy.lockPreview,
      bannerQueue: List<int>.unmodifiable(queue),
    );
  }

  void markAllRead() {
    if (state.unreadCount == 0) {
      return;
    }
    state = state.copyWith(
      history: List<DesktopNotificationRecord>.unmodifiable(
        state.history.map((record) => record.copyWith(unread: false)),
      ),
    );
  }

  /// Stops a heads-up presentation without closing the notification or
  /// acknowledging its history entry.
  void hideBanner(int notificationId) {
    if (!state.bannerQueue.contains(notificationId)) return;
    state = state.copyWith(
      bannerQueue: List<int>.unmodifiable(
        state.bannerQueue.where((id) => id != notificationId),
      ),
    );
  }

  bool _invokeOnce(
    int notificationId,
    String actionKey,
    bool Function() invoke,
  ) {
    final invoked = _invokedActions.putIfAbsent(
      notificationId,
      () => <String>{},
    );
    if (!invoked.add(actionKey)) {
      return false;
    }
    if (invoke()) {
      return true;
    }
    invoked.remove(actionKey);
    if (invoked.isEmpty) {
      _invokedActions.remove(notificationId);
    }
    return false;
  }

  void _markDismissalPending(int notificationId) {
    final pending = Set<int>.of(state.pendingDismissals)..add(notificationId);
    state = state.copyWith(
      pendingDismissals: Set<int>.unmodifiable(pending),
      bannerQueue: List<int>.unmodifiable(
        state.bannerQueue.where((id) => id != notificationId),
      ),
    );
  }

  void _handleEvent(DesktopNotificationEvent event, int generation) {
    if (!isBuildGenerationActive(generation)) {
      return;
    }
    final result = _reducer.apply(state, event);
    final id = event.kind == DesktopNotificationEventKind.closed
        ? event.notificationId
        : event.notification!.id;
    _invokedActions.remove(id);
    if (result.evictedId case final evictedId?) {
      _invokedActions.remove(evictedId);
    }
    state = result.state;
    _logger?.call(event.toReadableString());
    if (_popsUp(event)) {
      _wakeFor(event.notification!);
      _soundFor(event.notification!);
    }
  }

  /// Whether [event] just raised a banner, rather than adding to history or
  /// updating one in silence. A toast lights and sounds nothing.
  bool _popsUp(DesktopNotificationEvent event) {
    final notification = event.notification;
    return event.kind != DesktopNotificationEventKind.closed &&
        notification != null &&
        notification.alert &&
        !notification.toast &&
        !notification.historyOnly &&
        state.bannerQueue.contains(notification.id);
  }

  /// A notification that pops up turns the screen on, when the settings
  /// ask for it, and a call or alarm that rings always does. Do not disturb
  /// keeps it dark for a call, but not for an alarm, which it lets ring.
  void _wakeFor(DesktopNotification notification) {
    if (ref.read(shellSettingsProvider).notifications.wakeScreen ||
        notification.ringingAlarm ||
        (notification.ringing && !state.doNotDisturb)) {
      _lightDisplay();
    }
  }

  /// A notification that pops up plays the user's sound and vibrates. One
  /// whose sender makes its own sound says so, as every Android app's does,
  /// and calls and alarms ring by themselves. Do not disturb silences the
  /// critical ones that still show, too.
  void _soundFor(DesktopNotification notification) {
    if (state.doNotDisturb ||
        notification.suppressSound ||
        notification.category.startsWith('call') ||
        notification.category.startsWith('alarm')) {
      return;
    }
    // A ringing phone vibrates already, and a new vibration would end that
    // one. During a call the speaker is at an ear.
    if (state.active.values.any(
      (other) => other.incomingCall || other.ringingAlarm,
    )) {
      return;
    }
    final calling = state.active.values.any((other) => other.call);
    final settings = ref.read(shellSettingsProvider);
    ref
        .read(notificationAlertServiceProvider)
        .alert(
          sound: calling
              ? NotificationSound.none
              : settings.notifications.sound,
          strength: settings.notifications.vibrate && settings.sound.vibration
              ? settings.sound.vibrationStrength
              : 0,
        );
  }
}
