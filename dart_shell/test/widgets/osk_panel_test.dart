import 'package:flutter/foundation.dart' show UniqueKey;
import 'package:flutter_test/flutter_test.dart';

import '../support/osk_fixtures.dart';

void main() {
  testWidgets('ß does not end a word', (tester) async {
    // What the predictor answers for the letters after the ß alone.
    final phone = OskPhone(
      tester,
      corrections: {'erhalb': 'oberhalb', 'ig': 'IG', 'nahme': 'nähme'},
    );
    await phone.start();
    await phone.type('au');
    await phone.hold('s');
    await phone.type('erhalb regelm');
    await phone.hold('a');
    await phone.hold('s');
    await phone.type('ig ma');
    await phone.hold('s');
    await phone.type('nahme ');
    expect(phone.text, 'außerhalb regelmäßig maßnahme ');
    expect(phone.asked, containsAll(['außerhalb', 'regelmäßig', 'maßnahme']));
    expect(phone.asked, isNot(contains('erhalb')));
  });

  testWidgets('the second page has the signs German text needs', (
    tester,
  ) async {
    final phone = OskPhone(tester);
    await phone.start();
    await phone.tap('Numbers and symbols');
    await phone.tap('More symbols');
    await phone.type('€§°„“–…');
    expect(phone.text, '€§°„“–…');
  });

  testWidgets('a long press on a symbol offers its relatives', (tester) async {
    final phone = OskPhone(tester);
    await phone.start();
    await phone.tap('Numbers and symbols');
    await phone.hold(r'$');
    await phone.hold(r'$', steps: 1);
    await phone.hold('-');
    await phone.hold('"');
    await phone.hold('"', steps: 1);
    await phone.hold('7');
    expect(phone.text, '€£–„“7');
    await phone.tap(r'$');
    expect(phone.text, r'€£–„“7$');
  });

  group('quotation marks and brackets', () {
    // More symbols has „ and “, the first page the brackets.
    Future<void> symbol(OskPhone phone, String symbol) async {
      await phone.tap('Numbers and symbols');
      if ('„“'.contains(symbol)) await phone.tap('More symbols');
      await phone.tap(symbol);
      await phone.tap('Letters');
    }

    testWidgets('a sentence in quotation marks starts with a capital', (
      tester,
    ) async {
      final phone = OskPhone(tester);
      await phone.start();
      await phone.openEditor(hint: OskPhone.autoCapitalization);
      await symbol(phone, '„');
      await phone.tap('H');
      await phone.type('allo');
      await symbol(phone, '“');
      // Straight after a word nothing starts.
      await phone.type(' ja');
      await symbol(phone, '.');
      await phone.type(' ');
      await symbol(phone, '(');
      await phone.tap('S');
      await phone.type('o ');
      await symbol(phone, '„');
      await phone.type('ab');
      expect(phone.text, '„Hallo“ ja. (So „ab');
    });

    testWidgets('a closing mark takes the space a suggestion left', (
      tester,
    ) async {
      final phone = OskPhone(tester);
      await phone.start();
      for (final (opening, closing) in [('„', '“'), ('(', ')')]) {
        phone.text = '';
        await phone.openEditor();
        await symbol(phone, opening);
        await phone.type('gut');
        await tester.tap(find.text('gut'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(phone.text, '${opening}gut ');
        await symbol(phone, closing);
        expect(phone.text, '${opening}gut$closing');
      }

      // An opening one leaves it.
      await phone.openEditor();
      await phone.type('gut');
      await tester.tap(find.text('gut'));
      await tester.pump(const Duration(milliseconds: 100));
      await symbol(phone, '„');
      expect(phone.text, 'gut „');
    });

    testWidgets('a slip before a closing mark is corrected', (tester) async {
      final phone = OskPhone(tester, corrections: {'ahllo': 'hallo'});
      await phone.start();
      for (final (opening, closing) in [('„', '“'), ('(', ')')]) {
        await phone.openEditor();
        await symbol(phone, opening);
        await phone.type('ahllo');
        await symbol(phone, closing);
        expect(phone.text, '${opening}hallo$closing');
        await phone.tap('Backspace');
        expect(phone.text, '${opening}ahllo$closing');
      }
    });
  });

  group('learned words', () {
    const corrections = {'moin': 'moon', 'Moin': 'Moon'};

    testWidgets('a correction taken back is not made again', (tester) async {
      final phone = OskPhone(tester, corrections: corrections);
      await phone.start();
      await phone.type('moin ');
      expect(phone.text, 'moon ');
      await phone.tap('Backspace');
      expect(phone.text, 'moin ');
      expect(phone.memory.words, isEmpty);
      await phone.type('a');
      expect(phone.memory.words, ['moin']);

      await phone.openEditor();
      await phone.type('moin ');
      expect(phone.text, 'moin ');

      // A keyboard built anew, as after a restart.
      await phone.show(key: UniqueKey());
      phone.text = '';
      await phone.type('moin ');
      expect(phone.text, 'moin ');
    });

    testWidgets('a word deleted after all was a slip', (tester) async {
      final phone = OskPhone(tester, corrections: corrections);
      await phone.start();
      await phone.type('moin ');
      await phone.tap('Backspace');
      await phone.tap('Backspace');
      await phone.tap('Backspace');
      await phone.type('n a');
      expect(phone.memory.words, isEmpty);
    });

    testWidgets('a word picked over its correction is learned', (tester) async {
      final phone = OskPhone(tester, corrections: corrections);
      await phone.start();
      await phone.type('moin');
      await tester.tap(find.text('moin'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(phone.text, 'moin ');
      expect(phone.memory.words, ['moin']);

      // One that needed no correction has nothing to learn.
      await phone.type('gut');
      await tester.tap(find.text('gut'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(phone.memory.words, ['moin']);
    });

    testWidgets('nothing is learned in a secret field', (tester) async {
      final phone = OskPhone(tester, corrections: corrections);
      await phone.start();
      for (final hint in [OskPhone.hidden, OskPhone.sensitive]) {
        await phone.openEditor(hint: hint);
        phone.asked.clear();
        await phone.type('moin ');
        await phone.tap('Backspace');
        await phone.type('a');
        expect(phone.asked, isEmpty);
        expect(phone.memory.words, isEmpty);
      }
    });

    testWidgets('holding a learned word forgets it', (tester) async {
      final phone = OskPhone(tester, corrections: corrections);
      phone.memory
        ..learn('moin')
        ..learn('Jannek');
      await phone.start();
      await phone.type('moin');
      await tester.longPress(find.text('moin'));
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(phone.memory.words, ['moin', 'Jannek']);

      await tester.longPress(find.text('moin'));
      await tester.pump();
      await tester.tap(find.text('Forget “moin”'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(phone.memory.words, ['Jannek']);
      expect(phone.text, 'moin');
      await phone.type(' ');
      expect(phone.text, 'moon ');

      await phone.type('jannek');
      await tester.longPress(find.text('jannek'));
      await tester.pump();
      await tester.tap(find.text('Forget all'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(phone.memory.words, isEmpty);
    });
  });

  testWidgets('a secret field neither notes nor shows the emoji typed', (
    tester,
  ) async {
    final phone = OskPhone(tester);
    phone.memory.usedEmoji('🐵');
    await phone.start();
    for (final hint in [OskPhone.hidden, OskPhone.sensitive]) {
      await phone.openEditor(hint: hint);
      await phone.tap('Numbers and symbols');
      await phone.tap('Emoji');
      await phone.tap('Recently used');
      expect(find.text('🐵'), findsNothing);
      await phone.tap('Smileys');
      await tester.tap(find.text('😀'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(phone.text, '😀');
      expect(phone.memory.recentEmoji, ['🐵']);
    }
  });

  testWidgets('emoji by group, and the ones typed last', (tester) async {
    final phone = OskPhone(tester);
    await phone.start();
    await phone.tap('Numbers and symbols');
    await phone.tap('Emoji');
    // With none typed yet it opens on the smileys.
    await tester.tap(find.text('😀'));
    await phone.tap('Animals and nature');
    await tester.tap(find.text('🐵'));
    await tester.tap(find.text('🐵'));
    expect(phone.text, '😀🐵🐵');
    expect(phone.intents.last.text, '🐵');
    await phone.tap('Recently used');
    expect(find.text('😀'), findsOneWidget);
    expect(phone.memory.recentEmoji, ['🐵', '😀']);

    // The bottom row stays the keyboard's own.
    await phone.tap('Backspace');
    await phone.tap('Space');
    expect(phone.text, '😀🐵 ');
    expect(find.text('🐵'), findsOneWidget);
    await phone.tap('Letters');
    expect(find.text('🐵'), findsNothing);
    await phone.type('a');
    expect(phone.text, '😀🐵 a');
  });

  testWidgets('a Backspace takes an emoji whole', (tester) async {
    final phone = OskPhone(tester);
    await phone.start();
    await phone.type('gut');
    await phone.tap('Numbers and symbols');
    await phone.tap('Emoji');
    await phone.tap('Flags');
    await tester.tap(find.text('🏴‍☠️'));
    await phone.tap('Backspace');
    await phone.tap('Letters');
    // The keyboard knows the word before the emoji again.
    await phone.type('e');
    expect(phone.asked.last, 'gute');
  });
}
