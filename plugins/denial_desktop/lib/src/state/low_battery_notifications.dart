import 'package:flutter/foundation.dart';

import 'package:denial_sdk/system.dart';
import 'package:denial_flutter_sdk/system_services.dart';

@immutable
class LowBatteryWarning {
  const LowBatteryWarning({required this.threshold, required this.capacity});

  final int threshold;
  final int capacity;

  bool get critical => threshold <= 10;

  /// The last one: the phone turns itself off next.
  bool get last => threshold == LowBatteryWarningTracker.thresholds.last;
}

/// Selects each progressively lower warning once per discharge cycle.
///
/// Polling may skip an exact percentage, so a reading of 14% selects the 15%
/// warning. Higher, already-crossed thresholds are consumed at the same time
/// to prevent stale warnings from appearing later. Charging above a threshold
/// rearms it for the next discharge.
class LowBatteryWarningTracker {
  /// UPower turns a phone off at 3%, so the last one comes at 4%.
  static const List<int> thresholds = <int>[20, 15, 10, 5, 4];

  final Set<int> _consumed = <int>{};

  LowBatteryWarning? update(BatteryStatus status) {
    final capacity = status.capacity;
    if (capacity == null) {
      return null;
    }

    _consumed.removeWhere((threshold) => capacity > threshold);
    if (status.charging || capacity > thresholds.first) {
      return null;
    }

    final threshold = thresholds.reversed.firstWhere(
      (candidate) => capacity <= candidate,
    );
    if (_consumed.contains(threshold)) {
      return null;
    }
    _consumed.addAll(thresholds.where((candidate) => candidate >= threshold));
    return LowBatteryWarning(threshold: threshold, capacity: capacity);
  }
}

class LowBatteryNotificationCopy {
  const LowBatteryNotificationCopy({
    required this.lowTitle,
    required this.criticalTitle,
    required this.body,
    required this.lastBody,
    required this.alarm,
  });

  final String lowTitle;
  final String criticalTitle;
  final String Function(int capacity) body;

  /// Says that the phone is about to turn itself off.
  final String Function(int capacity) lastBody;

  /// Says that the alarm at that time needs the phone on.
  final String Function(DateTime alarm) alarm;
}

class LowBatteryNotificationCoordinator {
  LowBatteryNotificationCoordinator(
    this._sink, {
    LowBatteryWarningTracker? tracker,
    Future<DateTime?> Function()? nextAlarm,
    DateTime Function()? now,
  }) : _tracker = tracker ?? LowBatteryWarningTracker(),
       _nextAlarm = nextAlarm ?? (() async => null),
       _now = now ?? DateTime.now;

  /// An alarm further off than this may well find the phone charged.
  static const Duration alarmHorizon = Duration(hours: 12);

  final BatteryNotificationSink _sink;
  final LowBatteryWarningTracker _tracker;
  final Future<DateTime?> Function() _nextAlarm;
  final DateTime Function() _now;

  /// Counts what was decided, so a warning that waited for the alarm's time
  /// does not come after the charger did.
  int _serial = 0;

  Future<void> _warn(
    LowBatteryWarning warning,
    LowBatteryNotificationCopy copy,
  ) async {
    final serial = ++_serial;
    var body = warning.last
        ? copy.lastBody(warning.capacity)
        : copy.body(warning.capacity);
    if (warning.critical) {
      DateTime? alarm;
      try {
        alarm = await _nextAlarm().timeout(const Duration(seconds: 2));
      } on Object {
        // The warning matters more than the alarm it may cost.
      }
      if (serial != _serial) return;
      final left = alarm?.difference(_now());
      if (left != null && left > Duration.zero && left <= alarmHorizon) {
        body = '$body ${copy.alarm(alarm!)}';
      }
    }
    await _sink.show(
      BatteryNotification(
        threshold: warning.threshold,
        capacity: warning.capacity,
        summary: warning.critical ? copy.criticalTitle : copy.lowTitle,
        body: body,
        critical: warning.critical,
      ),
    );
  }

  Future<void> update(
    BatteryStatus status, {
    required LowBatteryNotificationCopy copy,
  }) {
    final warning = _tracker.update(status);
    if (warning != null) {
      return _warn(warning, copy);
    }

    final capacity = status.capacity;
    if (status.charging || (capacity != null && capacity > 20)) {
      _serial++;
      return _sink.dismiss();
    }
    return Future<void>.value();
  }
}
