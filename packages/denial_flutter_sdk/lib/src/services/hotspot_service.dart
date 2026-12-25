import 'dart:async';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The hotspot is one saved NetworkManager connection, which Settings makes
/// and knows by this UUID. The shell only starts and stops it.
const hotspotConnectionUuid = '9be0f6ac-9b3e-4512-a1ef-4696351a993e';

final hotspotServiceProvider = Provider<HotspotService>((ref) {
  final service = HotspotService();
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

enum HotspotPhase { off, switching, on }

@immutable
class HotspotSnapshot {
  const HotspotSnapshot({
    this.supported = false,
    this.configured = false,
    this.blocked = false,
    this.phase = HotspotPhase.off,
  });

  /// A Wi-Fi adapter here can be an access point.
  final bool supported;

  /// Settings has made the connection.
  final bool configured;

  /// A hardware switch holds Wi-Fi off, and no hotspot starts.
  final bool blocked;
  final HotspotPhase phase;

  @override
  bool operator ==(Object other) =>
      other is HotspotSnapshot &&
      other.supported == supported &&
      other.configured == configured &&
      other.blocked == blocked &&
      other.phase == phase;

  @override
  int get hashCode => Object.hash(supported, configured, blocked, phase);
}

class HotspotService {
  HotspotService({DBusClient? client})
    : _client = client ?? DBusClient.system();

  static const String _name = 'org.freedesktop.NetworkManager';
  static const String _root = '/org/freedesktop/NetworkManager';
  static const String _settings = '$_root/Settings';
  static const Duration _readTimeout = Duration(seconds: 4);
  static const Duration _callTimeout = Duration(seconds: 25);
  static const Duration _coalesce = Duration(milliseconds: 55);
  static const int _wifiDevice = 2;

  /// `NM_WIFI_DEVICE_CAP_AP`.
  static const int _accessPointCapability = 0x40;

  /// `NM_DEVICE_STATE_DISCONNECTED`: from here on the adapter takes a
  /// connection.
  static const int _ready = 30;

  /// How long the adapter may take to get there after Wi-Fi was off.
  static const Duration _radioPatience = Duration(seconds: 15);

  final DBusClient _client;
  final _snapshots = StreamController<HotspotSnapshot>.broadcast(sync: true);
  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _refresh;
  bool _watching = false;
  bool _disposed = false;

  String? _device;
  String? _connection;
  String? _active;

  /// What was last read, for the next one who watches to start from.
  HotspotSnapshot current = const HotspotSnapshot();

  Stream<HotspotSnapshot> get snapshots => _snapshots.stream;

  /// Reads the state and follows NetworkManager until [unwatch].
  Future<void> watch() {
    if (!_watching && !_disposed) {
      _watching = true;
      // Access points announce their signal all the time under paths of
      // their own; nothing here listens to those.
      _subscriptions.addAll([
        DBusSignalStream(
          _client,
          sender: _name,
          interface: 'org.freedesktop.DBus.Properties',
          name: 'PropertiesChanged',
          path: DBusObjectPath(_root),
        ).listen((_) => _readSoon(), onError: (Object _) {}),
        DBusSignalStream(
          _client,
          sender: _name,
          interface: '$_name.Connection.Active',
          name: 'StateChanged',
        ).listen((_) => _readSoon(), onError: (Object _) {}),
        DBusSignalStream(
          _client,
          sender: _name,
          interface: '$_name.Settings',
          path: DBusObjectPath(_settings),
        ).listen((_) => _readSoon(), onError: (Object _) {}),
      ]);
    }
    return read();
  }

  void unwatch() {
    _watching = false;
    _refresh?.cancel();
    _refresh = null;
    for (final subscription in _subscriptions) {
      subscription.cancel().ignore();
    }
    _subscriptions.clear();
  }

  void _readSoon() {
    if (!_watching || _disposed) return;
    _refresh ??= Timer(_coalesce, () {
      _refresh = null;
      unawaited(read());
    });
  }

  Future<HotspotSnapshot> read() async {
    HotspotSnapshot next;
    try {
      next = await _read();
    } on Object {
      next = const HotspotSnapshot();
    }
    if (_disposed) return next;
    if (next != current) {
      current = next;
      _snapshots.add(next);
    }
    return next;
  }

  Future<HotspotSnapshot> _read() async {
    // Asking an absent NetworkManager could start it beside another manager.
    if (!await _client.nameHasOwner(_name).timeout(_readTimeout)) {
      return const HotspotSnapshot();
    }
    final manager = await _object(_root)
        .getAllProperties(_name)
        .timeout(_readTimeout);
    _device = await _accessPointDevice(manager['Devices']);
    if (_device == null) return const HotspotSnapshot();
    _connection = await _savedConnection();
    final active = await _activeConnection(manager['ActiveConnections']);
    _active = active?.path;
    return HotspotSnapshot(
      supported: true,
      configured: _connection != null,
      blocked: manager['WirelessHardwareEnabled'] == const DBusBoolean(false),
      phase: active?.phase ?? HotspotPhase.off,
    );
  }

  Future<String?> _accessPointDevice(DBusValue? devices) async {
    for (final path in _paths(devices)) {
      final type = await _uint(path, '$_name.Device', 'DeviceType');
      if (type != _wifiDevice) continue;
      final capabilities = await _uint(
        path,
        '$_name.Device.Wireless',
        'WirelessCapabilities',
      );
      if (capabilities & _accessPointCapability != 0) return path;
    }
    return null;
  }

  Future<String?> _savedConnection() async {
    try {
      final reply = await _object(_settings)
          .callMethod('$_name.Settings', 'GetConnectionByUuid', const [
            DBusString(hotspotConnectionUuid),
          ], replySignature: DBusSignature('o'))
          .timeout(_readTimeout);
      return reply.returnValues.first.asObjectPath().value;
    } on DBusMethodResponseException {
      return null;
    }
  }

  Future<({String path, HotspotPhase phase})?> _activeConnection(
    DBusValue? connections,
  ) async {
    for (final path in _paths(connections)) {
      final Map<String, DBusValue> values;
      try {
        values = await _object(path)
            .getAllProperties('$_name.Connection.Active')
            .timeout(_readTimeout);
      } on DBusMethodResponseException {
        // It went while it was being read.
        continue;
      }
      if (values['Uuid'] != const DBusString(hotspotConnectionUuid)) continue;
      final phase = switch (values['State']) {
        DBusUint32(value: 1 || 3) => HotspotPhase.switching,
        DBusUint32(value: 2) => HotspotPhase.on,
        _ => HotspotPhase.off,
      };
      return (path: path, phase: phase);
    }
    return null;
  }

  /// Starts the saved connection, and turns Wi-Fi on for it, as Settings
  /// does. It is on once [snapshots] says so.
  Future<void> turnOn() async {
    final connection = _connection;
    final device = _device;
    if (connection == null || device == null) {
      throw StateError('No hotspot is set up');
    }
    await _turnRadioOn(device);
    await _object(_root)
        .callMethod(_name, 'ActivateConnection', [
          DBusObjectPath(connection),
          DBusObjectPath(device),
          DBusObjectPath('/'),
        ], replySignature: DBusSignature('o'))
        .timeout(_callTimeout);
  }

  /// Returns once the adapter takes a connection.
  Future<void> _turnRadioOn(String device) async {
    final ready = Completer<void>();
    final changes =
        DBusSignalStream(
          _client,
          sender: _name,
          interface: '$_name.Device',
          name: 'StateChanged',
          path: DBusObjectPath(device),
        ).listen((signal) {
          final state = signal.values.firstOrNull;
          if (state is DBusUint32 &&
              state.value >= _ready &&
              !ready.isCompleted) {
            ready.complete();
          }
        }, onError: (Object _) {});
    try {
      if (await _uint(device, '$_name.Device', 'State') >= _ready) return;
      await _object(_root)
          .setProperty(_name, 'WirelessEnabled', const DBusBoolean(true))
          .timeout(_callTimeout);
      await ready.future.timeout(_radioPatience);
    } finally {
      changes.cancel().ignore();
    }
  }

  Future<void> turnOff() async {
    final active = _active;
    if (active == null) return;
    await _object(_root)
        .callMethod(_name, 'DeactivateConnection', [
          DBusObjectPath(active),
        ], replySignature: DBusSignature(''))
        .timeout(_callTimeout);
  }

  Future<int> _uint(String path, String interface, String name) async {
    try {
      final value = await _object(path)
          .getProperty(interface, name)
          .timeout(_readTimeout);
      return value is DBusUint32 ? value.value : 0;
    } on DBusMethodResponseException {
      return 0;
    }
  }

  static Iterable<String> _paths(DBusValue? value) =>
      value is DBusArray && value.signature == DBusSignature('ao')
      ? value.asObjectPathArray().map((path) => path.value)
      : const <String>[];

  DBusRemoteObject _object(String path) =>
      DBusRemoteObject(_client, name: _name, path: DBusObjectPath(path));

  Future<void> dispose() async {
    if (_disposed) return;
    unwatch();
    _disposed = true;
    await _snapshots.close();
    await _client.close();
  }
}
