import 'dart:async';

import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'reference_shell_profile.dart';
import 'sim_pin_entry.dart';

/// Why there is no call, although the person asked for one: said at once.
enum EmergencyTrouble {
  none,

  /// The modem is not there yet; the call goes out as soon as it is.
  starting,

  /// Turned off on this phone for good.
  off,

  /// Kept off after a fault, until its owner allows it.
  blocked,

  /// Dead, or it never came up.
  failed,

  /// Something on this phone answers for the modem, but places no such call.
  unsupported,
}

@immutable
class EmergencyPageState {
  const EmergencyPageState({
    this.page = false,
    this.aside = false,
    this.dialler = true,
    this.digits = '',
    this.ordinary = false,
    this.trouble = EmergencyTrouble.none,
    this.asking = false,
    this.speaker = false,
    this.call = const EmergencyCallSnapshot(),
  });

  /// The page covers the screen, the lock screen included.
  final bool page;

  /// It made room for the SIM's PIN or, unlocked, the rest of the phone. A
  /// bar leads back.
  final bool aside;

  /// The keypad, not how the last call went.
  final bool dialler;
  final String digits;

  /// The number last dialled is no emergency number.
  final bool ordinary;
  final EmergencyTrouble trouble;

  /// The call button was pressed, and dmail has not said anything yet.
  final bool asking;
  final bool speaker;
  final EmergencyCallSnapshot call;

  /// A call is under way, was asked for, or waits for the modem.
  bool get underWay =>
      asking || call.phase.underWay || trouble == EmergencyTrouble.starting;

  /// The control centre called back and was answered. The keypad is only
  /// there when the person asked for it: over any other call it still dials.
  bool get talking => call.answered != null && !dialler;

  bool get shown => page && !aside;

  List<String> get numbers =>
      call.numbers.isEmpty ? fallbackEmergencyNumbers : call.numbers;

  EmergencyPageState copyWith({
    bool? page,
    bool? aside,
    bool? dialler,
    String? digits,
    bool? ordinary,
    EmergencyTrouble? trouble,
    bool? asking,
    bool? speaker,
    EmergencyCallSnapshot? call,
  }) => EmergencyPageState(
    page: page ?? this.page,
    aside: aside ?? this.aside,
    dialler: dialler ?? this.dialler,
    digits: digits ?? this.digits,
    ordinary: ordinary ?? this.ordinary,
    trouble: trouble ?? this.trouble,
    asking: asking ?? this.asking,
    speaker: speaker ?? this.speaker,
    call: call ?? this.call,
  );
}

final emergencyQuietProvider = Provider<EmergencyQuiet>((ref) {
  final quiet = EmergencyQuiet(ref.watch(audioServiceProvider));
  ref.onDispose(quiet.lift);
  return quiet;
});

/// Mutes everything that plays while an emergency call goes on, apps that
/// start to included, and gives back what it took. The call itself is not
/// among the streams: the modem and the sound chip carry it by themselves.
class EmergencyQuiet {
  EmergencyQuiet(this._audio);

  final AudioService _audio;
  final Set<int> _muted = <int>{};
  StreamSubscription<List<AppAudioStream>>? _streams;
  Timer? _look;

  void impose() {
    if (_streams != null) return;
    _streams = _audio.appStreamStates.listen((streams) {
      for (final stream in streams) {
        if (stream.muted || !_muted.add(stream.id)) continue;
        _audio.muteAppStream(stream.id, true);
      }
    });
    _audio.requestAppStreams();
    _look = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _audio.requestAppStreams(),
    );
  }

  void lift() {
    unawaited(_streams?.cancel());
    _streams = null;
    _look?.cancel();
    _look = null;
    for (final stream in _muted) {
      _audio.muteAppStream(stream, false);
    }
    _muted.clear();
  }
}

/// The emergency page: its keypad, the call it asked dmail for, and what is
/// wrong when there is nobody to ask.
///
/// The page also comes up by itself for an emergency call that something else
/// started, such as the calls app: how it goes is then on the screen too.
final emergencyPageProvider =
    NotifierProvider<EmergencyPageController, EmergencyPageState>(
      EmergencyPageController.new,
    );

class EmergencyPageController extends Notifier<EmergencyPageState> {
  static const maxDigits = 15;

  /// Left alone without a call, the page closes: a pocket opened it.
  static const patience = Duration(minutes: 1);

  /// After a call it stays longer; what it says still matters.
  static const farewell = Duration(minutes: 5);

  /// How long a call waits for a modem that starts. A person pressed the
  /// button for it; after that it takes a new press.
  static const modemPatience = Duration(minutes: 3);

  /// dmail took the call and has this long to say how it goes.
  static const answerPatience = Duration(seconds: 3);

  /// Where the phone says that its modem runs, or nothing at all, dmail has
  /// this long to appear.
  static const servicePatience = Duration(seconds: 30);

  EmergencyCallService get _service => ref.read(emergencyCallServiceProvider);
  ModemStartWatch? _modem;

  /// The number that waits for dmail, and when that is over.
  String? _wanted;
  Timer? _waiting;
  Timer? _silence;
  Timer? _idle;
  bool _asking = false;

  /// Counts the asks given up, by the person or for lack of an answer. One
  /// that is still on its way then changes nothing any more.
  int _dropped = 0;
  bool _awake = false;

  @override
  EmergencyPageState build() {
    ref.onDispose(() {
      _waiting?.cancel();
      _silence?.cancel();
      _idle?.cancel();
    });
    if (ref.watch(referenceShellProfileProvider) !=
        ReferenceShellProfile.mobile) {
      return const EmergencyPageState();
    }
    _modem = ModemStartWatch.find(ref.watch(startupEnvironmentProvider));
    final service = ref.watch(emergencyCallServiceProvider);
    final changes = service.snapshots.listen(_changed);
    ref
      ..onDispose(changes.cancel)
      ..listen(modemStartProvider, (_, _) => _modemChanged())
      // The PIN page came from here: once it is gone, this one is back.
      ..listen(simPinProvider.select((sim) => sim.page), (was, page) {
        if ((was ?? false) && !page && state.aside && state.underWay) resume();
      });
    unawaited(service.start());
    return EmergencyPageState(
      page: service.current.phase.underWay,
      dialler: !service.current.phase.underWay,
      call: service.current,
    );
  }

  void _changed(EmergencyCallSnapshot call) {
    final before = state;
    var page = before.page;
    var aside = before.aside;
    var dialler = before.dialler;
    var digits = before.digits;
    // A call from elsewhere, or the control centre calling back.
    if (call.phase.underWay && !before.call.phase.underWay) {
      page = true;
      aside = false;
      dialler = false;
    }
    if (_callsBack(call) && !_callsBack(before.call)) {
      page = true;
      aside = false;
      // Its buttons, not the keypad the page was left with, nor a number
      // half typed there.
      if (!before.underWay) {
        dialler = false;
        digits = '';
      }
    }
    if (!call.phase.underWay && before.call.phase.underWay ||
        call.answered == null && before.talking) {
      aside = false;
    }
    state = before.copyWith(
      call: call,
      page: page,
      aside: aside,
      dialler: dialler,
      digits: digits,
      trouble: call.phase.underWay ? EmergencyTrouble.none : null,
      // dmail speaks: from here on it is what it says.
      asking: call.phase == before.call.phase && call.since == before.call.since
          ? null
          : false,
      speaker: call.phase.underWay || call.answered != null ? null : false,
    );
    if (call.service && _wanted != null) unawaited(_place(_wanted!));
    _settle();
  }

  /// The control centre rings. While another call is talked on, the calls
  /// app shows both.
  static bool _callsBack(EmergencyCallSnapshot call) =>
      call.incoming != null && call.answered == null && call.callback > 0;

  void _modemChanged() {
    final wanted = _wanted;
    if (wanted != null) _noService(wanted);
  }

  /// The screen stays on and the page open while there is something to hear.
  void _settle() {
    final awake = state.underWay || state.call.answered != null;
    if (awake != _awake) {
      _awake = awake;
      unawaited(_service.keepAwake(awake));
      final quiet = ref.read(emergencyQuietProvider);
      awake ? quiet.impose() : quiet.lift();
    }
    _idle?.cancel();
    if (!state.page || awake || state.call.incoming != null) return;
    final over =
        state.trouble != EmergencyTrouble.none ||
        state.call.phase == EmergencyCallPhase.ended ||
        state.call.phase == EmergencyCallPhase.failed;
    _idle = Timer(over ? farewell : patience, close);
  }

  void open() {
    if (state.page) return resume();
    state = EmergencyPageState(
      page: true,
      call: state.call,
      speaker: state.speaker,
    );
    _settle();
  }

  /// Leaves the page. Not while a call is under way: that would hide it.
  void close() {
    if (state.underWay || state.talking) return;
    _idle?.cancel();
    state = state.copyWith(
      page: false,
      aside: false,
      dialler: true,
      digits: '',
      ordinary: false,
      trouble: EmergencyTrouble.none,
    );
  }

  /// Back to the keypad after a call.
  void again() {
    state = state.copyWith(
      dialler: true,
      digits: '',
      ordinary: false,
      trouble: EmergencyTrouble.none,
    );
    _settle();
  }

  void stepAside() {
    if (state.page) state = state.copyWith(aside: true);
  }

  void resume() {
    if (state.aside) state = state.copyWith(aside: false);
  }

  bool press(int digit) {
    if (state.underWay || state.digits.length >= maxDigits) return false;
    state = state.copyWith(digits: '${state.digits}$digit', ordinary: false);
    _settle();
    return true;
  }

  bool delete() {
    if (state.digits.isEmpty) return false;
    state = state.copyWith(
      digits: state.digits.substring(0, state.digits.length - 1),
      ordinary: false,
    );
    _settle();
    return true;
  }

  bool clear() {
    if (state.digits.isEmpty) return false;
    state = state.copyWith(digits: '', ordinary: false);
    _settle();
    return true;
  }

  /// Puts a number on the display. It still takes the call button.
  void fill(String number) {
    if (state.underWay) return;
    state = state.copyWith(digits: number, ordinary: false);
    _settle();
  }

  /// The call button.
  void call() {
    final number = state.digits;
    if (number.isEmpty || state.underWay) return;
    if (!state.numbers.contains(number)) {
      state = state.copyWith(ordinary: true);
      _settle();
      return;
    }
    unawaited(_place(number));
  }

  /// The same number again, after a call that is over.
  void redial() {
    final number = state.digits.isNotEmpty ? state.digits : state.call.number;
    if (number.isEmpty ||
        state.underWay ||
        state.call.answered != null ||
        state.call.rehearsal) {
      return;
    }
    unawaited(_place(number));
  }

  Future<void> _place(String number) async {
    if (_asking) return;
    _asking = true;
    final dropped = _dropped;
    state = state.copyWith(
      dialler: false,
      asking: state.trouble != EmergencyTrouble.starting,
    );
    _settle();
    _silence?.cancel();
    try {
      final followed = await _service.dial(number);
      if (dropped != _dropped) return;
      _wanted = null;
      _waiting?.cancel();
      _waiting = null;
      if (ref.mounted) {
        state = state.copyWith(trouble: EmergencyTrouble.none);
        // dmail says the rest, within milliseconds. Ask, should its signal
        // get lost. If nothing changes it is as it says, and one that never
        // had a call has none now.
        unawaited(_service.refresh());
        if (!followed) {
          // An older dmail took it as an ordinary call.
          state = state.copyWith(asking: false, dialler: true);
          _settle();
          close();
          return;
        }
        _silence = Timer(answerPatience, () {
          if (!state.asking) return;
          if (state.call.phase == EmergencyCallPhase.idle) {
            return _giveUp(EmergencyTrouble.unsupported);
          }
          state = state.copyWith(asking: false);
          _settle();
        });
      }
    } on EmergencyCallsUnsupported {
      if (ref.mounted && dropped == _dropped) {
        _giveUp(EmergencyTrouble.unsupported);
      }
    } on Object {
      // Nobody there, no answer or a refusal: dmail that is not up yet, too
      // old or stuck. It is asked again until the time is over.
      if (ref.mounted && dropped == _dropped) _noService(number);
    } finally {
      if (dropped == _dropped) _asking = false;
    }
    if (ref.mounted && dropped == _dropped) _settle();
  }

  void _noService(String number) {
    final trouble = switch (_modem?.word() ?? '') {
      'off' => EmergencyTrouble.off,
      'blocked' => EmergencyTrouble.blocked,
      'failed' || 'stopped' => EmergencyTrouble.failed,
      _ => EmergencyTrouble.starting,
    };
    if (trouble != EmergencyTrouble.starting) return _giveUp(trouble);
    if (_wanted == null) {
      final starts = switch (ref.read(modemStartProvider)) {
        ModemStart.starting || ModemStart.delayed => true,
        _ => false,
      };
      final tries = (starts ? modemPatience : servicePatience).inSeconds;
      _waiting?.cancel();
      _waiting = Timer.periodic(const Duration(seconds: 1), (timer) {
        final wanted = _wanted;
        if (wanted == null) return;
        if (timer.tick >= tries) {
          return _giveUp(EmergencyTrouble.failed);
        }
        unawaited(_place(wanted));
      });
    }
    _wanted = number;
    state = state.copyWith(trouble: trouble, asking: false, page: true);
    _settle();
  }

  /// Tries no more, and lets the next press dial at once.
  void _drop() {
    _dropped++;
    _asking = false;
    _wanted = null;
    _waiting?.cancel();
    _waiting = null;
  }

  void _giveUp(EmergencyTrouble trouble) {
    _drop();
    state = state.copyWith(
      trouble: trouble,
      asking: false,
      page: true,
      aside: false,
    );
    _settle();
  }

  /// Hangs up, and tries no more.
  void end() {
    if (!state.underWay) {
      final call = state.call.answered;
      if (call != null && state.talking) {
        unawaited(_quietly(_service.hangUp(call.id)));
      }
      return;
    }
    final waited = _wanted != null;
    _drop();
    if (waited) {
      again();
      // An ask that got no answer in time may still wait at a dmail that
      // hangs: it must not become a call once dmail moves again.
      unawaited(_quietly(_service.end()));
      return;
    }
    if (state.asking) state = state.copyWith(asking: false, dialler: true);
    unawaited(_quietly(_service.end()));
    _settle();
  }

  void toggleSpeaker() {
    final on = !state.speaker;
    state = state.copyWith(speaker: on);
    unawaited(
      _service.setSpeaker(on).then((done) {
        if (!done && ref.mounted) state = state.copyWith(speaker: !on);
      }),
    );
  }

  void answer() {
    final incoming = state.call.incoming;
    if (incoming != null) unawaited(_quietly(_service.answer(incoming.id)));
  }

  void decline() {
    final incoming = state.call.incoming;
    if (incoming != null) unawaited(_quietly(_service.decline(incoming.id)));
  }

  Future<void> _quietly(Future<void> call) async {
    try {
      await call;
    } on Object {
      if (ref.mounted) unawaited(_service.refresh());
    }
  }

  /// The PIN of the SIM, while attempts go on: a network may want it.
  void enterSimPin() {
    ref.read(simPinProvider.notifier).open();
    if (ref.read(simPinProvider).page) stepAside();
  }
}
