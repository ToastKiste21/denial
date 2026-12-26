import 'dart:async';

import 'package:denial_desktop/src/state/low_battery_notifications.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:denial_sdk/system.dart' show BatteryStatus;
import 'package:flutter_test/flutter_test.dart';

class _Sink implements BatteryNotificationSink {
  final said = <String>[];
  int dismissed = 0;

  @override
  Future<void> show(BatteryNotification notification) async => said.add(
    '${notification.threshold}${notification.critical ? '!' : ''} '
    '${notification.body}',
  );
  @override
  Future<void> dismiss() async => dismissed++;
  @override
  Future<void> close() async {}
}

final _copy = LowBatteryNotificationCopy(
  lowTitle: 'low',
  criticalTitle: 'critical',
  body: (capacity) => 'at $capacity.',
  lastBody: (capacity) => 'off soon at $capacity.',
  alarm: (alarm) => 'alarm ${alarm.hour}.',
);

void main() {
  final now = DateTime(2026, 1, 1, 23);

  (LowBatteryNotificationCoordinator, _Sink) phone([
    Future<DateTime?> Function()? alarm,
  ]) {
    final sink = _Sink();
    return (
      LowBatteryNotificationCoordinator(sink, nextAlarm: alarm, now: () => now),
      sink,
    );
  }

  Future<void> say(
    LowBatteryNotificationCoordinator battery,
    int capacity, {
    bool charging = false,
  }) => battery.update(
    BatteryStatus(capacity: capacity, charging: charging),
    copy: _copy,
  );

  test('says once that the phone turns off, before it does', () async {
    final (battery, sink) = phone();
    for (final capacity in [21, 20, 12, 6, 5, 5, 4, 4, 3]) {
      await say(battery, capacity);
    }
    expect(sink.said, [
      '20 at 20.',
      '15 at 12.',
      '10! at 6.',
      '5! at 5.',
      '4! off soon at 4.',
    ]);
  });

  test('charging takes it back and arms it again', () async {
    final (battery, sink) = phone();
    await say(battery, 4);
    await say(battery, 4, charging: true);
    expect(sink.dismissed, 1);
    await say(battery, 6, charging: true);
    await say(battery, 4);
    expect(sink.said, ['4! off soon at 4.', '4! off soon at 4.']);
  });

  test('an alarm of the next hours is said from ten percent on', () async {
    final (battery, sink) = phone(() async => DateTime(2026, 1, 2, 7));
    for (final capacity in [15, 10, 4]) {
      await say(battery, capacity);
    }
    expect(sink.said, [
      '15 at 15.',
      '10! at 10. alarm 7.',
      '4! off soon at 4. alarm 7.',
    ]);
  });

  test('a later alarm, a past one, and none are not', () async {
    for (final alarm in [
      DateTime(2026, 1, 2, 12),
      DateTime(2026, 1, 1, 22),
      null,
    ]) {
      final (battery, sink) = phone(() async => alarm);
      await say(battery, 10);
      expect(sink.said, ['10! at 10.'], reason: '$alarm');
    }
  });

  test('a clock that does not answer costs no warning', () async {
    final (battery, sink) = phone(() async => throw StateError('no clock'));
    await say(battery, 10);
    expect(sink.said, ['10! at 10.']);
  });

  test(
    'a warning that waited for the clock gives way to the charger',
    () async {
      final alarm = Completer<DateTime?>();
      final (battery, sink) = phone(() => alarm.future);
      final warned = say(battery, 10);
      await say(battery, 10, charging: true);
      alarm.complete(null);
      await warned;
      expect(sink.said, isEmpty);
    },
  );
}
