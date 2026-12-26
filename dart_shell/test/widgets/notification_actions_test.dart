import 'dart:typed_data';

import 'package:denial_desktop/src/widgets/notification_banner.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

DesktopNotification _notification(List<String> actions) => DesktopNotification(
  id: 1,
  sender: ':1.5',
  appName: 'Chat',
  appIcon: '',
  summary: 'Title',
  body: 'Text',
  actions: [
    for (final action in actions)
      DesktopNotificationAction(key: action, label: action),
  ],
  urgency: DesktopNotificationUrgency.normal,
  category: '',
  desktopEntry: '',
  imagePath: '',
  imageData: DesktopNotificationImageData(
    width: 1,
    height: 1,
    rowStride: 4,
    hasAlpha: true,
    bitsPerSample: 8,
    channels: 4,
    data: Uint8List(4),
  ),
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
  expireTimeoutMs: -1,
  timeMs: 0,
);

void main() {
  testWidgets('three actions are a thumb wide and apart on a phone', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 1.75;
    addTearDown(tester.view.reset);
    const actions = ['OK', 'Reply', 'Mark as read'];
    final pressed = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        child: Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: ShellTheme(
            data: const ShellThemeData(),
            child: MediaQuery(
              data: MediaQueryData.fromView(tester.view),
              child: Align(
                alignment: Alignment.topCenter,
                child: MobileNotificationCard(
                  notification: _notification(actions),
                  onAction: pressed.add,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // The first tap shows the actions.
    await tester.tapAt(tester.getCenter(find.byType(MobileNotificationCard)));
    await tester.pump();
    expect(tester.takeException(), isNull);

    Rect target(String action) =>
        tester.getRect(find.bySemanticsLabel(RegExp('^$action')).first);
    final targets = [for (final action in actions) target(action)];
    for (final (index, rect) in targets.indexed) {
      expect(rect.height, greaterThanOrEqualTo(56));
      expect(rect.width, greaterThanOrEqualTo(56));
      expect(rect.right, lessThanOrEqualTo(1080 / 1.75));
      if (index > 0) {
        expect(
          rect.left - targets[index - 1].right,
          greaterThanOrEqualTo(12 - 0.01),
        );
      }
      await tester.tapAt(rect.bottomCenter - const Offset(0, 2));
    }
    expect(pressed, actions);
  });
}
