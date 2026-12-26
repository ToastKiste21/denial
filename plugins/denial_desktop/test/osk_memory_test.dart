import 'dart:io';

import 'package:denial_desktop/src/widgets/osk/osk_emoji.dart';
import 'package:denial_desktop/src/widgets/osk/osk_memory.dart';
import 'package:test/test.dart';

void main() {
  late Directory home;
  late Directory directory;
  late File words;

  setUp(() {
    home = Directory.systemTemp.createTempSync('osk-memory-');
    directory = Directory('${home.path}/state/denial/keyboard');
    words = File('${directory.path}/words');
  });
  tearDown(() => home.deleteSync(recursive: true));

  Future<OskMemory> restarted() async {
    final memory = OskMemory(directory)..refresh();
    await memory.saved;
    return memory;
  }

  test('words and emoji outlast the shell, for the user alone', () async {
    final memory = OskMemory(directory)
      ..learn('moin')
      ..learn('Jannek')
      ..usedEmoji('😀')
      ..usedEmoji('🐵')
      ..usedEmoji('😀');
    await memory.saved;
    expect(directory.statSync().mode & 0x1ff, 0x1c0);

    final next = await restarted();
    expect(next.words, ['moin', 'Jannek']);
    expect(next.knows('jannek'), isTrue);
    expect(next.knows('MOIN'), isTrue);
    expect(next.knows('moon'), isFalse);
    expect(next.recentEmoji, ['😀', '🐵']);
  });

  test('forgotten words leave the file', () async {
    final memory = OskMemory(directory)
      ..learn('moin')
      ..learn('Jannek')
      ..forget('Moin');
    await memory.saved;
    expect(words.readAsStringSync(), 'Jannek\n');
    memory.forgetAllWords();
    await memory.saved;
    expect(words.readAsStringSync(), isEmpty);
    expect((await restarted()).knows('jannek'), isFalse);
  });

  test('a word taken out of the file by something else stays out', () async {
    final memory = OskMemory(directory)
      ..learn('moin')
      ..learn('nö');
    await memory.saved;
    words.writeAsStringSync('nö\n');
    memory.learn('sry');
    await memory.saved;
    expect(words.readAsStringSync(), 'nö\nsry\n');
    expect(memory.words, ['nö', 'sry']);
    words.writeAsStringSync('');
    memory.refresh();
    await memory.saved;
    expect(memory.words, isEmpty);
  });

  test('the oldest word goes when there are too many', () async {
    final memory = OskMemory(directory);
    for (var index = 0; index <= OskMemory.maxWords; index++) {
      memory.learn('word$index');
    }
    expect(memory.words, hasLength(OskMemory.maxWords));
    expect(memory.words.first, 'word1');
    await memory.saved;
    expect(words.readAsLinesSync(), memory.words);
  });

  test(
    'without a place to write the words last as long as the shell',
    () async {
      File('${home.path}/state').writeAsStringSync('');
      final memory = OskMemory(directory)..learn('moin');
      await memory.saved;
      expect(memory.words, ['moin']);
    },
  );

  test('every group has emoji and none twice', () {
    final all = [for (final group in OskEmojiGroup.values) ...group.emoji];
    expect(all.toSet(), hasLength(all.length));
    expect(all, isNot(contains('')));
    for (final group in OskEmojiGroup.values) {
      expect(group.emoji, isNotEmpty);
    }
  });
}
