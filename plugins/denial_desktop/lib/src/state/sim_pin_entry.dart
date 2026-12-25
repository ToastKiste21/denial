import 'dart:async';

import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/state.dart'
    show authenticationProvider, shellControllerProvider;
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter/foundation.dart' show FlutterError, immutable;
import 'package:flutter/widgets.dart' show AppLifecycleListener, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'reference_shell_profile.dart';
import 'secret_digits.dart';
import 'sim_pin_record.dart';

/// Where the SIM stands, as far as the modem and the phone tell.
enum SimPinPhase {
  /// The modem is starting: nobody knows yet whether the SIM asks.
  starting,

  /// The SIM waits for its PIN.
  pin,

  /// Too many wrong PINs: the SIM waits for its PUK.
  puk,

  /// Some other lock, such as one to a network.
  otherLock,

  /// The SIM is open, or has nothing to ask.
  open,

  /// No SIM card.
  absent,

  /// No modem in this boot, or none that answers in time.
  unavailable,
}

/// How the last entry ended, until the next digit.
enum SimPinResult {
  none,

  /// The SIM refused the PIN.
  wrong,

  /// Not sent, or no answer: the user types it again.
  failed,
}

/// The one line the lock screen says about the SIM while no page is up.
enum SimPinNotice { none, unlocking, locked, wrong, puk }

@immutable
class SimPinState {
  const SimPinState({
    this.phase = SimPinPhase.open,
    this.retries,
    this.page = false,
    this.byHand = false,
    this.leaving = false,
    this.filled = 0,
    this.held = false,
    this.checking = false,
    this.opening = false,
    this.result = SimPinResult.none,
    this.notices = false,
    this.emptied = 0,
  });

  final SimPinPhase phase;
  final int? retries;

  /// The page wants the screen: over the lock screen while the session is
  /// locked, over the shell while it is not.
  final bool page;

  /// The user asked for the page.
  final bool byHand;

  /// The page has nothing left to ask. It says why and goes by itself.
  final bool leaving;

  /// Digits typed so far.
  final int filled;

  /// The user confirmed a PIN before the modem could take it.
  final bool held;

  /// The PIN is on its way to the SIM.
  final bool checking;

  /// The SIM took the PIN; the modem has not said yet that it is open.
  final bool opening;
  final SimPinResult result;
  final bool notices;

  /// Counts how often typed digits went away without the user deleting them
  /// or sending them, for a pad that then shows its keys in a new order.
  final int emptied;

  bool get waiting => held || checking || opening;

  bool get lastTry => phase == SimPinPhase.pin && retries == 1;

  /// Whether the page takes digits now.
  bool get accepts =>
      page &&
      !leaving &&
      !waiting &&
      (phase == SimPinPhase.starting ||
          (phase == SimPinPhase.pin && retries != 0));

  bool get canSubmit => accepts && filled >= SimPinController.minLength;

  /// Whether [SimPinController.open] has something to show.
  bool get canOpen =>
      !waiting &&
      (phase == SimPinPhase.pin ||
          phase == SimPinPhase.puk ||
          phase == SimPinPhase.otherLock);

  SimPinNotice get notice => !notices || page
      ? SimPinNotice.none
      : waiting
      ? SimPinNotice.unlocking
      : switch (phase) {
          SimPinPhase.pin when result == SimPinResult.wrong =>
            SimPinNotice.wrong,
          SimPinPhase.pin || SimPinPhase.otherLock => SimPinNotice.locked,
          SimPinPhase.puk => SimPinNotice.puk,
          _ => SimPinNotice.none,
        };

  @override
  bool operator ==(Object other) =>
      other is SimPinState &&
      other.phase == phase &&
      other.retries == retries &&
      other.page == page &&
      other.byHand == byHand &&
      other.leaving == leaving &&
      other.filled == filled &&
      other.held == held &&
      other.checking == checking &&
      other.opening == opening &&
      other.result == result &&
      other.notices == notices &&
      other.emptied == emptied;

  @override
  int get hashCode => Object.hash(
    phase,
    retries,
    page,
    byHand,
    leaving,
    filled,
    held,
    checking,
    opening,
    result,
    notices,
    emptied,
  );
}

final simPinProvider = NotifierProvider<SimPinController, SimPinState>(
  SimPinController.new,
);

/// Asks for the SIM PIN once per boot of the phone, before the lock screen,
/// and never by itself after that.
///
/// The page comes with the first frame when the SIM asked at the last start,
/// and does not wait for the modem: a PIN confirmed early is held in memory
/// and goes to the SIM once, as soon as the modem says that the SIM waits for
/// it. The user meanwhile goes on to the lock screen. From the first unlock
/// on the page opens only by hand, and a line on the lock screen tells that
/// the SIM is still locked.
///
/// The page is part of the lock screen: it neither locks nor unlocks the
/// session. The SIM PIN goes to the modem only. Every confirmed entry is one
/// attempt at most; nothing here repeats one.
///
/// Setting `DENIAL_NO_SIM_PIN=1` (or starting Denial with `--no-sim-pin`)
/// keeps the page and the line away; the page still opens by hand.
class SimPinController extends Notifier<SimPinState> {
  static const int minLength = 4;
  static const int maxLength = 8;

  /// How long after the kernel's start the page waits for a modem.
  static const Duration modemPatience = Duration(seconds: 60);

  /// How long the page waits at least, once it is up or the modem's service
  /// is there.
  static const Duration servicePatience = Duration(seconds: 15);

  /// How long an early PIN waits for the modem at most.
  static const Duration holdLimit = Duration(minutes: 5);

  /// Digits nobody confirmed go away after this long without a key, and as
  /// soon as the screen goes dark.
  static const Duration idleLimit = Duration(seconds: 30);

  /// How long a page that leaves by itself says why.
  static const Duration farewell = Duration(milliseconds: 2500);

  late SecretDigits _digits;
  late SimPinRecordStore _store;
  late SimPinRecord _record;
  String? _boot;

  /// The page may still come by itself: until it is put off, the SIM is
  /// open or the phone was unlocked.
  bool _turn = false;

  /// Whether the session is locked.
  bool _locked = false;
  bool _notices = false;
  bool _byHand = false;
  bool _leaving = false;
  bool _held = false;
  bool _checking = false;

  /// The PIN being checked was held, or the user did not wait for the answer:
  /// the page is not kept for it.
  bool _quietly = false;
  bool _opening = false;
  bool _gaveUp = false;
  bool _serviceSeen = false;
  SimPinResult _result = SimPinResult.none;
  int _emptied = 0;

  Timer? _patience;
  Timer? _hold;
  Timer? _idle;
  Timer? _farewell;
  Timer? _settle;
  Completer<void>? _recounted;

  @override
  SimPinState build() {
    _digits = SecretDigits(capacity: maxLength);
    _reset();
    ref.onDispose(() {
      _cancelTimers();
      _digits.dispose();
    });
    if (ref.watch(referenceShellProfileProvider) !=
        ReferenceShellProfile.mobile) {
      return const SimPinState();
    }
    _notices = !ref.watch(startupEnvironmentProvider).flag('DENIAL_NO_SIM_PIN');
    _store = ref.watch(simPinRecordStoreProvider);
    _record = _store.read();
    _boot = _store.bootId();
    _turn = _notices && _boot != null && _record.turnBoot != _boot;
    // Taken now, not when the page has been answered: whatever ends this
    // shell, the next one in the same boot does not ask again.
    if (_turn) _remember(_record.copyWith(turnBoot: _boot));
    ref
      ..listen<AsyncValue<MobileNetworkSnapshot>>(
        mobileNetworkProvider,
        (_, _) => _update(),
      )
      ..listen<ModemStart>(modemStartProvider, (_, _) => _update())
      ..listen<bool>(
        shellControllerProvider.select((shell) => shell.locked),
        (_, locked) => _lockChanged(locked),
      );
    _watchScreen();
    // After the first unlock of an encrypted home the shell starts in a
    // session that is open already, and learns so a moment later.
    final authentication = ref.read(authenticationProvider);
    _locked = authentication.synchronized
        ? authentication.locked
        : ref.read(shellControllerProvider).locked;
    final first = _step();
    if (!_locked && !first.page) {
      // Nothing is locked, so nothing comes before it: the phone is in use.
      _turn = false;
    }
    return _compute();
  }

  void _reset() {
    _turn = false;
    _notices = false;
    _byHand = false;
    _leaving = false;
    _held = false;
    _checking = false;
    _quietly = false;
    _opening = false;
    _gaveUp = false;
    _serviceSeen = false;
    _result = SimPinResult.none;
  }

  void _cancelTimers() {
    for (final timer in [_patience, _hold, _idle, _farewell, _settle]) {
      timer?.cancel();
    }
    _patience = _hold = _idle = _farewell = _settle = null;
  }

  MobileNetworkSnapshot? get _network => ref.read(mobileNetworkProvider).value;

  /// What the modem's service says, else what the phone says of its modem.
  SimPinPhase get _told {
    final network = _network;
    if (network != null) {
      if (network.locked) {
        // A SIM the modem has not exported yet cannot take a PIN either.
        if (network.simPath == null) return SimPinPhase.starting;
        return switch (network.unlockRequired) {
          2 => SimPinPhase.pin,
          4 => SimPinPhase.puk,
          _ => SimPinPhase.otherLock,
        };
      }
      if (network.simPresence == MobileSimPresence.absent) {
        return SimPinPhase.absent;
      }
      switch (network.phase) {
        case MobileModemPhase.ready:
          return SimPinPhase.open;
        case MobileModemPhase.failed:
          return SimPinPhase.unavailable;
        case MobileModemPhase.starting:
          return SimPinPhase.starting;
        case MobileModemPhase.absent:
          break;
      }
    }
    return switch (ref.read(modemStartProvider)) {
      ModemStart.unknown ||
      ModemStart.starting ||
      ModemStart.ready => SimPinPhase.starting,
      ModemStart.delayed || ModemStart.unavailable => SimPinPhase.unavailable,
    };
  }

  SimPinPhase get _phase {
    final told = _told;
    return told == SimPinPhase.starting && _gaveUp
        ? SimPinPhase.unavailable
        : told;
  }

  /// Whether the page is due by itself, apart from its farewell.
  bool _due(SimPinPhase phase) =>
      _turn &&
      !_held &&
      !_quietly &&
      switch (phase) {
        SimPinPhase.starting => _record.asks ?? false,
        SimPinPhase.pin => true,
        _ => false,
      };

  SimPinState _compute() {
    final phase = _phase;
    // While the SIM checks the PIN the page stays, whatever the modem says
    // meanwhile: the answer decides.
    final page = _leaving || _byHand || (_checking && !_quietly) || _due(phase);
    return SimPinState(
      phase: phase,
      retries: phase == SimPinPhase.pin ? _network?.pinRetries : null,
      page: page,
      byHand: page && _byHand,
      leaving: _leaving,
      filled: _held || _checking ? 0 : _digits.length,
      held: _held,
      checking: _checking,
      opening: _opening,
      result: _result,
      notices: _notices,
      emptied: _emptied,
    );
  }

  void _publish() {
    final next = _compute();
    if (next != state) state = next;
  }

  void _update() {
    final before = state;
    final next = _step();
    if (before.page && !next.page) _pageGone(next.phase);
    if (before.phase != next.phase || before.retries != next.retries) {
      final recounted = _recounted;
      if (recounted != null && !recounted.isCompleted) recounted.complete();
    }
    if (next.lastTry && !before.lastTry && !_held && !_checking) {
      // Typed without knowing that it is the last attempt: typed again,
      // under the warning.
      _empty();
    }
    _publish();
  }

  /// Takes in what the modem says, short of the page itself.
  SimPinState _step() {
    final told = _told;
    _learn();
    _watchModem(told);
    if (_leaving && _due(_phase)) _leaving = false;
    if (_opening && told != SimPinPhase.pin) _opened();
    if (_held) {
      switch (told) {
        case SimPinPhase.starting:
          break;
        case SimPinPhase.pin when (_network?.pinRetries ?? 0) >= 2:
          _held = false;
          _hold?.cancel();
          _quietly = true;
          _checking = true;
          // Not from inside a listener: the send reads the providers again.
          scheduleMicrotask(() => unawaited(_send(leastRetries: 2)));
        case SimPinPhase.unavailable
            when ref.read(modemStartProvider) == ModemStart.delayed &&
                _network?.phase != MobileModemPhase.failed:
          break;
        case SimPinPhase.pin:
          // The last attempt, or an unknown number: the user decides again,
          // knowing it.
          _dropHeld(SimPinResult.failed);
        case SimPinPhase.unavailable:
          _dropHeld(SimPinResult.failed);
        case SimPinPhase.puk ||
            SimPinPhase.otherLock ||
            SimPinPhase.open ||
            SimPinPhase.absent:
          _dropHeld(SimPinResult.none);
      }
    }
    if (_byHand && !_checking) {
      switch (told) {
        case SimPinPhase.pin || SimPinPhase.puk || SimPinPhase.otherLock:
          break;
        default:
          _byHand = false;
          _digits.clear();
      }
    }
    return _compute();
  }

  /// The page is no longer due. Unless the SIM is simply open, it stays a
  /// moment to say why.
  void _pageGone(SimPinPhase phase) {
    _idle?.cancel();
    if (_held || _checking || phase == SimPinPhase.open) return;
    _digits.clear();
    if (!_turn || _leaving) return;
    _leaving = true;
    _farewell?.cancel();
    _farewell = Timer(
      phase == SimPinPhase.puk ? farewell * 2 : farewell,
      _endFarewell,
    );
  }

  void _endFarewell() {
    _farewell?.cancel();
    _leaving = false;
    _publish();
  }

  void _dropHeld(SimPinResult result) {
    _held = false;
    _hold?.cancel();
    _digits.clear();
    _result = result;
  }

  void _opened() {
    _opening = false;
    _settle?.cancel();
  }

  /// Remembers for the next start whether this SIM asks for a PIN.
  void _learn() {
    final network = _network;
    final boot = _boot;
    if (network == null || boot == null) return;
    if (network.locked) {
      if (_record.asks != true || _record.askedBoot != boot) {
        _remember(_record.copyWith(asks: true, askedBoot: boot));
      }
    } else if (network.phase == MobileModemPhase.ready &&
        _record.askedBoot != boot &&
        _record.asks != false &&
        (network.simPresence == MobileSimPresence.absent ||
            (network.simPresence == MobileSimPresence.present &&
                network.unlockRequired == 1))) {
      _remember(_record.copyWith(asks: false));
    }
  }

  void _remember(SimPinRecord record) {
    _record = record;
    _store.write(record);
  }

  /// A modem that says nothing must not keep the user from the phone.
  void _watchModem(SimPinPhase told) {
    if (told != SimPinPhase.starting) {
      _patience?.cancel();
      _patience = null;
      _gaveUp = false;
      return;
    }
    if (_gaveUp) return;
    final service = _network?.phase == MobileModemPhase.starting;
    if (_patience != null && service == _serviceSeen) return;
    _serviceSeen = service;
    _patience?.cancel();
    var wait = servicePatience;
    if (!service) {
      final left = modemPatience - _store.uptime();
      if (left > wait) wait = left;
    }
    _patience = Timer(wait, _patienceOver);
  }

  void _patienceOver() {
    if (state.page && !_digits.isEmpty) {
      // Someone is typing. Digits left alone clear themselves.
      _patience = Timer(servicePatience, _patienceOver);
      return;
    }
    _patience = null;
    _gaveUp = true;
    _update();
  }

  void _lockChanged(bool locked) {
    if (locked == _locked) return;
    _locked = locked;
    // Once unlocked, the phone is in use: from here on only the user asks for
    // the page. A page is never carried from one side of the lock to the other.
    _turn = false;
    _byHand = false;
    _leaving = false;
    _farewell?.cancel();
    if (!_held && !_checking) _digits.clear();
    if (_checking) _quietly = true;
    _publish();
  }

  /// Opens the page because the user asked for it.
  void open() {
    if (!state.canOpen || state.page) return;
    _digits.clear();
    _byHand = true;
    _publish();
  }

  /// "Later", or closing a page opened by hand. A PIN on its way to the SIM
  /// stays the one attempt it is, but a modem that does not answer must not
  /// hold the user on the page.
  void later() {
    _idle?.cancel();
    _farewell?.cancel();
    if (_checking) {
      _quietly = true;
    } else {
      _digits.clear();
    }
    _leaving = false;
    _byHand = false;
    _turn = false;
    _publish();
  }

  /// Whether the digit was taken.
  bool press(int digit) {
    if (!state.accepts || _digits.length >= maxLength) return false;
    _digits.add(digit);
    _result = SimPinResult.none;
    _keyed();
    return true;
  }

  bool delete() {
    if (!state.accepts || _digits.isEmpty) return false;
    _digits.removeLast();
    _keyed();
    return true;
  }

  bool clear() {
    if (!state.accepts || _digits.isEmpty) return false;
    _digits.clear();
    _keyed();
    return true;
  }

  void _keyed() {
    _idle?.cancel();
    _idle = _digits.isEmpty ? null : Timer(idleLimit, _forget);
    _publish();
  }

  /// Drops the digits nobody confirmed.
  void _forget() {
    if (_held || _checking) return;
    _idle?.cancel();
    _empty();
    _publish();
  }

  void _empty() {
    if (!_digits.isEmpty) _emptied++;
    _digits.clear();
  }

  /// deniald hides Flutter while every output is off.
  void _watchScreen() {
    try {
      WidgetsBinding.instance;
    } on FlutterError {
      return;
    }
    final screen = AppLifecycleListener(onHide: _forget);
    ref.onDispose(screen.dispose);
  }

  /// The user confirmed the typed PIN: one attempt, now or when the modem is
  /// up.
  void submit() {
    if (!state.canSubmit) return;
    _idle?.cancel();
    _result = SimPinResult.none;
    if (state.phase == SimPinPhase.pin) {
      _checking = true;
      _publish();
      unawaited(_send(leastRetries: 1));
      return;
    }
    _held = true;
    _hold?.cancel();
    _hold = Timer(holdLimit, () {
      if (!_held) return;
      _dropHeld(SimPinResult.failed);
      _publish();
    });
    if (!_locked) _turn = false;
    _publish();
  }

  Future<void> _send({required int leastRetries}) async {
    final before = _network;
    final path = before?.simPath;
    // From here on the digits exist only in this one call.
    final pin = _digits.take();
    var result = SimPinResult.none;
    try {
      if (path == null) throw StateError('No SIM');
      await ref
          .read(mobileNetworkServiceProvider)
          .sendPin(path, pin, leastRetries: leastRetries);
    } on SimPinWrong {
      result = SimPinResult.wrong;
    } on Object {
      result = SimPinResult.failed;
    }
    if (!ref.mounted) return;
    if (result == SimPinResult.wrong) {
      await _recount(before?.pinRetries);
      if (!ref.mounted) return;
    }
    _checking = false;
    _quietly = false;
    _result = result;
    if (result == SimPinResult.none) {
      _turn = false;
      _byHand = false;
      _opening = true;
      _settle?.cancel();
      _settle = Timer(const Duration(seconds: 8), () {
        _opened();
        _publish();
      });
    }
    _update();
  }

  /// The modem reads the attempts left again after a wrong PIN; the page
  /// shows the new number, not the old one first.
  Future<void> _recount(int? before) async {
    final sim = _network;
    if (sim == null || !sim.pinRequired || sim.pinRetries != before) return;
    final recounted = _recounted = Completer<void>();
    final limit = Timer(const Duration(milliseconds: 1500), () {
      if (!recounted.isCompleted) recounted.complete();
    });
    await recounted.future;
    limit.cancel();
    _recounted = null;
  }
}
