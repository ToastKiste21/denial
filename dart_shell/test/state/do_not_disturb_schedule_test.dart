import 'dart:async';
import 'dart:convert';

import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/src/settings/shell_settings.dart';
import 'package:denial_flutter_sdk/src/state/do_not_disturb_schedule.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// deniald's settings document, which Settings edits while the shell runs.
class _Deniald
    implements SettingsDocumentTransport, SettingsDocumentUpdateSource {
  _Deniald(Map<String, Object?> notifications)
    : document = {
        'version': ShellSettings.schemaVersion,
        'notifications': notifications,
      };

  Map<String, Object?> document;
  int revision = 1;
  int writes = 0;
  final _updates = StreamController<DenialSettingsDocument>.broadcast();

  DenialSettingsDocument get _now =>
      DenialSettingsDocument(revision: revision, json: jsonEncode(document));

  Map<String, Object?> get notifications =>
      document['notifications']! as Map<String, Object?>;
  Map<String, Object?> get schedule =>
      notifications['schedule']! as Map<String, Object?>;
  bool get quiet => notifications['doNotDisturb'] == true;

  @override
  Stream<DenialSettingsDocument> get settingsDocumentUpdates async* {
    yield _now;
    yield* _updates.stream;
  }

  /// Settings changes one key, as it does for every row.
  void edit(void Function(Map<String, Object?> notifications) change) {
    change(notifications);
    revision++;
    _updates.add(_now);
  }

  @override
  Future<DenialSettingsDocument> read() async => _now;

  @override
  Future<DenialSettingsDocument> write({
    required int expectedRevision,
    required String document,
  }) async {
    if (expectedRevision != revision) throw StateError('conflict');
    final next = jsonDecode(document) as Map<String, Object?>
      ..remove('shellDefaults');
    if (jsonEncode(next['notifications']) != jsonEncode(notifications)) {
      writes++;
    }
    this.document = next;
    revision++;
    _updates.add(_now);
    return _now;
  }
}

Map<String, Object?> _nights({
  bool quiet = false,
  bool enabled = true,
  String applied = '',
}) => {
  'doNotDisturb': quiet,
  'schedule': {
    'enabled': enabled,
    'from': '22:00',
    'to': '07:00',
    'days': {for (final day in ShellDoNotDisturbSchedule.dayKeys) day: true},
    'applied': applied,
  },
};

void main() {
  const plan = ShellDoNotDisturbSchedule(enabled: true);

  test('a night belongs to the day it begins on', () {
    // 25 December 2026 is a Friday.
    final fridays = plan.copyWith(days: {DateTime.friday});
    DoNotDisturbTurn at(int day, int hour, [int minute = 0]) =>
        doNotDisturbTurn(fridays, DateTime(2026, 12, day, hour, minute));

    expect(at(25, 21, 59).quiet, isFalse);
    expect(at(25, 21, 59).last, '2026-12-19T07:00');
    expect(at(25, 21, 59).next, DateTime(2026, 12, 25, 22));
    expect(at(25, 22).quiet, isTrue);
    expect(at(25, 22).last, '2026-12-25T22:00');
    expect(at(26, 6, 59).quiet, isTrue);
    expect(at(26, 6, 59).next, DateTime(2026, 12, 26, 7));
    expect(at(26, 7).quiet, isFalse);
    expect(at(26, 7).last, '2026-12-26T07:00');
    expect(at(27, 0, 30).quiet, isFalse);
  });

  test('a schedule within one day, around the clock, and without days', () {
    final noon = DateTime(2026, 12, 25, 12);
    final lunch = plan.copyWith(from: '12:00', to: '13:30');
    expect(doNotDisturbTurn(lunch, noon).quiet, isTrue);
    expect(doNotDisturbTurn(lunch, noon).next, DateTime(2026, 12, 25, 13, 30));
    expect(
      doNotDisturbTurn(lunch, DateTime(2026, 12, 25, 13, 30)).quiet,
      isFalse,
    );

    final always = plan.copyWith(from: '08:00', to: '08:00');
    expect(doNotDisturbTurn(always, noon).quiet, isTrue);
    expect(doNotDisturbTurn(always, DateTime(2026, 12, 25, 8)).quiet, isTrue);

    final never = doNotDisturbTurn(plan.copyWith(days: const {}), noon);
    expect(never.quiet, isFalse);
    expect(never.last, isEmpty);
    expect(never.next, isNull);
  });

  test('unreadable times and missing days fall back to the defaults', () {
    final schedule = ShellDoNotDisturbSchedule.fromJson(const {
      'enabled': true,
      'from': '24:00',
      'to': 7,
      'days': {'sat': false},
    });
    expect(schedule.from, '22:00');
    expect(schedule.to, '07:00');
    expect(schedule.days, {1, 2, 3, 4, 5, 7});
    expect(ShellDoNotDisturbSchedule.fromJson(schedule.toJson()), schedule);
  });

  /// Runs the schedule against [deniald] from [start] on.
  void run(
    DateTime start,
    _Deniald deniald,
    void Function(FakeAsync time) body, {
    DateTime Function(DateTime)? clock,
  }) => fakeAsync((time) {
    final container = ProviderContainer(
      overrides: [
        settingsStoreProvider.overrideWithValue(NativeSettingsStore(deniald)),
        doNotDisturbClockProvider.overrideWithValue(() {
          final now = start.add(time.elapsed);
          return clock?.call(now) ?? now;
        }),
      ],
    );
    container.listen(doNotDisturbScheduleProvider, (_, _) {});
    time.elapse(const Duration(seconds: 1));
    body(time);
    container.dispose();
    time.flushMicrotasks();
  });

  test('it turns the switch at both ends of a night', () {
    final deniald = _Deniald(_nights());
    run(DateTime(2026, 12, 25, 21, 50), deniald, (time) {
      expect(deniald.quiet, isFalse);
      time.elapse(const Duration(minutes: 11));
      expect(deniald.quiet, isTrue);
      expect(deniald.schedule['applied'], '2026-12-25T22:00');
      time.elapse(const Duration(hours: 9));
      expect(deniald.quiet, isFalse);
      // The turn it came in after, and the two it took.
      expect(deniald.writes, 3);
    });
  });

  test('switched by hand it stands until the next turn, restarts included', () {
    final deniald = _Deniald(_nights(quiet: true, applied: '2026-12-25T22:00'));
    run(DateTime(2026, 12, 25, 23), deniald, (time) {
      deniald.edit((notifications) => notifications['doNotDisturb'] = false);
      time.elapse(const Duration(hours: 1));
      expect(deniald.quiet, isFalse);
    });
    run(DateTime(2026, 12, 26, 1), deniald, (time) {
      time.elapse(const Duration(hours: 1));
      expect(deniald.quiet, isFalse);
      deniald.edit((notifications) => notifications['doNotDisturb'] = true);
      time.elapse(const Duration(hours: 6));
      expect(deniald.quiet, isFalse);
    });
  });

  test('a turn missed while the device was off is made up for', () {
    final deniald = _Deniald(_nights(quiet: true, applied: '2026-12-24T22:00'));
    run(DateTime(2026, 12, 25, 9), deniald, (time) {
      expect(deniald.quiet, isFalse);
      expect(deniald.schedule['applied'], '2026-12-25T07:00');
    });
  });

  test('a clock set right later is noticed within ten minutes', () {
    final deniald = _Deniald(_nights(applied: '2026-12-25T07:00'));
    var right = false;
    run(DateTime(2026, 12, 25, 12), deniald, (time) {
      expect(deniald.quiet, isTrue);
      right = true;
      time.elapse(const Duration(minutes: 10, seconds: 1));
      expect(deniald.quiet, isFalse);
    }, clock: (now) => right ? now : now.subtract(const Duration(hours: 10)));
  });

  test('a changed schedule counts at once; turned off, its quiet ends', () {
    final deniald = _Deniald(_nights(enabled: false));
    run(DateTime(2026, 12, 25, 23), deniald, (time) {
      expect(deniald.quiet, isFalse);
      expect(deniald.writes, 0);
      deniald.edit((_) => deniald.schedule['enabled'] = true);
      time.elapse(const Duration(seconds: 1));
      expect(deniald.quiet, isTrue);
      deniald.edit((_) => deniald.schedule['from'] = '23:30');
      time.elapse(const Duration(seconds: 1));
      expect(deniald.quiet, isFalse);
      deniald.edit((_) => deniald.schedule['from'] = '22:30');
      time.elapse(const Duration(seconds: 1));
      deniald.edit((_) => deniald.schedule['enabled'] = false);
      time.elapse(const Duration(seconds: 1));
      expect(deniald.quiet, isFalse);
      expect(deniald.schedule['applied'], '');
      // What the user turned on stays on without a schedule.
      deniald.edit((notifications) => notifications['doNotDisturb'] = true);
      time.elapse(const Duration(days: 1));
      expect(deniald.quiet, isTrue);
    });
  });

  test('days tapped while the shell still saves are not lost', () {
    final deniald = _Deniald(_nights(applied: '2026-12-25T07:00'));
    run(DateTime(2026, 12, 25, 23), deniald, (time) {
      // Friday off ends the quiet the shell is about to save; the next taps
      // come before it has.
      final days = deniald.schedule['days']! as Map<String, Object?>;
      deniald.edit((_) => days['fri'] = false);
      time.elapse(const Duration(milliseconds: 60));
      deniald.edit((_) => days['mon'] = false);
      time.elapse(const Duration(milliseconds: 60));
      deniald.edit((notifications) => notifications['lockPreview'] = 'hidden');
      time.elapse(const Duration(seconds: 2));
      expect(deniald.quiet, isFalse);
      expect(deniald.schedule['days'], {
        'mon': false,
        'tue': true,
        'wed': true,
        'thu': true,
        'fri': false,
        'sat': true,
        'sun': true,
      });
      expect(deniald.notifications['lockPreview'], 'hidden');
    });
  });
}
