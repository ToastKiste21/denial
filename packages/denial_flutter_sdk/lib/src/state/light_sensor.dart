import 'dart:async';

import 'package:dbus/dbus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the device reads the light around it, as steinerd says; a device
/// without steinerd has no light sensor to follow. Read once per use until
/// there is one, and a sensor stays: the shade shows its tile at once.
final lightSensorPresentProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  final client = DBusClient.system();
  try {
    final value =
        await DBusRemoteObject(
              client,
              name: 'org.steinerd',
              path: DBusObjectPath('/org/steinerd'),
            )
            .getProperty('org.steinerd.Sensors1', 'HasLight')
            .timeout(const Duration(seconds: 3));
    final present = value is DBusBoolean && value.value;
    if (present && ref.mounted) ref.keepAlive();
    return present;
  } on Object {
    return false;
  } finally {
    unawaited(client.close());
  }
});
