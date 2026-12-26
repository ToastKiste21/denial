import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/startup_environment.dart';

/// How far the phone has come with starting its modem, before any modem
/// service is on the bus.
///
/// A phone whose modem needs its own bring-up takes long until dmail or
/// ModemManager can say anything. What it knows by then it writes to a small
/// file in /run; without that file this stays [unknown] and only the bus
/// counts.
enum ModemStart {
  /// The phone says nothing about its modem.
  unknown,

  /// The modem is starting, or about to.
  starting,

  /// The modem runs; its service is on the bus, or a moment away.
  ready,

  /// The modem comes later in this boot, too late to wait for it.
  delayed,

  /// No modem in this boot: turned off, held back, failed or stopped.
  unavailable,
}

/// The directories a phone may keep its modem's start state in, looked at in
/// this order when `DENIAL_MODEM_START_DIR` names none.
const _directories = <String>['/run/opal-modem-state'];

/// Reads `state` in one of those directories: `key=value` lines, of which only
/// `state` matters here. Every change is a rename into the directory, so the
/// directory is watched, never the file.
class ModemStartWatch {
  ModemStartWatch(this.directory);

  /// Null on a phone without such a directory.
  factory ModemStartWatch.find(StartupEnvironment environment) {
    final named = environment['DENIAL_MODEM_START_DIR']?.trim();
    final candidates = named == null || named.isEmpty ? _directories : [named];
    for (final path in candidates) {
      final directory = Directory(path);
      if (directory.existsSync()) return ModemStartWatch(directory);
    }
    return ModemStartWatch(null);
  }

  final Directory? directory;

  ModemStart read() {
    final directory = this.directory;
    if (directory == null) return ModemStart.unknown;
    try {
      return parse(File('${directory.path}/state').readAsStringSync());
    } on Object {
      return ModemStart.unknown;
    }
  }

  /// The phone's own word for it, such as `off` or `blocked`: only to tell a
  /// person why there is no modem. Empty when it says nothing.
  String word() {
    final directory = this.directory;
    if (directory == null) return '';
    try {
      for (final line in File('${directory.path}/state').readAsLinesSync()) {
        if (line.startsWith('state=')) return line.substring(6).trim();
      }
    } on Object {
      // Not there yet.
    }
    return '';
  }

  /// [word] each time it may have changed.
  Stream<String> words() {
    final directory = this.directory;
    if (directory == null) return const Stream<String>.empty();
    return directory.watch().map((_) => word());
  }

  @visibleForTesting
  static ModemStart parse(String text) {
    for (final line in text.split('\n')) {
      final at = line.indexOf('=');
      if (at < 0 || line.substring(0, at).trim() != 'state') continue;
      return switch (line.substring(at + 1).trim()) {
        'starting' => ModemStart.starting,
        'ready' => ModemStart.ready,
        'waiting' => ModemStart.delayed,
        // off, blocked, failed, stopped, and any word added later.
        _ => ModemStart.unavailable,
      };
    }
    return ModemStart.unknown;
  }

  Stream<ModemStart> changes() {
    final directory = this.directory;
    if (directory == null) return const Stream<ModemStart>.empty();
    return directory.watch().map((_) => read());
  }
}

/// The phone's own words for its modem, the present one first and then each
/// other one. None at all on a phone that says nothing.
final modemWordProvider = StreamProvider<String>((ref) {
  final watch = ModemStartWatch.find(ref.watch(startupEnvironmentProvider));
  final words = StreamController<String>();
  var last = '';
  void say(String word) {
    if (word.isEmpty || word == last) return;
    last = word;
    words.add(word);
  }

  StreamSubscription<String>? changes;
  try {
    changes = watch.words().listen(say, onError: (Object _) {});
  } on Object {
    // Without a watch there is only the word it starts with.
  }
  // Read after the watch is up, so no change falls between the two.
  say(watch.word());
  ref.onDispose(() {
    unawaited(changes?.cancel());
    unawaited(words.close());
  });
  return words.stream;
});

/// The modem's start as the phone tells it, known from the first frame on.
final modemStartProvider = NotifierProvider<ModemStartNotifier, ModemStart>(
  ModemStartNotifier.new,
);

class ModemStartNotifier extends Notifier<ModemStart> {
  @override
  ModemStart build() {
    final watch = ModemStartWatch.find(ref.watch(startupEnvironmentProvider));
    StreamSubscription<ModemStart>? changes;
    try {
      changes = watch.changes().listen(
        (next) => state = next,
        onError: (Object _) {},
      );
    } on Object {
      // Without a watch the bus still answers for the modem.
    }
    ref.onDispose(() => unawaited(changes?.cancel()));
    // Read after the watch is up, so no change falls between the two.
    return watch.read();
  }
}
