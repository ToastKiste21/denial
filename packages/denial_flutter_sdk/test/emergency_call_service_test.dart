import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:denial_flutter_sdk/src/services/emergency_call_service.dart';
import 'package:denial_flutter_sdk/src/services/mobile_network_service.dart'
    show dmailName, dmailPath;
import 'package:flutter_test/flutter_test.dart';

/// dmail's emergency calls, on a bus of the test's own. No modem anywhere.
class FakeDmail extends DBusObject {
  FakeDmail({this.emergency = true}) : super(DBusObjectPath(dmailPath));

  static const iface = 'org.dmail.Emergency1';

  /// False for a dmail from before emergency calls.
  final bool emergency;
  final List<String> calls = <String>[];
  String state = 'idle';
  String number = '';
  String reason = '';
  String sound = 'unproven';
  int attempt = 0;
  List<DBusValue> voice = const [];

  /// dmail is there, but too busy to answer a read in time.
  bool busy = false;
  int reads = 0;
  DBusMethodResponse Function(DBusMethodCall call)? answer;

  DBusStruct get status => DBusStruct([
    DBusString(state),
    DBusString(number),
    const DBusBoolean(false),
    DBusUint32(attempt),
    DBusString(reason),
    DBusString(sound),
    const DBusInt64(100),
    DBusInt64(state == 'connected' ? 120 : 0),
    const DBusInt64(0),
  ]);

  Future<void> say(String next, {String reason = '', int attempt = 1}) async {
    state = next;
    this.reason = reason;
    this.attempt = attempt;
    await emitPropertiesChanged(iface, changedProperties: {'Status': status});
  }

  DBusArray get _calls => DBusArray(DBusSignature('(ysssx)'), voice);

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async {
    reads++;
    if (busy) {
      return DBusMethodErrorResponse('org.freedesktop.DBus.Error.NoReply');
    }
    return interface == iface && emergency
        ? DBusGetAllPropertiesResponse({
            'Status': status,
            'Numbers': DBusArray.string(const ['112', '110', '911']),
          })
        : DBusMethodErrorResponse.unknownInterface();
  }

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async =>
      name == 'Calls'
      ? DBusGetPropertyResponse(_calls)
      : DBusMethodErrorResponse.unknownProperty();

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.interface == iface && !emergency) {
      return DBusMethodErrorResponse.unknownInterface();
    }
    final value = call.values.firstOrNull;
    calls.add(
      '${call.interface?.split('.').last}.${call.name}'
      '${value is DBusString ? ' ${value.value}' : ''}',
    );
    return answer?.call(call) ??
        (call.name == 'Dial' && call.interface == 'org.dmail.Voice1'
            ? DBusMethodSuccessResponse([const DBusByte(1)])
            : DBusMethodSuccessResponse());
  }
}

void main() {
  late Directory directory;
  late DBusServer server;
  late DBusAddress address;
  late DBusClient bus;
  late EmergencyCallService service;

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('emergency');
    server = DBusServer();
    address = await server.listenAddress(DBusAddress.unix(dir: directory));
    bus = DBusClient(address);
    service = EmergencyCallService(
      system: DBusClient(address),
      session: DBusClient(address),
    );
  });

  tearDown(() async {
    await service.dispose();
    await bus.close();
    await server.close();
    directory.deleteSync(recursive: true);
  });

  Future<FakeDmail> appear([FakeDmail? dmail]) async {
    dmail ??= FakeDmail();
    await bus.registerObject(dmail);
    await bus.requestName(dmailName);
    return dmail;
  }

  Future<void> until(bool Function(EmergencyCallSnapshot now) reached) async {
    for (var i = 0; i < 300 && !reached(service.current); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(reached(service.current), isTrue);
  }

  test('a test build never talks to the phone\'s own dmail', () async {
    final alone = EmergencyCallService();
    await alone.start();
    expect(alone.current.service, isFalse);
    await expectLater(
      alone.dial('112'),
      throwsA(isA<EmergencyServiceMissing>()),
    );
    await alone.dispose();
  });

  test('says at once that nobody is there', () async {
    await service.start();
    final clock = Stopwatch()..start();
    await expectLater(
      service.dial('112'),
      throwsA(isA<EmergencyServiceMissing>()),
    );
    expect(clock.elapsedMilliseconds, lessThan(500));
  });

  test('dials without having read anything before', () async {
    final dmail = await appear();
    expect(await service.dial('112'), isTrue);
    expect(dmail.calls, ['Emergency1.Dial 112']);
  });

  test('follows what dmail says, without a pause', () async {
    final dmail = await appear();
    await service.start();
    await until((now) => now.service && now.numbers.length == 3);
    dmail.number = '112';
    await dmail.say('preparing');
    await until((now) => now.phase == EmergencyCallPhase.preparing);
    await dmail.say('again', reason: 'sim-locked', attempt: 2);
    await until(
      (now) =>
          now.phase == EmergencyCallPhase.again &&
          now.reason == EmergencyCallReason.simLocked &&
          now.attempt == 2,
    );
    await dmail.say('connected');
    await until(
      (now) =>
          now.phase == EmergencyCallPhase.connected &&
          now.connected == 120 &&
          now.sound == EmergencyCallSound.unproven,
    );
    await dmail.say('something-new', reason: 'something-new');
    await until(
      (now) =>
          now.phase == EmergencyCallPhase.dialing &&
          now.reason == EmergencyCallReason.refused,
    );
    await service.end();
    expect(dmail.calls, ['Emergency1.End']);
    await bus.releaseName(dmailName);
    await until((now) => !now.service);
  });

  test('a call goes on while dmail is too busy to answer', () async {
    final dmail = await appear();
    await service.start();
    dmail.number = '112';
    await dmail.say('connected');
    await until((now) => now.phase == EmergencyCallPhase.connected);
    final seen = <EmergencyCallPhase>[];
    final listening = service.snapshots.listen((now) => seen.add(now.phase));
    dmail.busy = true;
    final reads = dmail.reads;
    await service.refresh();
    expect(dmail.reads, greaterThan(reads));
    expect(service.current.phase, EmergencyCallPhase.connected);
    // Asked again by itself: no signal says that it is over.
    dmail
      ..busy = false
      ..state = 'ended';
    await until((now) => now.phase == EmergencyCallPhase.ended);
    expect(seen, [EmergencyCallPhase.ended]);
    // Gone is gone, call or not.
    await bus.releaseName(dmailName);
    await until((now) => !now.service);
    await listening.cancel();
  });

  test('hung up, an older dmail gets no ordinary call either', () async {
    final dmail = await appear(FakeDmail(emergency: false));
    final dialled = expectLater(
      service.dial('112'),
      throwsA(isA<EmergencyCallsUnsupported>()),
    );
    await expectLater(service.end(), throwsA(isA<EmergencyCallsUnsupported>()));
    await dialled;
    expect(dmail.calls, isEmpty);
  });

  test('sees the control centre call back', () async {
    final dmail = await appear();
    await service.start();
    dmail.voice = [
      DBusStruct(const [
        DBusByte(1),
        DBusString('0301234567'),
        DBusString('in'),
        DBusString('incoming'),
        DBusInt64(0),
      ]),
    ];
    await dmail.emitPropertiesChanged(
      'org.dmail.Voice1',
      changedProperties: {'Calls': dmail._calls},
    );
    await until((now) => now.incoming?.id == 1);
    await service.answer(1);
    await service.decline(1);
    expect(dmail.calls, ['Voice1.Answer', 'Voice1.Hangup']);

    dmail.voice = [
      DBusStruct(const [
        DBusByte(1),
        DBusString('0301234567'),
        DBusString('in'),
        DBusString('active'),
        DBusInt64(130),
      ]),
    ];
    await dmail.emitPropertiesChanged(
      'org.dmail.Voice1',
      changedProperties: {'Calls': dmail._calls},
    );
    await until((now) => now.incoming == null && now.answered?.id == 1);
    await service.hangUp(1);
    expect(dmail.calls.last, 'Voice1.Hangup');
  });

  test('tries an ordinary call with an older dmail', () async {
    final dmail = await appear(FakeDmail(emergency: false));
    await service.start();
    expect(service.current.service, isFalse);
    expect(await service.dial('112'), isFalse);
    expect(dmail.calls, ['Voice1.Dial 112']);
    dmail.answer = (_) =>
        DBusMethodErrorResponse('org.dmail.Error.NotSupported');
    await expectLater(
      service.dial('112'),
      throwsA(isA<EmergencyCallsUnsupported>()),
    );
  });

  test('a call taken back tries no ordinary one with an older dmail', () async {
    final dmail = await appear(FakeDmail(emergency: false));
    final dialled = expectLater(
      service.dial('112'),
      throwsA(isA<EmergencyCallsUnsupported>()),
    );
    final ended = expectLater(
      service.end(),
      throwsA(isA<EmergencyCallsUnsupported>()),
    );
    await dialled;
    await ended;
    expect(dmail.calls, isEmpty);
  });

  test('keeps the screen on, once, and lets it go', () async {
    final asked = <String>[];
    final screen = _Screen(asked);
    await bus.registerObject(screen);
    await bus.requestName('org.freedesktop.ScreenSaver');
    await service.keepAwake(true);
    await service.keepAwake(true);
    await service.keepAwake(false);
    await service.keepAwake(false);
    expect(asked, ['Inhibit', 'UnInhibit 7']);
  });

  test('lets the screen go that it was still asking for', () async {
    final asked = <String>[];
    await bus.registerObject(_Screen(asked));
    await bus.requestName('org.freedesktop.ScreenSaver');
    final on = service.keepAwake(true);
    final off = service.keepAwake(false);
    await Future.wait([on, off]);
    expect(asked, ['Inhibit', 'UnInhibit 7']);
    unawaited(service.keepAwake(true));
    unawaited(service.keepAwake(false));
    await service.keepAwake(true);
    expect(asked, ['Inhibit', 'UnInhibit 7', 'Inhibit']);
  });
}

class _Screen extends DBusObject {
  _Screen(this.asked) : super(DBusObjectPath('/org/freedesktop/ScreenSaver'));
  final List<String> asked;

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.name == 'Inhibit') {
      asked.add(call.name);
      return DBusMethodSuccessResponse([const DBusUint32(7)]);
    }
    asked.add('${call.name} ${call.values.single.asUint32()}');
    return DBusMethodSuccessResponse();
  }
}
