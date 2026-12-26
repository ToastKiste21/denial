import 'package:denial_flutter_sdk/motion.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/src/theme/springs.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    Motion.useReduced(false);
    Motion.useDurationScale(1);
  });

  test('the accessibility switches default off and survive a save', () {
    final settings = ShellSettings.fromJson(<String, dynamic>{});
    expect(settings.accessibility.reduceMotion, isFalse);
    expect(settings.accessibility.longerHints, isFalse);

    final changed = settings.copyWith(
      accessibility: settings.accessibility.copyWith(reduceMotion: true),
    );
    expect(changed == settings, isFalse);
    expect(changed.differenceFrom(settings), <String, Object?>{
      'accessibility': <String, Object?>{'reduceMotion': true},
    });
    expect(changed.toJson()['accessibility'], <String, Object?>{
      'reduceMotion': true,
      'longerHints': false,
    });

    final loaded = ShellSettings.fromJson(<String, dynamic>{
      'accessibility': <String, dynamic>{
        'reduceMotion': true,
        'longerHints': true,
      },
    });
    expect(loaded.accessibility.reduceMotion, isTrue);
    expect(loaded.accessibility.longerHints, isTrue);

    // Anything but a switch's value leaves it off.
    final odd = ShellSettings.fromJson(<String, dynamic>{
      'accessibility': <String, dynamic>{'reduceMotion': 'yes'},
    });
    expect(odd.accessibility, const ShellAccessibilitySettings());
  });

  test('reduced motion is over almost at once at any speed', () {
    expect(Motion.unlock, const Duration(milliseconds: 400));
    Motion.useDurationScale(2);
    Motion.useReduced(true);
    expect(Motion.unlock, const Duration(milliseconds: 20));
    expect(
      springSettleDuration(0, 1, extent: 800, velocity: 9),
      lessThan(const Duration(milliseconds: 60)),
    );
    Motion.useReduced(false);
    expect(Motion.unlock, const Duration(milliseconds: 800));
  });

  testWidgets('a spring thrown by a finger settles at once and still ends', (
    tester,
  ) async {
    Motion.useReduced(true);
    final controller = MotionController(
      vsync: tester,
      value: 0,
      duration: Motion.unlock,
      lowerBound: double.negativeInfinity,
      upperBound: double.infinity,
    );
    addTearDown(controller.dispose);
    var ended = false;
    springTo(controller, 1, velocity: 12).whenComplete(() => ended = true);
    expect(ended, isFalse);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(controller.value, 1);
    expect(ended, isTrue);
  });

  test('the springs of apps and recents are short too', () {
    Duration settle(double bySeconds) =>
        Duration(microseconds: (bySeconds * 1e6).round());
    for (final spring in [
      () => ShellSprings.appOpen,
      () => ShellSprings.appClose,
      () => ShellSprings.recentsOpen,
      () => ShellSprings.recentsClose,
      () => ShellSprings.appStrip,
      () => ShellSprings.recentsEdge,
      () => ShellSprings.cardReturn,
      () => ShellSprings.cardDismiss,
      () => ShellSprings.statusBar,
    ]) {
      bool doneAfter(Duration time) => spring().createSimulation().isDone(
        time.inMicroseconds / Duration.microsecondsPerSecond,
      );
      Motion.useReduced(false);
      expect(doneAfter(settle(0.08)), isFalse);
      Motion.useReduced(true);
      expect(doneAfter(settle(0.08)), isTrue);
    }
  });
}
