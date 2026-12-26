import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:denial_flutter_sdk/src/services/network_manager_service.dart';
import 'package:denial_flutter_sdk/src/services/network_service.dart'
    show networkServiceProvider;
import 'package:denial_flutter_sdk/src/state/network_connectivity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test/test.dart';

const _nm = 'org.freedesktop.NetworkManager';
const _device = '/org/freedesktop/NetworkManager/Devices/3';
const _profile = '/org/freedesktop/NetworkManager/Settings/7';
const _accessPoint = '/org/freedesktop/NetworkManager/AccessPoint/12';

Map<String, Map<String, DBusValue>> profile(String keyManagement) => {
  'connection': {'type': const DBusString('802-11-wireless')},
  if (keyManagement.isNotEmpty)
    '802-11-wireless-security': {'key-mgmt': DBusString(keyManagement)},
};

WifiNetwork network(
  String name, {
  WifiSecurity security = WifiSecurity.enterprise,
  String? saved = _profile,
  bool connected = false,
  List<int>? bytes,
}) => WifiNetwork(
  ssid: name,
  ssidBytes: bytes ?? utf8.encode(name),
  security: security,
  strength: 70,
  frequency: 5200,
  devicePath: _device,
  networkPath: _accessPoint,
  savedNetworkPath: saved,
  connected: connected,
  available: true,
);

/// Follows one state sequence through [judgeWifiJoin]: 'joined', the
/// failure reason, or 'open' while the join goes on.
String follow(List<(int, int)> states) {
  var started = false;
  for (final (state, reason) in states) {
    final step = judgeWifiJoin(started: started, state: state, reason: reason);
    started = step.started;
    if (step.joined) return 'joined';
    if (step.failureReason case final failure?) return 'failed $failure';
  }
  return 'open';
}

/// The NetworkManager root object of a private bus: answers
/// ActivateConnection and then plays [states] as Device.StateChanged.
class FakeManager extends DBusObject {
  FakeManager(this.device, this.other) : super(DBusObjectPath('/org/freedesktop/NetworkManager'));

  final DBusObject device;
  final DBusObject other;
  final calls = <List<DBusValue>>[];
  List<(int, int)> early = const [];
  List<(int, int)> states = const [];
  List<(int, int)> elsewhere = const [];
  Future<void> playing = Future<void>.value();

  Future<void> _play(DBusObject on, List<(int, int)> list) async {
    var old = 100;
    for (final (state, reason) in list) {
      await on.emitSignal('$_nm.Device', 'StateChanged', [
        DBusUint32(state),
        DBusUint32(old),
        DBusUint32(reason),
      ]);
      old = state;
    }
  }

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.interface == _nm && call.name == 'ActivateConnection') {
      calls.add(call.values);
      // States sent before the answer reach only a listener that subscribed
      // before calling.
      await _play(other, elsewhere);
      await _play(device, early);
      playing = Future<void>.delayed(
        const Duration(milliseconds: 20),
        () => _play(device, states),
      );
      return DBusMethodSuccessResponse([
        DBusObjectPath('/org/freedesktop/NetworkManager/ActiveConnection/1'),
      ]);
    }
    return DBusMethodErrorResponse.unknownMethod();
  }
}

class FakeBackend implements NetworkBackend {
  FakeBackend(this._current);

  final _snapshots = StreamController<NetworkSnapshot>.broadcast(sync: true);
  NetworkSnapshot _current;
  Object? failure;
  int connects = 0;

  void show(NetworkSnapshot snapshot) {
    _current = snapshot;
    _snapshots.add(snapshot);
  }

  @override
  Stream<NetworkSnapshot> get snapshots => _snapshots.stream;
  @override
  NetworkSnapshot get currentSnapshot => _current;
  @override
  Future<void> start() async {}
  @override
  Future<void> refresh() async {}
  @override
  Future<void> setWirelessEnabled(bool enabled) async {}
  @override
  Future<void> requestScan() async {}
  @override
  Future<void> connect(WifiNetwork network, {String? password}) async {
    connects++;
    if (failure case final error?) throw error;
  }

  @override
  Future<void> disconnect() async {}
  @override
  Future<void> forget(WifiNetwork network) async {}
  @override
  Future<void> checkConnectivity() async {}
  @override
  Future<void> dispose() async => _snapshots.close();
}

NetworkSnapshot snapshotWith(List<WifiNetwork> networks) => NetworkSnapshot(
  serviceAvailable: true,
  wifiDeviceAvailable: true,
  wirelessHardwareEnabled: true,
  wirelessEnabled: true,
  status: NetworkConnectivityStatus.disconnected,
  networks: networks,
  activeNetworkPath: null,
  devicePath: _device,
  lastScan: 0,
  radioPermission: NetworkPermission.allowed,
  controlPermission: NetworkPermission.allowed,
  modifyPermission: NetworkPermission.allowed,
);

void main() {
  group('saved profiles', () {
    test('every 802.1X key management is enterprise', () {
      for (final key in ['wpa-eap', 'wpa-eap-suite-b-192', 'ieee8021x']) {
        expect(savedWifiSecurity(profile(key)), WifiSecurity.enterprise, reason: key);
      }
    });

    test('other key managements keep their meaning', () {
      expect(savedWifiSecurity(profile('')), WifiSecurity.open);
      expect(savedWifiSecurity(profile('none')), WifiSecurity.wep);
      expect(savedWifiSecurity(profile('wpa-psk')), WifiSecurity.wpaPersonal);
      expect(savedWifiSecurity(profile('sae')), WifiSecurity.wpa3Personal);
      expect(savedWifiSecurity(profile('owe')), WifiSecurity.owe);
      expect(savedWifiSecurity(profile('wpa-eap-sha384')), WifiSecurity.unknown);
    });

    test('a suite-b profile and its access point are one network', () {
      final saved = SavedWifiConnectionInfo(
        objectPath: _profile,
        name: 'Labor192',
        ssidBytes: utf8.encode('Labor192'),
        security: savedWifiSecurity(profile('wpa-eap-suite-b-192')),
      );
      final seen = network('Labor192', saved: null).copyWith();
      final list = normalizeWifiNetworks([seen], [saved], defaultDevicePath: _device);
      expect(list, hasLength(1));
      expect(list.single.savedNetworkPath, _profile);
      expect(list.single.available, isTrue);
      expect(
        classifyWifiSecurity(flags: 1, wpaFlags: 0, rsnFlags: 0x2000),
        WifiSecurity.enterprise,
      );
    });
  });

  test('a network with WPA2 and WPA3 is joined with WPA2', () {
    WifiSecurity rsn(int flags) =>
        classifyWifiSecurity(flags: 1, wpaFlags: 0, rsnFlags: flags);
    expect(rsn(0x100 | 0x400), WifiSecurity.wpaPersonal);
    expect(rsn(0x100), WifiSecurity.wpaPersonal);
    expect(rsn(0x400), WifiSecurity.wpa3Personal);
  });

  group('judgeWifiJoin', () {
    test('leaving the previous network is not a failure', () {
      expect(follow([(110, 39), (30, 39)]), 'open');
      expect(follow([(110, 39), (30, 39), (40, 0), (50, 0), (60, 0), (70, 0), (100, 0)]), 'joined');
    });

    test('failed with the reason of the state change', () {
      expect(follow([(40, 0), (50, 0), (60, 0), (120, 7)]), 'failed 7');
      expect(follow([(120, 9)]), 'failed 9');
      expect(follow([(40, 0), (120, 11)]), 'failed 11');
    });

    test('disconnected after the start is a failure', () {
      expect(follow([(30, 39), (40, 0), (50, 0), (30, 8)]), 'failed 8');
    });

    test('reasons map to the enterprise failures', () {
      expect(wifiJoinFailureKind(7), WifiJoinFailureKind.signInRejected);
      expect(wifiJoinFailureKind(8), WifiJoinFailureKind.signInRejected);
      expect(wifiJoinFailureKind(10), WifiJoinFailureKind.signInRejected);
      expect(wifiJoinFailureKind(9), WifiJoinFailureKind.signInSettingsUnusable);
      expect(wifiJoinFailureKind(11), WifiJoinFailureKind.noAnswer);
      for (final other in [0, 5, 39, 53]) {
        expect(wifiJoinFailureKind(other), isNull, reason: '$other');
      }
    });

    test('a failure names neither network nor settings', () {
      const failure = WifiJoinFailure(WifiJoinFailureKind.signInRejected, 7);
      expect('$failure', 'WifiJoinFailure(signInRejected, reason 7)');
      expect(failure, const WifiJoinFailure(WifiJoinFailureKind.signInRejected, 7));
    });
  });

  group('enterpriseSettingsPage', () {
    test('hex of the SSID bytes, lowercase', () {
      expect(enterpriseSettingsPage(utf8.encode('Firma')), 'wifi-enterprise:4669726d61');
      expect(enterpriseSettingsPage(utf8.encode('Uni')), 'wifi-enterprise:556e69');
      expect(enterpriseSettingsPage(utf8.encode('Labor192')), 'wifi-enterprise:4c61626f72313932');
    });

    test('bytes that are not UTF-8 keep their identity', () {
      expect(enterpriseSettingsPage([0xff, 0x00, 0x80, 0x0a]), 'wifi-enterprise:ff00800a');
      final page = enterpriseSettingsPage(List<int>.filled(32, 0xab));
      expect(page.length, 'wifi-enterprise:'.length + 64);
    });

    test('no page for SSIDs NetworkManager cannot have', () {
      expect(canOpenEnterpriseSettings(const []), isFalse);
      expect(canOpenEnterpriseSettings(List<int>.filled(33, 0x41)), isFalse);
      expect(canOpenEnterpriseSettings(const [256]), isFalse);
      expect(() => enterpriseSettingsPage(const []), throwsArgumentError);
      expect(() => enterpriseSettingsPage(List<int>.filled(33, 0x41)), throwsArgumentError);
    });
  });

  group('connect over a private bus', () {
    late Directory dir;
    late DBusServer server;
    late DBusClient manager;
    late DBusClient shell;
    late FakeManager fake;
    late NetworkManagerService service;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('nm-wpa-');
      server = DBusServer();
      final address = await server.listenAddress(DBusAddress.unix(dir: dir));
      manager = DBusClient(address);
      await manager.requestName(_nm);
      fake = FakeManager(
        DBusObject(DBusObjectPath(_device)),
        DBusObject(DBusObjectPath('/org/freedesktop/NetworkManager/Devices/4')),
      );
      await manager.registerObject(fake);
      await manager.registerObject(fake.device);
      await manager.registerObject(fake.other);
      shell = DBusClient(address);
      service = NetworkManagerService(
        client: shell,
        joinLimit: const Duration(milliseconds: 600),
      );
      // As in the shell: the service runs, and its signal subscription knows
      // NetworkManager's unique name, before anything is joined.
      await service.start();
    });

    tearDown(() async {
      await fake.playing;
      await service.dispose();
      await manager.close();
      await server.close();
      await dir.delete(recursive: true);
    });

    test('a saved enterprise network waits for the join', () async {
      fake.early = [(110, 39), (30, 39), (40, 0)];
      fake.states = [(50, 0), (60, 0), (70, 0), (80, 0), (90, 0), (100, 0)];
      await service.connect(network('Uni'));
      expect(fake.calls, hasLength(1));
      expect(fake.calls.single, [
        DBusObjectPath(_profile),
        DBusObjectPath(_device),
        DBusObjectPath(_accessPoint),
      ]);
    });

    test('a rejected sign-in is reported by kind', () async {
      fake.early = [(40, 0)];
      fake.states = [(50, 0), (120, 7)];
      await expectLater(
        service.connect(network('Uni')),
        throwsA(const WifiJoinFailure(WifiJoinFailureKind.signInRejected, 7)),
      );
    });

    test('a state change sent before the answer is not missed', () async {
      fake.early = [(40, 0), (120, 9)];
      await expectLater(
        service.connect(network('Uni')),
        throwsA(const WifiJoinFailure(WifiJoinFailureKind.signInSettingsUnusable, 9)),
      );
    });

    test('disconnected after the start, and a silent server', () async {
      fake.states = [(40, 0), (50, 0), (30, 8)];
      await expectLater(
        service.connect(network('Uni')),
        throwsA(const WifiJoinFailure(WifiJoinFailureKind.signInRejected, 8)),
      );
      fake.states = [(40, 0), (120, 11)];
      await expectLater(
        service.connect(network('Uni')),
        throwsA(const WifiJoinFailure(WifiJoinFailureKind.noAnswer, 11)),
      );
    });

    test('another device does not decide the join', () async {
      fake.elsewhere = [(40, 0), (120, 7)];
      fake.states = [(40, 0), (100, 0)];
      await service.connect(network('Uni'));
    });

    test('other reasons end in the general error', () async {
      fake.states = [(40, 0), (120, 53)];
      await expectLater(service.connect(network('Uni')), throwsStateError);
    });

    test('without an answer the join is left alone', () async {
      fake.states = [(40, 0), (50, 0)];
      final watch = Stopwatch()..start();
      await service.connect(network('Uni'));
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(500));
    });

    test('personal networks do not wait', () async {
      fake.states = [(40, 0), (120, 7)];
      await service.connect(network('Heim', security: WifiSecurity.wpaPersonal));
      expect(fake.calls, hasLength(1));
    });

    test('an unsaved enterprise network is never created here', () async {
      expect(network('Firma', saved: null).connectable, isFalse);
      await expectLater(service.connect(network('Firma', saved: null)), throwsStateError);
      expect(fake.calls, isEmpty);
    });
  });

  group('controller', () {
    test('a failed enterprise join is kept by network, without error', () async {
      final uni = network('Uni');
      final backend = FakeBackend(snapshotWith([uni]))
        ..failure = const WifiJoinFailure(WifiJoinFailureKind.signInRejected, 7);
      final container = ProviderContainer(
        overrides: [networkServiceProvider.overrideWithValue(backend)],
      );
      addTearDown(container.dispose);
      final keep = container.listen(networkConnectivityProvider, (_, _) {});
      addTearDown(keep.close);
      await Future<void>.delayed(Duration.zero);
      final controller = container.read(networkConnectivityProvider.notifier);
      await controller.connect(uni);
      var state = container.read(networkConnectivityProvider);
      expect(state.joinFailure, (identity: uni.identity, kind: WifiJoinFailureKind.signInRejected));
      expect(state.error, isNull);
      expect(state.busyNetworks, isEmpty);
      expect(state, isNot(state.copyWith(clearJoinFailure: true)));

      // A new attempt clears the old notice; joining clears it as well.
      backend.failure = null;
      await controller.connect(uni);
      expect(container.read(networkConnectivityProvider).joinFailure, isNull);
      backend.failure = const WifiJoinFailure(WifiJoinFailureKind.noAnswer, 11);
      await controller.connect(uni);
      expect(container.read(networkConnectivityProvider).joinFailure?.kind, WifiJoinFailureKind.noAnswer);
      backend.show(snapshotWith([network('Uni', connected: true)]));
      state = container.read(networkConnectivityProvider);
      expect(state.joinFailure, isNull);

      backend.failure = const WifiJoinFailure(WifiJoinFailureKind.signInSettingsUnusable, 9);
      await controller.connect(uni);
      controller.clearJoinFailure();
      expect(container.read(networkConnectivityProvider).joinFailure, isNull);
      expect(backend.connects, 4);
    });

    test('other errors stay general', () async {
      final uni = network('Uni');
      final backend = FakeBackend(snapshotWith([uni]))
        ..failure = StateError('The Wi-Fi network could not be joined');
      final container = ProviderContainer(
        overrides: [networkServiceProvider.overrideWithValue(backend)],
      );
      addTearDown(container.dispose);
      final keep = container.listen(networkConnectivityProvider, (_, _) {});
      addTearDown(keep.close);
      await Future<void>.delayed(Duration.zero);
      await container.read(networkConnectivityProvider.notifier).connect(uni);
      final state = container.read(networkConnectivityProvider);
      expect(state.joinFailure, isNull);
      expect(state.error, isNotNull);
    });
  });
}
