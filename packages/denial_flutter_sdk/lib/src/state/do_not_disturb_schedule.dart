import 'dart:async';

import 'package:flutter/foundation.dart' show immutable, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_controller.dart';
import '../settings/shell_settings.dart';

/// Where a schedule stands at one moment.
@immutable
class DoNotDisturbTurn {
  const DoNotDisturbTurn({required this.quiet, required this.last, this.next});

  final bool quiet;

  /// The begin or end it last passed, `YYYY-MM-DDTHH:MM` as the schedule
  /// words it; empty when it has none.
  final String last;

  /// When it turns next; null when it never does.
  final DateTime? next;
}

/// Where [schedule] stands at [now], as if it were enabled.
DoNotDisturbTurn doNotDisturbTurn(
  ShellDoNotDisturbSchedule schedule,
  DateTime now,
) {
  final (fromHour, fromMinute) = _hourAndMinute(schedule.from);
  final (toHour, toMinute) = _hourAndMinute(schedule.to);
  // Both are HH:MM, so they compare as text.
  final nights = schedule.to.compareTo(schedule.from) <= 0 ? 1 : 0;
  var quiet = false;
  DateTime? last;
  var lastName = '';
  DateTime? next;
  void turnAt(DateTime at, DateTime day, String time) {
    if (at.isAfter(now)) {
      if (next == null || at.isBefore(next!)) next = at;
    } else if (last == null || at.isAfter(last!)) {
      last = at;
      lastName = '${_date(day)}T$time';
    }
  }

  // One day a week is the least a schedule has, and its quiet may reach into
  // the next day.
  for (var offset = -8; offset <= 8; offset++) {
    final day = DateTime(now.year, now.month, now.day + offset);
    if (!schedule.days.contains(day.weekday)) continue;
    final endDay = DateTime(day.year, day.month, day.day + nights);
    final begin = DateTime(day.year, day.month, day.day, fromHour, fromMinute);
    final end = DateTime(
      endDay.year,
      endDay.month,
      endDay.day,
      toHour,
      toMinute,
    );
    if (!begin.isAfter(now) && end.isAfter(now)) quiet = true;
    turnAt(begin, day, schedule.from);
    turnAt(end, endDay, schedule.to);
  }
  return DoNotDisturbTurn(quiet: quiet, last: lastName, next: next);
}

(int, int) _hourAndMinute(String time) =>
    (int.parse(time.substring(0, 2)), int.parse(time.substring(3)));

String _date(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

@visibleForTesting
final doNotDisturbClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Turns do not disturb on and off by its schedule, for as long as somebody
/// listens.
///
/// It acts when the schedule turns and when the schedule is changed. What the
/// user switches by hand in between therefore stands until the next turn. The
/// turn it last took is in the settings, so a restart in the middle of a night
/// leaves the switch as the user had it, and one that slept through a turn, or
/// had a wrong clock, makes up for it.
final doNotDisturbScheduleProvider =
    NotifierProvider<DoNotDisturbScheduleController, void>(
      DoNotDisturbScheduleController.new,
    );

class DoNotDisturbScheduleController extends Notifier<void> {
  /// A timer stands still while the device sleeps, and the clock may be set.
  static const longestWait = Duration(minutes: 10);

  /// A timer may come a moment before the clock says so.
  static const _shortestWait = Duration(milliseconds: 200);

  Timer? _timer;

  /// The schedule as last acted on; null until the settings are there.
  ShellDoNotDisturbSchedule? _plan;
  bool _due = false;

  @override
  void build() {
    _plan = null;
    _due = false;
    ref
      ..onDispose(() => _timer?.cancel())
      ..listen(
        shellSettingsProvider.select(
          (settings) => settings.notifications.schedule,
        ),
        (_, _) => _soon(),
      )
      ..listen(
        shellSettingsSyncStatusProvider.select((status) => status.phase),
        (_, _) => _soon(),
      );
    _soon();
  }

  /// Not while the settings are still telling everybody about a change.
  void _soon() {
    if (_due) return;
    _due = true;
    scheduleMicrotask(() {
      _due = false;
      if (ref.mounted) _follow();
    });
  }

  void _follow() {
    final before = _plan;
    if (before == null &&
        ref.read(shellSettingsSyncStatusProvider).phase !=
            ShellSettingsSyncPhase.ready) {
      return;
    }
    final plan = _plan = ref.read(shellSettingsProvider).notifications.schedule;
    if (before != null && before.samePlan(plan)) return;
    _take(plan, changed: before != null, before: before);
  }

  void _take(
    ShellDoNotDisturbSchedule plan, {
    required bool changed,
    ShellDoNotDisturbSchedule? before,
  }) {
    _timer?.cancel();
    _timer = null;
    final now = ref.read(doNotDisturbClockProvider)();
    if (!plan.enabled) {
      // Turned off, perhaps while no shell ran: the quiet it held goes too.
      final held = changed ? before!.enabled : plan.applied.isNotEmpty;
      if (held) {
        final quiet = doNotDisturbTurn(before ?? plan, now).quiet;
        _write(quiet: quiet ? false : null, applied: '');
      }
      return;
    }
    final turn = doNotDisturbTurn(plan, now);
    if (changed || turn.last != plan.applied) {
      _write(quiet: turn.quiet, applied: turn.last);
    }
    final next = turn.next;
    if (next == null) return;
    var wait = next.difference(now);
    if (wait > longestWait) wait = longestWait;
    if (wait < _shortestWait) wait = _shortestWait;
    _timer = Timer(wait, () => _take(_plan!, changed: false));
  }

  void _write({required bool? quiet, required String applied}) => ref
      .read(shellSettingsProvider.notifier)
      .applyDoNotDisturbSchedule(quiet: quiet, applied: applied);
}
