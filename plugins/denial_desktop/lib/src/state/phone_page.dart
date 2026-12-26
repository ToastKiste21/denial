import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'emergency_call.dart';
import 'sim_pin_entry.dart';

/// Whether a page covers the phone that must stay readable: the emergency
/// page or the SIM's PIN. The lock screen around them goes dark sooner.
final phonePageProvider = Provider<bool>(
  (ref) =>
      ref.watch(emergencyPageProvider.select((state) => state.page)) ||
      ref.watch(simPinProvider.select((state) => state.page)),
);
