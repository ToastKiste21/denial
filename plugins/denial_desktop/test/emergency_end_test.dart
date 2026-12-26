import 'dart:async';

import 'package:denial_desktop/src/state/emergency_call.dart';
import 'package:denial_desktop/src/state/reference_shell_profile.dart';
import 'package:denial_desktop/src/state/sim_pin_entry.dart';
import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test/test.dart';

/// A dmail that answers a dial only when the test says so. No bus, no modem.
class _SlowDmail extends EmergencyCallService {
  _SlowDmail() : super(system: null, session: null);

  final List<String> asked = <String>[];
  final List<Completer<bool>> dials = <Completer<bool>>[];

  @override
  Stream<EmergencyCallSnapshot> get snapshots => const Stream.empty();
  @override
  Future<void> start() async {}
  @override
  Future<void> refresh() async {}
  @override
  Future<void> keepAwake(bool awake) async {}

  @override
  Future<bool> dial(String number) {
    asked.add('dial $number');
    dials.add(Completer<bool>());
    return dials.last.future;
  }

  @override
  Future<void> end() async => asked.add('end');
}

class _Quiet implements EmergencyQuiet {
  @override
  void impose() {}
  @override
  void lift() {}
}

class _NoPin extends SimPinController {
  @override
  SimPinState build() => const SimPinState();
}

void main() {
  late _SlowDmail dmail;
  late ProviderContainer container;
  late EmergencyPageController act;
  EmergencyPageState page() => container.read(emergencyPageProvider);

  setUp(() {
    dmail = _SlowDmail();
    container = ProviderContainer(
      overrides: [
        startupEnvironmentProvider.overrideWithValue(
          StartupEnvironment(const {'DENIAL_MODEM_START_DIR': '/nonexistent'}),
        ),
        referenceShellProfileProvider.overrideWithValue(
          ReferenceShellProfile.mobile,
        ),
        simPinProvider.overrideWith(_NoPin.new),
        emergencyCallServiceProvider.overrideWithValue(dmail),
        emergencyQuietProvider.overrideWithValue(_Quiet()),
      ],
    );
    container.listen(emergencyPageProvider, (_, _) {});
    act = container.read(emergencyPageProvider.notifier)
      ..open()
      ..fill('112')
      ..call();
  });
  tearDown(() => container.dispose());

  for (final (how, fail) in [
    ('times out', TimeoutException('no answer')),
    ('is refused', StateError('no')),
    ('is not known', const EmergencyCallsUnsupported()),
  ]) {
    test('hung up while it is asked, a dial that $how stays over', () async {
      expect(page().asking, isTrue);
      act.end();
      expect(page().underWay, isFalse);
      dmail.dials.single.completeError(fail);
      // Longer than the pause before a dial is tried again.
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expect(dmail.asked, ['dial 112', 'end']);
      expect(page().trouble, EmergencyTrouble.none);
      expect(page().underWay, isFalse);
    });
  }

  test('after hanging up, the next call goes out at once', () async {
    act
      ..end()
      ..fill('110')
      ..call();
    expect(dmail.asked, ['dial 112', 'end', 'dial 110']);
    // What becomes of the first one is not about the second.
    dmail.dials.first.completeError(TimeoutException('no answer'));
    await Future<void>.delayed(Duration.zero);
    expect(page().asking, isTrue);
    expect(page().trouble, EmergencyTrouble.none);
    act.call();
    expect(dmail.asked, hasLength(3));
  });
}
