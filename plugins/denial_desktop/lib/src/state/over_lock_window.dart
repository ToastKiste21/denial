import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:denial_flutter_sdk/models.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/state.dart';

import 'emergency_call.dart';
import 'mobile_power_menu_state.dart';
import 'reference_shell_controller.dart';
import 'reference_shell_profile.dart';

/// The window of the camera the lock screen starts, an app of its own that
/// shows no photo taken before. Its desktop entry has the same name.
const String lockedCameraApp = 'org.denialwm.Camera.Locked';

/// The camera's window.
const String cameraApp = 'org.denialwm.Camera';

/// The camera whose corner opens [lockedCameraApp] while the phone is locked.
const String cameraDesktopEntry = '$cameraApp.desktop';

/// The calls or clock app's window, or the lock screen's camera, shown over
/// the phone's lock screen.
///
/// While the phone is locked and a call notification of the calls app stands,
/// or a ringing alarm notification of the clock app stands (calls take
/// priority), that app's window shows above the lock screen and takes its
/// touches. Without either, the camera started from the lock screen shows
/// there. The keyboard stays with the lock screen. Denial applies the same
/// rule natively: it keeps the window running and routes touch to it only then.
final overLockWindowProvider = Provider<DenialWindow?>((ref) {
  if (ref.watch(referenceShellProfileProvider) !=
      ReferenceShellProfile.mobile) {
    return null;
  }
  if (!ref.watch(referenceShellProvider.select((state) => state.locked))) {
    return null;
  }
  // The emergency page has the screen to itself, and takes the touches: the
  // calls app shows the same call, and names and contacts beside it.
  if (ref.watch(emergencyPageProvider.select((state) => state.page))) {
    return null;
  }
  // Nor under the power menu, which would show and get no touch.
  if (ref.watch(mobilePowerMenuOpenProvider)) return null;
  final callsApp = ref.watch(
    shellSettingsProvider.select((settings) => settings.lockScreen.callsApp),
  );
  final clockApp = ref.watch(
    shellSettingsProvider.select((settings) => settings.lockScreen.clockApp),
  );
  final overAppId = ref.watch(
    desktopNotificationsProvider.select((notifications) {
      final hasCall = notifications.active.values.any(
        (notification) =>
            notification.call && notification.desktopEntry == callsApp,
      );
      if (hasCall) return callsApp;
      final hasAlarm = notifications.active.values.any(
        (notification) =>
            notification.ringingAlarm && notification.desktopEntry == clockApp,
      );
      if (hasAlarm) return clockApp;
      return lockedCameraApp;
    }),
  );
  return ref.watch(
    referenceShellProvider.select((state) {
      for (final window in state.windows) {
        if (window.appId == overAppId &&
            window.isUserApp &&
            !window.isLocalFlutter) {
          return window;
        }
      }
      return null;
    }),
  );
});
