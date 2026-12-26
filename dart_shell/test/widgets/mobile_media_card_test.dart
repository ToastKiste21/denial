import 'package:denial_desktop/src/widgets/notification_banner.dart';
import 'package:denial_flutter_sdk/glass_configuration.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/settings_fixtures.dart';

class _Players extends Fake implements MediaPlayerService {
  @override
  List<MprisPlaybackState> players = const [];
  final chosen = <String?>[];
  final seeks = <Duration>[];
  final calls = <String>[];

  @override
  Future<void> choose(String? serviceName) async => chosen.add(serviceName);
  @override
  Future<void> seek(Duration position) async => seeks.add(position);
  @override
  Future<void> previous() async => calls.add('previous');
  @override
  Future<void> next() async => calls.add('next');
}

MprisPlaybackState _state({
  String name = 'podcast',
  bool previous = false,
  bool next = false,
  bool seeks = true,
  Duration position = const Duration(minutes: 5),
  Duration length = const Duration(minutes: 40),
}) => MprisPlaybackState(
  serviceName: name,
  identity: name,
  title: 'Episode',
  artists: const [],
  album: '',
  artUrl: '',
  length: length,
  position: position,
  observedAt: DateTime(2026),
  status: MprisPlaybackStatus.paused,
  canGoNext: next,
  canGoPrevious: previous,
  canPlay: true,
  canPause: true,
  trackId: '/track',
  canSeek: seeks,
);

void main() {
  Future<_Players> show(
    WidgetTester tester,
    MprisPlaybackState playback, {
    List<MprisPlaybackState>? players,
  }) async {
    final service = _Players()..players = players ?? [playback];
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 1.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          shellSettingsProvider.overrideWith(
            () => FixedSettings(const ShellSettings()),
          ),
          mediaPlayerServiceProvider.overrideWithValue(service),
          mediaPlayersProvider.overrideWith(
            (ref) => Stream.value(service.players),
          ),
        ],
        child: Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: ShellTheme(
            data: const ShellThemeData(
              transparencyMode: ShellTransparencyMode.off,
            ),
            child: MediaQuery(
              data: MediaQueryData.fromView(tester.view),
              child: Align(
                alignment: Alignment.topCenter,
                child: MobileMediaCard(playback: playback),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    return service;
  }

  testWidgets('a track that only seeks has jumps in place of tracks', (
    tester,
  ) async {
    for (final (previous, next, seeks, jumps) in [
      (false, false, true, true),
      (true, false, true, false),
      (false, true, true, false),
      (false, false, false, false),
    ]) {
      await show(tester, _state(previous: previous, next: next, seeks: seeks));
      final reason = '$previous $next $seeks';
      expect(
        find.bySemanticsLabel('Back 10 seconds'),
        jumps ? findsOneWidget : findsNothing,
        reason: reason,
      );
      expect(
        find.bySemanticsLabel('Next track'),
        jumps ? findsNothing : findsOneWidget,
        reason: reason,
      );
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 2));
    }
  });

  testWidgets('jumps add up and stay within the track', (tester) async {
    final service = await show(tester, _state());
    await tester.tap(find.bySemanticsLabel('Forward 30 seconds'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Forward 30 seconds'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Back 10 seconds'));
    await tester.pump();
    expect(service.seeks.map((seek) => seek.inSeconds), [330, 360, 350]);
    await tester.pump(const Duration(seconds: 2));

    for (final (position, label, target) in [
      (const Duration(seconds: 4), 'Back 10 seconds', Duration.zero),
      (
        const Duration(minutes: 39, seconds: 50),
        'Forward 30 seconds',
        const Duration(minutes: 40),
      ),
    ]) {
      final service = await show(tester, _state(position: position));
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pump();
      expect(service.seeks.single, target);
      await tester.pump(const Duration(seconds: 2));
    }
  });

  testWidgets('several players have a button to the next one', (tester) async {
    final podcast = _state();
    final video = _state(name: 'video');
    await show(tester, podcast);
    expect(find.bySemanticsLabel(RegExp('^Next of')), findsNothing);

    var service = await show(tester, podcast, players: [video, podcast]);
    final button = find.bySemanticsLabel('Next of 2 players');
    await tester.tap(button);
    expect(service.chosen, ['video']);
    // The list no longer has the one on the card.
    service.players = [video];
    await tester.tap(button);
    expect(service.chosen, ['video', 'video']);

    service = await show(tester, video, players: [video, podcast]);
    await tester.tap(button);
    expect(service.chosen, ['podcast']);
  });
}
