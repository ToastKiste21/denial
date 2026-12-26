import 'dart:async';

import 'package:denial_desktop/src/state/emergency_call.dart';
import 'package:denial_flutter_sdk/system_services.dart';

/// dmail's side of an emergency call as the test tells it. It reaches no bus
/// and no modem, and counts what it was asked.
class FakeEmergency extends EmergencyCallService {
  FakeEmergency({bool there = true})
    : _there = there,
      super(system: null, session: null) {
    current = EmergencyCallSnapshot(service: there, numbers: _numbers(there));
  }

  static List<String> _numbers(bool there) =>
      there ? const ['112', '110', '911'] : const [];

  final _changes = StreamController<EmergencyCallSnapshot>.broadcast(
    sync: true,
  );
  final List<String> asked = <String>[];
  bool _there;
  int _since = 100;
  Object? refusal;

  /// How long dmail takes to answer a dial.
  Duration delay = Duration.zero;
  bool followed = true;
  bool awake = false;
  bool speakerWorks = true;

  @override
  Stream<EmergencyCallSnapshot> get snapshots => _changes.stream;

  @override
  Future<void> start() async {}

  @override
  Future<void> refresh() async {}

  void appear() {
    _there = true;
    say(EmergencyCallPhase.idle);
  }

  void say(
    EmergencyCallPhase phase, {
    EmergencyCallReason reason = EmergencyCallReason.none,
    EmergencyCallSound sound = EmergencyCallSound.unproven,
    int attempt = 1,
    int connected = 0,
    int callback = 0,
    bool rehearsal = false,
    String number = '112',
    IncomingCall? incoming,
    IncomingCall? answered,
  }) {
    current = EmergencyCallSnapshot(
      service: _there,
      phase: phase,
      number: phase == EmergencyCallPhase.idle ? '' : number,
      rehearsal: rehearsal,
      attempt: attempt,
      reason: reason,
      sound: sound,
      since: _since,
      connected: connected,
      callback: callback,
      numbers: _numbers(_there),
      incoming: incoming,
      answered: answered,
    );
    _changes.add(current);
  }

  @override
  Future<bool> dial(String number) async {
    if (!_there) throw const EmergencyServiceMissing();
    asked.add('dial $number');
    _since++;
    final (refusal, followed) = (this.refusal, this.followed);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (refusal case final refusal?) throw refusal;
    return followed;
  }

  @override
  Future<void> end() async {
    if (!_there) throw const EmergencyServiceMissing();
    asked.add('end');
  }

  @override
  Future<void> answer(int id) async => asked.add('answer $id');
  @override
  Future<void> decline(int id) async => asked.add('decline $id');
  @override
  Future<void> hangUp(int id) async => asked.add('hang up $id');
  @override
  Future<void> keepAwake(bool awake) async => this.awake = awake;

  @override
  Future<bool> setSpeaker(bool on) async {
    asked.add('speaker $on');
    return speakerWorks;
  }

  @override
  Future<void> dispose() => _changes.close();
}

/// Whether the rest of the phone would be muted now.
class FakeQuiet implements EmergencyQuiet {
  bool quiet = false;

  @override
  void impose() => quiet = true;
  @override
  void lift() => quiet = false;
}

/// The phone's sound with the streams the test gives it.
class FakeAudio implements AudioService {
  final streams = StreamController<List<AppAudioStream>>.broadcast(sync: true);
  final Map<int, bool> muted = <int, bool>{};
  int looked = 0;

  @override
  Stream<List<AppAudioStream>> get appStreamStates => streams.stream;
  @override
  void requestAppStreams() => looked++;
  @override
  void muteAppStream(int streamId, bool muted) => this.muted[streamId] = muted;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
