import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/popups.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/tokens.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../connectivity/mobile_connection_dialog.dart';

/// Key under `ShellSettings.plugins`: true once the user no longer wants to
/// be asked.
const desktopViewUnaskedOptionId = 'denial_desktop.desktop_view_unasked';

/// Runs [onConfirmed] once the user agrees to the desktop view, at once if
/// they said not to be asked again. Whoever taps the tile without knowing it
/// lands in a shell without the shade and its tile, so the question also
/// says how to come back.
void confirmDesktopView(WidgetRef ref, VoidCallback onConfirmed) {
  final settings = ref.read(shellSettingsProvider);
  if (settings.plugins.values[desktopViewUnaskedOptionId] == true) {
    onConfirmed();
    return;
  }
  ref
      .read(shellPopupControllerProvider.notifier)
      .show(
        keyName: 'desktop-view-question',
        debugLabel: 'Desktop view question',
        builder: (_, handle) => _DesktopViewQuestion(
          onCancel: handle.close,
          onConfirm: () {
            handle.close();
            onConfirmed();
          },
        ),
      );
}

class _DesktopViewQuestion extends ConsumerStatefulWidget {
  const _DesktopViewQuestion({required this.onCancel, required this.onConfirm});

  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  ConsumerState<_DesktopViewQuestion> createState() =>
      _DesktopViewQuestionState();
}

class _DesktopViewQuestionState extends ConsumerState<_DesktopViewQuestion> {
  bool _dontAsk = false;

  void _confirm() {
    if (_dontAsk) {
      ref
          .read(shellSettingsProvider.notifier)
          .setPluginOption(desktopViewUnaskedOptionId, true);
    }
    widget.onConfirm();
  }

  @override
  Widget build(BuildContext context) => ShadeDialogFrame(
    height: null,
    builder: (context, _) {
      final l10n = context.l10n;
      final colors = context.shellColors;
      final text = ShellText.base.copyWith(
        color: colors.panelText,
        fontSize: 17,
        height: 1.3,
      );
      return SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.quickSettingsDesktopAsk,
                  style: text.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.quickSettingsDesktopWayBack,
                style: text.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: 8),
              _step(
                Icons.schedule_rounded,
                l10n.quickSettingsDesktopWayBackClock,
                text,
              ),
              const SizedBox(height: 8),
              _step(
                Icons.smartphone_rounded,
                l10n.quickSettingsDesktopWayBackPhone,
                text,
              ),
              const SizedBox(height: 10),
              Semantics(
                checked: _dontAsk,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _dontAsk = !_dontAsk),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: _step(
                      _dontAsk
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      l10n.quickSettingsDontAskAgain,
                      text,
                      color: _dontAsk ? context.shellTheme.accent : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _QuestionButton(
                      label: l10n.commonCancel,
                      onPressed: widget.onCancel,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuestionButton(
                      label: l10n.quickSettingsTurnOn,
                      primary: true,
                      onPressed: _confirm,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _step(IconData icon, String label, TextStyle style, {Color? color}) =>
      Row(
        children: [
          Icon(icon, size: 24, color: color ?? style.color),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: style)),
        ],
      );
}

class _QuestionButton extends StatelessWidget {
  const _QuestionButton({
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final colors = context.shellColors;
    final accent = context.shellTheme.accentPalette;
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      minimumSize: const Size(0, 48),
      borderRadius: context.shellTheme.borderRadius(16),
      color: primary
          ? accent.primary
          : colors.panelText.withValues(alpha: 0.12),
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: ShellText.base.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: primary ? accent.onPrimary : colors.panelText,
          ),
        ),
      ),
    );
  }
}
