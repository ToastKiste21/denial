import 'package:denial_flutter_sdk/settings.dart';

/// The shell's settings as a test wants them, with nothing behind them.
class FixedSettings extends ShellSettingsController {
  FixedSettings(this.settings);

  final ShellSettings settings;

  @override
  ShellSettings build() => settings;
}
