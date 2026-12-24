import 'dart:async';

import 'package:denial_desktop/src/state/reference_shell_profile.dart';
import 'package:denial_desktop/src/state/sim_pin_entry.dart';
import 'package:denial_desktop/src/state/sim_pin_record.dart';
import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/src/services/mobile_network_snapshot.dart'
    show dmailNetworkSnapshot;
import 'package:denial_flutter_sdk/src/state/authentication.dart'
    show AuthenticationController;
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Obviously no one's PIN.
const fakePin = <int>[0, 0, 0, 0];

MobileNetworkSnapshot dmail(
  String state, {
  int retries = 0,
  MobileSimPresence previous = MobileSimPresence.unknown,
}) => dmailNetworkSnapshot(
  state: state,
  technology: 'none',
  signal: 0,
  operatorName: '',
  pinRetries: retries,
  dataEnabled: false,
  dataState: 'off',
  previous: previous,
);

/// A modem service that says what the test tells it and counts the PINs that
/// reach it.
class FakeModem extends MobileNetworkService {
  final _changes = StreamController<MobileNetworkSnapshot>.broadcast();
  final List<String> sent = <String>[];
  Completer<void>? _answer;

  @override
  Stream<MobileNetworkSnapshot> get snapshots => _changes.stream;

  @override
  Future<void> start() async {}

  void say(MobileNetworkSnapshot next) {
    current = next;
    _changes.add(next);
  }

  @override
  Future<void> sendPin(String simPath, String pin, {int leastRetries = 1}) {
    if (!current.pinRequired || (current.pinRetries ?? 0) < leastRetries) {
      throw StateError('SIM lock state changed');
    }
    sent.add(pin);
    return (_answer = Completer<void>()).future;
  }

  bool get asked => _answer != null;

  void accept() {
    final answer = _answer!;
    _answer = null;
    answer.complete();
  }

  /// dmail answers first and reads the attempts left after that.
  void refuse({required int left}) {
    final answer = _answer!;
    _answer = null;
    answer.completeError(const SimPinWrong());
    Timer(
      const Duration(milliseconds: 40),
      () => say(dmail('locked', retries: left)),
    );
  }

  void fail() {
    final answer = _answer!;
    _answer = null;
    answer.completeError(TimeoutException('no answer'));
  }

  @override
  Future<void> dispose() => _changes.close();
}

class FakeModemStart extends ModemStartNotifier {
  FakeModemStart(this.first);
  final ModemStart first;

  @override
  ModemStart build() => first;

  void say(ModemStart next) => state = next;
}

class FakeLock extends ShellController {
  FakeLock({required this.locked});
  final bool locked;

  @override
  ShellState build() => ShellState.initial(locked: locked);

  void set({required bool locked}) => state = state.copyWith(locked: locked);
}

/// The state of deniald's lock, which the shell learns from its first message.
class FakeAuthentication extends AuthenticationController {
  FakeAuthentication([this.first = const AuthenticationState.initial()]);
  final AuthenticationState first;

  @override
  AuthenticationState build() => first;
}

class FakeRecordStore extends SimPinRecordStore {
  FakeRecordStore({
    this.record = const SimPinRecord(),
    this.boot = 'boot-1',
    this.up = const Duration(seconds: 9),
  }) : super(const StartupEnvironment.empty());

  SimPinRecord record;
  String? boot;
  Duration up;

  @override
  SimPinRecord read() => record;

  @override
  void write(SimPinRecord record) => this.record = record;

  @override
  String? bootId() => boot;

  @override
  Duration uptime() => up;
}

/// One run of the shell on a phone, as the SIM entry sees it.
class SimPinPhone {
  SimPinPhone({
    bool locked = true,
    bool? asks = true,
    FakeRecordStore? records,
    ModemStart start = ModemStart.starting,
    Map<String, String> environment = const {},
    ReferenceShellProfile profile = ReferenceShellProfile.mobile,
    AuthenticationController Function() authentication = FakeAuthentication.new,
  }) : records = records ?? FakeRecordStore(record: SimPinRecord(asks: asks)),
       _locked = locked,
       _start = start,
       _environment = environment,
       _profile = profile,
       _authentication = authentication;

  final FakeModem modem = FakeModem();
  final FakeRecordStore records;
  final bool _locked;
  final ModemStart _start;
  final Map<String, String> _environment;
  final ReferenceShellProfile _profile;
  final AuthenticationController Function() _authentication;

  List<Override> get overrides => [
    referenceShellProfileProvider.overrideWithValue(_profile),
    startupEnvironmentProvider.overrideWithValue(
      StartupEnvironment(_environment),
    ),
    simPinRecordStoreProvider.overrideWithValue(records),
    mobileNetworkServiceProvider.overrideWithValue(modem),
    modemStartProvider.overrideWith(() => FakeModemStart(_start)),
    shellControllerProvider.overrideWith(() => FakeLock(locked: _locked)),
    authenticationProvider.overrideWith(_authentication),
  ];

  late final ProviderContainer container = _run();

  /// What the shell showed, one state after the other.
  final List<SimPinState> seen = <SimPinState>[];

  ProviderContainer _run() {
    final container = ProviderContainer(overrides: overrides);
    container.listen(
      simPinProvider,
      (_, next) => seen.add(next),
      fireImmediately: true,
    );
    return container;
  }

  SimPinState get sim => container.read(simPinProvider);
  SimPinController get entry => container.read(simPinProvider.notifier);

  void start(ModemStart next) =>
      (container.read(modemStartProvider.notifier) as FakeModemStart).say(next);

  /// The modem's service says [next], and what follows from it has happened.
  void say(FakeAsync time, MobileNetworkSnapshot next) {
    modem.say(next);
    time.elapse(const Duration(milliseconds: 5));
  }

  void lock({required bool locked}) =>
      (container.read(shellControllerProvider.notifier) as FakeLock).set(
        locked: locked,
      );

  void type([List<int> digits = fakePin]) => digits.forEach(entry.press);

  void typeAndConfirm([List<int> digits = fakePin]) {
    type(digits);
    entry.submit();
  }
}
