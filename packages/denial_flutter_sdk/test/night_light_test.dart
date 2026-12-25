import 'package:denial_flutter_sdk/src/state/night_light.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('night light hides only where no display can tint', () {
    Map<String, Object?> output(String? place) => {
      'output': 'DSI-1',
      'night_light': ?place,
    };
    expect(nightLightCanTint([output('display')]), isTrue);
    expect(nightLightCanTint([output('gpu')]), isTrue);
    expect(nightLightCanTint([output('unavailable')]), isFalse);
    expect(nightLightCanTint([output('unavailable'), output('gpu')]), isTrue);
    // An older deniald, or no display yet: nothing says it cannot.
    expect(nightLightCanTint([output(null)]), isTrue);
    expect(nightLightCanTint(const <Object?>[]), isTrue);
    expect(nightLightCanTint(null), isTrue);
  });
}
