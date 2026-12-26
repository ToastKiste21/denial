import 'package:denial_desktop/src/widgets/shade/shade_reference_geometry.dart';
import 'package:denial_desktop/src/widgets/shade/status_bar.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/notification_event_fixtures.dart';
import '../support/sim_pin_fixtures.dart';

class _Notifications extends DesktopNotificationsController {
  _Notifications(this.count);
  final int count;

  @override
  DesktopNotificationsState build() => DesktopNotificationsState(
    history: [
      for (var id = 1; id <= count; id++)
        DesktopNotificationRecord(
          notification: notificationEvent(id).notification!,
          sequence: id,
          unread: true,
        ),
    ],
  );
}

void main() {
  final words = lookupAppLocalizations(const Locale('en'));
  final mark = find.byType(WaitingNotificationsMark);

  final containers = <ProviderContainer>[];

  /// The shell asks deniald for its settings and displays, and nobody
  /// answers: lets the last of its timers run out.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (final container in containers) {
      container.dispose();
    }
    containers.clear();
    await tester.pump(const Duration(minutes: 1));
  }

  Future<ProviderContainer> show(
    WidgetTester tester,
    int count, {
    bool locked = false,
  }) async {
    final container = ProviderContainer(
      overrides: [
        desktopNotificationsProvider.overrideWith(() => _Notifications(count)),
        shellControllerProvider.overrideWith(() => FakeLock(locked: locked)),
      ],
    );
    containers.add(container);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: ValueKey((count, locked)),
        container: container,
        child: Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: WaitingNotificationsMark(color: Color(0xffffffff)),
            ),
          ),
        ),
      ),
    );
    return container;
  }

  testWidgets('the status bar says how many notifications wait', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(tester, 0);
    expect(tester.getSize(mark), Size.zero);
    await show(tester, 1);
    expect(find.text('1'), findsOneWidget);
    // It must not push the clock out of its line.
    expect(
      tester.getSize(mark).height,
      lessThanOrEqualTo(ShadeHeaderClock.fontSize),
    );
    final container = await show(tester, 12);
    expect(find.text('9+'), findsOneWidget);
    expect(
      find.bySemanticsLabel(words.notificationsUnread(12)),
      findsOneWidget,
    );
    // Looked at in the shade, they no longer wait.
    container.read(desktopNotificationsProvider.notifier).markAllRead();
    await tester.pump();
    expect(tester.getSize(mark), Size.zero);
    semantics.dispose();
    await close(tester);
  });

  testWidgets('a locked phone has them in its list', (tester) async {
    await show(tester, 3, locked: true);
    expect(tester.getSize(mark), Size.zero);
    await close(tester);
  });
}
