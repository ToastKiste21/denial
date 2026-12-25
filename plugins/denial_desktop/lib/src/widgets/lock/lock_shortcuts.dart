part of 'lock_screen_layer.dart';

/// The app a lock-screen corner opens, or null when it is not installed. Read
/// anew with each lock, so an app that went leaves its corner empty.
final _lockShortcutAppProvider = FutureProvider.autoDispose
    .family<DesktopApp?, String>(
      (ref, id) => ref.watch(desktopAppsRepositoryProvider).loadApplication(id),
    );

/// The camera made to run over the lock screen, or null without one: an older
/// camera opens after unlocking, as other apps do.
final _lockedCameraProvider = FutureProvider.autoDispose<DesktopApp?>(
  (ref) => ref
      .watch(desktopAppsRepositoryProvider)
      .loadUnlistedApplication(lockedCameraApp),
);

/// How far a corner's shortcut sits from the sides and the bottom.
const double _lockShortcutInset = 24.0;
const double _lockShortcutSize = 56.0;

/// What a corner takes from its side, with a gap to what lies between them.
const double _lockShortcutReach = _lockShortcutInset + _lockShortcutSize + 4;

double _lockShortcutBottom(BuildContext context) =>
    math.max(_lockShortcutInset, MediaQuery.paddingOf(context).bottom + 18.0);

/// One lower corner of the phone's lock screen: the flashlight, which works
/// while locked, as the camera does, or an app, which opens once the phone is
/// unlocked. It takes
/// a hold, so nothing in a pocket sets it off; a tap says so.
class _LockShortcut extends ConsumerWidget {
  const _LockShortcut({
    super.key,
    required this.shortcut,
    required this.onOpen,
    required this.onHint,
  });

  /// [ShellLockScreenSettings.leftShortcut] or its right one.
  final String shortcut;
  final ValueChanged<DesktopApp> onOpen;
  final ValueChanged<String> onHint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.shellColors;
    void hint() => onHint(context.l10n.lockShortcutHold);
    if (shortcut == ShellLockScreenSettings.flashlightShortcut) {
      final (available, on) = ref.watch(
        flashlightProvider.select((state) => (state.available, state.on)),
      );
      if (!available) return const SizedBox.shrink();
      return _LockShortcutButton(
        label: context.l10n.quickSettingsFlashlight,
        toggled: on,
        onHold: ref.read(flashlightProvider.notifier).toggle,
        onTap: hint,
        child: Icon(
          on ? Icons.flashlight_on_rounded : Icons.flashlight_off_rounded,
          size: 26,
          color: on ? colors.surfaceContainerHigh : colors.textPrimary,
        ),
      );
    }
    final app = ref.watch(_lockShortcutAppProvider(shortcut)).value;
    if (app == null) return const SizedBox.shrink();
    final overLock = app.id == cameraDesktopEntry
        ? ref.watch(_lockedCameraProvider).value
        : null;
    return _LockShortcutButton(
      label: app.name,
      onHold: overLock == null
          ? () => onOpen(app)
          : () => unawaited(ref.read(appLauncherProvider).launch(overLock)),
      onTap: hint,
      child: SizedBox.square(
        dimension: 34,
        child: AppIconImage(iconPath: app.iconPath),
      ),
    );
  }
}

class _LockShortcutButton extends ConsumerStatefulWidget {
  const _LockShortcutButton({
    required this.label,
    required this.onHold,
    required this.onTap,
    required this.child,
    this.toggled,
  });

  final String label;
  final VoidCallback onHold;
  final VoidCallback onTap;
  final Widget child;

  /// Whether what it switches is on; null when it opens something.
  final bool? toggled;

  @override
  ConsumerState<_LockShortcutButton> createState() =>
      _LockShortcutButtonState();
}

class _LockShortcutButtonState extends ConsumerState<_LockShortcutButton> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (pressed != _pressed) setState(() => _pressed = pressed);
  }

  void _held() {
    ref.read(hapticsServiceProvider).heavyClick();
    _press(false);
    widget.onHold();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.shellColors;
    final on = widget.toggled ?? false;
    return Semantics(
      container: true,
      button: true,
      toggled: widget.toggled,
      label: widget.label,
      onTap: widget.onHold,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPressDown: (_) => _press(true),
          onLongPressCancel: () => _press(false),
          onLongPress: _held,
          child: AnimatedScale(
            scale: _pressed ? 1.18 : 1.0,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : Duration(milliseconds: _pressed ? 450 : 160),
            curve: Curves.easeOut,
            child: Container(
              width: _lockShortcutSize,
              height: _lockShortcutSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on
                    ? colors.textPrimary
                    : colors.surfaceContainerHigh.withValues(alpha: 0.62),
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// What the corners say, above them: to hold, or to unlock first.
class _LockShortcutHint extends StatelessWidget {
  const _LockShortcutHint({required this.text});

  final String? text;

  @override
  Widget build(BuildContext context) {
    final colors = context.shellColors;
    final text = this.text;
    return Positioned(
      left: 24,
      right: 24,
      bottom: _lockShortcutBottom(context) + _lockShortcutSize + 14,
      child: IgnorePointer(
        child: Center(
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 150),
            child: text == null
                ? const SizedBox.shrink()
                : Semantics(
                    key: ValueKey<String>(text),
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: context.shellTheme.borderRadius(16),
                      ),
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: ShellText.base.copyWith(
                          color: colors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
