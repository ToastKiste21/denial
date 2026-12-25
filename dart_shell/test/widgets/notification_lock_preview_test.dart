import 'dart:typed_data';

import 'package:denial_desktop/src/widgets/notification_banner.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Everything in it that must not show starts with "secret".
DesktopNotificationRecord _record(int id) => DesktopNotificationRecord(
  sequence: id,
  unread: true,
  notification: DesktopNotification(
    id: id,
    sender: ':1.5',
    appName: 'Chat',
    appIcon: '',
    summary: 'secret title',
    body: 'secret text',
    actions: const [
      DesktopNotificationAction(key: 'reply', label: 'secret action'),
    ],
    urgency: DesktopNotificationUrgency.critical,
    category: 'call.incoming',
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
    progress: 40,
    hasProgress: true,
    expireTimeoutMs: -1,
    messages: const [
      DesktopNotificationMessage(sender: 'secret sender', text: 'secret line'),
    ],
  ),
);

void main() {
  testWidgets('app and count is all a lock screen says', (tester) async {
    final semantics = tester.ensureSemantics();
    final words = lookupAppLocalizations(const Locale('en'));
    for (final count in [1, 3]) {
      final members = [for (var id = 1; id <= count; id++) _record(id)];
      await tester.pumpWidget(
        ProviderScope(
          child: Localizations(
            locale: const Locale('en'),
            delegates: AppLocalizations.localizationsDelegates,
            child: ShellTheme(
              data: const ShellThemeData(),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Center(
                  child: MobileNotificationCard(
                    notification: members.first.notification,
                    group: DesktopNotificationGroup(
                      key: 'chat',
                      members: members,
                    ),
                    interactive: false,
                    previewMode: NotificationPreviewMode.count,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text(words.notificationsCount(count)), findsOneWidget);
      expect(find.textContaining('secret'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('secret')), findsNothing);
      expect(find.byType(RawImage), findsNothing);
      expect(
        find.bySemanticsLabel(words.notificationProgress(40)),
        findsNothing,
      );
    }
    semantics.dispose();
  });
}
