import 'package:denial_desktop/src/widgets/osk/shell_osk_host.dart';
import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:test/test.dart';

void main() {
  const german = DenialKeyboardLayout(layout: 'de', displayName: 'German');
  const english = DenialKeyboardLayout(layout: 'us', displayName: 'English');

  late List<String> done;
  OskLanguageKey key(
    List<DenialKeyboardLayout> layouts,
    List<String> languages, [
    String? active,
  ]) => OskLanguageKey.of(
    keyboard: DenialKeyboardConfiguration(
      revision: 1,
      layouts: layouts,
      options: const [],
      repeatDelayMs: 600,
      repeatRateHz: 25,
      activeLayout: 0,
    ),
    osk: ShellOskSettings(
      predictionLanguages: languages,
      activePredictionLanguage: active,
    ),
    nextLayout: () => done.add('layout'),
    nextLanguage: () => done.add('language'),
  );

  setUp(() => done = []);

  test('a tap switches layouts however many languages suggest words', () {
    for (final languages in [
      ['en'],
      ['de', 'en'],
    ]) {
      final both = key([german, english], languages);
      expect(both.name, 'German');
      both.onTap!();
    }
    expect(done, ['layout', 'layout']);
  });

  test('holding the key goes through the languages, and the bar says so', () {
    final all = key([german, english], ['de', 'en']);
    all.onHold!();
    expect(done, ['language']);
    expect(key([german, english], ['de', 'en'], 'en').name, 'German · EN');
    expect(key([german, english], ['en']).onHold, isNull);
  });

  test('with one layout the languages have the tap', () {
    final one = key([german], ['de', 'en']);
    expect(one.name, 'DE + EN');
    one.onTap!();
    expect(done, ['language']);
    expect(one.onHold, isNull);

    final nothing = key([german], ['en']);
    expect(nothing.name, isNull);
    expect(nothing.onTap, isNull);
  });
}
