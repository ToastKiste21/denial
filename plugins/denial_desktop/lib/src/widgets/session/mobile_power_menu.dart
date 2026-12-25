import 'dart:async';

import 'package:material_ui/material_ui.dart'
    show CircularProgressIndicator, Icons;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:denial_flutter_sdk/effects.dart';
import 'package:denial_flutter_sdk/input.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/motion.dart';
import 'package:denial_flutter_sdk/popups.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart'
    show hapticsServiceProvider;
import 'package:denial_flutter_sdk/tokens.dart';

import '../../state/emergency_call.dart';
import '../../state/mobile_power_menu_state.dart';
import '../../state/reference_shell_profile.dart';
import '../lock/lock_screen_layer.dart' show emergencyRed;

/// The phone's power menu: lock, restart Denial, restart and power off as
/// round buttons on one glass island. All but lock ask for a second tap on
/// the same button, which lights up and says so. Restarting Denial is left
/// out while locked: Denial starts unlocked.
///
/// Above them is the way to the emergency page, which dials nothing until
/// its own call button is pressed.
void showMobilePowerMenu(WidgetRef ref) {
  final controller = ref.read(sessionPowerProvider.notifier);
  // A confirmation left from a menu closed while it asked starts over.
  controller.cancelConfirmation();
  unawaited(controller.refresh());
  ref
      .read(shellPopupControllerProvider.notifier)
      .show(
        keyName: mobilePowerMenuKey,
        debugLabel: 'Mobile power menu',
        pointerPolicy: ShellPointerPolicy.fullScene,
        keyboardPolicy: ShellKeyboardPolicy.capture,
        dismissPolicy: ShellDismissPolicy.outsideTapAndEscape,
        builder: (_, handle) =>
            _MobilePowerMenu(popup: handle.id, onClose: handle.close),
      );
}

class _MobilePowerMenu extends ConsumerStatefulWidget {
  const _MobilePowerMenu({required this.popup, required this.onClose});

  final int popup;
  final VoidCallback onClose;

  @override
  ConsumerState<_MobilePowerMenu> createState() => _MobilePowerMenuState();
}

class _MobilePowerMenuState extends ConsumerState<_MobilePowerMenu> {
  static const List<SessionPowerAction> _actions = [
    SessionPowerAction.lock,
    SessionPowerAction.restartDenial,
    SessionPowerAction.reboot,
    SessionPowerAction.powerOff,
  ];

  /// Nothing to lock, and no way around the lock.
  static const List<SessionPowerAction> _lockedActions = [
    SessionPowerAction.reboot,
    SessionPowerAction.powerOff,
  ];

  static const double _radius = 40;

  late final StreamSubscription<bool> _ambient;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // A dark screen shows no menu, and none waits on it for the next light.
    _ambient = ref.read(denialBridgeProvider).ambientDisplay.listen((dark) {
      if (dark) _drop();
    });
    _lifecycle = AppLifecycleListener(onHide: _drop);
  }

  @override
  void dispose() {
    unawaited(_ambient.cancel());
    _lifecycle.dispose();
    super.dispose();
  }

  /// Gone at once: a dark screen draws no closing, and the emergency page
  /// takes the keyboard after whoever had it before the menu.
  void _drop() => ref
      .read(shellPopupControllerProvider.notifier)
      .completeClose(widget.popup);

  void _openEmergencyPage() {
    ref.read(hapticsServiceProvider).pulse();
    _drop();
    ref.read(emergencyPageProvider.notifier).open();
  }

  void _press(SessionPowerAction action) {
    final state = ref.read(sessionPowerProvider);
    final controller = ref.read(sessionPowerProvider.notifier);
    if (state.busy) return;
    ref.read(hapticsServiceProvider).pulse();
    if (state.confirmationAction == action) {
      unawaited(controller.confirm());
      return;
    }
    controller.cancelConfirmation();
    unawaited(controller.request(action));
    if (!action.requiresConfirmation) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionPowerProvider);
    final locked = ref.watch(
      shellControllerProvider.select((shell) => shell.locked),
    );
    final actions = locked ? _lockedActions : _actions;
    // The page belongs to the phone's own shell.
    final emergency =
        ref.watch(referenceShellProfileProvider) ==
        ReferenceShellProfile.mobile;
    final theme = ShellTheme.of(context);
    final l10n = context.l10n;
    final armed = state.confirmationAction;
    final note = switch (armed) {
      SessionPowerAction.restartDenial => l10n.mobilePowerTapToRestartDenial,
      SessionPowerAction.reboot => l10n.mobilePowerTapToRestart,
      SessionPowerAction.powerOff => l10n.mobilePowerTapToPowerOff,
      _ when state.error != null => l10n.powerSessionRequestError,
      _ when state.initialized && !state.snapshot.serviceAvailable =>
        l10n.powerSessionUnavailable,
      _ => null,
    };
    final radius = BorderRadius.circular(_radius);
    return SafeArea(
      minimum: const EdgeInsets.all(16),
      child: Center(
        // Taps on the island stay on it; the scrim around it closes.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: l10n.mobilePowerMenuSemantics,
            child: ShellBackdropBlur(
              separateChild: true,
              blur: theme.effectivePanelOpacity < 1.0,
              borderRadius: radius,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.panelColor(context.shellColors.panelBackground),
                  borderRadius: radius,
                  border: Border.all(color: context.shellColors.hairline),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 30, 28, 26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (emergency) ...[
                        _EmergencyEntry(onPressed: _openEmergencyPage),
                        const SizedBox(height: 26),
                      ],
                      // Four of them do not fit a narrow phone.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final (index, action) in actions.indexed) ...[
                              if (index > 0) const SizedBox(width: 22),
                              _MobilePowerButton(
                                action: action,
                                enabled:
                                    !state.busy &&
                                    state.availabilityFor(action).enabled,
                                armed: armed == action,
                                busy: state.busyAction == action,
                                onPressed: () => _press(action),
                              ),
                            ],
                          ],
                        ),
                      ),
                      AnimatedSize(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : Motion.cardSettle,
                        curve: Motion.md3EmphasizedDecelerate,
                        child: note == null
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.only(top: 20),
                                child: Text(
                                  note,
                                  textAlign: TextAlign.center,
                                  style: ShellText.base.copyWith(
                                    color: armed == null
                                        ? context.shellColors.textSecondary
                                        : context.shellColors.panelText,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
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
      ),
    );
  }
}

/// Opens the emergency page. Wider than the round buttons and always red, so
/// it is found in a hurry and not taken for one of them.
class _EmergencyEntry extends StatelessWidget {
  const _EmergencyEntry({required this.onPressed});

  final VoidCallback onPressed;

  static const Color _ink = Color(0xffffffff);

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.emergencyCall;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: DecoratedBox(
          decoration: const ShapeDecoration(
            color: emergencyRed,
            shape: StadiumBorder(),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 220, minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.sos_rounded, size: 28, color: _ink),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    maxLines: 1,
                    style: ShellText.cardTitle.copyWith(
                      color: _ink,
                      fontSize: 18,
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

class _MobilePowerButton extends StatefulWidget {
  const _MobilePowerButton({
    required this.action,
    required this.enabled,
    required this.armed,
    required this.busy,
    required this.onPressed,
  });

  final SessionPowerAction action;
  final bool enabled;

  /// Tapped once: the next tap does it.
  final bool armed;
  final bool busy;
  final VoidCallback onPressed;

  @override
  State<_MobilePowerButton> createState() => _MobilePowerButtonState();
}

class _MobilePowerButtonState extends State<_MobilePowerButton> {
  static const double _size = 76;

  bool _pressed = false;

  void _setPressed(bool pressed) {
    if (pressed != _pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.shellColors;
    final accent = ShellTheme.of(context).accentPalette;
    final l10n = context.l10n;
    final powerOff = widget.action == SessionPowerAction.powerOff;
    // Power off is red; an armed button fills with its colour.
    final (Color fill, Color foreground) = !widget.enabled
        ? (colors.tileOff, colors.textTertiary)
        : widget.armed
        ? powerOff
              ? (colors.performanceBad, const Color(0xFFFFFFFF))
              : (accent.primary, accent.onPrimary)
        : powerOff
        ? (colors.performanceBad.withValues(alpha: 0.18), colors.performanceBad)
        : (accent.container, accent.onContainer);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Motion.tile;
    final label = switch (widget.action) {
      SessionPowerAction.lock => l10n.powerActionLock,
      SessionPowerAction.restartDenial => l10n.powerActionRestartDenial,
      SessionPowerAction.reboot => l10n.powerActionRestart,
      _ => l10n.powerActionPowerOff,
    };
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled ? (_) => _setPressed(true) : null,
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: widget.enabled ? widget.onPressed : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: _pressed
                  ? 0.92
                  : widget.armed
                  ? 1.08
                  : 1.0,
              duration: duration,
              curve: Motion.md3EmphasizedDecelerate,
              child: AnimatedContainer(
                duration: duration,
                width: _size,
                height: _size,
                decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
                child: widget.busy
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: foreground,
                        ),
                      )
                    : Icon(_icon(widget.action), size: 32, color: foreground),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: ShellText.cardTitle.copyWith(
                color: widget.enabled ? colors.panelText : colors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _icon(SessionPowerAction action) => switch (action) {
    SessionPowerAction.lock => Icons.lock_rounded,
    SessionPowerAction.restartDenial => Icons.refresh_rounded,
    SessionPowerAction.reboot => Icons.restart_alt_rounded,
    _ => Icons.power_settings_new_rounded,
  };
}
