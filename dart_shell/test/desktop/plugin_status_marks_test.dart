import 'package:denial_desktop/src/features/default_shell/panel_composition.dart';
import 'package:denial_desktop/src/widgets/shade/plugin_status_marks.dart';
import 'package:denial_desktop/src/widgets/shade/status_glyphs.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/status_bar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _QuietFan extends Notifier<bool> {
  @override
  bool build() => false;

  void turnOn() => state = true;
}

final _quietFan = NotifierProvider<_QuietFan, bool>(_QuietFan.new);

class _QuietFanMark implements ShellStatusMark {
  const _QuietFanMark();

  @override
  String get id => 'test.quietFan';

  @override
  StatusMarkState? watch(BuildContext context, WidgetRef ref) =>
      ref.watch(_quietFan)
      ? const StatusMarkState(icon: IconData(0xe1b0), label: 'Quiet fan')
      : null;
}

class _RecordingMark implements ShellStatusMark {
  const _RecordingMark();

  @override
  String get id => 'test.recording';

  @override
  StatusMarkState? watch(BuildContext context, WidgetRef ref) =>
      const StatusMarkState(
        icon: IconData(0xe061),
        label: 'Recording',
        private: true,
      );
}

class _Notifications extends DesktopNotificationsController {
  _Notifications({this.quiet = false});
  final bool quiet;

  @override
  DesktopNotificationsState build() =>
      DesktopNotificationsState(doNotDisturb: quiet);

  void turnOff() => state = state.copyWith(doNotDisturb: false);
}

Widget _host(ProviderContainer container, {bool lockScreen = false}) =>
    UncontrolledProviderScope(
      container: container,
      child: Localizations(
        locale: const Locale('en'),
        delegates: AppLocalizations.localizationsDelegates,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: PluginStatusMarks(
              color: const Color(0xFFFFFFFF),
              lockScreen: lockScreen,
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('a mark shows while its state is on, with the group gap', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final container = ProviderContainer(
      overrides: [
        desktopNotificationsProvider.overrideWith(_Notifications.new),
        statusMarksProvider.overrideWithValue(const [_QuietFanMark()]),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_host(container));
    expect(find.byType(Icon), findsNothing);

    container.read(_quietFan.notifier).turnOn();
    await tester.pump();
    expect(find.byType(Icon), findsOneWidget);
    expect(find.bySemanticsLabel('Quiet fan'), findsOneWidget);
    const metrics = StatusRowMetrics();
    expect(
      tester.getSize(find.byType(PluginStatusMarks)).width,
      metrics.iconHeight + metrics.groupGap,
    );
    semantics.dispose();
  });

  testWidgets('a private mark stays off the lock screen', (tester) async {
    final container = ProviderContainer(
      overrides: [
        desktopNotificationsProvider.overrideWith(_Notifications.new),
        statusMarksProvider.overrideWithValue(const [_RecordingMark()]),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_host(container));
    expect(find.byType(Icon), findsOneWidget);
    await tester.pumpWidget(_host(container, lockScreen: true));
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('do not disturb shows on the lock screen too, first in line', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final container = ProviderContainer(
      overrides: [
        desktopNotificationsProvider.overrideWith(
          () => _Notifications(quiet: true),
        ),
        statusMarksProvider.overrideWithValue(const [_RecordingMark()]),
      ],
    );
    addTearDown(container.dispose);
    final words = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(_host(container));
    final moon = find.bySemanticsLabel(words.notificationsDoNotDisturbOn);
    expect(moon, findsOneWidget);
    expect(
      tester.getCenter(moon).dx,
      lessThan(tester.getCenter(find.bySemanticsLabel('Recording')).dx),
    );
    await tester.pumpWidget(_host(container, lockScreen: true));
    expect(moon, findsOneWidget);

    (container.read(desktopNotificationsProvider.notifier) as _Notifications)
        .turnOff();
    await tester.pump();
    expect(moon, findsNothing);
    semantics.dispose();
  });
}
