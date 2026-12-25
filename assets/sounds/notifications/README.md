# Notification sounds

`denial.wav`, `glass.wav` and `pulse.wav` are Denial's own: `make-sounds`
beside them computes every sample, and no recording or other work went into
them. They are under Denial's license. Run `make-sounds` after changing it and
commit what it writes.

They are installed as `/usr/share/denial/sounds/notifications/NAME.wav`. The
shell plays the one `notifications.sound` in Denial's settings names, with
`pw-play` from PipeWire; without the file or the program it stays silent.

WAV, 48 kHz, 16 bit, mono, at most 1.5 seconds.
