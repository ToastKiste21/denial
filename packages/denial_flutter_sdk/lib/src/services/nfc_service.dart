import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// NFC in Android, through droidloomd's control socket.
///
/// The controller is Android's: no other program reads cards, and Android
/// remembers by itself whether NFC is on. So the shell keeps no switch of
/// its own. It asks, and it passes a change on.
final nfcServiceProvider = Provider<NfcService>((ref) => NfcService());

enum NfcPhase {
  /// This device has no NFC, or nothing that uses it.
  absent,

  /// There is NFC here, and nobody has said yet how it is.
  asking,

  /// Android does not run, or is still starting.
  androidOff,
  off,
  on,

  /// It cannot be switched; [NfcReading.fault] says why.
  error,
}

enum NfcFault {
  /// Set up, but the controller's driver is not there.
  noController,

  /// The controller is there, but Android is not set up to have it.
  notSetUp,

  /// Android started without the controller and has it from its next start on.
  restartAndroid,

  /// Android's NFC service, or droidloomd, does not say.
  noAnswer,
}

@immutable
class NfcReading {
  const NfcReading(this.phase, [this.fault]);

  static const absent = NfcReading(NfcPhase.absent);

  final NfcPhase phase;

  /// Only with [NfcPhase.error].
  final NfcFault? fault;

  bool get switchable => phase == NfcPhase.on || phase == NfcPhase.off;

  @override
  bool operator ==(Object other) =>
      other is NfcReading && other.phase == phase && other.fault == fault;

  @override
  int get hashCode => Object.hash(phase, fault);
}

class NfcService {
  NfcService({
    this.socketPath = '/run/droidloom/control.sock',
    this.controllerPath = '/dev/st21nfc',
    this.setUpPath = '/etc/droidloom/nfc',
    this.timeout = const Duration(seconds: 3),
  });

  static const int _maximumAnswer = 1 << 20;

  final String socketPath;
  final String controllerPath;
  final String setUpPath;
  final Duration timeout;

  /// What the last answer said, for the next one who asks to start from.
  /// Before the first one only the marks say that there is NFC, so its tile
  /// has its place at once instead of moving others when the answer comes.
  late NfcReading last = _marked
      ? const NfcReading(NfcPhase.asking)
      : NfcReading.absent;

  /// How NFC is now. Without an answer in time it is what it was before.
  Future<NfcReading> read() async {
    try {
      return last = _reading(await _ask({'command': 'nfc'}));
    } on TimeoutException {
      return last = last.phase == NfcPhase.asking ? _unanswered : last;
    } on SocketException {
      // droidloomd ends together with Android.
      return last = _marked
          ? const NfcReading(NfcPhase.androidOff)
          : NfcReading.absent;
    } on Object {
      return last = _unanswered;
    }
  }

  /// Asks Android to turn NFC on or off. Android does it in the background;
  /// [read] tells when it is done. False when droidloomd refused.
  Future<bool> set(bool enabled) async {
    try {
      final answer = await _ask({'command': 'set_nfc', 'enabled': enabled});
      return answer['ok'] == true;
    } on Object {
      return false;
    }
  }

  NfcReading _reading(Map<String, Object?> answer) {
    final nfc = answer['nfc'];
    // A runtime from before NFC does not know the question.
    if (answer['ok'] != true || nfc is! Map) return _unanswered;
    return switch (nfc['state']) {
      'absent' => NfcReading.absent,
      'android_off' => const NfcReading(NfcPhase.androidOff),
      'off' => const NfcReading(NfcPhase.off),
      'on' => const NfcReading(NfcPhase.on),
      _ => NfcReading(NfcPhase.error, switch (nfc['reason']) {
        'no_controller' => NfcFault.noController,
        'not_set_up' => NfcFault.notSetUp,
        'restart_android' => NfcFault.restartAndroid,
        _ => NfcFault.noAnswer,
      }),
    };
  }

  NfcReading get _unanswered => _marked
      ? const NfcReading(NfcPhase.error, NfcFault.noAnswer)
      : NfcReading.absent;

  /// Whether anything on this device speaks of NFC.
  bool get _marked => _exists(controllerPath) || _exists(setUpPath);

  /// `FileStat` calls a device node "not found"; `File` does not.
  static bool _exists(String path) =>
      File(path).existsSync() || Directory(path).existsSync();

  /// One JSON request per connection; the answer ends with it.
  Future<Map<String, Object?>> _ask(Map<String, Object?> request) async {
    final deadline = DateTime.now().add(timeout);
    Duration left() {
      final left = deadline.difference(DateTime.now());
      return left.isNegative ? Duration.zero : left;
    }

    final socket = await Socket.connect(
      InternetAddress(socketPath, type: InternetAddressType.unix),
      0,
    ).timeout(left());
    try {
      final bytes = BytesBuilder(copy: false);
      final answered = socket.forEach((chunk) {
        bytes.add(chunk);
        if (bytes.length > _maximumAnswer) {
          throw const FormatException('The answer is too long');
        }
      });
      socket.add(utf8.encode(jsonEncode(request)));
      // Closes the writing side only; the answer still comes.
      unawaited(socket.close().catchError((Object _) {}));
      await answered.timeout(left());
      final answer = jsonDecode(utf8.decode(bytes.takeBytes()));
      if (answer is Map<String, Object?>) return answer;
      throw const FormatException('The answer is no object');
    } finally {
      socket.destroy();
    }
  }
}
