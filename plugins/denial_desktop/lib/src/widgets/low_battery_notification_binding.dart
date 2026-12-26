import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_sdk/system.dart';
import 'package:denial_flutter_sdk/system_services.dart';

import '../state/low_battery_notifications.dart';

import 'package:denial_flutter_sdk/state.dart';

/// Keeps low-battery alerts active for the lifetime of the shell scene.
class LowBatteryNotificationBinding extends ConsumerStatefulWidget {
  const LowBatteryNotificationBinding({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LowBatteryNotificationBinding> createState() =>
      _LowBatteryNotificationBindingState();
}

class _LowBatteryNotificationBindingState
    extends ConsumerState<LowBatteryNotificationBinding> {
  late final LowBatteryNotificationCoordinator _coordinator;

  @override
  void initState() {
    super.initState();
    _coordinator = LowBatteryNotificationCoordinator(
      ref.read(batteryNotificationSinkProvider),
      nextAlarm: () => ref.read(nextAlarmProvider.future),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Kept, so the alarm's time is known by the time it is asked for.
    ref.listen(nextAlarmProvider, (_, _) {});
    ref.listen<BatteryStatus>(batteryProvider, (_, status) {
      final l10n = context.l10n;
      unawaited(
        _reportFailure(
          _coordinator.update(
            status,
            copy: LowBatteryNotificationCopy(
              lowTitle: l10n.batteryLowNotificationTitle,
              criticalTitle: l10n.batteryCriticalNotificationTitle,
              body: l10n.batteryLowNotificationBody,
              lastBody: l10n.batteryLastNotificationBody,
              alarm: (alarm) => l10n.batteryAlarmNotificationBody(
                localizedTime(context, alarm),
              ),
            ),
          ),
        ),
      );
    });
    return widget.child;
  }

  Future<void> _reportFailure(Future<void> operation) async {
    try {
      await operation;
    } on Object catch (error) {
      debugPrint('Could not publish low-battery notification: $error');
    }
  }
}
