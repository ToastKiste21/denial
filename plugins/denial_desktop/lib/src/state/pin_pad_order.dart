import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;

import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which digit each place of a PIN pad has.
///
/// Together with the places a finger touched, a shuffled order gives the PIN
/// away. So only the pad that shows an order keeps it, in its own state: it
/// goes into no provider, log or file, and nothing here prints it.
@immutable
class PinPadOrder {
  const PinPadOrder._(this.digits, this.serial);

  /// The order of every phone: 1 to 9, then the 0.
  static const PinPadOrder plain = PinPadOrder._(<int>[
    1, 2, 3, //
    4, 5, 6,
    7, 8, 9,
    0,
  ], 0);

  /// The ten digits by place: three rows of three, then the one below the
  /// middle.
  final List<int> digits;

  /// Tells an order from the one before it. Counts up with every shuffle; 0
  /// is [plain].
  final int serial;

  /// The order that comes after this one. Every order is equally likely, the
  /// plain one too. Without a source of randomness the pad stays plain
  /// rather than guessable, and always works.
  PinPadOrder renew({
    required bool shuffled,
    Random Function() random = Random.secure,
  }) {
    if (!shuffled) return plain;
    try {
      final digits = List<int>.of(plain.digits)..shuffle(random());
      return PinPadOrder._(List<int>.unmodifiable(digits), serial + 1);
    } on Object {
      return plain;
    }
  }
}

/// Where [PinPadOrder.renew] takes its randomness from.
final pinPadRandomProvider = Provider<Random Function()>(
  (ref) => Random.secure,
);

/// Whether the PIN pads shuffle their digits. Known from the first frame on:
/// that is when the SIM page stands, a moment before the settings reach the
/// shell.
///
/// Read when an order is due, and not kept in between, so that no pad holds
/// on to what was known early.
final pinPadShuffledProvider = Provider.autoDispose<bool>((ref) {
  // Only once they are there: the shell's first look at the settings makes
  // it save its defaults, which has to wait while the home is encrypted and
  // still locked.
  if (ref.watch(shellSettingsSyncStatusProvider).phase ==
      ShellSettingsSyncPhase.ready) {
    return ref.watch(
      shellSettingsProvider.select(
        (settings) => settings.lockScreen.shufflePinPad,
      ),
    );
  }
  return _published(ref.watch(startupEnvironmentProvider));
});

/// The setting in the copy of the settings that deniald writes before it
/// starts the shell. Whatever is wrong with that copy, the digits then stand
/// as they always did.
bool _published(StartupEnvironment environment) {
  final runtime = environment.values['XDG_RUNTIME_DIR'];
  if (runtime == null || !runtime.startsWith('/')) return false;
  try {
    final settings = jsonDecode(
      File('$runtime/denial/settings.json').readAsStringSync(),
    );
    return settings is Map &&
        switch (settings['lockScreen']) {
          {'shufflePinPad': true} => true,
          _ => false,
        };
  } on Object {
    return false;
  }
}
