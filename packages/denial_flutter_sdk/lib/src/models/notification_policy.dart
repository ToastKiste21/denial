/// What notifications show while the session is locked.
enum NotificationPreviewMode {
  hidden,
  full;

  static NotificationPreviewMode parse(Object? value) {
    return value == 'hidden'
        ? NotificationPreviewMode.hidden
        : NotificationPreviewMode.full;
  }
}

/// What a new notification plays. Each names its file in Denial's sound
/// folder, but for [none].
enum NotificationSound {
  denial,
  glass,
  pulse,
  none;

  static NotificationSound parse(Object? value) => switch (value) {
    'glass' => NotificationSound.glass,
    'pulse' => NotificationSound.pulse,
    'none' => NotificationSound.none,
    _ => NotificationSound.denial,
  };
}
