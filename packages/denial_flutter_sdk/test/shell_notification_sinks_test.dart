import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:denial_flutter_sdk/src/services/battery_notification_service.dart';
import 'package:denial_flutter_sdk/src/services/modem_failure_notification_service.dart';
import 'package:denial_flutter_sdk/src/services/network_sign_in_notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _name = 'org.freedesktop.Notifications';

/// The notification service, on a bus of the test's own.
class _Notifications extends DBusObject {
  _Notifications() : super(DBusObjectPath('/org/freedesktop/Notifications'));

  final sent = <List<DBusValue>>[];
  final closed = <int>[];

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    switch (call.name) {
      case 'Notify':
        sent.add(call.values);
        return DBusMethodSuccessResponse([const DBusUint32(7)]);
      case 'CloseNotification':
        closed.add(call.values.single.asUint32());
        return DBusMethodSuccessResponse();
      default:
        return DBusMethodErrorResponse.unknownMethod();
    }
  }

  Map<String, DBusValue> hints(int index) =>
      sent[index][6].asStringVariantDict();
}

void main() {
  late DBusServer server;
  late DBusAddress address;
  late DBusClient daemon;
  late _Notifications notifications;
  late Directory folder;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('notifications');
    server = DBusServer();
    address = await server.listenAddress(
      DBusAddress.unix(path: '${folder.path}/bus'),
    );
    daemon = DBusClient(address);
    notifications = _Notifications();
    await daemon.registerObject(notifications);
    await daemon.requestName(_name);
  });

  tearDown(() async {
    await daemon.close();
    await server.close();
    folder.deleteSync(recursive: true);
  });

  test('a critical battery warning has a banner', () async {
    final sink = FreedesktopBatteryNotificationSink(bus: DBusClient(address));
    for (final critical in [false, true]) {
      await sink.show(
        BatteryNotification(
          threshold: 10,
          capacity: 10,
          summary: 'Battery',
          body: '10%',
          critical: critical,
        ),
      );
    }
    await sink.close();
    expect(notifications.hints(0)['urgency'], const DBusByte(1));
    expect(notifications.sent[0].last, const DBusInt32(8000));
    // Zero is an ongoing notification, which only joins the history.
    expect(notifications.hints(1)['urgency'], const DBusByte(2));
    expect(notifications.sent[1].last, const DBusInt32(-1));
  });

  test('a failed modem interrupts, and a tap opens it', () async {
    final sink = FreedesktopModemFailureNotificationSink(
      bus: DBusClient(address),
    );
    final opened = sink.opened.first;
    await sink.show(
      const ModemFailureNotification(
        summary: 'Failed',
        body: 'No calls',
        actionLabel: 'Settings',
      ),
    );
    expect(notifications.hints(0)['urgency'], const DBusByte(2));
    expect(notifications.hints(0)['resident'], const DBusBoolean(false));
    expect(notifications.sent.single.last, const DBusInt32(-1));
    await notifications.emitSignal(_name, 'ActionInvoked', const [
      DBusUint32(7),
      DBusString('default'),
    ]);
    await opened;
    await sink.dismiss();
    expect(notifications.closed, [7]);
    await sink.close();
  });

  test('the network sign-in stays an ongoing notification', () async {
    final sink = FreedesktopNetworkSignInNotificationSink(
      bus: DBusClient(address),
    );
    final asked = sink.signInRequests.first;
    await sink.show(
      const NetworkSignInNotification(
        summary: 'Sign in',
        body: 'Wi-Fi',
        actionLabel: 'Sign in',
      ),
    );
    expect(notifications.hints(0)['urgency'], const DBusByte(1));
    expect(notifications.hints(0)['category'], const DBusString('network'));
    expect(notifications.hints(0)['resident'], const DBusBoolean(true));
    expect(notifications.sent.single.last, const DBusInt32(0));
    await notifications.emitSignal(_name, 'ActionInvoked', const [
      DBusUint32(7),
      DBusString('sign-in'),
    ]);
    await asked;
    await sink.close();
  });
}
