import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/nfc_service.dart';

@immutable
class NfcState {
  const NfcState({
    required this.reading,
    this.switching = false,
    this.failed = false,
  });

  final NfcReading reading;

  /// Asked to turn on or off, and it is not there yet.
  final bool switching;

  /// The last change did not come about.
  final bool failed;

  @override
  bool operator ==(Object other) =>
      other is NfcState &&
      other.reading == reading &&
      other.switching == switching &&
      other.failed == failed;

  @override
  int get hashCode => Object.hash(reading, switching, failed);
}

/// Android's NFC, read when someone starts to watch it: nothing announces a
/// change, and nobody asks while the shade is closed.
final nfcProvider = NotifierProvider.autoDispose<NfcController, NfcState>(
  NfcController.new,
);

class NfcController extends Notifier<NfcState> {
  static const _step = Duration(seconds: 1);
  static const _steps = 10;

  late NfcService _service;

  @override
  NfcState build() {
    _service = ref.watch(nfcServiceProvider);
    scheduleMicrotask(refresh);
    return NfcState(reading: _service.last);
  }

  Future<void> refresh() async {
    if (!ref.mounted || state.switching) return;
    final reading = await _service.read();
    if (!ref.mounted || state.switching) return;
    state = NfcState(reading: reading);
  }

  /// Turns NFC on or off and follows Android until it has.
  Future<void> toggle() async {
    final before = state.reading;
    if (state.switching || !before.switchable) return;
    final wanted = before.phase == NfcPhase.on ? NfcPhase.off : NfcPhase.on;
    state = NfcState(reading: before, switching: true);
    final accepted = await _service.set(wanted == NfcPhase.on);
    var reading = before;
    for (var step = 0; step <= _steps; step += 1) {
      if (!ref.mounted) return;
      reading = await _service.read();
      if (!ref.mounted) return;
      if (reading.phase == wanted || !accepted || step == _steps) break;
      state = NfcState(reading: reading, switching: true);
      await Future<void>.delayed(_step);
    }
    state = NfcState(reading: reading, failed: reading.phase != wanted);
  }
}
