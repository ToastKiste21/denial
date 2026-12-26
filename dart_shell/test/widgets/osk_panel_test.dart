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
    expect(
      phone.asked,
      containsAll(['außerhalb', 'regelmäßig', 'maßnahme']),
    );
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
}
