import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:denial_flutter_sdk/platform.dart' show DenialShellAction;
import 'package:denial_flutter_sdk/src/services/media_player_backend.dart';
import 'package:test/test.dart';

/// A player on the bus that keeps what it was asked.
class _Player extends DBusObject {
  _Player() : super(DBusObjectPath('/org/mpris/MediaPlayer2'));

  final calls = <String>[];
  var status = 'Playing';

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async =>
      DBusGetAllPropertiesResponse(
        interface == 'org.mpris.MediaPlayer2'
            ? {'Identity': const DBusString('Player')}
            : {
                'PlaybackStatus': DBusString(status),
                'Metadata': DBusDict.stringVariant({
                  'mpris:trackid': DBusObjectPath('/track'),
                  'xesam:title': const DBusString('Title'),
                }),
                for (final name in const [
                  'CanGoNext',
                  'CanGoPrevious',
                  'CanPlay',
                  'CanPause',
                  'CanControl',
                ])
                  name: const DBusBoolean(true),
              },
      );

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    calls.add(call.name);
    return DBusMethodSuccessResponse();
  }
}

void main() {
  late DBusServer server;
  late DBusAddress address;

  setUp(() async {
    server = DBusServer();
    final directory = Directory.systemTemp.createTempSync('media-keys-');
    addTearDown(() => directory.deleteSync(recursive: true));
    address = await server.listenAddress(
      DBusAddress.unix(path: '${directory.path}/bus'),
    );
    addTearDown(server.close);
  });

  test('a media key reaches the player before anything showed it', () async {
    final bus = DBusClient(address);
    addTearDown(bus.close);
    final player = _Player();
    await bus.registerObject(player);
    await bus.requestName('org.mpris.MediaPlayer2.test');
    final service = MediaPlayerService(client: DBusClient(address));
    addTearDown(service.dispose);

    for (final action in DenialShellAction.values) {
      await service.handleShellAction(action);
    }
    expect(player.calls, [
      'PlayPause',
      'Next',
      'Previous',
      'Stop',
      'Play',
      'Pause',
    ]);
  });

  test('a media key without a player does nothing', () async {
    final service = MediaPlayerService(client: DBusClient(address));
    addTearDown(service.dispose);
    await service.handleShellAction(DenialShellAction.mediaPlayPause);
    expect(service.current.available, isFalse);
  });
}
