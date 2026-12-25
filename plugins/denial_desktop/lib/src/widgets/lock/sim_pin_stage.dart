part of 'lock_screen_layer.dart';

/// The lock screen's keypad for the modem's SIM PIN, which takes 4 to 8
/// digits, so the user confirms it instead of the last digit submitting.
///
/// The digits are never here: [SimPinController] keeps them and says how many
/// there are.
class _SimPinStage extends ConsumerStatefulWidget {
  const _SimPinStage({
    super.key,
    required this.reveal,
    required this.interactive,
    required this.onLater,
    this.dim = 0.42,
  });

  /// 0 hidden, 1 fully shown; already curved.
  final Animation<double> reveal;

  /// False once the stage is dismissed, while it still fades out.
  final bool interactive;
  final VoidCallback onLater;
  final double dim;

  @override
  ConsumerState<_SimPinStage> createState() => _SimPinStageState();
}

class _SimPinStageState extends ConsumerState<_SimPinStage>
    with SingleTickerProviderStateMixin, PinPadShuffle {
  final FocusNode _keys = FocusNode(debugLabel: 'sim-pin-keys');
  late final AnimationController _shake = MotionController(
    vsync: this,
    duration: Motion.scaled(_pinShakeDuration),
  );
  late final Animation<Offset> _shakeOffset = _shake.drive(
    const _PinShakeOffset(),
  );
  late final Animation<Offset> _rise = widget.reveal.drive(_pinStageRise);

  /// Dots of the PIN being checked, kept through the shake of a wrong one.
  int _sent = 0;

  /// The page as it last was, kept while it fades out.
  SimPinState _shown = const SimPinState();

  @override
  void initState() {
    super.initState();
    _focusKeys();
    // The digits live in [SimPinController] and outlast a pad that made room
    // for the emergency page. Under a new order they are typed again.
    if (ref.read(simPinProvider).filled > 0 &&
        ref.read(pinPadShuffledProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _entry.clear();
      });
    }
  }

  @override
  void didUpdateWidget(covariant _SimPinStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.interactive && !oldWidget.interactive) {
      _focusKeys();
      renewPinPad();
    }
  }

  @override
  bool get pinPadHeld {
    final sim = ref.read(simPinProvider);
    return !widget.interactive || sim.filled > 0 || sim.checking;
  }

  /// [SimPinController] drops them itself, shuffled or not.
  @override
  void dropPinPadDigits() {}

  /// The lock pane holds focus when the stage mounts, so `autofocus` would
  /// leave a hardware keyboard typing into the pane instead of the pad.
  void _focusKeys() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.interactive) _keys.requestFocus();
    });
  }

  @override
  void dispose() {
    _keys.dispose();
    _shake.dispose();
    super.dispose();
  }

  SimPinController get _entry => ref.read(simPinProvider.notifier);

  void _tick(bool taken) {
    if (taken) ref.read(hapticsServiceProvider).tick();
  }

  void _press(int digit) {
    if (!_shake.isAnimating) _tick(_entry.press(digit));
  }

  void _delete() {
    if (!_shake.isAnimating) _tick(_entry.delete());
  }

  void _clear() {
    if (!_shake.isAnimating) _tick(_entry.clear());
  }

  void _submit() {
    if (_shake.isAnimating) return;
    _sent = ref.read(simPinProvider).filled;
    _entry.submit();
  }

  void _changed(SimPinState? previous, SimPinState next) {
    if (previous != null && next.emptied != previous.emptied) renewPinPad();
    if (!(previous?.checking ?? false) ||
        next.checking ||
        next.result == SimPinResult.none) {
      return;
    }
    // No key works during the shake: time to see where the digits went.
    renewPinPad();
    _rejectPin(
      context: context,
      haptics: ref.read(hapticsServiceProvider),
      shake: _shake,
      settle: () {
        if (mounted) setState(() => _sent = 0);
      },
    );
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) => _handlePinKey(
    event,
    onDigit: _press,
    onDelete: _delete,
    onCancel: widget.onLater,
    onSubmit: _submit,
  );

  (String?, Color) _message(AppLocalizations l10n, SimPinState sim) {
    const quiet = ShellMediaColors.lightForegroundSecondary;
    const danger = ShellTelemetryColors.danger;
    if (sim.checking) return (l10n.simPinChecking, quiet);
    final retries = sim.retries;
    return switch (sim.phase) {
      SimPinPhase.starting => (l10n.simPinStarting, quiet),
      SimPinPhase.pin when sim.lastTry => (
        sim.result == SimPinResult.wrong
            ? l10n.simPinWrongLastTry
            : l10n.simPinLastTry,
        danger,
      ),
      SimPinPhase.pin when sim.result == SimPinResult.wrong => (
        retries == null
            ? l10n.simPinWrong
            : '${l10n.simPinWrong}\n${l10n.simPinRetries(retries)}',
        danger,
      ),
      SimPinPhase.pin when sim.result == SimPinResult.failed => (
        l10n.simPinNoAnswer,
        ShellTelemetryColors.warning,
      ),
      SimPinPhase.pin => (
        retries == null ? null : l10n.simPinRetries(retries),
        quiet,
      ),
      SimPinPhase.puk => (l10n.simPukRequired, danger),
      _ => (null, quiet),
    };
  }

  String _title(AppLocalizations l10n, SimPinState sim) => switch (sim.phase) {
    SimPinPhase.puk || SimPinPhase.otherLock => l10n.simLocked,
    SimPinPhase.absent => l10n.simMissing,
    SimPinPhase.unavailable => l10n.mobileUnavailable,
    _ => l10n.simPinTitle,
  };

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(simPinProvider);
    ref.listen<SimPinState>(simPinProvider, _changed);
    if (now.page) _shown = now;
    final sim = _shown;
    final l10n = context.l10n;
    final kept = sim.checking || _shake.isAnimating;
    final filled = kept ? math.max(_sent, sim.filled) : sim.filled;
    final (message, messageColor) = _message(l10n, sim);
    return _PinStageFrame(
      reveal: widget.reveal,
      interactive: widget.interactive,
      rise: _rise,
      focusNode: _keys,
      onKeyEvent: _handleKey,
      icon: Icons.sim_card_rounded,
      title: _title(l10n, sim),
      shakeOffset: _shakeOffset,
      length: sim.accepts || kept
          ? filled.clamp(SimPinController.minLength, SimPinController.maxLength)
          : 0,
      filled: filled,
      error: sim.result == SimPinResult.wrong,
      message: message,
      messageColor: messageColor,
      messageLines: 2,
      dim: widget.dim,
      enabled: sim.accepts,
      order: pinPadOrder,
      onDigit: _press,
      leading: (keySize) => sim.canSubmit
          ? _PinConfirmKey(
              size: keySize,
              label: l10n.simPinUnlock,
              onPressed: _submit,
            )
          : SizedBox.square(dimension: keySize),
      trailing: (keySize) => sim.filled == 0
          ? _PinTextKey(
              size: keySize,
              label: sim.leaving || sim.checking
                  ? l10n.fingerprintContinue
                  : sim.byHand
                  ? l10n.commonCancel
                  : l10n.simPinLater,
              onPressed: widget.onLater,
            )
          : _PinIconKey(
              size: keySize,
              icon: Icons.backspace_outlined,
              label: l10n.lockPinDelete,
              onPressed: _delete,
              onLongPress: _clear,
            ),
    );
  }
}

/// The key that sends a PIN of the user's own length: filled, so it stands
/// out from the digits as the next thing to press.
class _PinConfirmKey extends StatelessWidget {
  const _PinConfirmKey({
    required this.size,
    required this.label,
    required this.onPressed,
  });

  final double size;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = ShellTheme.of(context).accentPalette;
    return _PinKeyPress(
      size: size,
      enabled: true,
      label: label,
      onPressed: onPressed,
      builder: (context, press) => CustomPaint(
        painter: _PinKeyFillPainter(
          press: press,
          rest: accent.primary,
          pressed: Color.lerp(accent.primary, accent.onPrimary, 0.24)!,
        ),
        child: Center(
          child: Icon(
            Icons.check_rounded,
            size: size * 0.4,
            color: accent.onPrimary,
          ),
        ),
      ),
    );
  }
}

/// The SIM page over an unlocked shell: opened by hand from quick settings,
/// or first thing on a phone that starts unlocked.
class SimPinSheet extends ConsumerStatefulWidget {
  const SimPinSheet({super.key});

  @override
  ConsumerState<SimPinSheet> createState() => _SimPinSheetState();
}

class _SimPinSheetState extends ConsumerState<SimPinSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reveal = MotionController(
    vsync: this,
    duration: Motion.scaled(const Duration(milliseconds: 240)),
  )..addStatusListener(_statusChanged);
  late final Animation<double> _shown = CurvedAnimation(
    parent: _reveal,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _open = ref.read(_simPinSheetProvider);
    if (_open) _reveal.value = 1.0;
    ref.listenManual<bool>(_simPinSheetProvider, (_, open) {
      setState(() => _open = open);
      if (open) {
        _reveal.forward();
      } else {
        _reveal.reverse();
      }
    });
  }

  void _statusChanged(AnimationStatus status) {
    if (mounted && status == AnimationStatus.dismissed) setState(() {});
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(referenceShellProvider.select((s) => s.locked));
    if (locked || (!_open && _reveal.isDismissed)) {
      return const SizedBox.shrink();
    }
    // What is underneath gets no touch or key while the page is up.
    return Positioned.fill(
      child: ShellInputRegion(
        debugLabel: 'SIM PIN',
        active: _open,
        pointerPolicy: ShellPointerPolicy.fullScene,
        keyboardPolicy: ShellKeyboardPolicy.capture,
        compositorPolicy: ShellCompositorPolicy.exclusive,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}),
            _SimPinStage(
              reveal: _shown,
              interactive: _open,
              dim: 0.88,
              onLater: ref.read(simPinProvider.notifier).later,
            ),
            // The emergency page this one lies over, with a call under way.
            if (ref.watch(emergencyPageProvider.select((page) => page.aside)))
              const _EmergencyReturnBar(),
          ],
        ),
      ),
    );
  }
}

/// The sheet lies above the emergency page and the power menu that leads to
/// it, and makes room for both.
final _simPinSheetProvider = Provider<bool>(
  (ref) =>
      ref.watch(simPinProvider.select((sim) => sim.page)) &&
      !ref.watch(referenceShellProvider.select((shell) => shell.locked)) &&
      !ref.watch(emergencyPageProvider.select((page) => page.shown)) &&
      !ref.watch(mobilePowerMenuOpenProvider),
);

/// One quiet line on the lock screen about a SIM that is still locked, where
/// the operator's name will be. A tap opens the page.
class _LockSimNotice extends ConsumerWidget {
  const _LockSimNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (notice, canOpen) = ref.watch(
      simPinProvider.select((sim) => (sim.notice, sim.canOpen)),
    );
    if (notice == SimPinNotice.none) return const SizedBox.shrink();
    final l10n = context.l10n;
    final text = switch (notice) {
      SimPinNotice.unlocking => l10n.simUnlocking,
      SimPinNotice.wrong => l10n.simPinWrong,
      SimPinNotice.puk => l10n.simPukNeeded,
      _ => l10n.simLocked,
    };
    final size = MediaQuery.sizeOf(context);
    // The row of the status icons: 15 high, in a touch target of 48.
    final top = math.max(22.0, MediaQuery.paddingOf(context).top + 18.0);
    return Positioned(
      top: math.max(0.0, top - 16.5),
      left: 16,
      child: Semantics(
        button: canOpen,
        liveRegion: true,
        label: text,
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: canOpen ? ref.read(simPinProvider.notifier).open : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: 48,
                maxWidth: size.width * 0.58,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.sim_card_rounded,
                      size: 16,
                      color: context.shellColors.textPrimary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ShellText.base.copyWith(
                          color: context.shellColors.textPrimary,
                          fontSize: 14,
                          height: 1,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
