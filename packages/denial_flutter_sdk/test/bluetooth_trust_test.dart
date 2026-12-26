import 'dart:async';

import 'package:denial_flutter_sdk/src/services/bluetooth_backend.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _headset = '/org/bluez/hci0/dev_1';

BluetoothDeviceInfo _device({bool paired = false, bool trusted = false}) =>
    BluetoothDeviceInfo(
      objectPath: _headset,
      adapterPath: '/org/bluez/hci0',
      address: 'address',
      name: 'Headset',
      icon: '',
      connected: false,
      paired: paired,
      trusted: trusted,
      blocked: false,
      servicesResolved: false,
      signalStrength: null,
    );

/// No Bluetooth service is reached.
class _Backend implements BluetoothBackend {
  final _snapshots = StreamController<BluetoothSnapshot>.broadcast(sync: true);
  final _requests = StreamController<BluetoothPairingRequest?>.broadcast(
    sync: true,
  );
  final List<bool> answers = [];
  final List<String> trusted = [];
  bool pairs = true;

  @override
  Stream<BluetoothSnapshot> get snapshots => _snapshots.stream;
  @override
  Stream<BluetoothPairingRequest?> get pairingRequests => _requests.stream;
  @override
  BluetoothSnapshot currentSnapshot = const BluetoothSnapshot.unavailable();
  @override
  BluetoothPairingRequest? currentPairingRequest;
  @override
  Future<void> start() async {}
  @override
  Future<void> pair(BluetoothDeviceInfo device) async {
    if (!pairs) throw StateError('refused');
  }

  @override
  Future<void> setTrusted(BluetoothDeviceInfo device, bool value) async =>
      trusted.add('${device.objectPath} $value');
  @override
  void respondToPairing(int id, {required bool accepted, String? response}) =>
      answers.add(accepted);

  void sees(BluetoothDeviceInfo? device) => _snapshots.add(
    BluetoothSnapshot(
      serviceAvailable: true,
      available: true,
      adapterPath: '/org/bluez/hci0',
      adapterName: 'Phone',
      powered: true,
      discovering: false,
      pairable: true,
      devices: [?device],
    ),
  );

  void asks(BluetoothPairingRequestKind kind) => _requests.add(
    BluetoothPairingRequest(
      id: 1,
      kind: kind,
      devicePath: _headset,
      address: 'address',
      deviceName: 'Headset',
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Backend backend;
  late BluetoothController bluetooth;

  setUp(() async {
    backend = _Backend();
    final container = ProviderContainer(
      overrides: [bluetoothServiceProvider.overrideWithValue(backend)],
    );
    addTearDown(container.dispose);
    container.listen(bluetoothProvider, (_, _) {});
    bluetooth = container.read(bluetoothProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    backend.sees(_device());
  });

  test('a device whose pairing was accepted is trusted once paired', () {
    backend.asks(BluetoothPairingRequestKind.confirmation);
    bluetooth.respondToPairing(accepted: true);
    backend.sees(_device());
    expect(backend.trusted, isEmpty);
    backend
      ..sees(_device(paired: true))
      ..sees(_device(paired: true));
    expect(backend.trusted, ['$_headset true']);
  });

  test('a rejected one is not', () {
    backend.asks(BluetoothPairingRequestKind.confirmation);
    bluetooth.respondToPairing(accepted: false);
    backend.sees(_device(paired: true));
    expect(backend.answers, [false]);
    expect(backend.trusted, isEmpty);
  });

  test('letting a device use a service does not trust it', () {
    backend.sees(_device(paired: true));
    backend.asks(BluetoothPairingRequestKind.serviceAuthorization);
    bluetooth.respondToPairing(accepted: true);
    backend.sees(_device(paired: true));
    expect(backend.trusted, isEmpty);
  });

  test('a pairing that failed is forgotten with its device', () {
    backend.asks(BluetoothPairingRequestKind.authorization);
    bluetooth.respondToPairing(accepted: true);
    backend
      ..sees(null)
      ..sees(_device(paired: true));
    expect(backend.trusted, isEmpty);
  });

  test('pairing from here trusts the device, unless it failed', () async {
    backend.pairs = false;
    await bluetooth.pair(_device());
    expect(backend.trusted, isEmpty);
    backend.pairs = true;
    await bluetooth.pair(_device());
    expect(backend.trusted, ['$_headset true']);
  });
}
