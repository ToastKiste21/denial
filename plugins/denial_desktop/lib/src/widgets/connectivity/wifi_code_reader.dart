import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The program that looks for a Wi-Fi network's QR code with the camera and
/// joins it: Denial's Camera under another name, without a window. Null on a
/// device without it. It keeps the password to itself.
final wifiCodeReaderProvider = Provider<String?>((ref) {
  const program = '/usr/lib/denial-apps/read-wifi-code';
  return File(program).existsSync() ? program : null;
});

/// What the program says; its own words are in the shell's language.
sealed class WifiCodeEvent {
  const WifiCodeEvent();
}

/// What the camera sees, in BGRA.
class WifiCodePicture extends WifiCodeEvent {
  const WifiCodePicture(this.width, this.height, this.bgra);

  final int width;
  final int height;
  final Uint8List bgra;
}

/// A network's code. The camera rests until the program is asked to join it
/// or to look again.
class WifiCodeNetwork extends WifiCodeEvent {
  const WifiCodeNetwork(this.name, {required this.joinable});

  final String name;

  /// False for a network its code is not enough for.
  final bool joinable;
}

/// A code that is of no network.
class WifiCodeOther extends WifiCodeEvent {
  const WifiCodeOther();
}

class WifiCodeJoined extends WifiCodeEvent {
  const WifiCodeJoined();
}

class WifiCodeRefused extends WifiCodeEvent {
  const WifiCodeRefused(this.why);

  final String why;
}

class WifiCodeCameraFailed extends WifiCodeEvent {
  const WifiCodeCameraFailed(this.why);

  final String why;
}

/// No network was shown in time; the program has ended.
class WifiCodeTimedOut extends WifiCodeEvent {
  const WifiCodeTimedOut();
}

/// The program's records: a letter, the length of the rest in four bytes,
/// little-endian, and the rest.
class WifiCodeRecords extends StreamTransformerBase<List<int>, WifiCodeEvent> {
  const WifiCodeRecords();

  static const _head = 5;

  /// More than any picture it says; past this it is not the program.
  static const _longest = 4 * 1024 * 1024;

  @override
  Stream<WifiCodeEvent> bind(Stream<List<int>> stream) async* {
    var held = Uint8List(1 << 16);
    var length = 0;
    await for (final chunk in stream) {
      if (length + chunk.length > held.length) {
        var size = held.length;
        while (size < length + chunk.length) {
          size *= 2;
        }
        held = Uint8List(size)..setRange(0, length, held);
      }
      held.setRange(length, length + chunk.length, chunk);
      length += chunk.length;
      var start = 0;
      while (length - start >= _head) {
        final rest = ByteData.sublistView(
          held,
          start + 1,
        ).getUint32(0, Endian.little);
        if (rest > _longest) {
          throw const FormatException('not a Wi-Fi code reader');
        }
        final end = start + _head + rest;
        if (length < end) break;
        final event = _event(
          held[start],
          Uint8List.sublistView(held, start + _head, end),
        );
        start = end;
        if (event != null) yield event;
      }
      held.setRange(0, length - start, held, start);
      length -= start;
    }
  }

  static WifiCodeEvent? _event(int kind, Uint8List rest) {
    String text() => utf8.decode(rest, allowMalformed: true);
    return switch (String.fromCharCode(kind)) {
      'P' => _picture(rest),
      'N' => WifiCodeNetwork(text(), joinable: true),
      'X' => WifiCodeNetwork(text(), joinable: false),
      'O' => const WifiCodeOther(),
      'J' => const WifiCodeJoined(),
      'R' => WifiCodeRefused(text()),
      'F' => WifiCodeCameraFailed(text()),
      'T' => const WifiCodeTimedOut(),
      _ => null,
    };
  }

  static WifiCodeEvent? _picture(Uint8List rest) {
    if (rest.length < 4) return null;
    final size = ByteData.sublistView(rest);
    final width = size.getUint16(0, Endian.little);
    final height = size.getUint16(2, Endian.little);
    if (width == 0 || height == 0 || rest.length != 4 + width * height * 4) {
      return null;
    }
    return WifiCodePicture(width, height, Uint8List.fromList(rest.sublist(4)));
  }
}

/// The program while it runs.
abstract interface class WifiCodeReader {
  /// Ends with the program.
  Stream<WifiCodeEvent> get events;

  /// Joins the network last said.
  void join();

  /// Looks for another.
  void again();

  /// Lets go of the camera. A network being joined still is.
  void close();
}

class WifiCodeProcess implements WifiCodeReader {
  WifiCodeProcess._(this._process)
    : events = _process.stdout.transform(const WifiCodeRecords()) {
    unawaited(_process.stderr.drain<void>());
    // The program may be gone before it is asked.
    unawaited(_process.stdin.done.catchError((Object _) {}));
  }

  static Future<WifiCodeReader> start(String program) async =>
      WifiCodeProcess._(await Process.start(program, const []));

  final Process _process;

  @override
  final Stream<WifiCodeEvent> events;

  @override
  void join() => _process.stdin.writeln('join');

  @override
  void again() => _process.stdin.writeln('again');

  @override
  void close() => unawaited(_process.stdin.close().catchError((Object _) {}));
}

/// Starts the program at a path; tests take another.
final wifiCodeStartProvider =
    Provider<Future<WifiCodeReader> Function(String program)>(
      (ref) => WifiCodeProcess.start,
    );
