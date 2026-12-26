import 'dart:async';

/// What one player does, as a scan of the bus found it.
typedef MediaPlayerActivity = ({String name, bool playing, bool muted});

/// Lets one player play at a time, as Android does among its own apps: one
/// that starts pauses the others. It decides; [pause] carries it out.
///
/// The first scan changes nothing: what plays together already, the user may
/// have wanted.
class MediaTakeover {
  MediaTakeover({
    required this.pause,
    required this.onStarted,
    required this.allowed,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// A player that says it plays for less than this started nothing, and two
  /// that start within it, such as one player under two names, belong
  /// together.
  static const Duration settle = Duration(milliseconds: 500);

  /// After this many takeovers within [_flurry], players answer each other
  /// rather than the user: they are left alone until it is over.
  static const int _maximumTakeovers = 3;
  static const Duration _flurry = Duration(seconds: 5);

  static const String _prefix = 'org.mpris.MediaPlayer2.';

  /// Players that repeat what another one does.
  static const _mirrors = ['playerctld', 'plasma-browser-integration'];

  final void Function(String name) pause;

  /// A player started, whether or not another one had to stop for it.
  final void Function(String name) onStarted;

  /// Whether players may be paused now, as during a call or while an alarm
  /// rings they may not: who holds them then lets them play on afterwards.
  final bool Function() allowed;

  final DateTime Function() _now;

  Map<String, MediaPlayerActivity>? _known;
  final Set<String> _starting = {};

  /// Players that were there at the first scan and have not answered yet: what
  /// they say first is how it was, not a start.
  Set<String> _unheard = const {};
  final List<DateTime> _takeovers = [];
  Timer? _settling;

  /// Takes in a scan: every player on the bus in [names], and what those that
  /// answered do.
  void scanned(Iterable<String> names, List<MediaPlayerActivity> answered) {
    final before = _known;
    final now = {
      // One that did not answer does what it did.
      for (final name in names) name: ?before?[name],
      for (final player in answered)
        if (!_mirrors.any((it) => player.name.startsWith('$_prefix$it')))
          player.name: player,
    };
    _known = now;
    if (before == null) {
      _unheard = names.toSet()..removeAll(now.keys);
      return;
    }
    final late = _unheard;
    _unheard = late.intersection(names.toSet())..removeAll(now.keys);
    _starting.removeWhere((name) => !(now[name]?.playing ?? false));
    for (final MapEntry(key: name, value: player) in now.entries) {
      if (player.playing &&
          !(before[name]?.playing ?? false) &&
          !(late.contains(name) && !before.containsKey(name))) {
        _starting.add(name);
      }
    }
    if (_starting.isEmpty) {
      _settling?.cancel();
      _settling = null;
    } else {
      _settling ??= Timer(settle, _settled);
    }
  }

  static bool _android(String name) => name.startsWith('${_prefix}droidloom_');

  void _settled() {
    _settling = null;
    final players = _known ?? const {};
    final started = [
      for (final name in _starting)
        if (players[name] case (playing: true, muted: false, name: _)) name,
    ];
    _starting.clear();
    if (started.isEmpty) return;
    final others = [
      for (final player in players.values)
        if (player.playing &&
            !player.muted &&
            !started.contains(player.name) &&
            // Android settles it among its own.
            !(_android(player.name) && started.every(_android)))
          player.name,
    ];
    if (others.isNotEmpty && allowed()) {
      final now = _now();
      _takeovers.removeWhere((at) => now.difference(at) >= _flurry);
      if (_takeovers.length < _maximumTakeovers) {
        _takeovers.add(now);
        others.forEach(pause);
      }
    }
    onStarted(started.last);
  }

  void dispose() => _settling?.cancel();
}
