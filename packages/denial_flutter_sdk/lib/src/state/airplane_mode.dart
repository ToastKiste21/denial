import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/emergency_call_service.dart';
import '../services/mobile_network_service.dart';
import '../settings/settings_controller.dart';
import 'bluetooth.dart';
import 'network_connectivity.dart';
import 'notifier_lifecycle.dart';

/// Persisted airplane-mode preference and pre-flight radio states stored in
/// `ShellSettings.plugins` under [settingsOptionId].
@immutable
class AirplaneModeState {
  const AirplaneModeState({
    required this.enabled,
    this.busy = false,
    this.restoreWifi = false,
    this.restoreBluetooth = false,
    this.cellularMayBeOn = false,
  });

  static const String settingsOptionId = 'denial.airplane_mode';

  final bool enabled;
  final bool busy;
  final bool restoreWifi;
  final bool restoreBluetooth;

  /// Airplane mode is on, and the modem did not take it: it may still send.
  final bool cellularMayBeOn;

  static AirplaneModeState? decode(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) return null;
      final enabled = decoded['enabled'];
      if (enabled is! bool) return null;
      return AirplaneModeState(
        enabled: enabled,
        restoreWifi: decoded['restoreWifi'] == true,
        restoreBluetooth: decoded['restoreBluetooth'] == true,
      );
    } on Object {
      return null;
    }
  }

  String encode() => jsonEncode(<String, Object>{
    'enabled': enabled,
    'restoreWifi': restoreWifi,
    'restoreBluetooth': restoreBluetooth,
  });

  AirplaneModeState copyWith({
    bool? enabled,
    bool? busy,
    bool? restoreWifi,
    bool? restoreBluetooth,
    bool? cellularMayBeOn,
  }) {
    return AirplaneModeState(
      enabled: enabled ?? this.enabled,
      busy: busy ?? this.busy,
      restoreWifi: restoreWifi ?? this.restoreWifi,
      restoreBluetooth: restoreBluetooth ?? this.restoreBluetooth,
      cellularMayBeOn: cellularMayBeOn ?? this.cellularMayBeOn,
    );
  }
}

final airplaneModeProvider =
    NotifierProvider<AirplaneModeController, AirplaneModeState>(
      AirplaneModeController.new,
    );

/// Coordinates cellular (`dmail` / ModemManager), Wi-Fi (NetworkManager / iwd),
/// and Bluetooth (BlueZ) for airplane mode.
///
/// Turning airplane mode on disables all active radios while remembering
/// whether Wi-Fi and Bluetooth were on. The user remains free to re-enable
/// Wi-Fi or Bluetooth mid-flight while cellular stays off; turning airplane
/// mode off re-enables cellular and restores previously enabled radios.
class AirplaneModeController extends Notifier<AirplaneModeState>
    with NotifierLifecycle<AirplaneModeState> {
  late int _buildGeneration;

  /// Airplane mode was turned on here and the modem has been away since: once
  /// it is back it is told again, once.
  bool _tellReturningModem = false;

  @override
  AirplaneModeState build() {
    _buildGeneration = beginBuildGeneration();
    _tellReturningModem = false;
    final saved = AirplaneModeState.decode(
      ref
          .read(shellSettingsProvider)
          .plugins
          .values[AirplaneModeState.settingsOptionId],
    );
    final mobile = ref.read(mobileNetworkProvider).value;
    final modemOff =
        mobile != null && mobile.modemPath != null && !mobile.radioPowered;

    ref.listen<Object?>(
      shellSettingsProvider.select(
        (settings) =>
            settings.plugins.values[AirplaneModeState.settingsOptionId],
      ),
      (_, raw) {
        if (state.busy) return;
        final decoded = AirplaneModeState.decode(raw);
        if (decoded != null &&
            (decoded.enabled != state.enabled ||
                decoded.restoreWifi != state.restoreWifi ||
                decoded.restoreBluetooth != state.restoreBluetooth)) {
          state = decoded;
        }
      },
    );

    ref.listen<AsyncValue<MobileNetworkSnapshot>>(mobileNetworkProvider, (
      _,
      next,
    ) {
      if (state.busy) return;
      final snapshot = next.value;
      if (snapshot == null) return;
      if (snapshot.phase != MobileModemPhase.ready) {
        // A modem that crashed or starts knows nothing of airplane mode yet.
        if (_wished && state.enabled) {
          _tellReturningModem = true;
          return;
        }
      }
      if (snapshot.modemPath == null) return;
      if (!snapshot.radioPowered) {
        _tellReturningModem = false;
        if (!state.enabled || state.cellularMayBeOn) {
          state = state.copyWith(enabled: true, cellularMayBeOn: false);
        }
      } else if (state.enabled) {
        if (_tellReturningModem && !_emergencyUnderWay) {
          _tellReturningModem = false;
          unawaited(_tellModemAgain());
        } else if (!state.cellularMayBeOn || _emergencyUnderWay) {
          // Someone else turned the radio on.
          _wished = false;
          _tellReturningModem = false;
          state = state.copyWith(enabled: false, cellularMayBeOn: false);
        }
      }
    });

    return AirplaneModeState(
      enabled: (saved?.enabled ?? false) || modemOff,
      restoreWifi: saved?.restoreWifi ?? false,
      restoreBluetooth: saved?.restoreBluetooth ?? false,
    );
  }

  /// Whether the user turned airplane mode on since this was built. A saved
  /// one may be older than what turned the radio on again.
  bool _wished = false;

  /// An emergency call turns the radio on for itself.
  bool get _emergencyUnderWay =>
      ref.read(emergencyCallServiceProvider).current.phase.underWay;

  Future<void> _tellModemAgain() async {
    final generation = _buildGeneration;
    state = state.copyWith(busy: true);
    final told = await _setCellular(false);
    if (isBuildGenerationActive(generation)) {
      state = state.copyWith(busy: false, cellularMayBeOn: !told);
    }
  }

  Future<bool> _setCellular(bool powered) async {
    try {
      await ref.read(mobileNetworkServiceProvider).setRadioPowered(powered);
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> toggle() => setEnabled(!state.enabled);

  Future<void> setEnabled(bool enabled) async {
    if (state.busy || state.enabled == enabled) return;
    final generation = _buildGeneration;

    final networkState = ref.read(networkConnectivityProvider);
    final bluetoothState = ref.read(bluetoothProvider);
    final mobileState =
        ref.read(mobileNetworkProvider).value ?? const MobileNetworkSnapshot();

    final restoreWifi = enabled
        ? networkState.snapshot.wirelessEnabled
        : state.restoreWifi;
    final restoreBluetooth = enabled
        ? bluetoothState.powered
        : state.restoreBluetooth;

    final persisted = AirplaneModeState(
      enabled: enabled,
      restoreWifi: enabled ? restoreWifi : false,
      restoreBluetooth: enabled ? restoreBluetooth : false,
    );

    state = persisted.copyWith(busy: true);
    ref
        .read(shellSettingsProvider.notifier)
        .setPluginOption(
          AirplaneModeState.settingsOptionId,
          persisted.encode(),
        );

    _wished = enabled;
    final served = mobileState.phase != MobileModemPhase.absent;
    // Told even when it says it failed: it still takes the wish, or says no.
    final hasModem = served || mobileState.modemPath != null;
    _tellReturningModem =
        enabled && mobileState.phase != MobileModemPhase.ready;
    var cellularTold = !hasModem;

    final tasks = <Future<void>>[];

    Future<void> runBestEffort(Future<void> Function() action) async {
      try {
        await action();
      } on Object {
        // Individual radio failure must not block the remaining radios.
      }
    }

    if (enabled) {
      if (hasModem) {
        tasks.add(
          _setCellular(false).then((told) {
            // Without its service nothing says that the radio is off.
            cellularTold = told && served;
          }),
        );
      }
      if (networkState.snapshot.serviceAvailable &&
          networkState.snapshot.wifiDeviceAvailable &&
          networkState.snapshot.wirelessEnabled) {
        tasks.add(
          runBestEffort(
            () => ref
                .read(networkConnectivityProvider.notifier)
                .setWirelessEnabled(false),
          ),
        );
      }
      if (bluetoothState.available && bluetoothState.powered) {
        tasks.add(
          runBestEffort(
            () => ref.read(bluetoothProvider.notifier).setPowered(false),
          ),
        );
      }
    } else {
      if (hasModem) tasks.add(_setCellular(true));
      if (restoreWifi &&
          networkState.snapshot.serviceAvailable &&
          networkState.snapshot.wifiDeviceAvailable &&
          !networkState.snapshot.wirelessEnabled) {
        tasks.add(
          runBestEffort(
            () => ref
                .read(networkConnectivityProvider.notifier)
                .setWirelessEnabled(true),
          ),
        );
      }
      if (restoreBluetooth &&
          bluetoothState.available &&
          !bluetoothState.powered) {
        tasks.add(
          runBestEffort(
            () => ref.read(bluetoothProvider.notifier).setPowered(true),
          ),
        );
      }
    }

    await Future.wait<void>(tasks);
    if (isBuildGenerationActive(generation)) {
      state = state.copyWith(
        busy: false,
        cellularMayBeOn: enabled && !cellularTold,
      );
    }
  }
}
