part of 'lock_screen_layer.dart';

/// The word on the lock screen, the SIM page and the PIN pad that opens the
/// emergency page. It dials nothing by itself.
class _EmergencyLink extends ConsumerWidget {
  const _EmergencyLink({this.icon = false});

  final bool icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = context.l10n.emergencyCall;
    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: ref.read(emergencyPageProvider.notifier).open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon) ...[
                    Icon(
                      Icons.sos_rounded,
                      size: 20,
                      color: context.shellColors.textPrimary,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    style: ShellText.base.copyWith(
                      color: icon
                          ? context.shellColors.textPrimary
                          : ShellMediaColors.lightForeground,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The emergency page over everything else, locked or not: a keypad that
/// calls emergency numbers and nothing more, then how the call goes. Nothing
/// of the phone shows on it.
class EmergencyOverlay extends ConsumerStatefulWidget {
  const EmergencyOverlay({super.key});

  @override
  ConsumerState<EmergencyOverlay> createState() => _EmergencyOverlayState();
}

class _EmergencyOverlayState extends ConsumerState<EmergencyOverlay> {
  /// The always-on picture is up: a dark screen shows none of this.
  late bool _dark;
  late final StreamSubscription<bool> _ambient;

  @override
  void initState() {
    super.initState();
    final bridge = ref.read(denialBridgeProvider);
    _dark = bridge.ambientDisplayActive;
    _ambient = bridge.ambientDisplay.listen(
      (dark) => setState(() => _dark = dark),
    );
  }

  @override
  void dispose() {
    unawaited(_ambient.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(emergencyPageProvider);
    if (!page.page || _dark) return const SizedBox.shrink();
    if (page.aside) return const _EmergencyReturnBar();
    return Positioned.fill(
      child: ShellInputRegion(
        debugLabel: 'emergency call',
        pointerPolicy: ShellPointerPolicy.fullScene,
        keyboardPolicy: ShellKeyboardPolicy.capture,
        compositorPolicy: ShellCompositorPolicy.exclusive,
        // Its own scope: what is underneath gets no key.
        child: FocusScope(
          debugLabel: 'emergency-page',
          autofocus: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: ColoredBox(
              color: ShellMediaColors.darkSurface,
              child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: page.dialler && !page.underWay
                    ? _EmergencyDialler(page: page)
                    : _EmergencyCallView(page: page),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Leads back to the call from the SIM page or the rest of the phone.
class _EmergencyReturnBar extends ConsumerWidget {
  const _EmergencyReturnBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = math.max(8.0, MediaQuery.paddingOf(context).top + 4.0);
    return Positioned(
      top: top,
      left: 0,
      right: 0,
      child: Center(
        child: ShellInputRegion(
          debugLabel: 'emergency call bar',
          child: _EmergencyButton(
            label: context.l10n.emergencyReturn,
            icon: Icons.call_rounded,
            color: emergencyRed,
            onPressed: ref.read(emergencyPageProvider.notifier).resume,
          ),
        ),
      ),
    );
  }
}

/// The red of the way to help. White on it reads at 5.9 to 1.
const Color emergencyRed = Color(0xffc62828);
const Color _emergencyGreen = Color(0xff2e7d32);
const Color _emergencyGrey = Color(0xff2a2d36);

TextStyle _emergencyText(
  double size, {
  Color color = ShellMediaColors.lightForeground,
  FontWeight weight = FontWeight.w500,
}) => ShellText.base.copyWith(
  color: color,
  fontSize: size,
  height: 1.3,
  fontWeight: weight,
);

/// Side by side on a wide, low screen; one above the other otherwise.
class _EmergencyColumns extends StatelessWidget {
  const _EmergencyColumns({required this.top, required this.bottom});

  final List<Widget> top;
  final Widget Function(double keySize) bottom;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide =
          constraints.maxWidth > constraints.maxHeight &&
          constraints.maxHeight < 700;
      final keySize = wide
          ? (constraints.maxHeight * 0.17).clamp(48.0, 84.0).toDouble()
          : math
                .min(constraints.maxWidth * 0.22, constraints.maxHeight * 0.1)
                .clamp(52.0, 92.0)
                .toDouble();
      final words = Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: top),
        ),
      );
      final keys = FittedBox(
        fit: BoxFit.scaleDown,
        child: bottom(keySize),
      );
      if (wide) {
        return Row(
          children: [
            Expanded(child: words),
            const SizedBox(width: 24),
            Flexible(child: Center(child: keys)),
          ],
        );
      }
      return Column(
        children: [
          Expanded(child: words),
          const SizedBox(height: 12),
          keys,
        ],
      );
    },
  );
}

class _EmergencyDialler extends ConsumerStatefulWidget {
  const _EmergencyDialler({required this.page});

  final EmergencyPageState page;

  @override
  ConsumerState<_EmergencyDialler> createState() => _EmergencyDiallerState();
}

class _EmergencyDiallerState extends ConsumerState<_EmergencyDialler> {
  final FocusNode _keys = FocusNode(debugLabel: 'emergency-keys');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keys.requestFocus();
    });
  }

  @override
  void dispose() {
    _keys.dispose();
    super.dispose();
  }

  EmergencyPageController get _page =>
      ref.read(emergencyPageProvider.notifier);

  void _tick(bool taken) {
    if (taken) ref.read(hapticsServiceProvider).tick();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final page = widget.page;
    final numbers = page.numbers;
    return Focus(
      focusNode: _keys,
      onKeyEvent: (node, event) => _handlePinKey(
        event,
        onDigit: (digit) => _tick(_page.press(digit)),
        onDelete: () => _tick(_page.delete()),
        onCancel: _page.close,
        onSubmit: _page.call,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: _EmergencyColumns(
              top: [
                Text(l10n.emergencyCall, style: _emergencyText(24)),
                const SizedBox(height: 18),
                SizedBox(
                  height: 60,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: page.digits.isEmpty
                        ? Text(
                            l10n.emergencyDialHint,
                            style: _emergencyText(
                              18,
                              color: ShellMediaColors.lightForegroundSecondary,
                            ),
                          )
                        : Semantics(
                            liveRegion: true,
                            child: Text(
                              page.digits,
                              key: const ValueKey<String>('emergency-digits'),
                              style: _emergencyText(
                                48,
                                weight: FontWeight.w300,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                if (page.ordinary)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.emergencyOnlyNumbers(numbers.join(', ')),
                      textAlign: TextAlign.center,
                      style: _emergencyText(
                        17,
                        color: ShellTelemetryColors.warning,
                      ),
                    ),
                  )
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      // The two that people know here. A tap writes the
                      // number, the call button calls it.
                      if (numbers.contains('112'))
                        _EmergencyNumber(
                          number: '112',
                          who: l10n.emergencyFire,
                          onPressed: () => _page.fill('112'),
                        ),
                      if (numbers.contains('110'))
                        _EmergencyNumber(
                          number: '110',
                          who: l10n.emergencyPolice,
                          onPressed: () => _page.fill('110'),
                        ),
                    ],
                  ),
                const SizedBox(height: 18),
                const _EmergencyUntested(),
              ],
              bottom: (keySize) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PinPad(
                    keySize: keySize,
                    reveal: kAlwaysCompleteAnimation,
                    glass: false,
                    enabled: true,
                    // No `order`: a number for help is dialled by habit, so
                    // these digits never shuffle, whatever the setting says.
                    onDigit: (digit) => _tick(_page.press(digit)),
                    leading: SizedBox.square(dimension: keySize),
                    trailing: page.digits.isEmpty
                        ? SizedBox.square(dimension: keySize)
                        : _PinIconKey(
                            size: keySize,
                            icon: Icons.backspace_outlined,
                            label: l10n.lockPinDelete,
                            onPressed: () => _tick(_page.delete()),
                            onLongPress: () => _tick(_page.clear()),
                          ),
                  ),
                  SizedBox(height: keySize * 0.24),
                  _EmergencyButton(
                    label: l10n.emergencyDialButton,
                    icon: Icons.call_rounded,
                    color: _emergencyGreen,
                    width: keySize * 3.6,
                    onPressed: page.digits.isEmpty ? null : _page.call,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: _EmergencyIcon(
              icon: Icons.close_rounded,
              label: l10n.emergencyClose,
              onPressed: _page.close,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmergencyUntested extends ConsumerWidget {
  const _EmergencyUntested();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(emergencyCallsTestedProvider)) {
      return const SizedBox.shrink();
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Text(
        context.l10n.emergencyUntested,
        key: const ValueKey<String>('emergency-untested'),
        textAlign: TextAlign.center,
        style: _emergencyText(15, color: ShellTelemetryColors.warning),
      ),
    );
  }
}

/// How the call goes, in dmail's own words for it.
class _EmergencyCallView extends ConsumerWidget {
  const _EmergencyCallView({required this.page});

  final EmergencyPageState page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(emergencyPageProvider.notifier);
    final call = page.call;
    final locked = ref.watch(
      referenceShellProvider.select((state) => state.locked),
    );
    final pinAsked = ref.watch(
      simPinProvider.select((sim) => sim.phase == SimPinPhase.pin),
    );
    final number = call.phase.underWay || page.digits.isEmpty
        ? call.number
        : page.digits;

    // Before a second call that rings: turning that one away could end this.
    final talk = page.talking && !page.underWay ? call.answered : null;
    if (talk != null) {
      return Stack(
        children: [
          Positioned.fill(
            child: _EmergencyColumns(
              top: [
                Text(
                  l10n.emergencyConnected,
                  key: const ValueKey<String>('emergency-title'),
                  style: _emergencyText(28, weight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Text(talk.number, style: _emergencyText(22)),
              ],
              bottom: (keySize) => _buttons(keySize, [
                _speakerButton(context, keySize, controller),
                _HoldToEnd(
                  label: l10n.emergencyHoldToEnd,
                  width: keySize * 3.6,
                  onHeld: controller.end,
                ),
              ]),
            ),
          ),
          if (!locked) _phoneButton(context, controller),
        ],
      );
    }

    final incoming = call.incoming;
    if (incoming != null && !call.phase.underWay) {
      return _EmergencyColumns(
        top: [
          Text(l10n.emergencyCallback, style: _emergencyText(28)),
          const SizedBox(height: 10),
          Text(incoming.number, style: _emergencyText(22)),
        ],
        bottom: (keySize) => _buttons(keySize, [
          _EmergencyButton(
            label: l10n.emergencyAnswer,
            icon: Icons.call_rounded,
            color: _emergencyGreen,
            width: keySize * 3.6,
            onPressed: controller.answer,
          ),
          _EmergencyButton(
            label: l10n.emergencyDecline,
            icon: Icons.call_end_rounded,
            color: emergencyRed,
            width: keySize * 3.6,
            onPressed: controller.decline,
          ),
        ]),
      );
    }

    // Nobody to ask: said at once, and what to do instead.
    final lost = switch (page.trouble) {
      _ when page.asking => null,
      EmergencyTrouble.off => l10n.emergencyModemOff,
      EmergencyTrouble.blocked => l10n.emergencyModemBlocked,
      EmergencyTrouble.failed => l10n.emergencyModemFailed,
      EmergencyTrouble.unsupported => '',
      _ => switch ((call.phase, call.reason)) {
        (EmergencyCallPhase.failed, EmergencyCallReason.noModem) =>
          l10n.emergencyModemFailed,
        _ => null,
      },
    };
    // Just asked for: what the last call came to does not count any more.
    final failed =
        lost != null ||
        (call.phase == EmergencyCallPhase.failed && !page.asking);
    final waiting = page.trouble == EmergencyTrouble.starting;
    final over =
        call.phase == EmergencyCallPhase.ended && !waiting && !page.asking;

    final title = lost != null
        ? l10n.emergencyNoModem
        : waiting
        ? number
        : failed
        ? l10n.emergencyFailed
        : over
        ? (call.connected != 0 ? l10n.emergencyEnded : l10n.emergencyCancelled)
        : number;
    final state = waiting
        ? l10n.emergencyWaitingModem
        : switch (call.phase) {
            EmergencyCallPhase.preparing => l10n.emergencyPreparing,
            EmergencyCallPhase.dialing => l10n.emergencyDialing,
            EmergencyCallPhase.ringing => l10n.emergencyRinging,
            EmergencyCallPhase.connected => l10n.emergencyConnected,
            EmergencyCallPhase.again => l10n.emergencyAgain,
            _ => page.asking ? l10n.emergencyDialing : null,
          };
    final underWay = page.underWay;
    final trying = underWay && call.phase != EmergencyCallPhase.connected;
    final simLocked =
        call.reason == EmergencyCallReason.simLocked && (trying || failed);
    final muted = call.phase.underWay && !waiting && !call.rehearsal;

    return Stack(
      children: [
        Positioned.fill(
          child: _EmergencyColumns(
            top: [
              if (call.rehearsal && !waiting && lost == null) ...[
                _EmergencyNote(
                  l10n.emergencyRehearsal,
                  color: ShellTelemetryColors.nominal,
                ),
                const SizedBox(height: 14),
              ],
              Text(
                title,
                key: const ValueKey<String>('emergency-title'),
                textAlign: TextAlign.center,
                style: _emergencyText(
                  underWay ? 44 : 28,
                  weight: underWay ? FontWeight.w300 : FontWeight.w600,
                ),
              ),
              if (state != null) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Text(
                      state,
                      key: const ValueKey<String>('emergency-state'),
                      textAlign: TextAlign.center,
                      style: _emergencyText(20),
                    ),
                  ),
                ),
              ],
              if (call.phase == EmergencyCallPhase.connected)
                _EmergencyClock(since: call.connected),
              if (trying && !waiting && call.attempt > 1) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.emergencyAttempt(call.attempt),
                  style: _emergencyText(
                    16,
                    color: ShellMediaColors.lightForegroundSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (failed && !waiting) ...[
                _EmergencyNote(l10n.emergencyOtherPhone, strong: true),
                if (lost != null && lost.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _EmergencyNote(lost),
                ],
              ],
              if (simLocked) ...[
                const SizedBox(height: 10),
                _EmergencyNote(l10n.emergencySimLocked),
              ],
              if (call.reason == EmergencyCallReason.noSim &&
                  (trying || failed) &&
                  lost == null) ...[
                const SizedBox(height: 10),
                _EmergencyNote(l10n.emergencyNoSim),
              ],
              if (muted && call.sound == EmergencyCallSound.none)
                _EmergencyNote(l10n.emergencyNoSound, strong: true)
              else if (muted && call.sound == EmergencyCallSound.unproven)
                _EmergencyNote(l10n.emergencySoundUnproven),
              if (over && !failed && call.connected != 0)
                _EmergencyNote(
                  pinAsked
                      ? l10n.emergencyNoCallback
                      : l10n.emergencyStayReachable,
                ),
              if (trying || (failed && lost == null)) ...[
                const SizedBox(height: 14),
                const _EmergencyUntested(),
              ],
            ],
            bottom: (keySize) => _buttons(keySize, [
              if ((simLocked || (over && call.connected != 0)) &&
                  pinAsked &&
                  !waiting)
                _EmergencyButton(
                  label: l10n.simPinTitle,
                  icon: Icons.sim_card_rounded,
                  color: _emergencyGrey,
                  width: keySize * 3.6,
                  onPressed: controller.enterSimPin,
                ),
              if (underWay && !waiting)
                _speakerButton(context, keySize, controller),
              if (underWay)
                _HoldToEnd(
                  label: l10n.emergencyHoldToEnd,
                  width: keySize * 3.6,
                  onHeld: controller.end,
                )
              else ...[
                _EmergencyButton(
                  label: over ? l10n.emergencyCallAgain : l10n.emergencyTryAgain,
                  icon: Icons.call_rounded,
                  color: _emergencyGreen,
                  width: keySize * 3.6,
                  onPressed: call.rehearsal ? controller.again : controller.redial,
                ),
                _EmergencyButton(
                  label: l10n.emergencyClose,
                  icon: Icons.close_rounded,
                  color: _emergencyGrey,
                  width: keySize * 3.6,
                  onPressed: controller.close,
                ),
              ],
            ]),
          ),
        ),
        if (underWay && !locked && !waiting) _phoneButton(context, controller),
      ],
    );
  }

  Widget _speakerButton(
    BuildContext context,
    double keySize,
    EmergencyPageController controller,
  ) => _EmergencyButton(
    label: context.l10n.emergencySpeaker,
    icon: Icons.volume_up_rounded,
    color: page.speaker ? ShellMediaColors.lightForeground : _emergencyGrey,
    ink: page.speaker
        ? ShellMediaColors.darkSurface
        : ShellMediaColors.lightForeground,
    selected: page.speaker,
    width: keySize * 3.6,
    onPressed: controller.toggleSpeaker,
  );

  static Widget _phoneButton(
    BuildContext context,
    EmergencyPageController controller,
  ) => Positioned(
    top: 0,
    right: 0,
    child: _EmergencyIcon(
      icon: Icons.keyboard_arrow_up_rounded,
      label: context.l10n.emergencyUsePhone,
      onPressed: controller.stepAside,
    ),
  );

  static Widget _buttons(double keySize, List<Widget> buttons) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (index, button) in buttons.indexed) ...[
        if (index > 0) SizedBox(height: keySize * 0.2),
        button,
      ],
    ],
  );
}

class _EmergencyNote extends StatelessWidget {
  const _EmergencyNote(
    this.text, {
    this.strong = false,
    this.color = ShellTelemetryColors.warning,
  });

  final String text;
  final bool strong;
  final Color color;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 460),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: strong
          ? _emergencyText(22, weight: FontWeight.w700)
          : _emergencyText(17, color: color),
    ),
  );
}

/// The time since the call connected.
class _EmergencyClock extends StatefulWidget {
  const _EmergencyClock({required this.since});

  final int since;

  @override
  State<_EmergencyClock> createState() => _EmergencyClockState();
}

class _EmergencyClockState extends State<_EmergencyClock> {
  late final Timer _second = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _second;
  }

  @override
  void dispose() {
    _second.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final seconds = math.max(0, now - widget.since);
    String two(int value) => value.toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        '${two(seconds ~/ 60)}:${two(seconds % 60)}',
        style: _emergencyText(
          20,
          color: ShellMediaColors.lightForegroundSecondary,
        ),
      ),
    );
  }
}

class _EmergencyNumber extends StatelessWidget {
  const _EmergencyNumber({
    required this.number,
    required this.who,
    required this.onPressed,
  });

  final String number;
  final String who;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$number, $who',
    onTap: onPressed,
    child: ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _emergencyGrey,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(number, style: _emergencyText(22, weight: FontWeight.w700)),
                const SizedBox(width: 10),
                Text(who, style: _emergencyText(16)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _EmergencyIcon extends StatelessWidget {
  const _EmergencyIcon({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    onTap: onPressed,
    child: ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: SizedBox.square(
          dimension: 56,
          child: Icon(icon, size: 28, color: ShellMediaColors.lightForeground),
        ),
      ),
    ),
  );
}

class _EmergencyButton extends StatelessWidget {
  const _EmergencyButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.ink = ShellMediaColors.contrastLight,
    this.width,
    this.selected,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color ink;
  final double? width;
  final bool? selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      toggled: selected,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: _EmergencyPill(
              label: label,
              icon: icon,
              color: color,
              ink: ink,
              width: width,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmergencyPill extends StatelessWidget {
  const _EmergencyPill({
    required this.label,
    required this.icon,
    required this.color,
    this.ink = ShellMediaColors.contrastLight,
    this.width,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color ink;
  final double? width;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(32),
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: 60, minWidth: width ?? 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 26, color: ink),
            const SizedBox(width: 12),
            Text(
              label,
              style: _emergencyText(19, color: ink, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Hangs up after a second of holding. At the ear the screen stays lit on a
/// phone without a proximity sensor, and a cheek would end the call.
class _HoldToEnd extends StatefulWidget {
  const _HoldToEnd({
    required this.label,
    required this.onHeld,
    required this.width,
  });

  final String label;
  final double width;
  final VoidCallback onHeld;

  /// How long to hold.
  static const Duration time = Duration(seconds: 1);

  @override
  State<_HoldToEnd> createState() => _HoldToEndState();
}

class _HoldToEndState extends State<_HoldToEnd>
    with SingleTickerProviderStateMixin {
  // Not scaled with the shell's animation speed: this is a time to hold.
  late final AnimationController _held = AnimationController(
    vsync: this,
    duration: _HoldToEnd.time,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onHeld();
    });

  @override
  void dispose() {
    _held.dispose();
    super.dispose();
  }

  void _release() {
    if (mounted && _held.status != AnimationStatus.completed) _held.value = 0;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    onTap: widget.onHeld,
    child: ExcludeSemantics(
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _held.forward(from: 0),
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: AnimatedBuilder(
          animation: _held,
          builder: (context, _) => _EmergencyPill(
            label: widget.label,
            icon: Icons.call_end_rounded,
            color: Color.lerp(
              emergencyRed,
              ShellTelemetryColors.danger,
              _held.value,
            )!,
            width: widget.width,
          ),
        ),
      ),
    ),
  );
}
