import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:denial_desktop/src/state/pin_pad_order.dart';
import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Settings implements SettingsStore {
  const _Settings(this.shuffled);

  final bool shuffled;

  @override
  Future<ShellSettings?> read() async => ShellSettings(
    lockScreen: ShellLockScreenSettings(shufflePinPad: shuffled),
  );
  @override
  Future<void> write(ShellSettings settings) async {}
}

void main() {
  const usual = [1, 2, 3, 4, 5, 6, 7, 8, 9, 0];

  group('an order', () {
    test('has each digit once, whatever was drawn before', () {
      var order = PinPadOrder.plain;
      expect(order.digits, usual);
      for (var draw = 1; draw <= 500; draw++) {
        order = order.renew(shuffled: true);
        expect(order.serial, draw);
        expect(order.digits, hasLength(10));
        expect(order.digits.toSet(), usual.toSet());
      }
      expect(() => order.digits[0] = 1, throwsUnsupportedError);
    });

    test('favours no digit at any place', () {
      const draws = 20000;
      final random = Random(1);
      final seen = List.generate(10, (_) => List.filled(10, 0));
      for (var draw = 0; draw < draws; draw++) {
        final digits = PinPadOrder.plain
            .renew(shuffled: true, random: () => random)
            .digits;
        for (var place = 0; place < 10; place++) {
          seen[place][digits[place]]++;
        }
      }
      for (final digits in seen) {
        // Chi-square with nine degrees of freedom: 33.7 is one in ten
        // thousand.
        const even = draws / 10;
        final off = digits.fold<double>(
          0,
          (sum, count) => sum + (count - even) * (count - even) / even,
        );
        expect(off, lessThan(33.7));
      }
    });

    test('is the usual one when off, or without randomness', () {
      final shuffled = PinPadOrder.plain.renew(shuffled: true);
      expect(shuffled.renew(shuffled: false), same(PinPadOrder.plain));
      expect(
        shuffled.renew(
          shuffled: true,
          random: () => throw UnsupportedError('no entropy'),
        ),
        same(PinPadOrder.plain),
      );
    });

    test('does not say itself in a message', () {
      final order = PinPadOrder.plain.renew(shuffled: true);
      expect('$order', isNot(matches(RegExp('[0-9]'))));
    });
  });

  group('the setting', () {
    late Directory runtime;

    setUp(() => runtime = Directory.systemTemp.createTempSync('pin-pad-'));
    tearDown(() => runtime.deleteSync(recursive: true));

    void publish(String text) => File('${runtime.path}/denial/settings.json')
      ..parent.createSync()
      ..writeAsStringSync(text);

    ProviderContainer shell({bool? saved, String? at}) {
      final container = ProviderContainer(
        overrides: [
          startupEnvironmentProvider.overrideWithValue(
            StartupEnvironment({'XDG_RUNTIME_DIR': at ?? runtime.path}),
          ),
          settingsStoreProvider.overrideWithValue(_Settings(saved ?? false)),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('is known before the settings are, and does not ask for them', () {
      publish('{"version": 30, "lockScreen": {"shufflePinPad": true}}');
      final container = shell();
      expect(container.read(pinPadShuffledProvider), isTrue);
      expect(container.exists(shellSettingsProvider), isFalse);
    });

    test('is off when the copy cannot be read or says something else', () {
      expect(shell().read(pinPadShuffledProvider), isFalse);
      for (final text in [
        '',
        '{',
        '[]',
        'null',
        '{}',
        '{"lockScreen": []}',
        '{"lockScreen": {}}',
        '{"lockScreen": {"shufflePinPad": false}}',
        '{"lockScreen": {"shufflePinPad": "true"}}',
        '{"lockScreen": {"shufflePinPad": 1}}',
      ]) {
        publish(text);
        expect(shell().read(pinPadShuffledProvider), isFalse, reason: text);
      }
      File('${runtime.path}/denial/settings.json').writeAsBytesSync([
        0xff,
        0xfe,
        ...utf8.encode('{"lockScreen": {"shufflePinPad": true}}'),
      ]);
      expect(shell().read(pinPadShuffledProvider), isFalse);
      expect(shell(at: 'relative').read(pinPadShuffledProvider), isFalse);
    });

    test('is what the settings say once they are there', () async {
      publish('{"lockScreen": {"shufflePinPad": true}}');
      final container = shell(saved: false)
        ..listen(shellSettingsProvider, (_, _) {});
      expect(container.read(pinPadShuffledProvider), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(shellSettingsSyncStatusProvider).phase,
        ShellSettingsSyncPhase.ready,
      );
      expect(container.read(pinPadShuffledProvider), isFalse);
    });
  });
}
