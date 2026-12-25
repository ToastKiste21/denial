import 'package:denial_flutter_sdk/popups.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const mobilePowerMenuKey = 'mobile-power-menu';

/// Whether the phone's power menu is up. It stands over the lock screen and
/// takes the touches there; what lies above other popups, or takes touches of
/// its own, makes room for it.
final mobilePowerMenuOpenProvider = Provider<bool>(
  (ref) => ref.watch(
    shellPopupControllerProvider.select(
      (popups) => popups.any(
        (popup) => popup.keyName == mobilePowerMenuKey && !popup.closing,
      ),
    ),
  ),
);
