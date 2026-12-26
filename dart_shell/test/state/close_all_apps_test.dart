import 'package:denial_desktop/src/state/reference_shell_controller.dart';
import 'package:denial_desktop/src/features/mobile/mobile_window_layers.dart';
import 'package:denial_desktop/src/widgets/overview/overview_chrome.dart';
import 'package:denial_desktop/src/state/reference_shell_profile.dart';
import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/pin_pad_fixtures.dart';
import '../support/sim_pin_fixtures.dart';

DenialWindow _window(int id, {String? app, int group = 0}) => DenialWindow(
  objectId: id,
  objectKind: 'root_surface',
  surfaceId: id,
  windowId: id,
  textureId: id,
  title: 'App $id',
  appId: app ?? 'app.$id',
  width: 400,
  height: 800,
  surfaceX: 0,
  surfaceY: 0,
  surfaceWidth: 400,
  surfaceHeight: 800,
  textureSourceX: 0,
  textureSourceY: 0,
  textureSourceWidth: 400,
  textureSourceHeight: 800,
  geometryX: 0,
  geometryY: 0,
  geometryWidth: 400,
  geometryHeight: 800,
  monitorId: 0,
  splitGroupId: group,
  transform: 0,
  scale120: 120,
  contentKind: DenialWindowContentKind.surfaceTree,
);

/// The windows deniald shows, and those the shell asked it to close.
class _Windows extends ShellController {
  _Windows(this.open);

  final List<DenialWindow> open;
  final List<int> closed = <int>[];

  @override
  ShellState build() => ShellState.initial();

  /// The apps open once the shell stands, as on the phone.
  void show() => state = state.copyWith(windows: open);

  @override
  void closeWindow(DenialWindow window) => closed.add(window.objectId);
}

class _Calls extends DesktopNotificationsController {
  _Calls(this.app);

  /// The app a call goes on in, if one does.
  final String? app;

  @override
  DesktopNotificationsState build() => DesktopNotificationsState(
    active: {
      if (app case final app?)
        1: DesktopNotification(
          id: 1,
          sender: ':1.1',
          appName: 'Phone',
          appIcon: '',
          summary: 'Somebody',
          body: '',
          actions: const [],
          urgency: DesktopNotificationUrgency.normal,
          category: 'call',
          desktopEntry: app,
          imagePath: '',
          imageData: null,
          resident: false,
          transient: false,
          suppressSound: false,
          actionIcons: false,
          soundName: '',
          soundFile: '',
          x: 0,
          y: 0,
          hasPosition: false,
          progress: 0,
          hasProgress: false,
          expireTimeoutMs: 0,
        ),
    },
  );
}

List<Override> _phone(_Windows windows, [String? call]) => [
  referenceShellProfileProvider.overrideWithValue(ReferenceShellProfile.mobile),
  startupEnvironmentProvider.overrideWithValue(
    const StartupEnvironment.empty(),
  ),
  denialBridgeProvider.overrideWithValue(PadBridge()),
  authenticationProvider.overrideWith(FakeAuthentication.new),
  shellControllerProvider.overrideWith(() => windows),
  desktopNotificationsProvider.overrideWith(() => _Calls(call)),
];

void main() {
  List<int> closeAll(
    List<DenialWindow> open, {
    String? call,
    bool recents = true,
  }) {
    final windows = _Windows(open);
    final container = ProviderContainer(overrides: _phone(windows, call));
    container.listen(referenceShellProvider, (_, _) {});
    final shell = container.read(referenceShellProvider.notifier);
    windows.show();
    if (recents) shell.openOverview();
    shell.closeAllFromRecents();
    container.dispose();
    return windows.closed..sort();
  }

  testWidgets('every app closes, split ones too', (tester) async {
    expect(closeAll([_window(1), _window(2, group: 7), _window(3, group: 7)]), [
      1,
      2,
      3,
    ]);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('an app on a call stays, with the app beside it', (tester) async {
    const calls = ShellLockScreenSettings.defaultCallsApp;
    final open = [
      _window(1),
      _window(2, app: calls, group: 7),
      _window(3, group: 7),
      _window(4, app: 'org.example.Messenger'),
    ];
    expect(closeAll(open), [1, 2, 3, 4]);
    expect(closeAll(open, call: calls), [1, 4]);
    expect(closeAll(open, call: 'org.example.Messenger'), [1]);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the camera stays: it may be recording', (tester) async {
    expect(closeAll([_window(1), _window(2, app: 'org.denialwm.Camera')]), [1]);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('nothing closes outside recents', (tester) async {
    expect(closeAll([_window(1), _window(2)], recents: false), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  for (final (name, size) in const [
    ('portrait', Size(1080, 2400)),
    ('landscape', Size(2400, 1080)),
  ]) {
    testWidgets('recents has a button for it, $name', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final windows = _Windows([_window(1), _window(2)]);
      await tester.pumpWidget(
        ProviderScope(
          overrides: _phone(windows),
          child: Localizations(
            locale: const Locale('en'),
            delegates: AppLocalizations.localizationsDelegates,
            child: ShellTheme(
              data: ShellThemeData(),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Stack(
                  children: [MobileAppDeckLayer(onPresentationChanged: (_) {})],
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      final button = find.byType(CloseAllButton);
      windows.show();
      await settle();
      expect(button, findsNothing);
      ProviderScope.containerOf(tester.element(find.byType(MobileAppDeckLayer)))
          .read(referenceShellProvider.notifier)
          .openOverview();
      await settle();
      expect(button.hitTestable(), findsOneWidget);
      expect(
        (Offset.zero & size / 2.625).contains(tester.getBottomRight(button)),
        isTrue,
      );
      await tester.tap(find.text('Close all'));
      await settle();
      expect(windows.closed..sort(), [1, 2]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
