import 'dart:async';

import 'package:denial_desktop/src/state/modem_failure.dart';
import 'package:denial_desktop/src/state/reference_shell_controller.dart';
import 'package:denial_desktop/src/state/reference_shell_state.dart';
import 'package:denial_desktop/src/widgets/modem_failure_notification_binding.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sink implements ModemFailureNotificationSink {
  final said = <ModemFailureNotification>[];
  int dismissed = 0;
  final taps = StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get opened => taps.stream;
  @override
  Future<void> show(ModemFailureNotification notification) async =>
      said.add(notification);
  @override
  Future<void> dismiss() async => dismissed++;
  @override
  Future<void> close() async {}
}

class _Bridge extends DenialBridge {
  bool ending = false;
  final launched = <List<String>>[];

  @override
  bool get sessionEndingActive => ending;
  @override
  bool launchApplication(List<String> command, {int? launchRequestId}) {
    launched.add(command);
    return true;
  }
}

class _Shell extends ReferenceShellController {
  _Shell(this.locked);

  final bool locked;

  @override
  ReferenceShellState build() =>
      ReferenceShellState.initial(ShellState.initial(locked: false))
          .copyWith(lockLayerVisible: locked);

  void unlock() => state = state.copyWith(lockLayerVisible: false);

  @override
  void closeQuickSettings({double releaseVelocity = 0}) {}
}

void main() {
  testWidgets('each way a modem goes is told once, or not at all', (
    tester,
  ) async {
    const settle = Duration(seconds: 5);
    Future<int> failures(List<String> words) async {
      var failed = 0;
      final watch = ModemFailureWatch(onFailed: () => failed++, onBack: () {});
      for (final word in words) {
        word == '…' ? await tester.pump(settle) : watch.hear(word);
      }
      await tester.pump(settle);
      watch.dispose();
      return failed;
    }

    for (final (words, expected) in [
      (['ready', 'failed'], 1),
      (['ready', 'stopped'], 1),
      (['ready', 'blocked'], 1),
      (['ready', 'failed', 'blocked', '…', 'failed'], 1),
      (['starting', 'failed'], 1),
      (['starting', 'blocked'], 1),
      // Held back since an earlier boot.
      (['blocked'], 1),
      (['blocked', '…', 'blocked'], 1),
      // Back, and gone once more.
      (['ready', 'failed', '…', 'ready', 'failed'], 2),
      // Only restarted.
      (['ready', 'stopped', 'starting', 'ready'], 0),
      // Off because the user wants it so, or no modem in this boot.
      (['off'], 0),
      (['ready', 'off'], 0),
      (['off', 'stopped'], 0),
      (['failed'], 0),
      (['stopped'], 0),
      (['ready'], 0),
    ]) {
      expect(await failures(words), expected, reason: '$words');
    }
  });

  Future<(_Sink, _Bridge, StreamController<String>, ProviderContainer)> phone(
    WidgetTester tester, {
    bool locked = false,
  }) async {
    final sink = _Sink();
    final bridge = _Bridge();
    final words = StreamController<String>();
    addTearDown(words.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          modemWordProvider.overrideWith((ref) => words.stream),
          modemFailureNotificationSinkProvider.overrideWithValue(sink),
          denialBridgeProvider.overrideWithValue(bridge),
          referenceShellProvider.overrideWith(() => _Shell(locked)),
        ],
        child: Localizations(
          locale: const Locale('de'),
          delegates: AppLocalizations.localizationsDelegates,
          child: const ModemFailureNotificationBinding(child: SizedBox()),
        ),
      ),
    );
    await tester.pump();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ModemFailureNotificationBinding)),
    );
    return (sink, bridge, words, container);
  }

  testWidgets('a failed modem is told, opens Settings, and is taken back', (
    tester,
  ) async {
    final (sink, bridge, words, _) = await phone(tester);
    words.add('ready');
    await tester.pump();
    words.add('failed');
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    expect(sink.said.single.summary, 'Mobilfunk ausgefallen');
    expect(sink.said.single.body, contains('Notrufe'));
    sink.taps.add(null);
    expect(bridge.launched.single.last, '--page=mobile');
    words.add('ready');
    await tester.pump();
    await tester.pump();
    expect(sink.dismissed, 1);
  });

  testWidgets('locked, Settings wait for the PIN', (tester) async {
    final (sink, bridge, words, container) = await phone(tester, locked: true);
    words.add('blocked');
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    expect(sink.said, hasLength(1));
    sink.taps.add(null);
    await tester.pump();
    expect(bridge.launched, isEmpty);
    (container.read(referenceShellProvider.notifier) as _Shell).unlock();
    await tester.pump();
    expect(bridge.launched, hasLength(1));
  });

  testWidgets('a phone that turns off says nothing', (tester) async {
    final (sink, bridge, words, _) = await phone(tester);
    words.add('ready');
    await tester.pump();
    bridge.ending = true;
    words.add('stopped');
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    expect(sink.said, isEmpty);
  });
}
