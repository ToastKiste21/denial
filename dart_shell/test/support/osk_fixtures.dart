import 'dart:async';

import 'package:denial_desktop/src/widgets/osk/osk_layouts.dart';
import 'package:denial_desktop/src/widgets/osk/osk_memory.dart';
import 'package:denial_desktop/src/widgets/osk/shell_osk_panel.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The software keyboard of a German phone over an editor that writes down
/// what the keys do to it.
class OskPhone {
  OskPhone(this.tester, {this.corrections = const {}, OskMemory? memory})
    : memory = memory ?? OskMemory();

  final WidgetTester tester;

  /// What the predictor answers for a mistyped word.
  final Map<String, String> corrections;

  final OskMemory memory;

  final intents = <ShellOskKeyIntent>[];
  final asked = <String>[];
  String text = '';

  final _predictions = StreamController<DenialTextPrediction>.broadcast(
    sync: true,
  );
  final _editors = StreamController<DenialTextInputState>.broadcast(sync: true);
  int _serial = 0;

  static const _spellcheck = 0x2;
  static const autoCapitalization = 0x4;
  static const hidden = 0x40;
  static const sensitive = 0x80;

  Future<void> start() async {
    tester.view
      ..physicalSize = const Size(411, 330)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(_predictions.close);
    addTearDown(_editors.close);
    await show();
  }

  Future<void> show({Key? key}) async {
    await tester.pumpWidget(
      Localizations(
        locale: const Locale('en'),
        delegates: AppLocalizations.localizationsDelegates,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(411, 890)),
          child: ShellTheme(
            data: const ShellThemeData(),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ShellOskPanel(
                key: key,
                layout: oskLetterLayout('de', ''),
                textInputState: _editor(0),
                textInputStates: _editors.stream,
                predictions: _predictions.stream,
                onPredict: _predict,
                onKey: _type,
                memory: memory,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  DenialTextInputState _editor(int hint) => DenialTextInputState(
    active: true,
    inputPanelVisible: true,
    legacy: false,
    contentHint: _spellcheck | hint,
    contentPurpose: 0,
    activationSerial: ++_serial,
  );

  /// The user taps another field.
  Future<void> openEditor({int hint = 0}) async {
    text = '';
    _editors.add(_editor(hint));
    await tester.pump();
  }

  void _predict(ShellOskWordRequest request) {
    asked.add(request.word);
    scheduleMicrotask(
      () => _predictions.add(
        DenialTextPrediction(
          serial: request.serial,
          word: request.word,
          correction: corrections[request.word],
          suggestions: const [],
          languages: const ['de', 'en'],
        ),
      ),
    );
  }

  void _type(ShellOskKeyIntent intent) {
    intents.add(intent);
    switch (intent.action) {
      case ShellOskKeyAction.text || ShellOskKeyAction.space:
        text += intent.text!;
      case ShellOskKeyAction.enter:
        text += '\n';
      case ShellOskKeyAction.backspace:
        text = text.characters.skipLast(1).string;
      case ShellOskKeyAction.replace:
        expect(text, endsWith(intent.replaced!));
        text =
            text.substring(0, text.length - intent.replaced!.length) +
            intent.text!;
      case ShellOskKeyAction.key:
        break;
    }
  }

  /// What a screen reader calls [label].
  Finder key(String label) => find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  );

  Future<void> tap(String label) async {
    await tester.tapAt(tester.getCenter(key(label)));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> type(String letters) async {
    for (final letter in letters.split('')) {
      await tap(letter == ' ' ? 'Space' : letter);
    }
  }

  /// Holds [label] until its other characters show, and picks the one
  /// [steps] to the right of the first.
  Future<void> hold(String label, {int steps = 0}) async {
    final gesture = await tester.startGesture(tester.getCenter(key(label)));
    await tester.pump(const Duration(milliseconds: 500));
    if (steps > 0) await gesture.moveBy(Offset(steps * 50.0, 0));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
  }
}
