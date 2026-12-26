import 'package:denial_desktop/src/widgets/notification_banner.dart';
import 'package:denial_flutter_sdk/glass_configuration.dart';
import 'package:denial_flutter_sdk/input.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/rendering.dart' show BackdropSample;
import 'package:denial_flutter_sdk/shell_color_scheme.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/notification_event_fixtures.dart';

void main() {
  final hidden = <int>[];
  setUp(hidden.clear);

  Future<void> show(
    WidgetTester tester,
    DesktopNotificationEvent? event, {
    VoidCallback? onTapBelow,
    ShellThemeData theme = const ShellThemeData(),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: ShellTheme(
            data: theme,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTapBelow,
                    ),
                  ),
                  Positioned.fill(
                    child: MobileNotificationBannerView(
                      notification: event?.notification,
                      onHide: hidden.add,
                      onDefaultAction: (_) => true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
  }

  final toast = notificationEvent(
    1,
    category: 'x-denial.toast',
    transient: true,
    timeout: 3500,
  );

  testWidgets('a toast leaves the taps to the app below it', (tester) async {
    var below = 0;
    await show(tester, toast, onTapBelow: () => below++);
    expect(find.text('Notification 1'), findsOneWidget);
    expect(find.byType(ShellInputRegion), findsNothing);
    await tester.tapAt(tester.getCenter(find.text('Notification 1')));
    expect(below, 1);

    // Any other banner takes them.
    await show(tester, notificationEvent(2), onTapBelow: () => below++);
    expect(find.byType(ShellInputRegion), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.text('Notification 2')));
    expect(below, 1);
    await show(tester, null);
  });

  test('the longer the text, the longer the banner', () {
    Duration time(
      String body, {
      NotificationPreviewMode preview = NotificationPreviewMode.full,
    }) => mobileBannerTime(
      notificationEvent(1, body: body).notification!,
      preview: preview,
    );

    // The title, "Notification 1", has 14 letters.
    expect(time(''), const Duration(seconds: 5));
    expect(time('Yes'), const Duration(seconds: 5));
    expect(time('ä' * 50), const Duration(milliseconds: 3000 + 64 * 60));
    expect(time('x' * 4000), const Duration(seconds: 10));
    // A locked phone that shows no text needs no time to read it.
    expect(
      time('x' * 4000, preview: NotificationPreviewMode.count),
      const Duration(seconds: 5),
    );
  });

  testWidgets('a long text has time to be read', (tester) async {
    await show(tester, notificationEvent(1, body: 'word ' * 40));
    await tester.pump(const Duration(milliseconds: 8700));
    expect(hidden, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    expect(hidden, [1]);
  });

  testWidgets('a slip aside keeps the banner, a swipe puts it away', (
    tester,
  ) async {
    await show(tester, notificationEvent(1));
    final card = find.text('Notification 1');
    Future<void> drag(double distance) =>
        tester.timedDrag(card, Offset(distance, 0), const Duration(seconds: 1));
    // The view is 800 wide.
    await drag(150);
    await drag(-150);
    expect(hidden, isEmpty);
    await drag(300);
    expect(hidden, [1]);
    await show(tester, null);
  });

  testWidgets('a banner reads over any app, however clear the glass', (
    tester,
  ) async {
    for (final (appearance, colors) in [
      (ShellGlassAppearance.dark, ShellColorScheme.dark),
      (ShellGlassAppearance.light, ShellColorScheme.light),
    ]) {
      for (final opacity in [0.0, 0.2, 0.4, 0.9]) {
        await show(
          tester,
          notificationEvent(1),
          theme: ShellThemeData(
            colors: colors,
            transparencyMode: ShellTransparencyMode.glass,
            glass: ShellGlassConfiguration(
              opacity: opacity,
              appearance: appearance,
            ),
          ),
        );
        final fill = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: find.byType(NotificationCard),
                matching: find.byType(DecoratedBox),
              ),
            )
            .map((box) => (box.decoration as BoxDecoration).gradient)
            .nonNulls
            .single
            .colors;
        final ink = colors.textPrimary.computeLuminance();
        for (final color in fill) {
          for (final behind in [0xFFFFFFFF, 0xFF808080, 0xFF000000]) {
            expect(
              BackdropSample.contrastRatio(
                ink,
                Color.alphaBlend(color, Color(behind)).computeLuminance(),
              ),
              greaterThanOrEqualTo(4.5),
              reason: '$appearance $opacity over ${behind.toRadixString(16)}',
            );
          }
          // Glass that is dense enough stays as the user set it.
          if (opacity == 0.9) expect(color.a, moreOrLessEquals(0.9));
        }
      }
    }
    await show(tester, null);
  });

  testWidgets('a toast stays as long as its sender says', (tester) async {
    await show(tester, toast);
    await tester.pump(const Duration(milliseconds: 2200));
    expect(hidden, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    expect(hidden, [1]);
  });
}
