import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'action_notification.dart';

final modemFailureNotificationSinkProvider =
    Provider<ModemFailureNotificationSink>((ref) {
      final sink = FreedesktopModemFailureNotificationSink();
      ref.onDispose(() => unawaited(sink.close()));
      return sink;
    });

@immutable
class ModemFailureNotification {
  const ModemFailureNotification({
    required this.summary,
    required this.body,
    required this.actionLabel,
  });

  final String summary;
  final String body;
  final String actionLabel;
}

/// The one notification that says the phone has no modem any more.
abstract interface class ModemFailureNotificationSink {
  /// Fires when the user taps the notification or its action.
  Stream<void> get opened;

  Future<void> show(ModemFailureNotification notification);

  Future<void> dismiss();

  Future<void> close();
}

/// Critical, as nobody can be reached, not even for help: its banner stays
/// until the user closes it.
class FreedesktopModemFailureNotificationSink
    extends FreedesktopActionNotification
    implements ModemFailureNotificationSink {
  FreedesktopModemFailureNotificationSink({super.bus})
    : super(
        icon: 'network-cellular-offline-symbolic',
        category: 'network.error',
        action: 'settings',
        critical: true,
      );

  @override
  Future<void> show(ModemFailureNotification notification) => send(
    summary: notification.summary,
    body: notification.body,
    actionLabel: notification.actionLabel,
  );
}
