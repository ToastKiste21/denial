import 'dart:async';
import 'dart:io';

import 'package:denial_flutter_sdk/applications.dart' show RuntimePaths;
import 'package:denial_flutter_sdk/environment.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final oskMemoryProvider = Provider<OskMemory>((ref) {
  final environment = ref.watch(startupEnvironmentProvider).values;
  final state = RuntimePaths(environment: environment).stateHome;
  return OskMemory(Directory('$state/denial/keyboard'));
});

/// What the software keyboard remembers of its user: the words it must not
/// correct, and the emoji typed last. It stays on this device, in a
/// directory only the user can read: `words` and `emoji`, one entry a line,
/// the newest last. deniald reads `words` to suggest them, and anything may
/// take a line out.
///
/// Without a directory it lasts as long as the object.
class OskMemory {
  OskMemory([this.directory]);

  static const maxWords = 500;
  static const maxEmoji = 40;

  final Directory? directory;

  late final _words = _MemoryList(this, 'words', maxWords);
  late final _emoji = _MemoryList(this, 'emoji', maxEmoji);
  Set<String> _known = const {};

  /// Learned words as the user writes them, the newest last.
  List<String> get words => _words.entries;

  /// The newest first.
  List<String> get recentEmoji => _emoji.entries.reversed.toList();

  /// [word] was learned, in whatever capitals.
  bool knows(String word) => _known.contains(word.toLowerCase());

  void learn(String word) => _words.change(
    (words) => [
      for (final other in words)
        if (other.toLowerCase() != word.toLowerCase()) other,
      word,
    ],
  );

  void forget(String word) => _words.change(
    (words) => [
      for (final other in words)
        if (other.toLowerCase() != word.toLowerCase()) other,
    ],
  );

  void forgetAllWords() => _words.change((_) => const []);

  void usedEmoji(String emoji) => _emoji.change(
    (used) => [
      for (final other in used)
        if (other != emoji) other,
      emoji,
    ],
  );

  /// Reads the files again, which something else may have changed.
  void refresh() {
    _words.change(null);
    _emoji.change(null);
  }

  /// Completes when every change so far is on disk.
  @visibleForTesting
  Future<void> get saved => Future.wait([_words._queue, _emoji._queue]);

  void _changed() => _known = {for (final word in words) word.toLowerCase()};
}

class _MemoryList {
  _MemoryList(this._memory, this._name, this._limit);

  final OskMemory _memory;
  final String _name;
  final int _limit;
  List<String> entries = const [];
  Future<void> _queue = Future<void>.value();

  /// Applies [edit] at once, and to what the file holds by then; null only
  /// reads the file.
  void change(List<String> Function(List<String>)? edit) {
    if (edit != null) _show(edit(entries));
    final directory = _memory.directory;
    if (directory == null) return;
    _queue = _queue.then((_) async {
      try {
        final file = File('${directory.path}/$_name');
        final stored = await file.exists()
            ? [
                for (final line in await file.readAsLines())
                  if (line.trim().isNotEmpty) line.trim(),
              ]
            : const <String>[];
        if (edit == null) {
          _show(stored);
          return;
        }
        final next = _newest(edit(stored));
        if (!listEquals(next, stored)) await _write(directory, file, next);
        _show(next);
      } on Object {
        // Unwritten, it still holds until the shell ends.
      }
    });
  }

  List<String> _newest(List<String> all) =>
      all.length > _limit ? all.sublist(all.length - _limit) : all;

  void _show(List<String> next) {
    final kept = List<String>.unmodifiable(_newest(next));
    if (listEquals(kept, entries)) return;
    entries = kept;
    _memory._changed();
  }

  static Future<void> _write(
    Directory directory,
    File file,
    List<String> entries,
  ) async {
    await directory.create(recursive: true);
    // Nothing is written where others could read it.
    if ((await directory.stat()).mode & 0x3f != 0) {
      final result = await Process.run('chmod', ['700', directory.path]);
      if (result.exitCode != 0) return;
    }
    final next = File('${file.path}.new');
    await next.writeAsString(
      [for (final entry in entries) '$entry\n'].join(),
      flush: true,
    );
    await next.rename(file.path);
  }
}
