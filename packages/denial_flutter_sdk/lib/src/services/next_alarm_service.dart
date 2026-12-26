import 'dart:async';
import 'dart:convert';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/system_status.dart';

/// When the clock app's next alarm rings, or null.
final nextAlarmProvider = StreamProvider<DateTime?>((ref) {
  final service = NextAlarmService();
  ref.onDispose(() => unawaited(service.dispose()));
  return service.watch();
});

/// The next alarm while it is less than a day away.
final upcomingAlarmProvider = Provider<DateTime?>((ref) {
  final alarm = ref.watch(nextAlarmProvider).value;
  if (alarm == null) return null;
  final now = ref.watch(clockProvider).value ?? DateTime.now();
  final left = alarm.difference(now);
  return left > Duration.zero && left <= const Duration(days: 1) ? alarm : null;
});

/// Follows `org.denialwm.Clock1`, the service that rings the clock app's
/// alarms. It is never started from here, and only the time is read.
class NextAlarmService {
  NextAlarmService({DBusClient? client})
    : _client = client ?? (kReleaseMode ? DBusClient.session() : null);

  static const String _name = 'org.denialwm.Clock1';
  static final DBusObjectPath _path = DBusObjectPath('/org/denialwm/Clock1');
  static const Duration _timeout = Duration(seconds: 5);

  final DBusClient? _client;
  final _alarms = StreamController<DateTime?>();
  final List<StreamSubscription<Object?>> _subscriptions = [];

  /// Counts what the service said, so an answer that was overtaken is not
  /// taken for the latest.
  int _said = 0;

  Stream<DateTime?> watch() {
    final client = _client;
    if (client != null && _subscriptions.isEmpty) {
      _subscriptions
        ..add(
          DBusSignalStream(
            client,
            sender: _name,
            interface: _name,
            name: 'StateChanged',
            path: _path,
          ).listen((signal) {
            _say(signal.values.firstOrNull);
          }, onError: (_) {}),
        )
        ..add(
          client.nameOwnerChanged.where((event) => event.name == _name).listen((
            event,
          ) {
            if (event.newOwner == null) {
              _say(null);
            } else {
              unawaited(_read(client));
            }
          }, onError: (_) {}),
        );
      unawaited(_read(client));
    }
    return _alarms.stream;
  }

  Future<void> _read(DBusClient client) async {
    final said = _said;
    DBusValue? answer;
    try {
      final reply = await DBusRemoteObject(client, name: _name, path: _path)
          .callMethod(
            _name,
            'GetState',
            [],
            replySignature: DBusSignature('s'),
            noAutoStart: true,
          )
          .timeout(_timeout);
      answer = reply.returnValues.single;
    } on Object {
      // No clock, no alarm.
    }
    if (said == _said) _say(answer);
  }

  void _say(DBusValue? state) {
    _said++;
    if (_alarms.isClosed) return;
    _alarms.add(state is DBusString ? nextAlarmOf(state.value) : null);
  }

  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    unawaited(_alarms.close());
    await _client?.close();
  }
}

/// The next alarm in the clock service's state, seconds since the epoch with
/// 0 for none.
DateTime? nextAlarmOf(String state) {
  try {
    if (jsonDecode(state) case {'next_alarm_epoch': final int at} when at > 0) {
      return DateTime.fromMillisecondsSinceEpoch(at * 1000);
    }
  } on FormatException {
    // Another version's state says nothing.
  }
  return null;
}
