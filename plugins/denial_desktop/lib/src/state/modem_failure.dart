import 'dart:async';

/// Tells from the phone's words for its modem when it lost the modem, for
/// which nobody asked: it ran or was about to and then failed or stopped, or
/// the phone holds it back since a failure in an earlier boot. A modem the
/// user turned off (`off`) is no failure, nor is airplane mode, which leaves
/// the modem running.
class ModemFailureWatch {
  ModemFailureWatch({
    required this.onFailed,
    required this.onBack,
    this.settle = const Duration(seconds: 5),
  });

  static const _gone = {'blocked', 'failed', 'stopped'};
  static const _expected = {'starting', 'waiting', 'ready'};

  /// Called once per failure.
  final void Function() onFailed;

  /// The modem runs again.
  final void Function() onBack;

  /// A modem gone for less than this was only restarted.
  final Duration settle;

  bool _expects = false;
  bool _first = true;
  bool _failed = false;
  Timer? _pending;

  void hear(String word) {
    final first = _first;
    _first = false;
    if (_expected.contains(word)) {
      _expects = true;
      _pending?.cancel();
      _pending = null;
      if (word == 'ready' && _failed) {
        _failed = false;
        onBack();
      }
      return;
    }
    if (!_gone.contains(word)) {
      _expects = false;
      _pending?.cancel();
      _pending = null;
      return;
    }
    // `failed` and `stopped` found at the start may be this boot's plain lack
    // of a modem; `blocked` never is.
    if (_failed || _pending != null) return;
    if (!_expects && !(first && word == 'blocked')) return;
    _expects = false;
    _pending = Timer(settle, () {
      _pending = null;
      _failed = true;
      onFailed();
    });
  }

  void dispose() => _pending?.cancel();
}
