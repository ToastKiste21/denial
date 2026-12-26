# Not tested on this branch

This branch runs on a Redmi Note 11S 5G (opal). These parts are built and
pass their tests on a PC, but nobody has used them for real yet:

- **The emergency page and emergency calls.** Do not rely on them: no
  emergency call, and no other call, was ever made with this branch.
- **WPA Enterprise**: never signed in to a real 802.1X network.
- **Apps in the lock screen's corners**: that they open after unlocking. The
  flashlight and the camera over the lock screen were tried on the phone.
- **The volume keys** to snooze an alarm. As the shutter of the lock screen's
  camera they were tried on the phone.
- **What keeps the lock screen lit** past its 15 seconds: a call or an alarm.
- **A finger on the reader** leaving the lock screen's camera open.
- **A Bluetooth headset coming back by itself**, the hotspot's sign, and
  airplane mode with a modem that failed.
- **A PIN typed during the PIN service's wait**, with the phone's own service:
  tests stand in for it. Also whether that service answers the wrong PIN that
  starts a wait with the wait or with a refusal.
- **The media keys** of a real headset, with the screen lit, dark and locked.
- **What follows a realtime overrun**, and the end of a session that hangs.
- **A lock screen going dark** while an app keeps the screen on, and the
  clock's alarm lighting it after the power key, also with do not disturb.
- **The notification about an unreadable settings file.**
- **A ringing call of an Android app**, whose banner should stay.
- **Reduced motion** and the volume bar's longer stay.
- **One media player at a time**, between a program and an Android app, and
  the media card's jumps and its button to the next player.
- **The drawer's search** in Settings, contacts and files.
- **The notification of a failed modem**, and the battery's last warning.

`UNTESTED.md` in denial-apps, at the commit `settings/SOURCE_LOCK.json` names,
lists the same for Settings and Camera.
