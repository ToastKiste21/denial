import 'package:denial_desktop/src/widgets/notification_banner.dart';
import 'package:denial_flutter_sdk/input.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/models.dart';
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
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: ShellTheme(
            data: const ShellThemeData(),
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

  testWidgets('a toast stays as long as its sender says', (tester) async {
    await show(tester, toast);
    await tester.pump(const Duration(milliseconds: 2200));
    expect(hidden, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    expect(hidden, [1]);
  });
}
