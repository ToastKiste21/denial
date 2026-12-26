import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pin_pad_fixtures.dart';

void main() {
  // The fixture's clock says noon on 1 January.
  Future<void> show(
    WidgetTester tester,
    LockClockStyle style,
    DateTime? alarm,
    Matcher expected,
  ) async {
    final phone = PinPadPhone(
      tester,
      shuffled: false,
      lockScreen: ShellLockScreenSettings(clockStyle: style),
      more: [nextAlarmProvider.overrideWith((ref) => Stream.value(alarm))],
    );
    await phone.start();
    await phone.settle();
    expect(find.textContaining('6:45'), expected, reason: style.name);
    expect(tester.takeException(), isNull);
    await phone.close();
  }

  testWidgets('the lock screen says when the next alarm rings', (tester) async {
    for (final style in LockClockStyle.values) {
      await show(tester, style, DateTime(2026, 1, 2, 6, 45), findsWidgets);
    }
  });

  testWidgets('but not one more than a day away, or none', (tester) async {
    const style = LockClockStyle.classic;
    await show(tester, style, DateTime(2026, 1, 3, 6, 45), findsNothing);
    await show(tester, style, null, findsNothing);
  });
}
