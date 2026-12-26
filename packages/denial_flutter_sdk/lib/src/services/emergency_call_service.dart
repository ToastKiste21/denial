import 'dart:async';
import 'dart:io' show File;

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mobile_network_service.dart' show dmailName, dmailPath;

/// Emergency calls through dmail's `org.dmail.Emergency1`, on phones whose
/// modem dmail drives.
///
/// Dialling never waits for the SIM's PIN, the radio, mobile data or a tested
/// voice path: dmail sees to what the call needs and keeps trying. What comes
/// of it is in [EmergencyCallSnapshot], as dmail says it.
final emergencyCallServiceProvider = Provider<EmergencyCallService>((ref) {
  final service = EmergencyCallService();
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

enum EmergencyCallPhase {
  /// None, or none since the phone started.
  idle,

  /// The modem or its radio starts.
  preparing,

  /// The modem calls, or looks for a network that takes the call.
  dialing,
  ringing,
  connected,

  /// The last attempt did not get through; the next one follows by itself.
  again,

  /// Over: hung up by either side.
  ended,

  /// Nothing got through, and dmail tries no more.
  failed;

  bool get underWay => switch (this) {
    preparing || dialing || ringing || connected || again => true,
    _ => false,
  };
}

/// Why the last attempt, or all of it, came to nothing.
enum EmergencyCallReason {
  none,
  noModem,
  modemSilent,
  radio,
  refused,
  simLocked,
  noSim,
  hungUp,
  byUser,
}

enum EmergencyCallSound {
  /// The way of the sound was tested on this phone.
  ready,

  /// It is there, untested.
  unproven,

  /// The call would be silent.
  none,
}

/// A call that came in: after an emergency call the control centre may call
/// back.
@immutable
class IncomingCall {
  const IncomingCall({required this.id, required this.number});
  final int id;

  /// Empty when withheld.
  final String number;

  @override
  bool operator ==(Object other) =>
      other is IncomingCall && other.id == id && other.number == number;
  @override
  int get hashCode => Object.hash(id, number);
}

@immutable
class EmergencyCallSnapshot {
  const EmergencyCallSnapshot({
    this.service = false,
    this.phase = EmergencyCallPhase.idle,
    this.number = '',
    this.rehearsal = false,
    this.attempt = 0,
    this.reason = EmergencyCallReason.none,
    this.sound = EmergencyCallSound.none,
    this.since = 0,
    this.connected = 0,
    this.callback = 0,
    this.numbers = const <String>[],
    this.incoming,
    this.answered,
  });

  /// dmail is on the bus and can place emergency calls.
  final bool service;
  final EmergencyCallPhase phase;
  final String number;

  /// An ordinary call that takes the same steps, to try them out.
  final bool rehearsal;
  final int attempt;
  final EmergencyCallReason reason;
  final EmergencyCallSound sound;

  /// Unix times: when it was asked for, when it connected (0 until then) and
  /// until when the radio stays on for a call back (0 for not at all).
  final int since;
  final int connected;
  final int callback;

  /// What dmail takes for an emergency number.
  final List<String> numbers;

  /// A call that rings here.
  final IncomingCall? incoming;

  /// The call that came in and is being talked on.
  final IncomingCall? answered;

  @override
  bool operator ==(Object other) =>
      other is EmergencyCallSnapshot &&
      other.service == service &&
      other.phase == phase &&
      other.number == number &&
      other.rehearsal == rehearsal &&
      other.attempt == attempt &&
      other.reason == reason &&
      other.sound == sound &&
      other.since == since &&
      other.connected == connected &&
      other.callback == callback &&
      listEquals(other.numbers, numbers) &&
      other.incoming == incoming &&
      other.answered == answered;

  @override
  int get hashCode => Object.hash(
    service,
    phase,
    number,
    rehearsal,
    attempt,
    reason,
    sound,
    since,
    connected,
    callback,
    Object.hashAll(numbers),
    incoming,
    answered,
  );
}

/// dmail is not there.
class EmergencyServiceMissing implements Exception {
  const EmergencyServiceMissing();
}

/// dmail is there, but knows no emergency calls and turned down an ordinary
/// call to the number too.
class EmergencyCallsUnsupported implements Exception {
  const EmergencyCallsUnsupported();
}

const _emergency = '$dmailName.Emergency1';
const _voice = '$dmailName.Voice1';

/// The numbers a phone takes for emergencies before dmail has said its own.
/// The European one works in every network, 110 is the German police.
const fallbackEmergencyNumbers = <String>['112', '110'];

class EmergencyCallService {
  /// Without a client this talks to the phone's own dmail. Only a release
  /// build does: a test or debug build has to bring its own bus, so it can
  /// never reach a modem.
  EmergencyCallService({DBusClient? system, DBusClient? session})
    : _system = system ?? (kReleaseMode ? DBusClient.system() : null),
      _session = session ?? (kReleaseMode ? DBusClient.session() : null);

  final DBusClient? _system;
  final DBusClient? _session;
  final _snapshots = StreamController<EmergencyCallSnapshot>.broadcast(
    sync: true,
  );
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _started = false;
  bool _disposed = false;
  bool _again = false;
  Future<void>? _reading;
  Timer? _retry;

  /// How often someone hung up, for a [dial] still on its way.
  int _ends = 0;

  /// Whether the screen should stay on, and the cookie while it does.
  bool _wantsAwake = false;
  int? _awake;
  Future<void>? _awaking;

  EmergencyCallSnapshot current = const EmergencyCallSnapshot();
  Stream<EmergencyCallSnapshot> get snapshots => _snapshots.stream;

  DBusRemoteObject _dmail(DBusClient bus) =>
      DBusRemoteObject(bus, name: dmailName, path: DBusObjectPath(dmailPath));

  Future<void> start() async {
    final bus = _system;
    if (_started || _disposed || bus == null) return;
    _started = true;
    _subscriptions
      ..add(
        DBusSignalStream(
              bus,
              sender: dmailName,
              interface: 'org.freedesktop.DBus.Properties',
              name: 'PropertiesChanged',
              path: DBusObjectPath(dmailPath),
            )
            .where(
              (signal) => switch (signal.values.firstOrNull) {
                DBusString(value: _emergency || _voice) => true,
                _ => false,
              },
            )
            .listen((_) => refresh(), onError: (_) => refresh()),
      )
      ..add(
        bus.nameOwnerChanged
            .where((event) => event.name == dmailName)
            .listen((_) => refresh()),
      );
    await refresh();
  }

  Future<void> refresh() {
    if (_disposed) return Future.value();
    _retry?.cancel();
    _retry = null;
    if (_reading != null) {
      _again = true;
      return _reading!;
    }
    return _reading = _refresh().whenComplete(() {
      _reading = null;
      if (_again) {
        _again = false;
        unawaited(refresh());
      }
    });
  }

  Future<void> _refresh() async {
    final bus = _system;
    if (bus == null) return;
    var next = const EmergencyCallSnapshot();
    try {
      const patience = Duration(seconds: 5);
      if (await bus.nameHasOwner(dmailName).timeout(patience)) {
        final all = await _dmail(bus)
            .getAllProperties(_emergency)
            .timeout(patience);
        final calls = await _dmail(bus)
            .getProperty(_voice, 'Calls', signature: DBusSignature('a(ysssx)'))
            .timeout(patience);
        next = readEmergencyCall(all['Status'], all['Numbers'], calls);
      }
    } on Object catch (error) {
      if (!_nobodyThere(error)) {
        // dmail is there and busy: a call it carries goes on, so what is
        // known stays until it answers.
        if (!_disposed) {
          _retry = Timer(
            const Duration(seconds: 1),
            () => unawaited(refresh()),
          );
        }
        return;
      }
      next = const EmergencyCallSnapshot();
    }
    if (!_disposed && next != current) {
      current = next;
      _snapshots.add(next);
    }
  }

  /// Whether `error` says that no dmail with emergency calls is there: gone in
  /// between, an older one, or no bus. Anything else may pass.
  static bool _nobodyThere(Object error) => switch (error) {
    DBusServiceUnknownException() ||
    DBusUnknownObjectException() ||
    DBusUnknownInterfaceException() ||
    DBusUnknownMethodException() ||
    DBusUnknownPropertyException() ||
    DBusClosedException() => true,
    DBusErrorException(errorName: final name) =>
      name == 'org.freedesktop.DBus.Error.NameHasNoOwner',
    _ => false,
  };

  /// Calls `number`. Throws [EmergencyServiceMissing] when there is nobody to
  /// ask, and whatever dmail answers when it refuses. A dmail from before
  /// `Emergency1` gets an ordinary call to try: then this is false, nothing
  /// here follows the call, and the calls app shows it.
  Future<bool> dial(String number) async {
    final ends = _ends;
    try {
      await _ask('Dial', [DBusString(number)]);
      return true;
    } on EmergencyCallsUnsupported {
      // Hung up meanwhile: no ordinary call after that.
      if (ends != _ends) rethrow;
      try {
        await _dmail(_system!)
            .callMethod(_voice, 'Dial', [
              DBusString(number),
            ], replySignature: DBusSignature('y'))
            .timeout(const Duration(seconds: 15));
        return false;
      } on Object {
        throw const EmergencyCallsUnsupported();
      }
    }
  }

  /// Hangs up and stops trying.
  Future<void> end() {
    _ends++;
    return _ask('End', const []);
  }

  Future<void> _ask(String method, List<DBusValue> values) async {
    final bus = _system;
    if (bus == null) throw const EmergencyServiceMissing();
    try {
      await _dmail(bus)
          .callMethod(
            _emergency,
            method,
            values,
            replySignature: DBusSignature(''),
          )
          .timeout(const Duration(seconds: 5));
    } on DBusServiceUnknownException {
      throw const EmergencyServiceMissing();
    } on DBusUnknownInterfaceException {
      throw const EmergencyCallsUnsupported();
    } on DBusUnknownMethodException {
      throw const EmergencyCallsUnsupported();
    }
  }

  Future<void> answer(int id) => _call('Answer', id);
  Future<void> decline(int id) => hangUp(id);

  /// Ends a call that came in. [end] is for the emergency call alone.
  Future<void> hangUp(int id) => _call('Hangup', id);

  Future<void> _call(String method, int id) async {
    final bus = _system;
    if (bus == null) throw const EmergencyServiceMissing();
    await _dmail(bus)
        .callMethod(_voice, method, [
          DBusByte(id),
        ], replySignature: DBusSignature(''))
        .timeout(const Duration(seconds: 15));
  }

  /// The call on the loudspeaker, or at the ear. False when the phone has no
  /// callaudio or it did not take it.
  Future<bool> setSpeaker(bool on) async {
    final bus = _session;
    if (bus == null) return false;
    try {
      await DBusRemoteObject(
            bus,
            name: 'org.callaudio',
            path: DBusObjectPath('/org/callaudio'),
          )
          .setProperty('org.callaudio.CallAudio1', 'Speaker', DBusBoolean(on))
          .timeout(const Duration(seconds: 5));
      return true;
    } on Object {
      return false;
    }
  }

  /// Keeps the screen on while a call is under way, as apps do. The last word
  /// counts, also when it comes before the screen saver answered the one
  /// before.
  Future<void> keepAwake(bool awake) {
    _wantsAwake = awake;
    if (_awaking case final awaking?) return awaking;
    final bus = _session;
    if (bus == null || awake == (_awake != null)) return Future.value();
    return _awaking = _followAwake(bus);
  }

  Future<void> _followAwake(DBusClient bus) async {
    final screen = DBusRemoteObject(
      bus,
      name: 'org.freedesktop.ScreenSaver',
      path: DBusObjectPath('/org/freedesktop/ScreenSaver'),
    );
    try {
      while (_wantsAwake != (_awake != null)) {
        if (_awake case final cookie?) {
          _awake = null;
          await screen.callMethod('org.freedesktop.ScreenSaver', 'UnInhibit', [
            DBusUint32(cookie),
          ], replySignature: DBusSignature(''));
        } else {
          final reply = await screen.callMethod(
            'org.freedesktop.ScreenSaver',
            'Inhibit',
            const [DBusString('Denial'), DBusString('emergency call')],
            replySignature: DBusSignature('u'),
          );
          _awake = reply.returnValues.single.asUint32();
        }
      }
    } on Object {
      // The screen may go dark then; the call goes on.
    } finally {
      _awaking = null;
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _retry?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _snapshots.close();
    await _system?.close();
    await _session?.close();
  }
}

/// dmail's `Status`, `Numbers` and `Calls` as the shell uses them. Words it
/// does not know read as the most careful one it does.
@visibleForTesting
EmergencyCallSnapshot readEmergencyCall(
  DBusValue? status,
  DBusValue? numbers,
  DBusValue? calls,
) {
  if (status is! DBusStruct || status.children.length < 9) {
    return const EmergencyCallSnapshot();
  }
  final s = status.children;
  IncomingCall? incoming;
  IncomingCall? answered;
  if (calls is DBusArray) {
    for (final entry in calls.children.whereType<DBusStruct>()) {
      final row = entry.children;
      if (row.length < 5 || row[2].asString() != 'in') continue;
      final call = IncomingCall(id: row[0].asByte(), number: row[1].asString());
      switch (row[3].asString()) {
        case 'incoming' || 'waiting':
          incoming ??= call;
        case 'active' || 'held':
          answered ??= call;
      }
    }
  }
  return EmergencyCallSnapshot(
    service: true,
    phase: switch (s[0].asString()) {
      'idle' => EmergencyCallPhase.idle,
      'preparing' => EmergencyCallPhase.preparing,
      'ringing' => EmergencyCallPhase.ringing,
      'connected' => EmergencyCallPhase.connected,
      'again' => EmergencyCallPhase.again,
      'ended' => EmergencyCallPhase.ended,
      'failed' => EmergencyCallPhase.failed,
      _ => EmergencyCallPhase.dialing,
    },
    number: s[1].asString(),
    rehearsal: s[2].asBoolean(),
    attempt: s[3].asUint32(),
    reason: switch (s[4].asString()) {
      '' => EmergencyCallReason.none,
      'no-modem' => EmergencyCallReason.noModem,
      'modem-silent' => EmergencyCallReason.modemSilent,
      'radio' => EmergencyCallReason.radio,
      'sim-locked' => EmergencyCallReason.simLocked,
      'no-sim' => EmergencyCallReason.noSim,
      'hung-up' => EmergencyCallReason.hungUp,
      'by-user' => EmergencyCallReason.byUser,
      _ => EmergencyCallReason.refused,
    },
    sound: switch (s[5].asString()) {
      'ready' => EmergencyCallSound.ready,
      'unproven' => EmergencyCallSound.unproven,
      _ => EmergencyCallSound.none,
    },
    since: s[6].asInt64(),
    connected: s[7].asInt64(),
    callback: s[8].asInt64(),
    numbers: numbers is DBusArray
        ? numbers.children.map((n) => n.asString()).toList(growable: false)
        : const <String>[],
    incoming: incoming,
    answered: answered,
  );
}

/// Whether someone has tested emergency calls on this phone the proper way
/// and said so with this file. Until then the phone says that nobody has.
const emergencyTestedPath = '/etc/denial/emergency-calls-tested';

final emergencyCallsTestedProvider = Provider<bool>(
  (ref) => File(emergencyTestedPath).existsSync(),
);
