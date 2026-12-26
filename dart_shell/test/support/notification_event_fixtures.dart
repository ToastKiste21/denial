import 'package:denial_flutter_sdk/models.dart';

DesktopNotificationEvent notificationEvent(
  int id, {
  String appName = 'Application',
  String desktopEntry = '',
  bool resident = false,
  bool transient = false,
  int timeout = -1,
  int progress = 0,
  bool alert = true,
  String groupKey = '',
  bool groupSummary = false,
  bool clearable = true,
  String category = '',
  DesktopNotificationUrgency urgency = DesktopNotificationUrgency.normal,
  DesktopNotificationEventKind kind = DesktopNotificationEventKind.added,
}) => DesktopNotificationEvent(
  kind: kind,
  notificationId: id,
  closeReason: 0,
  notification: DesktopNotification(
    id: id,
    sender: ':1.5',
    appName: appName,
    appIcon: '',
    summary: 'Notification $id',
    body: '',
    actions: const [],
    urgency: urgency,
    category: category,
    desktopEntry: desktopEntry,
    imagePath: '',
    imageData: null,
    resident: resident,
    transient: transient,
    suppressSound: false,
    actionIcons: false,
    soundName: '',
    soundFile: '',
    x: 0,
    y: 0,
    hasPosition: false,
    progress: progress,
    hasProgress: true,
    expireTimeoutMs: timeout,
    alert: alert,
    groupKey: groupKey,
    groupSummary: groupSummary,
    clearable: clearable,
  ),
);

DesktopNotificationEvent closeNotification(int id, {int reason = 2}) =>
    DesktopNotificationEvent(
      kind: DesktopNotificationEventKind.closed,
      notificationId: id,
      closeReason: reason,
    );
