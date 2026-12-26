import 'dart:io';

import 'package:denial_flutter_sdk/src/config/startup_environment.dart';
import 'package:denial_flutter_sdk/src/services/modem_start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;

  setUp(() => directory = Directory.systemTemp.createTempSync('modem-start'));
  tearDown(() => directory.deleteSync(recursive: true));

  /// As the phone does: written aside, then renamed over the old one.
  void say(String state) {
    File('${directory.path}/.state.new')
      ..writeAsStringSync('version=1\nstate=$state\nsince=7\nreason=\n')
      ..renameSync('${directory.path}/state');
  }

  ProviderContainer shell() => ProviderContainer.test(
    overrides: [
      startupEnvironmentProvider.overrideWithValue(
        StartupEnvironment({'DENIAL_MODEM_START_DIR': directory.path}),
      ),
    ],
  );

  test('every word of the file has a meaning', () {
    ModemStart of(String word) =>
        ModemStartWatch.parse('version=1\nstate=$word\nsince=7\nreason=\n');
    expect(of('starting'), ModemStart.starting);
    expect(of('ready'), ModemStart.ready);
    expect(of('waiting'), ModemStart.delayed);
    for (final word in ['off', 'blocked', 'failed', 'stopped', 'new-word']) {
      expect(of(word), ModemStart.unavailable, reason: word);
    }
    expect(ModemStartWatch.parse(''), ModemStart.unknown);
    expect(ModemStartWatch.parse('nonsense'), ModemStart.unknown);
  });

  test('is known at once and follows the file', () async {
    say('starting');
    final container = shell();
    final seen = <ModemStart>[];
    container.listen(
      modemStartProvider,
      (_, next) => seen.add(next),
      fireImmediately: true,
    );
    expect(seen, [ModemStart.starting]);

    Future<void> until(ModemStart state) async {
      for (var i = 0; i < 200 && seen.last != state; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(seen.last, state);
    }

    say('ready');
    await until(ModemStart.ready);
    say('failed');
    await until(ModemStart.unavailable);
  });

  test('its own words come once each, the present one first', () async {
    say('starting');
    final container = shell();
    final words = <String>[];
    container.listen(modemWordProvider, (_, next) {
      if (next.value case final word?) words.add(word);
    });
    Future<void> until(String word) async {
      for (var i = 0; i < 200 && words.lastOrNull != word; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(words.lastOrNull, word);
    }

    await until('starting');
    say('ready');
    await until('ready');
    say('failed');
    await until('failed');
    say('blocked');
    await until('blocked');
    expect(words, ['starting', 'ready', 'failed', 'blocked']);
  });

  test('a phone without the file says nothing', () {
    expect(shell().read(modemStartProvider), ModemStart.unknown);
    expect(ModemStartWatch(null).read(), ModemStart.unknown);
    expect(
      ModemStartWatch.find(
        StartupEnvironment({'DENIAL_MODEM_START_DIR': '/nonexistent'}),
      ).directory,
      isNull,
    );
  });
}
