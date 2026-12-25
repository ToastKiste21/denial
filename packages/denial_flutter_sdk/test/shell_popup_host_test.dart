import 'package:denial_flutter_sdk/popups.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProviderContainer container;

  /// The host as one profile of the shell mounts it: another profile has
  /// another one, over the same popups.
  Widget host(String profile) => UncontrolledProviderScope(
    container: container,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: ShellPopupHost(
        key: ValueKey<String>(profile),
        child: const SizedBox.expand(),
      ),
    ),
  );

  ShellPopupHandle ask() => container
      .read(shellPopupControllerProvider.notifier)
      .show(debugLabel: 'question', builder: (_, _) => const Text('question'));

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  testWidgets('a popup that is closing does not outlive a profile change', (
    tester,
  ) async {
    await tester.pumpWidget(host('mobile'));
    final popup = ask();
    await tester.pumpAndSettle();
    expect(find.text('question'), findsOneWidget);

    popup.close();
    await tester.pumpWidget(host('desktop'));
    await tester.pumpAndSettle();

    expect(find.text('question'), findsNothing);
    expect(container.read(shellPopupControllerProvider), isEmpty);
  });

  testWidgets('an open popup stays over a profile change and closes after', (
    tester,
  ) async {
    await tester.pumpWidget(host('mobile'));
    final popup = ask();
    await tester.pumpAndSettle();
    await tester.pumpWidget(host('desktop'));
    await tester.pumpAndSettle();
    expect(find.text('question'), findsOneWidget);

    popup.close();
    await tester.pumpAndSettle();
    expect(find.text('question'), findsNothing);
  });
}
