import 'package:denial_desktop/src/state/reference_shell_controller.dart';
import 'package:denial_desktop/src/state/reference_shell_metrics.dart';

import 'dart:async';

import 'package:flutter/gestures.dart'
    show
        GestureDisposition,
        HorizontalDragGestureRecognizer,
        PointerEvent,
        PointerUpEvent,
        TapGestureRecognizer;
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:denial_flutter_sdk/controls.dart'
    show TrimmedEllipsisSpan, TrimmedEllipsisText;
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/input.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart'
    show MprisPlaybackState, mediaPlayerServiceProvider, mediaPlayersProvider;
import 'package:denial_flutter_sdk/surfaces.dart' show ShellScaleViewport;
import 'package:denial_flutter_sdk/glass_configuration.dart';
import 'package:denial_flutter_sdk/motion.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/tokens.dart';

import 'mobile_ui_metrics.dart';
import 'notification_media.dart';
import 'notification_open.dart';

export 'notification_open.dart'
    show openLockNotification, openMediaPlayer, openNotification;

import 'package:denial_flutter_sdk/effects.dart';
import 'package:denial_flutter_sdk/rendering.dart'
    show BackdropSample, FadeSnapshot, WindowBackdropCache, WindowBackdropSlice;

import 'shade/shade_backdrop_scene.dart';
import '../state/notification_groups.dart'
    show lockCallKey, lockNotificationOpenProvider;
import '../state/phone_desk.dart';

part 'notification_card.dart';
part 'notification_reveal.dart';
part 'notification_card_controls.dart';
part 'notification_transition.dart';
part 'mobile_notification_banner.dart';
part 'mobile_notification_card.dart';
part 'mobile_media_card.dart';

/// The banner of a call that rings on a locked phone. [NotificationBannerLayer]
/// lies behind the lock screen with the rest of the shell, so the lock screen
/// has this one of its own.
///
/// Nothing happens to a locked phone's notifications. The banner takes a tap
/// all the same: the lock screen asks for the finger or the PIN, and what was
/// tapped follows once the phone is unlocked.
class LockCallBanner extends ConsumerWidget {
  const LockCallBanner({required this.visible, super.key});

  final bool visible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(desktopNotificationsProvider);
    final first = notifications.lockedBannerNotifications.firstOrNull;
    final previewMode =
        first?.lockPreview(notifications.lockPreview) ??
        notifications.lockPreview;
    final call =
        visible &&
            previewMode != NotificationPreviewMode.hidden &&
            first != null &&
            first.incomingCall
        ? first
        : null;

    bool afterUnlock(int id, [String? key]) {
      final action = call?.actions
          .where((action) => action.key == key)
          .firstOrNull;
      if (call?.id != id || (key != null && action == null)) return false;
      ref
          .read(lockNotificationOpenProvider.notifier)
          .request(lockCallKey(id, action));
      return true;
    }

    return MobileNotificationBannerView(
      notification: call,
      previewMode: previewMode,
      movable: false,
      onHide: ref.read(desktopNotificationsProvider.notifier).hideBanner,
      onDefaultAction: afterUnlock,
      onAction: afterUnlock,
    );
  }
}

class NotificationBannerLayer extends ConsumerWidget {
  const NotificationBannerLayer({super.key, this.mobile = false});

  final bool mobile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!showsTransientOverlay(context, ref)) return const SizedBox.shrink();
    final notificationState = ref.watch(desktopNotificationsProvider);
    final locked = ref.watch(
      referenceShellProvider.select((state) => state.lockLayerVisible),
    );
    final previewMode = locked
        ? notificationState.lockPreview
        : NotificationPreviewMode.full;
    final notifications =
        locked && previewMode == NotificationPreviewMode.hidden
        ? const <DesktopNotification>[]
        : locked
        ? notificationState.lockedBannerNotifications
        : notificationState.bannerNotifications;
    final controller = ref.read(desktopNotificationsProvider.notifier);
    if (mobile) {
      final shadeVisible = ref.watch(
        referenceShellProvider.select((state) => state.quickSettingsEngaged),
      );
      return MobileNotificationBannerView(
        notification: shadeVisible || notifications.isEmpty
            ? null
            : notifications.first,
        previewMode: locked && notifications.isNotEmpty
            ? notifications.first.lockPreview(previewMode)
            : previewMode,
        interactive: !locked,
        onHide: controller.hideBanner,
        onDefaultAction: (id) => openNotification(ref, id),
        onAction: controller.invokeAction,
      );
    }
    final placement = ref.watch(
      shellSettingsProvider.select(
        (settings) => settings.overlays.notifications,
      ),
    );
    final part = ShellPart.of(context);
    final mainOutput = ref.watch(
      sceneDisplayLayoutProvider(part).select((layout) => layout?.mainOutput),
    );
    final shellScale = ref.watch(
      sceneDisplayLayoutProvider(part).select(
        (layout) => mainOutput == null
            ? 1.0
            : layout?.shellScaleOf(mainOutput.monitorId) ?? 1.0,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvas = Offset.zero & constraints.biggest;
        final output = mainOutput?.logicalRect.intersect(canvas) ?? canvas;
        // Laid out in the shell's own units, drawn that many times as large.
        final rect = shellScale == 1.0
            ? placement.resolve(output)
            : placement.resolve(Offset.zero & output.size / shellScale);
        if (rect.isEmpty) {
          return const SizedBox.shrink();
        }
        final localRect = shellScale == 1.0
            ? rect.shift(-output.topLeft)
            : rect;
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fromRect(
              rect: output,
              child: ClipRect(
                child: ShellScaleViewport(
                  scale: shellScale,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fromRect(
                        rect: localRect,
                        child: Align(
                          alignment: placement.anchor.alignment,
                          child: SizedBox(
                            width: rect.width,
                            child: NotificationBannerView(
                              notifications: notifications,
                              previewMode: previewMode,
                              locked: locked,
                              interactive: !locked,
                              entryOffset: _notificationEntryOffset(
                                placement.anchor,
                              ),
                              onHide: controller.hideBanner,
                              onDismiss: controller.dismiss,
                              onDefaultAction: (id) =>
                                  openNotification(ref, id),
                              onAction: controller.invokeAction,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class NotificationBannerView extends StatefulWidget {
  const NotificationBannerView({
    required this.notifications,
    super.key,
    this.previewMode = NotificationPreviewMode.full,
    this.locked = false,
    this.interactive = true,
    this.entryOffset = const Offset(0, -1),
    this.onHide,
    this.onDismiss,
    this.onDefaultAction,
    this.onAction,
  });

  final List<DesktopNotification> notifications;
  final NotificationPreviewMode previewMode;

  /// Whether a locked screen shows them, which keeps the sensitive ones.
  final bool locked;
  final bool interactive;
  final Offset entryOffset;

  /// Ends a banner whose time is up; the notification stays in history.
  final ValueChanged<int>? onHide;
  final bool Function(int notificationId)? onDismiss;
  final bool Function(int notificationId)? onDefaultAction;
  final bool Function(int notificationId, String actionKey)? onAction;

  @override
  State<NotificationBannerView> createState() => _NotificationBannerViewState();
}

class _NotificationBannerViewState extends State<NotificationBannerView> {
  static const int _maxPresentedNotifications =
      DesktopNotificationsState.maxVisibleBanners * 2;

  final Map<int, Timer> _removalTimers = <int, Timer>{};
  final Map<int, Timer> _hideTimers = <int, Timer>{};
  late final List<_PresentedNotification> _displayed;
  int _nextExitSequence = 1;

  @override
  void initState() {
    super.initState();
    _displayed = widget.notifications
        .take(DesktopNotificationsState.maxVisibleBanners)
        .map(_PresentedNotification.visible)
        .toList(growable: true);
    for (final entry in _displayed) {
      _armHide(entry.notification);
    }
  }

  @override
  void didUpdateWidget(covariant NotificationBannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _synchronizeNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Motion.notificationBanner;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in _displayed)
          _NotificationTransition(
            key: ValueKey<int>(entry.notification.id),
            duration: duration,
            notification: entry.notification,
            visible: entry.visible,
            entryOffset: widget.entryOffset,
            previewMode: widget.locked
                ? entry.notification.lockPreview(widget.previewMode)
                : widget.previewMode,
            interactive: widget.interactive && !entry.notification.toast,
            onDismiss: widget.onDismiss,
            onDefaultAction: widget.onDefaultAction,
            onAction: widget.onAction,
          ),
      ],
    );
  }

  void _synchronizeNotifications() {
    final incoming = widget.notifications
        .take(DesktopNotificationsState.maxVisibleBanners)
        .toList(growable: false);
    final incomingIds = incoming.map((notification) => notification.id).toSet();
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Motion.notificationBanner;

    for (final entry in _displayed) {
      final id = entry.notification.id;
      if (incomingIds.contains(id) || !entry.visible) {
        continue;
      }
      entry.visible = false;
      entry.exitSequence = _nextExitSequence++;
      _hideTimers.remove(id)?.cancel();
      _removalTimers[id]?.cancel();
      _removalTimers[id] = Timer(duration, () => _removeAfterExit(id));
    }

    for (final notification in incoming) {
      final index = _displayed.indexWhere(
        (entry) => entry.notification.id == notification.id,
      );
      if (index < 0) {
        _displayed.add(_PresentedNotification.visible(notification));
        _armHide(notification);
        continue;
      }
      final entry = _displayed[index];
      // A banner shown again, or an update that alerts, gets its full time.
      if (!entry.visible ||
          (notification.alert &&
              !identical(entry.notification, notification))) {
        _armHide(notification);
      }
      entry
        ..notification = notification
        ..visible = true
        ..exitSequence = null;
      _removalTimers.remove(notification.id)?.cancel();
    }

    _displayed.sort((left, right) {
      final leftIndex = incoming.indexWhere(
        (notification) => notification.id == left.notification.id,
      );
      final rightIndex = incoming.indexWhere(
        (notification) => notification.id == right.notification.id,
      );
      if (leftIndex >= 0 || rightIndex >= 0) {
        if (leftIndex < 0) {
          return 1;
        }
        if (rightIndex < 0) {
          return -1;
        }
        return leftIndex.compareTo(rightIndex);
      }
      return (right.exitSequence ?? 0).compareTo(left.exitSequence ?? 0);
    });

    if (_displayed.length > _maxPresentedNotifications) {
      final removed = _displayed.sublist(_maxPresentedNotifications);
      _displayed.removeRange(_maxPresentedNotifications, _displayed.length);
      for (final entry in removed) {
        _removalTimers.remove(entry.notification.id)?.cancel();
      }
    }
  }

  void _armHide(DesktopNotification notification) {
    final id = notification.id;
    _hideTimers.remove(id)?.cancel();
    final duration = notification.bannerDuration;
    if (duration == null) return;
    _hideTimers[id] = Timer(duration, () {
      _hideTimers.remove(id);
      if (mounted) widget.onHide?.call(id);
    });
  }

  void _removeAfterExit(int notificationId) {
    _removalTimers.remove(notificationId);
    if (!mounted ||
        widget.notifications.any(
          (notification) => notification.id == notificationId,
        )) {
      return;
    }
    setState(() {
      _displayed.removeWhere(
        (entry) => entry.notification.id == notificationId,
      );
    });
  }

  @override
  void dispose() {
    for (final timer in [..._removalTimers.values, ..._hideTimers.values]) {
      timer.cancel();
    }
    super.dispose();
  }
}
