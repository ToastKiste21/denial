import 'dart:async';

import 'package:dbus/dbus.dart';

/// One notification of the shell itself with something to do about it, sent
/// through Denial's freedesktop notification service, so it shares banners,
/// history and the lock screen with every other notification.
class FreedesktopActionNotification {
  FreedesktopActionNotification({
    required this.icon,
    required this.category,
    required this.action,
    this.critical = false,
    DBusClient? bus,
  }) : _bus = bus ?? DBusClient.session() {
    _object = DBusRemoteObject(
      _bus,
      name: _serviceName,
      path: DBusObjectPath(_objectPath),
    );
    _actionSubscription = DBusSignalStream(
      _bus,
      interface: _interface,
      name: 'ActionInvoked',
      path: DBusObjectPath(_objectPath),
      signature: DBusSignature('us'),
    ).listen(_handleAction, onError: (Object _) {});
    _closedSubscription = DBusSignalStream(
      _bus,
      interface: _interface,
      name: 'NotificationClosed',
      path: DBusObjectPath(_objectPath),
      signature: DBusSignature('uu'),
    ).listen(_handleClosed, onError: (Object _) {});
  }

  static const String _interface = 'org.freedesktop.Notifications';
  static const String _serviceName = 'org.freedesktop.Notifications';
  static const String _objectPath = '/org/freedesktop/Notifications';

  final String icon;
  final String category;

  /// The key of the action's button; a tap on the notification does the same.
  final String action;

  /// Critical, it has a banner that stays until the user closes it. Else it
  /// goes to the history and stays there.
  final bool critical;

  final DBusClient _bus;
  late final DBusRemoteObject _object;
  late final StreamSubscription<DBusSignal> _actionSubscription;
  late final StreamSubscription<DBusSignal> _closedSubscription;
  final StreamController<void> _opened = StreamController<void>.broadcast();
  final StreamController<void> _closedByUser =
      StreamController<void>.broadcast();
  Future<void> _queue = Future<void>.value();
  int _activeNotificationId = 0;

  /// Fires when the user taps the notification or its action.
  Stream<void> get opened => _opened.stream;

  /// Fires when the notification closes for any reason other than
  /// [dismiss]: the user swiped it away or cleared the list.
  Stream<void> get closedByUser => _closedByUser.stream;

  /// Shows the notification, or changes the one that stands.
  Future<void> send({
    required String summary,
    required String body,
    required String actionLabel,
  }) {
    return _enqueue(() async {
      final response = await _object.callMethod(_interface, 'Notify', <
        DBusValue
      >[
        const DBusString('Denial'),
        DBusUint32(_activeNotificationId),
        DBusString(icon),
        DBusString(summary),
        DBusString(body),
        DBusArray.string(<String>['default', actionLabel, action, actionLabel]),
        DBusDict.stringVariant(<String, DBusValue>{
          'urgency': DBusByte(critical ? 2 : 1),
          'category': DBusString(category),
          'desktop-entry': const DBusString('denial'),
          'resident': DBusBoolean(!critical),
        }),
        // Neither expires; zero would keep a critical one out of sight.
        DBusInt32(critical ? -1 : 0),
      ], replySignature: DBusSignature('u'));
      _activeNotificationId = response.returnValues.single.asUint32();
    });
  }

  Future<void> dismiss() {
    return _enqueue(() async {
      final notificationId = _activeNotificationId;
      if (notificationId == 0) {
        return;
      }
      _activeNotificationId = 0;
      try {
        await _object.callMethod(_interface, 'CloseNotification', <DBusValue>[
          DBusUint32(notificationId),
        ], replySignature: DBusSignature(''));
      } on DBusMethodResponseException {
        // The user may already have closed it.
      }
    });
  }

  void _handleAction(DBusSignal signal) {
    final id = signal.values[0].asUint32();
    final key = signal.values[1].asString();
    if (id == 0 || id != _activeNotificationId) {
      return;
    }
    if (key == 'default' || key == action) {
      _opened.add(null);
    }
  }

  void _handleClosed(DBusSignal signal) {
    final id = signal.values[0].asUint32();
    if (id == 0 || id != _activeNotificationId) {
      return;
    }
    _activeNotificationId = 0;
    _closedByUser.add(null);
  }

  Future<void> close() async {
    await _queue;
    await _actionSubscription.cancel();
    await _closedSubscription.cancel();
    await _opened.close();
    await _closedByUser.close();
    await _bus.close();
  }

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await operation());
      } on Object catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }
}
