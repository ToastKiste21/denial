import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _name = 'org.denialwm.Clock1';

/// The clock's service, on a bus of the test's own.
class _Clock extends DBusObject {
  _Clock() : super(DBusObjectPath('/org/denialwm/Clock1'));

  int next = 0;

  String get state => '{"alarms":[],"next_alarm_epoch":$next}';

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async =>
      call.name == 'GetState'
      ? DBusMethodSuccessResponse([DBusString(state)])
      : DBusMethodErrorResponse.unknownMethod();

  Future<void> changes(int at) {
    next = at;
    return emitSignal(_name, 'StateChanged', [DBusString(state)]);
  }
}

void main() {
  test('reads the time and nothing else of the state', () {
    expect(
      nextAlarmOf('{"next_alarm_epoch":1800000000}'),
      DateTime.fromMillisecondsSinceEpoch(1800000000000),
    );
    for (final none in ['{"next_alarm_epoch":0}', '{}', '[]', 'x']) {
      expect(nextAlarmOf(none), isNull, reason: none);
    }
  });

  test('an alarm counts from a day before until it rings', () async {
    final now = DateTime(2026, 1, 1, 22);
    Future<DateTime?> upcoming(DateTime? alarm) async {
      final container = ProviderContainer(
        overrides: [
          nextAlarmProvider.overrideWith((ref) => Stream.value(alarm)),
          clockProvider.overrideWith((ref) => Stream.value(now)),
        ],
      );
      addTearDown(container.dispose);
      container
        ..listen(clockProvider, (_, _) {})
        ..listen(upcomingAlarmProvider, (_, _) {});
      await container.read(nextAlarmProvider.future);
      await container.read(clockProvider.future);
      return container.read(upcomingAlarmProvider);
    }

    final morning = DateTime(2026, 1, 2, 6, 45);
    expect(await upcoming(morning), morning);
    expect(await upcoming(null), isNull);
    expect(await upcoming(now.add(const Duration(hours: 25))), isNull);
    expect(await upcoming(now), isNull);
  });

  test('follows the service, which may change, go and come', () async {
    final directory = Directory.systemTemp.createTempSync('next-alarm');
    final server = DBusServer();
    final address = await server.listenAddress(
      DBusAddress.unix(dir: directory),
    );
    final bus = DBusClient(address);
    final clock = _Clock()..next = 1800000000;
    await bus.registerObject(clock);
    await bus.requestName(_name);
    final service = NextAlarmService(client: DBusClient(address));
    addTearDown(() async {
      await service.dispose();
      await bus.close();
      await server.close();
      directory.deleteSync(recursive: true);
    });
    final said = StreamIterator(
      service.watch().map((at) => (at?.millisecondsSinceEpoch ?? 0) ~/ 1000),
    );
    Future<int> next() async {
      expect(await said.moveNext().timeout(const Duration(seconds: 5)), isTrue);
      return said.current;
    }

    expect(await next(), 1800000000);
    await clock.changes(1800000600);
    expect(await next(), 1800000600);
    await clock.changes(0);
    expect(await next(), 0);
    await clock.changes(1800000600);
    expect(await next(), 1800000600);
    await bus.releaseName(_name);
    expect(await next(), 0);
    await bus.requestName(_name);
    expect(await next(), 1800000600);
  });
}
