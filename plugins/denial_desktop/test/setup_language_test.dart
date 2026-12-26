import 'package:denial_desktop/src/features/setup/first_user_account.dart';
import 'package:test/test.dart';

void main() {
  test('setup starts in the system\'s language, or in English', () {
    expect(SetupLanguage.of('de'), SetupLanguage.german);
    expect(SetupLanguage.of('zh'), SetupLanguage.simplifiedChinese);
    expect(SetupLanguage.of('en'), SetupLanguage.english);
    expect(SetupLanguage.of('fr'), SetupLanguage.english);
  });

  test('the helper takes German as de', () {
    expect(SetupLanguage.german.code, 'de');
  });
}
