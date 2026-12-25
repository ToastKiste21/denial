import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:denial_flutter_sdk/src/services/hotspot_service.dart';
import 'package:denial_flutter_sdk/src/services/network_manager_service.dart';
import 'package:denial_flutter_sdk/src/state/hotspot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test/test.dart';

const _nm = 'org.freedesktop.NetworkManager';
const _root = '/org/freedesktop/NetworkManager';
const _wlan = '$_root/Devices/3';
const _profile = '$_root/Settings/9';
const _activePath = '$_root/ActiveConnection/4';
const _ownPoint = '$_root/AccessPoint/7';
const _otherPoint = '$_root/AccessPoint/8';

DBusArray _paths(List<String> paths) =>
    DBusArray.objectPath(paths.map(DBusObjectPath.new));

/// An object whose properties a test sets.
class _Fake extends DBusObject {
  _Fake(String path, this.interfaces) : super(DBusObjectPath(path));

  final Map<String, Map<String, DBusValue>> interfaces;

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async =>
      DBusGetAllPropertiesResponse(interfaces[interface] ?? const {});

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async {
    final value = interfaces[interface]?[name];
    return value == null
        ? DBusMethodErrorResponse.unknownProperty()
        : DBusGetPropertyResponse(value);
  }
}

/// NetworkManager with one Wi-Fi adapter and, once Settings has made it, the
/// hotspot connection.
class _Manager extends _Fake {
  _Manager()
    : super(_root, {
        _nm: {
          'WirelessEnabled': const DBusBoolean(true),
          'WirelessHardwareEnabled': const DBusBoolean(true),
          'State': const DBusUint32(70),
          'Connectivity': const DBusUint32(4),
          'Devices': _paths([_wlan]),
          'ActiveConnections': _paths(const []),
        },
      });

  final calls = <String>[];

  /// The states an activation goes through; none at all when refused.
  List<int> activation = const [1, 2];

  final device = _Fake(_wlan, {
    '$_nm.Device': {
      'DeviceType': const DBusUint32(2),
      'State': const DBusUint32(30),
    },
    '$_nm.Device.Wireless': {
      'WirelessCapabilities': const DBusUint32(0x7df),
      'Mode': const DBusUint32(2),
      'AccessPoints': _paths(const [_otherPoint]),
    },
  });
  final active = _Fake(_activePath, {
    '$_nm.Connection.Active': {
      'Uuid': const DBusString(hotspotConnectionUuid),
      'State': const DBusUint32(0),
    },
  });

  /// The states the adapter goes through once Wi-Fi is turned on.
  List<int> radio = const [20, 30];

  Future<void> adapter(int state) async {
    device.interfaces['$_nm.Device']!['State'] = DBusUint32(state);
    await device.emitSignal('$_nm.Device', 'StateChanged', [
      DBusUint32(state),
      const DBusUint32(20),
      const DBusUint32(0),
    ]);
  }

  @override
  Future<DBusMethodResponse> setProperty(
    String interface,
    String name,
    DBusValue value,
  ) async {
    calls.add('$name ${value.asBoolean()}');
    interfaces[interface]![name] = value;
    unawaited(() async {
      for (final next in radio) {
        await Future<void>.delayed(const Duration(milliseconds: 60));
        await adapter(next);
      }
    }());
    return DBusMethodSuccessResponse();
  }

  Future<void> state(int state) async {
    active.interfaces['$_nm.Connection.Active']!['State'] = DBusUint32(state);
    interfaces[_nm]!['ActiveConnections'] = _paths([
      if (state < 4) _activePath,
    ]);
    await active.emitSignal('$_nm.Connection.Active', 'StateChanged', [
      DBusUint32(state),
      const DBusUint32(0),
    ]);
  }

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    switch (call.name) {
      case 'GetDevices':
        return DBusMethodSuccessResponse([interfaces[_nm]!['Devices']!]);
      case 'ActivateConnection':
        calls.add('on ${call.values.map((v) => v.asObjectPath().value)}');
        if (activation.isEmpty) {
          return DBusMethodErrorResponse('$_nm.PermissionDenied');
        }
        await state(activation.first);
        unawaited(() async {
          for (final next in activation.skip(1)) {
            await Future<void>.delayed(const Duration(milliseconds: 120));
            await state(next);
          }
        }());
        return DBusMethodSuccessResponse([DBusObjectPath(_activePath)]);
      case 'DeactivateConnection':
        calls.add('off ${call.values.single.asObjectPath().value}');
        await state(3);
        unawaited(
          Future<void>.delayed(const Duration(milliseconds: 120))
              .then((_) => state(4)),
        );
        return DBusMethodSuccessResponse();
    }
    return DBusMethodErrorResponse.unknownMethod();
  }
}

class _Settings extends _Fake {
  _Settings() : super('$_root/Settings', const {});

  bool saved = false;

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async =>
      switch (call.name) {
        'GetConnectionByUuid'
            when saved &&
                call.values.single.asString() == hotspotConnectionUuid =>
          DBusMethodSuccessResponse([DBusObjectPath(_profile)]),
        'GetConnectionByUuid' => DBusMethodErrorResponse(
          '$_nm.Settings.InvalidConnection',
        ),
        'ListConnections' => DBusMethodSuccessResponse([
          _paths([if (saved) _profile]),
        ]),
        _ => DBusMethodErrorResponse.unknownMethod(),
      };
}

class _Profile extends DBusObject {
  _Profile() : super(DBusObjectPath(_profile));

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    DBusDict section(Map<String, DBusValue> values) =>
        DBusDict.stringVariant(values);
    return DBusMethodSuccessResponse([
      DBusDict(DBusSignature('s'), DBusSignature('a{sv}'), {
        const DBusString('connection'): section({
          'id': const DBusString('Hotspot'),
          'type': const DBusString('802-11-wireless'),
        }),
        const DBusString('802-11-wireless'): section({
          'mode': const DBusString('ap'),
          'ssid': DBusArray.byte(utf8.encode('Phone')),
        }),
        const DBusString('802-11-wireless-security'): section({
          'key-mgmt': const DBusString('wpa-psk'),
        }),
      }),
    ]);
  }
}

_Fake _accessPoint(String path, String ssid, int mode) => _Fake(path, {
  '$_nm.AccessPoint': {
    'Ssid': DBusArray.byte(utf8.encode(ssid)),
    'Mode': DBusUint32(mode),
    'Flags': const DBusUint32(1),
    'RsnFlags': const DBusUint32(0x100),
    'Strength': const DBusByte(70),
    'Frequency': const DBusUint32(2412),
  },
});

void main() {
  late Directory dir;
  late DBusServer server;
  late DBusClient bus;
  late DBusAddress address;
  late _Manager manager;
  late _Settings settings;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('nm-hotspot-');
    server = DBusServer();
    address = await server.listenAddress(DBusAddress.unix(dir: dir));
    bus = DBusClient(address);
    await bus.requestName(_nm);
    manager = _Manager();
    settings = _Settings();
    for (final object in [
      manager,
      manager.device,
      manager.active,
      settings,
      _Profile(),
      _accessPoint(_ownPoint, 'Phone', 3),
      _accessPoint(_otherPoint, 'Home', 2),
    ]) {
      await bus.registerObject(object);
    }
  });

  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await bus.close();
    await server.close();
    await dir.delete(recursive: true);
  });

  group('service', () {
    late HotspotService service;
    setUp(() => service = HotspotService(client: DBusClient(address)));
    tearDown(() => service.dispose());

    test('an adapter that cannot be an access point has no hotspot', () async {
      manager
              .device
              .interfaces['$_nm.Device.Wireless']!['WirelessCapabilities'] =
          const DBusUint32(0x3f);
      expect(await service.read(), const HotspotSnapshot());
    });

    test('nothing is set up until Settings has made the connection', () async {
      expect(await service.read(), const HotspotSnapshot(supported: true));
      await expectLater(service.turnOn(), throwsStateError);
      expect(manager.calls, isEmpty);
      settings.saved = true;
      expect((await service.read()).configured, isTrue);
    });

    test('only a hardware switch keeps the hotspot from Wi-Fi', () async {
      manager.interfaces[_nm]!['WirelessEnabled'] = const DBusBoolean(false);
      expect((await service.read()).blocked, isFalse);
      manager.interfaces[_nm]!['WirelessHardwareEnabled'] = const DBusBoolean(
        false,
      );
      expect((await service.read()).blocked, isTrue);
    });

    test('it follows what NetworkManager does while watched', () async {
      settings.saved = true;
      await service.watch();
      final seen = <HotspotPhase>[];
      final subscription = service.snapshots.listen(
        (snapshot) => seen.add(snapshot.phase),
      );
      addTearDown(subscription.cancel);
      await manager.state(1);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await manager.state(2);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await manager.state(4);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(seen, [HotspotPhase.switching, HotspotPhase.on, HotspotPhase.off]);

      service.unwatch();
      await manager.state(1);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(seen, hasLength(3));
    });
  });

  group('controller', () {
    late ProviderContainer container;
    late HotspotService service;

    Future<HotspotState> until(
      bool Function(HotspotState state) reached,
    ) async {
      for (var wait = 0; wait < 100; wait += 1) {
        final state = container.read(hotspotProvider);
        if (reached(state)) return state;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      fail(
        'The hotspot stayed ${container.read(hotspotProvider).snapshot.phase}',
      );
    }

    setUp(() {
      service = HotspotService(client: DBusClient(address));
      container = ProviderContainer(
        overrides: [hotspotServiceProvider.overrideWithValue(service)],
      );
      container.listen(hotspotProvider, (_, _) {});
    });
    tearDown(() async {
      container.dispose();
      await service.dispose();
    });

    test('starts and stops the saved connection on the adapter', () async {
      settings.saved = true;
      await until((state) => state.snapshot.configured);
      final controller = container.read(hotspotProvider.notifier);
      unawaited(controller.toggle());
      expect(container.read(hotspotProvider).switching, isTrue);
      // A second tap meanwhile does nothing.
      await controller.toggle();
      var state = await until((state) => !state.switching);
      expect(state.snapshot.phase, HotspotPhase.on);
      expect(state.failed, isFalse);

      await controller.toggle();
      state = await until((state) => !state.switching);
      expect(state.snapshot.phase, HotspotPhase.off);
      expect(state.failed, isFalse);
      expect(manager.calls, ['on ($_profile, $_wlan, /)', 'off $_activePath']);
    });

    test('says when it did not start', () async {
      settings.saved = true;
      await until((state) => state.snapshot.configured);
      final controller = container.read(hotspotProvider.notifier);
      // As without dnsmasq: it begins, and NetworkManager gives up.
      manager.activation = const [1, 4];
      await controller.toggle();
      var state = await until((state) => !state.switching);
      expect(state.failed, isTrue);
      expect(state.snapshot.phase, HotspotPhase.off);

      manager.activation = const [];
      await controller.toggle();
      state = container.read(hotspotProvider);
      expect((state.switching, state.failed), (false, true));

      manager.activation = const [2];
      await controller.toggle();
      state = await until((state) => !state.switching);
      expect((state.snapshot.phase, state.failed), (HotspotPhase.on, false));
    });

    test('turns Wi-Fi on first and waits for the adapter', () async {
      settings.saved = true;
      manager.interfaces[_nm]!['WirelessEnabled'] = const DBusBoolean(false);
      manager.device.interfaces['$_nm.Device']!['State'] = const DBusUint32(20);
      await until((state) => state.snapshot.configured);
      await container.read(hotspotProvider.notifier).toggle();
      final state = await until((state) => !state.switching);
      expect((state.snapshot.phase, state.failed), (HotspotPhase.on, false));
      expect(manager.calls, [
        'WirelessEnabled true',
        'on ($_profile, $_wlan, /)',
      ]);
    });

    test('a tap never makes a connection, nor against a switch', () async {
      await until((state) => state.snapshot.supported);
      await container.read(hotspotProvider.notifier).toggle();
      settings.saved = true;
      manager.interfaces[_nm]!['WirelessHardwareEnabled'] = const DBusBoolean(
        false,
      );
      await service.read();
      await container.read(hotspotProvider.notifier).toggle();
      expect(manager.calls, isEmpty);
      expect(container.read(hotspotProvider).switching, isFalse);
    });
  });

  test(
    'the Wi-Fi list knows neither the hotspot nor a connection to it',
    () async {
      settings.saved = true;
      final wireless = manager.device.interfaces['$_nm.Device.Wireless']!;
      final device = manager.device.interfaces['$_nm.Device']!;
      final service = NetworkManagerService(client: DBusClient(address));
      addTearDown(service.dispose);
      await service.start();
      expect(service.currentSnapshot.networks.map((n) => n.ssid), ['Home']);

      // Its own access point tells before the device's mode does.
      device['State'] = const DBusUint32(100);
      device['ActiveConnection'] = DBusObjectPath(_activePath);
      wireless['AccessPoints'] = _paths([_otherPoint, _ownPoint]);
      wireless['ActiveAccessPoint'] = DBusObjectPath(_ownPoint);
      for (final mode in [2, 3]) {
        wireless['Mode'] = DBusUint32(mode);
        manager.interfaces[_nm]!['State'] = DBusUint32(mode == 2 ? 40 : 70);
        await service.refresh();
        final snapshot = service.currentSnapshot;
        expect(snapshot.networks.map((n) => n.ssid), ['Home']);
        expect(snapshot.status, NetworkConnectivityStatus.disconnected);
        expect(snapshot.connectedNetwork, isNull);
        expect(snapshot.activeNetworkPath, isNull);
      }
    },
  );
}
