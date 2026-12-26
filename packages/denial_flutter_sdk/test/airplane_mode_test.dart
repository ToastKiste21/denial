import 'dart:async';

import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/src/services/mobile_network_snapshot.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Wifi extends NetworkConnectivityController {
  @override
  NetworkConnectivityState build() => NetworkConnectivityState.initial();
}

class _Bluetooth extends BluetoothController {
  @override
  BluetoothState build() => BluetoothState.initial();
}

class _Settings implements SettingsStore {
  @override
  Future<ShellSettings?> read() async => const ShellSettings();
  @override
  Future<void> write(ShellSettings settings) async {}
}

class _Emergency implements EmergencyCallService {
  @override
  EmergencyCallSnapshot current = const EmergencyCallSnapshot();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// dmail's modem: what it was told, and whether it takes it.
class _Modem implements MobileNetworkService {
  final List<bool> told = [];
  bool takes = true;
  final updates = StreamController<MobileNetworkSnapshot>.broadcast(sync: true);

  @override
  Future<void> setRadioPowered(bool powered) async {
    told.add(powered);
    if (!takes) throw StateError('refused');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Phone {
  _Phone() {
    container = ProviderContainer(
      overrides: [
        networkConnectivityProvider.overrideWith(_Wifi.new),
        bluetoothProvider.overrideWith(_Bluetooth.new),
        settingsStoreProvider.overrideWithValue(_Settings()),
        emergencyCallServiceProvider.overrideWithValue(emergency),
        mobileNetworkServiceProvider.overrideWithValue(modem),
        mobileNetworkProvider.overrideWith((ref) => modem.updates.stream),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(mobileNetworkProvider, (_, _) {})
      ..listen(airplaneModeProvider, (_, _) {});
  }

  final modem = _Modem();
  final emergency = _Emergency();
  late final ProviderContainer container;

  Future<void> says(String state, {bool radio = true}) async {
    modem.updates.add(
      dmailNetworkSnapshot(
        state: state,
        technology: 'none',
        signal: 0,
        operatorName: '',
        pinRetries: 3,
        dataEnabled: false,
        dataState: 'off',
        radioPowered: radio,
      ),
    );
    await settle();
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> turn({required bool on}) =>
      container.read(airplaneModeProvider.notifier).setEnabled(on);

  AirplaneModeState get airplane => container.read(airplaneModeProvider);
}

void main() {
  test('a modem that failed is told of airplane mode too', () async {
    final phone = _Phone();
    await phone.says('failed');
    await phone.turn(on: true);
    expect(phone.modem.told, [false]);
    expect(phone.airplane.enabled, isTrue);
    expect(phone.airplane.cellularMayBeOn, isFalse);
    await phone.says('off', radio: false);
    await phone.turn(on: false);
    expect(phone.modem.told, [false, true]);
  });

  test('says so while the modem does not take it', () async {
    final phone = _Phone();
    await phone.says('registered');
    phone.modem.takes = false;
    await phone.turn(on: true);
    expect(phone.airplane.enabled, isTrue);
    expect(phone.airplane.cellularMayBeOn, isTrue);
    // The next report of a radio that is on does not turn it into "off".
    await phone.says('registered');
    expect(phone.airplane.enabled, isTrue);
    expect(phone.airplane.cellularMayBeOn, isTrue);
    await phone.says('off', radio: false);
    expect(phone.airplane.enabled, isTrue);
    expect(phone.airplane.cellularMayBeOn, isFalse);
  });

  test('a modem that comes back is told once more, and only once', () async {
    final phone = _Phone();
    await phone.says('registered');
    await phone.turn(on: true);
    await phone.says('off', radio: false);
    await phone.says('failed');
    phone.modem.takes = false;
    await phone.says('starting');
    expect(phone.modem.told, [false]);
    await phone.says('searching');
    await phone.says('registered');
    expect(phone.modem.told, [false, false]);
    expect(phone.airplane.enabled, isTrue);
    expect(phone.airplane.cellularMayBeOn, isTrue);
  });

  test(
    'a radio an emergency call or someone else turned on stays on',
    () async {
      final phone = _Phone();
      await phone.says('registered');
      await phone.turn(on: true);
      await phone.says('off', radio: false);
      await phone.says('starting');
      phone.emergency.current = const EmergencyCallSnapshot(
        phase: EmergencyCallPhase.preparing,
      );
      await phone.says('searching');
      expect(phone.modem.told, [false]);
      expect(phone.airplane.enabled, isFalse);

      final other = _Phone();
      await other.says('registered');
      await other.turn(on: true);
      await other.says('off', radio: false);
      await other.says('registered');
      expect(other.modem.told, [false]);
      expect(other.airplane.enabled, isFalse);
    },
  );

  test('AirplaneModeState encodes and decodes persisted values', () {
    const original = AirplaneModeState(
      enabled: true,
      busy: true,
      restoreWifi: true,
      restoreBluetooth: false,
    );

    final decoded = AirplaneModeState.decode(original.encode());
    expect(decoded, isNotNull);
    expect(decoded!.enabled, isTrue);
    expect(decoded.busy, isFalse);
    expect(decoded.restoreWifi, isTrue);
    expect(decoded.restoreBluetooth, isFalse);
  });

  test('AirplaneModeState.decode ignores malformed or missing values', () {
    expect(AirplaneModeState.decode(null), isNull);
    expect(AirplaneModeState.decode(''), isNull);
    expect(AirplaneModeState.decode(42), isNull);
    expect(AirplaneModeState.decode('{bad json'), isNull);
    expect(AirplaneModeState.decode('[]'), isNull);
    expect(AirplaneModeState.decode('{}'), isNull);
    expect(AirplaneModeState.decode('{"enabled":"yes"}'), isNull);

    final minimal = AirplaneModeState.decode('{"enabled":false}');
    expect(minimal, isNotNull);
    expect(minimal!.enabled, isFalse);
    expect(minimal.restoreWifi, isFalse);
    expect(minimal.restoreBluetooth, isFalse);
  });
}
