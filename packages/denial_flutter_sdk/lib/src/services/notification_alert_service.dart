import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notification_policy.dart';

final notificationAlertServiceProvider = Provider<NotificationAlertService>((
  ref,
) {
  final service = NotificationAlertService();
  ref.onDispose(service.dispose);
  return service;
});

/// Makes a notification heard and felt. What is missing for it, a file, a
/// program or a vibration motor, is left out and said once.
class NotificationAlertService {
  NotificationAlertService({
    this.soundFolder = '/usr/share/denial/sounds/notifications',
    this.player = 'pw-play',
    DBusClient Function()? connectBus,
    Duration Function()? uptime,
  }) : _connectBus = connectBus ?? DBusClient.system {
    if (uptime != null) {
      _uptime = uptime;
    } else {
      final clock = Stopwatch()..start();
      _uptime = () => clock.elapsed;
    }
  }

  final String soundFolder;
  final String player;
  final DBusClient Function() _connectBus;
  late final Duration Function() _uptime;

  /// Ten messages at once are one sound.
  static const minimumGap = Duration(seconds: 2);

  /// The sounds take a second. A player still there has nobody to play to.
  static const _patience = Duration(seconds: 10);

  /// Two buzzes, as steps of milliseconds and intensity. A tap as for a
  /// key press is not felt through a pocket.
  static const List<(int, double)> _buzz = [(180, 0.8), (120, 0), (180, 0.8)];

  Duration? _last;
  DBusClient? _bus;
  final Set<String> _said = <String>{};

  /// Plays [sound] and vibrates with [strength], where 1 is the calibrated
  /// feel and 0 is off, unless it just did.
  void alert({required NotificationSound sound, required double strength}) {
    if (sound == NotificationSound.none && strength <= 0) return;
    final now = _uptime();
    if (_last case final last? when now - last < minimumGap) return;
    _last = now;
    if (sound != NotificationSound.none) unawaited(play(sound));
    if (strength > 0) unawaited(vibrate(strength));
  }

  @visibleForTesting
  Future<void> play(NotificationSound sound) async {
    final file = '$soundFolder/${sound.name}.wav';
    try {
      if (!await File(file).exists()) return _say('sound', '$file is missing');
      final process = await Process.start(player, [
        '--media-role=Notification',
        file,
      ]);
      unawaited(process.stdout.drain<void>().catchError((_) {}));
      unawaited(process.stderr.drain<void>().catchError((_) {}));
      final code = await process.exitCode.timeout(
        _patience,
        onTimeout: () {
          process.kill();
          return 0;
        },
      );
      if (code != 0) _say('sound', '$player failed with $code');
    } on Object catch (error) {
      _say('sound', '$error');
    }
  }

  /// hapticd plays it, as for a call that rings. It stops when its caller
  /// leaves the bus, so the connection stays.
  @visibleForTesting
  Future<void> vibrate(double strength) async {
    final bus = _bus ??= _connectBus();
    try {
      await DBusRemoteObject(
        bus,
        name: 'org.hapticd',
        path: DBusObjectPath('/org/hapticd/Haptics'),
      ).callMethod('org.hapticd.Haptics1', 'PlayPattern', [
        const DBusString(''),
        DBusArray(DBusSignature('(ud)'), [
          for (final (milliseconds, level) in _buzz)
            DBusStruct([
              DBusUint32(milliseconds),
              DBusDouble((level * strength).clamp(0.0, 1.0)),
            ]),
        ]),
      ], replySignature: DBusSignature('t'));
    } on DBusMethodResponseException catch (error) {
      _say('vibration', '$error');
    } on Object catch (error) {
      _say('vibration', '$error');
      // A bus that went away gets a new connection the next time.
      if (identical(bus, _bus)) _bus = null;
      unawaited(bus.close().catchError((_) {}));
    }
  }

  void _say(String part, String problem) {
    if (_said.add(part)) debugPrint('Notifications without $part: $problem');
  }

  void dispose() {
    final bus = _bus;
    _bus = null;
    if (bus != null) unawaited(bus.close().catchError((_) {}));
  }
}
