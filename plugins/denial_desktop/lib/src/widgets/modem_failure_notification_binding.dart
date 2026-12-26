import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';

import '../desktop/settings_application.dart';
import '../state/modem_failure.dart';
import '../state/reference_shell_controller.dart';

/// Says that the phone lost its modem, as nothing else would: calls, and
/// emergency calls too, fail from then on. A tap opens the mobile network in
/// Settings, which tells why; from the lock screen, once it is unlocked.
class ModemFailureNotificationBinding extends ConsumerStatefulWidget {
  const ModemFailureNotificationBinding({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ModemFailureNotificationBinding> createState() =>
      _ModemFailureNotificationBindingState();
}

class _ModemFailureNotificationBindingState
    extends ConsumerState<ModemFailureNotificationBinding> {
  late final ModemFailureNotificationSink _sink = ref.read(
    modemFailureNotificationSinkProvider,
  );
  late final ModemFailureWatch _watch = ModemFailureWatch(
    onFailed: _show,
    onBack: () => unawaited(_report(_sink.dismiss())),
  );
  StreamSubscription<void>? _opened;
  bool _openUnlocked = false;

  void _show() {
    // As the phone turns off, its modem stops.
    if (!mounted || ref.read(denialBridgeProvider).sessionEndingActive) return;
    _opened ??= _sink.opened.listen((_) => _open());
    final l10n = context.l10n;
    unawaited(
      _report(
        _sink.show(
          ModemFailureNotification(
            summary: l10n.modemFailedNotificationTitle,
            body: l10n.modemFailedNotificationBody,
            actionLabel: l10n.settingsApplicationTitle,
          ),
        ),
      ),
    );
  }

  void _open() {
    if (!mounted) return;
    if (ref.read(referenceShellProvider).lockLayerVisible) {
      _openUnlocked = true;
      return;
    }
    ConnectionSettingsPage.mobile.open(ref);
  }

  Future<void> _report(Future<void> operation) async {
    try {
      await operation;
    } on Object catch (error) {
      debugPrint('Could not update the modem notification: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(modemWordProvider, (_, word) {
      if (word.value case final word?) _watch.hear(word);
    });
    ref.listen(
      referenceShellProvider.select((state) => state.lockLayerVisible),
      (_, locked) {
        if (locked || !_openUnlocked) return;
        _openUnlocked = false;
        ConnectionSettingsPage.mobile.open(ref);
      },
    );
    return widget.child;
  }

  @override
  void dispose() {
    _watch.dispose();
    unawaited(_opened?.cancel());
    super.dispose();
  }
}
