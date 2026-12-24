import 'dart:convert';
import 'dart:io';

import 'package:denial_flutter_sdk/applications.dart' show RuntimePaths;
import 'package:denial_flutter_sdk/environment.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the shell remembers about the SIM across restarts. No secret and
/// nothing that names the SIM: whether it asks for a PIN at all, and in which
/// boots the page had its turn and the SIM asked.
class SimPinRecord {
  const SimPinRecord({this.asks, this.turnBoot, this.askedBoot});

  /// Whether the SIM asked for its PIN when the phone last started. Null
  /// until a modem has said so either way.
  final bool? asks;

  /// The boot in which the page last came up by itself, or could have.
  final String? turnBoot;

  /// The boot in which the SIM last asked. Once open it asks no more in that
  /// boot, which does not mean that it has no PIN.
  final String? askedBoot;

  SimPinRecord copyWith({bool? asks, String? turnBoot, String? askedBoot}) =>
      SimPinRecord(
        asks: asks ?? this.asks,
        turnBoot: turnBoot ?? this.turnBoot,
        askedBoot: askedBoot ?? this.askedBoot,
      );

  static SimPinRecord decode(String text) {
    final map = jsonDecode(text);
    if (map is! Map<String, Object?>) return const SimPinRecord();
    final asks = map['asks'];
    final turnBoot = map['turnBoot'];
    final askedBoot = map['askedBoot'];
    return SimPinRecord(
      asks: asks is bool ? asks : null,
      turnBoot: turnBoot is String ? turnBoot : null,
      askedBoot: askedBoot is String ? askedBoot : null,
    );
  }

  String encode() => jsonEncode(<String, Object?>{
    'asks': ?asks,
    'turnBoot': ?turnBoot,
    'askedBoot': ?askedBoot,
  });
}

final simPinRecordStoreProvider = Provider<SimPinRecordStore>(
  (ref) => SimPinRecordStore(ref.watch(startupEnvironmentProvider)),
);

/// Keeps [SimPinRecord] in the user's state directory, and tells one boot of
/// the phone from the next. Read and written at once: the first frame needs
/// the answer, and a shell that dies right after must not ask again.
class SimPinRecordStore {
  SimPinRecordStore(this.environment);

  final StartupEnvironment environment;

  File get _file {
    final state = RuntimePaths(environment: environment.values).stateHome;
    return File('$state/denial/sim-pin.json');
  }

  SimPinRecord read() {
    try {
      return SimPinRecord.decode(_file.readAsStringSync());
    } on Object {
      return const SimPinRecord();
    }
  }

  void write(SimPinRecord record) {
    try {
      final file = _file;
      file.parent.createSync(recursive: true);
      final next = File('${file.path}.new')
        ..writeAsStringSync(record.encode(), flush: true);
      next.renameSync(file.path);
    } on Object {
      // Without it the page may come again when only Denial restarts.
    }
  }

  /// Changes with every boot of the phone and only then.
  String? bootId() {
    try {
      final id = File('/proc/sys/kernel/random/boot_id').readAsStringSync();
      return id.trim().isEmpty ? null : id.trim();
    } on Object {
      return null;
    }
  }

  /// How long the kernel has been running.
  Duration uptime() {
    try {
      final seconds = double.parse(
        File('/proc/uptime').readAsStringSync().split(' ').first,
      );
      return Duration(milliseconds: (seconds * 1000).round());
    } on Object {
      return Duration.zero;
    }
  }
}
