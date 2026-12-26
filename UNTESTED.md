# Not tested on this branch

This branch runs on a Redmi Note 11S 5G (opal). These parts are built and
pass their tests on a PC, but nobody has used them for real yet:

- **The emergency page and emergency calls.** Do not rely on them: no
  emergency call, and no other call, was ever made with this branch.
- **WPA Enterprise**: never signed in to a real 802.1X network.
- **Apps in the lock screen's corners**: that they open after unlocking. The
  flashlight and the camera over the lock screen were tried on the phone.
- **The volume keys** as the camera's shutter and to snooze an alarm.
- **The dark lock screen after 15 seconds**, and what keeps it lit: a call,
  an alarm, the camera.
- **The upright screen under the camera**, and that a finger on the reader
  leaves the lock screen's camera open.
- **A Bluetooth headset coming back by itself**, the hotspot's sign, and
  airplane mode with a modem that failed.
- **A ringing call of an Android app**, whose banner should stay.

`UNTESTED.md` in denial-apps, at the commit `settings/SOURCE_LOCK.json` names,
lists the same for Settings and Camera.
