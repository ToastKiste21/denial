import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/src/services/media_player_backend.dart';
import 'package:denial_flutter_sdk/src/services/media_takeover.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix = 'org.mpris.MediaPlayer2.';

/// A bus with players, scanned whenever one of them changes. Each does what
/// it is told, as [pause] says.
class _Bus {
  _Bus(this.tester, {bool Function()? allowed}) {
    takeover = MediaTakeover(
      pause: (name) {
        paused.add(name.substring(_prefix.length));
        onPause?.call(name.substring(_prefix.length));
      },
      onStarted: (name) => started.add(name.substring(_prefix.length)),
      allowed: allowed ?? () => true,
      now: () => tester.binding.clock.now(),
    );
    addTearDown(takeover.dispose);
  }

  final WidgetTester tester;
  late final MediaTakeover takeover;
  final paused = <String>[];
  final started = <String>[];
  final playing = <String, bool>{};
  final muted = <String>{};
  final silent = <String>{};
  void Function(String name)? onPause;

  void scan() => takeover.scanned(
    [for (final name in playing.keys) '$_prefix$name'],
    [
      for (final MapEntry(:key, :value) in playing.entries)
        if (!silent.contains(key))
          (name: '$_prefix$key', playing: value, muted: muted.contains(key)),
    ],
  );

  void set(String name, {required bool plays}) {
    playing[name] = plays;
    scan();
  }

  Future<void> settle() => tester.pump(const Duration(milliseconds: 600));
}

void main() {
  test('one player at a time is the default, and can be turned off', () {
    final settings = ShellSettings.fromJson(<String, dynamic>{});
    expect(settings.sound.pauseOtherMedia, isTrue);
    final off = settings.copyWith(
      sound: settings.sound.copyWith(pauseOtherMedia: false),
    );
    expect(off == settings, isFalse);
    expect(
      ShellSettings.fromJson(Map<String, dynamic>.from(off.toJson()))
          .sound
          .pauseOtherMedia,
      isFalse,
    );
  });

  testWidgets('one that starts pauses the one that plays', (tester) async {
    for (final (first, second) in [
      ('firefox', 'mpv'),
      ('firefox', 'droidloom_app'),
      ('droidloom_app', 'firefox'),
    ]) {
      final bus = _Bus(tester)
        ..playing.addAll({first: true, second: false})
        ..scan();
      await bus.settle();
      expect(bus.paused, isEmpty);
      bus.set(second, plays: true);
      expect(bus.paused, isEmpty);
      await bus.settle();
      expect(bus.paused, [first], reason: second);
      expect(bus.started, [second]);
    }
  });

  testWidgets('a player that comes playing starts too', (tester) async {
    final bus = _Bus(tester)..set('mpv', plays: true);
    bus.set('firefox.instance_1', plays: true);
    await bus.settle();
    expect(bus.paused, ['mpv']);
  });

  testWidgets('Android settles it among its own', (tester) async {
    final bus = _Bus(tester)
      ..playing.addAll({'droidloom_a': true, 'droidloom_b': false})
      ..scan()
      ..set('droidloom_b', plays: true);
    await bus.settle();
    expect(bus.paused, isEmpty);
    expect(bus.started, ['droidloom_b']);
  });

  testWidgets('what played together at the start plays on', (tester) async {
    final bus = _Bus(tester)
      ..playing.addAll({'mpv': true, 'firefox': true})
      ..scan();
    await bus.settle();
    bus.scan();
    await bus.settle();
    expect(bus.paused, isEmpty);
  });

  testWidgets('one that answers late played along from the start', (
    tester,
  ) async {
    final bus = _Bus(tester)
      ..playing.addAll({'mpv': true, 'firefox': true})
      ..silent.add('firefox')
      ..scan()
      ..scan()
      ..silent.clear()
      ..scan();
    await bus.settle();
    expect(bus.paused, isEmpty);
    // From its first answer on it is a player like any other.
    bus
      ..set('firefox', plays: false)
      ..set('firefox', plays: true);
    await bus.settle();
    expect(bus.paused, ['mpv']);
  });

  testWidgets('a short sound, a muted one and a mirror stop nothing', (
    tester,
  ) async {
    final bus = _Bus(tester)..set('mpv', plays: true);
    bus.set('firefox', plays: true);
    await tester.pump(const Duration(milliseconds: 200));
    bus.set('firefox', plays: false);
    await bus.settle();
    expect(bus.paused, isEmpty);

    bus.muted.add('firefox');
    bus.set('firefox', plays: true);
    await bus.settle();
    expect(bus.paused, isEmpty);

    bus.set('playerctld', plays: true);
    await bus.settle();
    expect(bus.paused, isEmpty);
    expect(bus.started, isEmpty);
  });

  testWidgets('one player under two names does not pause itself', (
    tester,
  ) async {
    final bus = _Bus(tester)
      ..playing['mpv'] = true
      ..scan()
      ..set('browser', plays: true);
    await tester.pump(const Duration(milliseconds: 200));
    bus.set('browser-again', plays: true);
    await bus.settle();
    expect(bus.paused, ['mpv']);
  });

  testWidgets('a player that did not answer once did not start', (
    tester,
  ) async {
    final bus = _Bus(tester)
      ..playing.addAll({'mpv': true, 'firefox': true})
      ..scan();
    bus
      ..silent.add('mpv')
      ..scan()
      ..silent.clear()
      ..scan();
    await bus.settle();
    expect(bus.paused, isEmpty);
  });

  testWidgets('nothing is paused in a call or while an alarm rings', (
    tester,
  ) async {
    var allowed = false;
    final bus = _Bus(tester, allowed: () => allowed)
      ..playing.addAll({'mpv': true, 'firefox': false})
      ..scan()
      ..set('firefox', plays: true);
    await bus.settle();
    expect(bus.paused, isEmpty);
    allowed = true;
    bus.scan();
    await bus.settle();
    expect(bus.paused, isEmpty);
  });

  testWidgets('players that answer each other are left alone', (tester) async {
    final bus = _Bus(tester);
    // Each starts again as soon as it is paused.
    bus.onPause = (name) => scheduleMicrotask(() {
      bus
        ..set(name, plays: false)
        ..set(name, plays: true);
    });
    bus
      ..playing.addAll({'a': true, 'b': false})
      ..scan()
      ..set('b', plays: true);
    for (var i = 0; i < 8; i++) {
      await bus.settle();
    }
    expect(bus.paused, hasLength(3));
  });

  test('over the bus, and what the user chose gives way', () async {
    final folder = Directory.systemTemp.createTempSync('players');
    final server = DBusServer();
    final address = await server.listenAddress(
      DBusAddress.unix(path: '${folder.path}/bus'),
    );
    final clients = <DBusClient>[];
    Future<_Player> player(String name, {required bool plays}) async {
      final client = DBusClient(address);
      clients.add(client);
      final player = _Player(plays: plays);
      await client.registerObject(player);
      await client.requestName('$_prefix$name');
      return player;
    }

    final podcast = await player('droidloom_podcast', plays: false);
    final radio = await player('radio', plays: true);
    final video = await player('firefox', plays: false);
    final service = MediaPlayerService(client: DBusClient(address));
    addTearDown(() async {
      await service.dispose();
      for (final client in clients) {
        await client.close();
      }
      await server.close();
      folder.deleteSync(recursive: true);
    });
    await service.start();
    expect(service.players, hasLength(3));
    expect(service.current.serviceName, '${_prefix}radio');
    await service.choose('${_prefix}droidloom_podcast');
    expect(service.current.serviceName, '${_prefix}droidloom_podcast');
    expect(radio.calls, isEmpty);

    await video.set(plays: true);
    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 300 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(done(), isTrue);
    }

    await until(() => radio.calls.isNotEmpty);
    await until(() => service.current.serviceName == '${_prefix}firefox');
    expect(radio.calls, ['Pause']);
    expect(podcast.calls, isEmpty);
    expect(video.calls, isEmpty);
  });
}

class _Player extends DBusObject {
  _Player({required this.plays})
    : super(DBusObjectPath('/org/mpris/MediaPlayer2'));

  bool plays;
  final calls = <String>[];

  DBusString get _status => DBusString(plays ? 'Playing' : 'Paused');

  Future<void> set({required bool plays}) {
    this.plays = plays;
    return emitPropertiesChanged(
      'org.mpris.MediaPlayer2.Player',
      changedProperties: {'PlaybackStatus': _status},
    );
  }

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async =>
      DBusGetAllPropertiesResponse({
        if (interface == 'org.mpris.MediaPlayer2.Player') ...{
          'PlaybackStatus': _status,
          'CanPlay': const DBusBoolean(true),
          'CanPause': const DBusBoolean(true),
        },
      });

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    calls.add(call.name);
    if (call.name == 'Pause') await set(plays: false);
    return DBusMethodSuccessResponse();
  }
}
