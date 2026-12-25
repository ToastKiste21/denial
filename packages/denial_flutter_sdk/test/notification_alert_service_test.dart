import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:denial_flutter_sdk/src/models/notification_policy.dart';
import 'package:denial_flutter_sdk/src/services/notification_alert_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// hapticd's part, on a bus of the test's own. No motor anywhere.
class _Haptics extends DBusObject {
  _Haptics() : super(DBusObjectPath('/org/hapticd/Haptics'));

  final List<String> played = <String>[];

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.signature != DBusSignature('sa(ud)')) {
      return DBusMethodErrorResponse.invalidArgs();
    }
    played.add(
      '${call.interface}.${call.name} '
      '${call.values[1].asArray().map((step) => step.asStruct().map((v) => v.toNative()).join('/')).join(' ')}',
    );
    return DBusMethodSuccessResponse([const DBusUint64(1)]);
  }
}

void main() {
  late Directory directory;
  late File log;
  late DBusServer server;
  late DBusAddress address;
  late DBusClient daemon;
  late _Haptics haptics;
  var now = Duration.zero;

  NotificationAlertService service({String? player, String? folder}) {
    final service = NotificationAlertService(
      soundFolder: folder ?? directory.path,
      player: player ?? '${directory.path}/player',
      connectBus: () => DBusClient(address),
      uptime: () => now,
    );
    addTearDown(service.dispose);
    return service;
  }

  setUp(() async {
    now = Duration.zero;
    directory = Directory.systemTemp.createTempSync('notification-alert');
    log = File('${directory.path}/log');
    File('${directory.path}/player')
        .writeAsStringSync('#!/bin/sh\necho "\$@" >>${log.path}\n');
    Process.runSync('chmod', ['+x', '${directory.path}/player']);
    for (final name in ['denial', 'glass']) {
      File('${directory.path}/$name.wav').writeAsStringSync('');
    }
    server = DBusServer();
    address = await server.listenAddress(DBusAddress.unix(dir: directory));
    daemon = DBusClient(address);
    haptics = _Haptics();
    await daemon.registerObject(haptics);
    await daemon.requestName('org.hapticd');
  });

  tearDown(() async {
    await daemon.close();
    await server.close();
    directory.deleteSync(recursive: true);
  });

  test('plays the file as a notification and buzzes twice', () async {
    final alerts = service();
    await alerts.play(NotificationSound.glass);
    expect(
      log.readAsStringSync(),
      '--media-role=Notification ${directory.path}/glass.wav\n',
    );
    await alerts.vibrate(1);
    await alerts.vibrate(2);
    expect(haptics.played, [
      'org.hapticd.Haptics1.PlayPattern 180/0.8 120/0.0 180/0.8',
      'org.hapticd.Haptics1.PlayPattern 180/1.0 120/0.0 180/1.0',
    ]);
  });

  test('a burst is one sound, and nothing chosen is nothing', () async {
    final alerts = service();
    alerts.alert(sound: NotificationSound.none, strength: 0);
    alerts.alert(sound: NotificationSound.denial, strength: 0);
    now = const Duration(milliseconds: 1900);
    alerts.alert(sound: NotificationSound.denial, strength: 1);
    now = const Duration(milliseconds: 2100);
    alerts.alert(sound: NotificationSound.denial, strength: 0);
    for (var i = 0; i < 100; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      if (log.existsSync() && log.readAsLinesSync().length == 2) break;
    }
    expect(log.readAsLinesSync(), hasLength(2));
    expect(haptics.played, isEmpty);
  });

  test('a missing file, player or motor is no error', () async {
    await service(folder: '/nowhere').play(NotificationSound.denial);
    await service(player: '/nowhere/player').play(NotificationSound.denial);
    expect(log.existsSync(), isFalse);
    await daemon.releaseName('org.hapticd');
    final alerts = service();
    await alerts.vibrate(1);
    await daemon.requestName('org.hapticd');
    await alerts.vibrate(1);
    expect(haptics.played, hasLength(1));
  });
}
