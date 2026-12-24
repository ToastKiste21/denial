import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:denial_flutter_sdk/src/services/mobile_network_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// dmail as the shell sees it, on a bus of the test's own.
class FakeDmail extends DBusObject {
  FakeDmail() : super(DBusObjectPath(dmailPath));

  static const modem = 'org.dmail.Modem1';

  String state = 'starting';
  int retries = 0;

  /// Every PIN that arrived. None is anyone's.
  final List<String> pins = <String>[];
  DBusMethodResponse Function() answer = DBusMethodSuccessResponse.new;

  Future<void> say(String next, {int retries = 0}) async {
    state = next;
    this.retries = retries;
    await emitPropertiesChanged(
      modem,
      changedProperties: {
        'State': DBusString(state),
        'PinRetries': DBusUint32(retries),
      },
    );
  }

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async =>
      DBusGetAllPropertiesResponse(switch (interface) {
        modem => {
          'State': DBusString(state),
          'Technology': const DBusString('none'),
          'Signal': const DBusByte(0),
          'Operator': const DBusString(''),
          'PinRetries': DBusUint32(retries),
          'RadioPowered': const DBusBoolean(true),
        },
        _ => {
          'Enabled': const DBusBoolean(false),
          'State': const DBusString('off'),
        },
      });

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.interface == modem && call.name == 'UnlockPin') {
      pins.add(call.values.single.asString());
      return answer();
    }
    return DBusMethodErrorResponse.unknownMethod();
  }
}

void main() {
  const pin = '0000';
  late Directory directory;
  late DBusServer server;
  late DBusAddress address;
  late DBusClient dmailBus;
  late FakeDmail dmail;
  late MobileNetworkService service;

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('dmail');
    server = DBusServer();
    address = await server.listenAddress(DBusAddress.unix(dir: directory));
    dmailBus = DBusClient(address);
    dmail = FakeDmail();
    service = MobileNetworkService(client: DBusClient(address));
  });

  tearDown(() async {
    await service.dispose();
    await dmailBus.close();
    await server.close();
    directory.deleteSync(recursive: true);
  });

  Future<void> appear() async {
    await dmailBus.registerObject(dmail);
    await dmailBus.requestName(dmailName);
  }

  Future<void> until(bool Function(MobileNetworkSnapshot now) reached) async {
    for (var i = 0; i < 300 && !reached(service.current); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final now = service.current;
    expect(
      reached(now),
      isTrue,
      reason: '${now.phase.name}, lock ${now.unlockRequired}',
    );
  }

  Future<void> locked({required int retries}) async {
    await appear();
    await service.start();
    await dmail.say('locked', retries: retries);
    await until((now) => now.pinRequired && now.pinRetries == retries);
  }

  test('sees dmail come and go', () async {
    await service.start();
    expect(service.current.phase, MobileModemPhase.absent);
    dmail
      ..state = 'locked'
      ..retries = 3;
    await appear();
    await until((now) => now.pinRequired && now.pinRetries == 3);
    await dmailBus.releaseName(dmailName);
    await until((now) => now.phase == MobileModemPhase.absent && !now.locked);
  });

  test('follows what dmail says', () async {
    await appear();
    await service.start();
    expect(service.current.phase, MobileModemPhase.starting);
    await dmail.say('locked', retries: 3);
    await until((now) => now.pinRequired && now.pinRetries == 3);
    await dmail.say('searching');
    await until((now) => now.phase == MobileModemPhase.ready && !now.locked);
    await dmail.say('failed');
    await until((now) => now.phase == MobileModemPhase.failed);
  });

  test('sends a PIN once', () async {
    await locked(retries: 3);
    await service.sendPin(dmailPath, pin);
    expect(dmail.pins, [pin]);
  });

  test('says that the PIN was wrong, and does not try again', () async {
    await locked(retries: 3);
    dmail.answer = () => DBusMethodErrorResponse(
      'org.dmail.Error.WrongPin',
      const [DBusString('wrong PIN')],
    );
    await expectLater(
      service.sendPin(dmailPath, pin),
      throwsA(isA<SimPinWrong>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(dmail.pins, hasLength(1));
  });

  for (final name in ['Failed', 'NotReady', 'NotSupported', 'InvalidArgs']) {
    test('$name is not a wrong PIN and is not tried again', () async {
      await locked(retries: 3);
      dmail.answer = () => DBusMethodErrorResponse('org.dmail.Error.$name');
      Object? thrown;
      try {
        await service.sendPin(dmailPath, pin);
      } on Object catch (error) {
        thrown = error;
      }
      expect(thrown, isNotNull);
      expect(thrown, isNot(isA<SimPinWrong>()));
      expect('$thrown', isNot(contains(pin)));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(dmail.pins, hasLength(1));
    });
  }

  test('an early PIN never takes the last attempt', () async {
    await locked(retries: 1);
    await expectLater(
      service.sendPin(dmailPath, pin, leastRetries: 2),
      throwsStateError,
    );
    expect(dmail.pins, isEmpty);
    await service.sendPin(dmailPath, pin);
    expect(dmail.pins, hasLength(1));
  });

  test('sends nothing while the SIM does not ask for its PIN', () async {
    await appear();
    await service.start();
    for (final (state, retries) in [
      ('starting', 0),
      ('no-sim', 0),
      ('searching', 0),
      ('failed', 0),
      ('locked', 0),
    ]) {
      await dmail.say(state, retries: retries);
      await expectLater(
        service.sendPin(dmailPath, pin),
        throwsStateError,
        reason: state,
      );
    }
    expect(dmail.pins, isEmpty);
  });
}
