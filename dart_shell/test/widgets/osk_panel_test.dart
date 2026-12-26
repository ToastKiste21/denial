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
}
