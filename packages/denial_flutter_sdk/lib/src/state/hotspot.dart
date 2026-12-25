import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/hotspot_service.dart';

@immutable
class HotspotState {
  const HotspotState({
    required this.snapshot,
    this.pending,
    this.failed = false,
  });

  final HotspotSnapshot snapshot;

  /// What it was asked to become, until it is or does not.
  final bool? pending;

  /// The last change did not come about.
  final bool failed;

  bool get switching =>
      pending != null || snapshot.phase == HotspotPhase.switching;

  @override
  bool operator ==(Object other) =>
      other is HotspotState &&
      other.snapshot == snapshot &&
      other.pending == pending &&
      other.failed == failed;

  @override
  int get hashCode => Object.hash(snapshot, pending, failed);
}

/// The hotspot Settings has set up, followed only while someone watches.
final hotspotProvider =
    NotifierProvider.autoDispose<HotspotController, HotspotState>(
      HotspotController.new,
    );

class HotspotController extends Notifier<HotspotState> {
  /// NetworkManager gives up on a hotspot long before this.
  static const _patience = Duration(seconds: 45);

  late HotspotService _service;
  Timer? _waiting;

  @override
  HotspotState build() {
    _service = ref.watch(hotspotServiceProvider);
    final service = _service;
    final subscription = service.snapshots.listen(_follow);
    ref.onDispose(() {
      unawaited(subscription.cancel());
      _waiting?.cancel();
      service.unwatch();
    });
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(service.watch());
    });
    return HotspotState(snapshot: service.current);
  }

  /// Starts or stops the hotspot. Without one set up, or with Wi-Fi blocked,
  /// there is nothing to start.
  Future<void> toggle() async {
    final snapshot = state.snapshot;
    if (state.switching) return;
    final wanted = snapshot.phase != HotspotPhase.on;
    if (wanted && !(snapshot.configured && !snapshot.blocked)) return;
    state = HotspotState(snapshot: snapshot, pending: wanted);
    _waiting?.cancel();
    _waiting = Timer(_patience, () => _settle(failed: true));
    try {
      await (wanted ? _service.turnOn() : _service.turnOff());
    } on Object {
      if (ref.mounted) _settle(failed: true);
      return;
    }
    if (!ref.mounted) return;
    final now = await _service.read();
    if (!ref.mounted || state.pending == null) return;
    // It was accepted and is gone again already.
    if (now.phase == HotspotPhase.off) _settle(failed: wanted);
  }

  void _follow(HotspotSnapshot snapshot) {
    if (!ref.mounted) return;
    final before = state.snapshot.phase;
    state = HotspotState(
      snapshot: snapshot,
      pending: state.pending,
      failed: state.failed,
    );
    switch (state.pending) {
      case true when snapshot.phase == HotspotPhase.on:
        _settle(failed: false);
      case true
          when snapshot.phase == HotspotPhase.off &&
              before == HotspotPhase.switching:
        _settle(failed: true);
      case false when snapshot.phase == HotspotPhase.off:
        _settle(failed: false);
      default:
    }
  }

  void _settle({required bool failed}) {
    _waiting?.cancel();
    _waiting = null;
    state = HotspotState(snapshot: state.snapshot, failed: failed);
  }
}
