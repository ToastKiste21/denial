import 'package:denial_flutter_sdk/localization.dart';

/// How long until the next try: in seconds up to a minute, then in minutes.
String lockRetryText(AppLocalizations l10n, Duration left) {
  final seconds = (left.inMilliseconds / 1000).ceil();
  if (seconds > 60) return l10n.lockRetryInMinutes((seconds / 60).ceil());
  return l10n.lockRetryInSeconds(seconds < 1 ? 1 : seconds);
}
