/// What notifications show while the session is locked.
enum NotificationPreviewMode {
  /// Nothing at all.
  hidden,

  /// The app and how many it has: no title, text, sender or picture.
  count,

  full;

  static NotificationPreviewMode parse(Object? value) => switch (value) {
    'hidden' => NotificationPreviewMode.hidden,
    'count' => NotificationPreviewMode.count,
    _ => NotificationPreviewMode.full,
  };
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
