import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'action_notification.dart';

final networkSignInNotificationSinkProvider =
    Provider<NetworkSignInNotificationSink>((ref) {
      final sink = FreedesktopNetworkSignInNotificationSink();
      ref.onDispose(() => unawaited(sink.close()));
      return sink;
    });

@immutable
class NetworkSignInNotification {
  const NetworkSignInNotification({
    required this.summary,
    required this.body,
    required this.actionLabel,
  });

  final String summary;
  final String body;
  final String actionLabel;
}

/// One notification that asks the user to sign in to the network they are
/// connected to, for as long as its captive portal holds them.
abstract interface class NetworkSignInNotificationSink {
  /// Fires when the user taps the notification or its sign-in action.
  Stream<void> get signInRequests;

  /// Fires when the notification closes for any reason other than
  /// [dismiss]: the user swiped it away or cleared the list.
  Stream<void> get closedByUser;

  Future<void> show(NetworkSignInNotification notification);

  Future<void> dismiss();

  Future<void> close();
}

/// Sends the sign-in request. It stays until the portal lets the network
/// through.
class FreedesktopNetworkSignInNotificationSink
    extends FreedesktopActionNotification
    implements NetworkSignInNotificationSink {
  FreedesktopNetworkSignInNotificationSink({super.bus})
    : super(
        icon: 'network-wireless-acquiring-symbolic',
        category: 'network',
        action: 'sign-in',
      );

  @override
  Stream<void> get signInRequests => opened;

  @override
  Future<void> show(NetworkSignInNotification notification) => send(
    summary: notification.summary,
    body: notification.body,
    actionLabel: notification.actionLabel,
  );
}
