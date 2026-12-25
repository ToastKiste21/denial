import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:denial_flutter_sdk/src/services/nfc_service.dart';
import 'package:denial_flutter_sdk/src/state/nfc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test/test.dart';

/// droidloomd's control socket: one JSON request per connection, answered
/// once the writing side is closed.
class _Droidloomd {
  _Droidloomd(this.path);

  final String path;
  final requests = <Map<String, Object?>>[];
  Object? Function(Map<String, Object?> request) answer = (_) => null;
  ServerSocket? _server;

  Future<void> start() async {
    final server = _server = await ServerSocket.bind(
      InternetAddress(path, type: InternetAddressType.unix),
      0,
    );
    server.listen((socket) async {
      final request =
          jsonDecode(await utf8.decodeStream(socket)) as Map<String, Object?>;
      requests.add(request);
      final reply = answer(request);
      if (reply == null) return; // Never answers.
      socket.write(reply is String ? reply : jsonEncode(reply));
      await socket.close();
    });
  }

  Future<void> stop() async {
    await _server?.close();
    if (File(path).statSync().type != FileSystemEntityType.notFound) {
      File(path).deleteSync();
    }
  }
}

Map<String, Object?> _nfc(String state, [String? reason]) => {
  'ok': true,
  'state': 'running',
  'message': 'Android is running',
  'nfc': {'state': state, 'reason': ?reason},
};

void main() {
  late Directory dir;
  late _Droidloomd droidloomd;
  late NfcService service;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('nfc-');
    droidloomd = _Droidloomd('${dir.path}/control.sock');
    service = NfcService(
      socketPath: droidloomd.path,
      controllerPath: '${dir.path}/controller',
      setUpPath: '${dir.path}/set-up',
      timeout: const Duration(milliseconds: 300),
    );
  });

  tearDown(() async {
    await droidloomd.stop();
    await dir.delete(recursive: true);
  });

  void setUpFile() => File('${dir.path}/set-up').createSync();

  test('a device node counts as there', () async {
    final device = NfcService(
      socketPath: '${dir.path}/nobody',
      controllerPath: '/dev/null',
      setUpPath: '${dir.path}/set-up',
    );
    expect(await device.read(), const NfcReading(NfcPhase.androidOff));
  });

  test('without droidloomd only the marks tell NFC from none', () async {
    expect(await service.read(), NfcReading.absent);
    setUpFile();
    expect(await service.read(), const NfcReading(NfcPhase.androidOff));
  });

  test('before the first answer only the marks tell NFC from none', () async {
    expect(service.last, NfcReading.absent);
    setUpFile();
    service = NfcService(
      socketPath: droidloomd.path,
      controllerPath: '${dir.path}/controller',
      setUpPath: '${dir.path}/set-up',
      timeout: const Duration(milliseconds: 300),
    );
    expect(service.last, const NfcReading(NfcPhase.asking));
    expect(service.last.switchable, isFalse);
    // Nobody is left asking for ever.
    await droidloomd.start();
    expect(
      await service.read(),
      const NfcReading(NfcPhase.error, NfcFault.noAnswer),
    );
  });

  test('every state and reason is understood', () async {
    await droidloomd.start();
    for (final (answer, reading) in [
      (_nfc('absent'), NfcReading.absent),
      (_nfc('android_off'), const NfcReading(NfcPhase.androidOff)),
      (_nfc('off'), const NfcReading(NfcPhase.off)),
      (_nfc('on'), const NfcReading(NfcPhase.on)),
      for (final (reason, fault) in [
        ('no_controller', NfcFault.noController),
        ('not_set_up', NfcFault.notSetUp),
        ('restart_android', NfcFault.restartAndroid),
        ('no_answer', NfcFault.noAnswer),
        ('something_newer', NfcFault.noAnswer),
      ])
        (_nfc('error', reason), NfcReading(NfcPhase.error, fault)),
    ]) {
      droidloomd.answer = (_) => answer;
      expect(await service.read(), reading, reason: '$answer');
    }
    expect(droidloomd.requests.first, {'command': 'nfc'});
  });

  test('a runtime that does not know NFC, or talks nonsense', () async {
    await droidloomd.start();
    for (final answer in [
      {'ok': false, 'state': 'running', 'message': 'unknown variant `nfc`'},
      {'ok': true, 'state': 'running', 'message': ''},
      'not json',
      '[]',
    ]) {
      droidloomd.answer = (_) => answer;
      expect(await service.read(), NfcReading.absent);
    }
    setUpFile();
    expect(
      await service.read(),
      const NfcReading(NfcPhase.error, NfcFault.noAnswer),
    );
  });

  test('without an answer in time the last state stays', () async {
    await droidloomd.start();
    droidloomd.answer = (_) => _nfc('on');
    await service.read();
    droidloomd.answer = (_) => null;
    expect(await service.read(), const NfcReading(NfcPhase.on));
  });

  group('controller', () {
    late ProviderContainer container;

    setUp(() async {
      await droidloomd.start();
      container = ProviderContainer(
        overrides: [nfcServiceProvider.overrideWithValue(service)],
      );
    });
    tearDown(() => container.dispose());

    test('a change is over once Android says so', () async {
      var on = false;
      var asked = 0;
      droidloomd.answer = (request) {
        if (request['command'] == 'set_nfc') {
          expect(request['enabled'], isTrue);
          return _nfc('off');
        }
        // Android needs a moment.
        if (asked > 0) on = true;
        asked += 1;
        return _nfc(on ? 'on' : 'off');
      };
      await service.read();
      asked = 0;
      final states = <NfcState>[];
      container.listen(nfcProvider, (_, state) => states.add(state));
      await container.read(nfcProvider.notifier).toggle();
      expect(states.first.switching, isTrue);
      expect(states.last, const NfcState(reading: NfcReading(NfcPhase.on)));
    });

    test('showing it asks how NFC is and changes nothing', () async {
      droidloomd.answer = (_) => _nfc('on');
      container.listen(nfcProvider, (_, _) {});
      for (var wait = 0; wait < 100; wait += 1) {
        if (container.read(nfcProvider).reading.phase == NfcPhase.on) break;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(
        container.read(nfcProvider),
        const NfcState(reading: NfcReading(NfcPhase.on)),
      );
      expect(droidloomd.requests, [
        {'command': 'nfc'},
      ]);
    });

    test('a refused change shows as failed, and nothing is asked of a '
        'state that cannot be switched', () async {
      droidloomd.answer = (request) => request['command'] == 'set_nfc'
          ? {'ok': false, 'state': 'running', 'message': 'no'}
          : _nfc('on');
      await service.read();
      container.listen(nfcProvider, (_, _) {});
      final controller = container.read(nfcProvider.notifier);
      await controller.toggle();
      expect(
        container.read(nfcProvider),
        const NfcState(reading: NfcReading(NfcPhase.on), failed: true),
      );

      droidloomd.answer = (_) => _nfc('android_off');
      await controller.refresh();
      droidloomd.requests.clear();
      await controller.toggle();
      expect(droidloomd.requests, isEmpty);
    });
  });
}
