part of 'notification_banner.dart';

/// How long a phone's banner stays, by how much there is to read: three
/// seconds and 60 ms for each character, between five seconds and ten. A
/// toast stays as long as its sender says.
Duration mobileBannerTime(
  DesktopNotification notification, {
  NotificationPreviewMode preview = NotificationPreviewMode.full,
}) {
  if (notification.toast) {
    return notification.bannerDuration ?? const Duration(seconds: 2);
  }
  var letters = 0;
  if (preview == NotificationPreviewMode.full) {
    letters = notification.summary.runes.length;
    final messages = notification.messages;
    if (messages.isEmpty) {
      letters += plainNotificationBody(notification.body).runes.length;
    }
    // The card shows the last two.
    for (final message in messages.reversed.take(2)) {
      letters += message.sender.runes.length + message.text.runes.length;
    }
  }
  return Duration(milliseconds: (3000 + 60 * letters).clamp(5000, 10000));
}

/// A single mobile heads-up card. The top inset travels with the card, so its
/// starting position is above the screen rather than clipped at the safe area.
class MobileNotificationBannerView extends StatefulWidget {
  const MobileNotificationBannerView({
    required this.notification,
    required this.onHide,
    super.key,
    this.previewMode = NotificationPreviewMode.full,
    this.interactive = true,
    this.movable = true,
    this.onDefaultAction,
    this.onAction,
  });

  final DesktopNotification? notification;
  final NotificationPreviewMode previewMode;
  final bool interactive;

  /// Whether a swipe puts the banner away.
  final bool movable;
  final ValueChanged<int> onHide;
  final bool Function(int)? onDefaultAction;
  final bool Function(int, String)? onAction;

  @override
  State<MobileNotificationBannerView> createState() =>
      _MobileNotificationBannerViewState();
}

class _MobileNotificationBannerViewState
    extends State<MobileNotificationBannerView> {
  Timer? _timeout;
  bool _ready = false;
  double _verticalDrag = 0;
  double _horizontalDrag = 0;

  @override
  void initState() {
    super.initState();
    _armTimeout();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void didUpdateWidget(covariant MobileNotificationBannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.notification;
    final next = widget.notification;
    // A quiet update keeps the banner's remaining time.
    if (previous?.id != next?.id ||
        (next != null && next.alert && !identical(previous, next))) {
      _armTimeout();
    }
  }

  void _armTimeout() {
    _timeout?.cancel();
    final notification = widget.notification;
    // A critical banner, such as a call ringing, stays until it is closed.
    if (notification == null ||
        notification.historyOnly ||
        notification.bannerDuration == null) {
      return;
    }
    final time = mobileBannerTime(notification, preview: widget.previewMode);
    _timeout = Timer(time, () {
      if (mounted) widget.onHide(notification.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final notification = widget.notification;
    final padding = MediaQuery.viewPaddingOf(context);
    final top = padding.top + ReferenceShellMetrics.statusBarHeight + 8;
    final duration =
        MediaQuery.disableAnimationsOf(context) ||
            widget.previewMode == NotificationPreviewMode.hidden
        ? Duration.zero
        : Motion.mobileNotificationBanner;
    return Align(
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.fastOutSlowIn,
        switchOutCurve: const FlippedCurve(Curves.fastOutSlowIn),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [...previous, ?current],
        ),
        // The slide repaints only its own boundary, not the overlays and
        // chrome up to the root.
        transitionBuilder: (child, animation) => RepaintBoundary(
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -1),
              end: Offset.zero,
            ).animate(animation),
            child: AnimatedBuilder(
              animation: animation,
              child: child,
              builder: (context, child) {
                final exiting = animation.status == AnimationStatus.reverse;
                // The banner takes input once it has arrived. A region that
                // followed the slide would republish the native input layout
                // on every frame of it.
                return ShellInputScope(
                  enabled:
                      animation.isCompleted &&
                      ShellInputScope.enabledOf(context),
                  child: IgnorePointer(
                    ignoring: exiting,
                    child: ExcludeSemantics(excluding: exiting, child: child),
                  ),
                );
              },
            ),
          ),
        ),
        child: !_ready || notification == null || notification.historyOnly
            ? const SizedBox.shrink()
            : Padding(
                key: ValueKey(notification.id),
                padding: EdgeInsets.fromLTRB(
                  padding.left + MobileNotificationCard.horizontalMargin,
                  top,
                  padding.right + MobileNotificationCard.horizontalMargin,
                  12,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: _card(notification),
                ),
              ),
      ),
    );
  }

  Widget _card(DesktopNotification notification) {
    // Taps on a toast reach the app below it.
    final interactive = widget.interactive && !notification.toast;
    final movable = interactive && widget.movable;
    final card = RepaintBoundary(
      child: Semantics(
        onDismiss: movable ? () => widget.onHide(notification.id) : null,
        child: GestureDetector(
          onVerticalDragStart: movable
              ? (_) {
                  _verticalDrag = 0;
                  _timeout?.cancel();
                }
              : null,
          onVerticalDragUpdate: movable
              ? (event) => _verticalDrag += event.primaryDelta ?? 0
              : null,
          onVerticalDragEnd: movable
              ? (event) {
                  if (_verticalDrag < -24 ||
                      (event.primaryVelocity ?? 0) < -300) {
                    widget.onHide(notification.id);
                  } else {
                    _armTimeout();
                  }
                }
              : null,
          onVerticalDragCancel: _armTimeout,
          onHorizontalDragStart: movable
              ? (_) {
                  _horizontalDrag = 0;
                  _timeout?.cancel();
                }
              : null,
          onHorizontalDragUpdate: movable
              ? (event) => _horizontalDrag += event.primaryDelta ?? 0
              : null,
          onHorizontalDragEnd: movable
              ? (event) {
                  // Aside, as up, only puts the banner away: a tap that
                  // slipped must not lose what it was about to open.
                  final far = MediaQuery.sizeOf(context).width * 0.3;
                  if (_horizontalDrag.abs() > far ||
                      (event.primaryVelocity ?? 0).abs() > 500) {
                    widget.onHide(notification.id);
                  } else {
                    _armTimeout();
                  }
                }
              : null,
          onHorizontalDragCancel: _armTimeout,
          child: MobileNotificationCard(
            notification: notification,
            interactive: interactive,
            announce: true,
            previewMode: widget.previewMode,
            onDefaultAction: interactive && widget.onDefaultAction != null
                ? () => widget.onDefaultAction!(notification.id)
                : null,
            onAction: interactive && widget.onAction != null
                ? (key) => widget.onAction!(notification.id, key)
                : null,
          ),
        ),
      ),
    );
    return interactive
        ? ShellInputRegion(
            debugLabel: 'Mobile notification ${notification.id}',
            child: card,
          )
        : IgnorePointer(child: card);
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }
}
