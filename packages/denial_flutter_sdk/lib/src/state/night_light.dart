import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/denial_bridge_provider.dart';

/// Whether night light can tint a display: neither the display engine nor the
/// GPU may be able to, and its switch would do nothing then. Read once per
/// use; it can until deniald says otherwise.
final nightLightAvailableProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  try {
    final result = await ref.watch(denialBridgeProvider).readColorOutputs();
    return nightLightCanTint(result['outputs']);
  } on Object {
    return true;
  }
});

/// From the `outputs` of `color.outputs.get`: false when every one of them
/// says that night light shows nothing there.
bool nightLightCanTint(Object? outputs) =>
    outputs is! List ||
    outputs.isEmpty ||
    !outputs.every(
      (output) => output is Map && output['night_light'] == 'unavailable',
    );
