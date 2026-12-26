import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:denial_desktop/src/state/emergency_call.dart';
import 'package:denial_desktop/src/state/pin_pad_order.dart';
import 'package:denial_desktop/src/state/reference_shell_controller.dart';
import 'package:denial_desktop/src/state/sim_pin_entry.dart';
import 'package:denial_desktop/src/widgets/lock/lock_screen_layer.dart';
import 'package:denial_flutter_sdk/glass_configuration.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/platform.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/src/launcher/controllers/home_grid_controller.dart'
    show weatherProvider;
import 'package:denial_flutter_sdk/src/settings/shell_settings.dart'
    show ShellNotificationSettings;
import 'package:denial_flutter_sdk/src/state/airplane_mode.dart';
import 'package:denial_flutter_sdk/src/state/authentication.dart';
import 'package:denial_flutter_sdk/src/state/bluetooth.dart';
import 'package:denial_flutter_sdk/src/state/desktop_notifications.dart';
import 'package:denial_flutter_sdk/src/state/system_status.dart';
import 'package:denial_flutter_sdk/state.dart'
    show
        NetworkConnectivityController,
        NetworkConnectivityState,
        denialBridgeProvider,
        networkConnectivityProvider,
        shellControllerProvider;
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:denial_sdk/system.dart' show BatteryStatus;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'emergency_call_fixtures.dart';
import 'sim_pin_fixtures.dart';

/// deniald's side of the device PIN. It takes all ten digits, so a test can
/// press every key, and keeps what the pad sent.
class PadAuthentication extends AuthenticationController {
  PadAuthentication({
    this.pinLength = 10,
    this.promptAtOnce = true,
    this.finger = false,
  });

  final int pinLength;

  /// Whether a begun attempt has its prompt already.
  final bool promptAtOnce;

  /// Whether a touch on the reader can unlock.
  final bool finger;
  final List<String> sent = <String>[];

  @override
  AuthenticationState build() => const AuthenticationState.initial().copyWith(
    synchronized: true,
    locked: true,
    available: true,
    pinLength: pinLength,
    fingerprintAvailable: finger,
  );

  @override
  void begin({bool password = false}) {
    if (state.busy) return;
    state = state.copyWith(busy: true, attemptId: state.attemptId + 1);
    if (promptAtOnce) prompt(password: password);
  }

  void prompt({bool password = false}) => state = state.copyWith(
    prompt: AuthenticationPrompt(
      attemptId: state.attemptId,
      sequence: 1,
      style: password
          ? AuthenticationPromptStyle.echoOff
          : AuthenticationPromptStyle.pin,
      message: '',
    ),
  );

  @override
  void respond(String response) => sent.add(response);

  void refuse() => state = state.copyWith(
    busy: false,
    clearPrompt: true,
    resultMessage: 'refused ${sent.length}',
    resultIsError: true,
  );

  /// The PIN was not found wrong; [left] is what deniald makes it wait.
  void leaveUnjudged(AuthenticationUnjudged unjudged, Duration left) =>
      state = state.copyWith(
        busy: false,
        clearPrompt: true,
        cooldown: left,
        resultMessage: 'unjudged ${sent.length}',
        resultIsError: true,
        resultUnjudged: unjudged,
      );

  void endCooldown() => state = state.copyWith(cooldown: Duration.zero);

  /// The attempt ends without an answer, as after deniald's time limit.
  void expire() => state = state.copyWith(
    busy: false,
    clearPrompt: true,
    clearResultMessage: true,
    resultIsError: false,
  );

  void accept() =>
      state = state.copyWith(busy: false, clearPrompt: true, locked: false);

  void lockAgain() => state = state.copyWith(locked: true);

  @override
  void cancel() => expire();
  @override
  void offerFingerprint(bool offered) {}
}

/// deniald's side of the sheet an app opens to ask for the PIN.
class PadBridge extends DenialBridge {
  final _verifications =
      StreamController<DenialUserVerificationEvent>.broadcast(sync: true);
  final List<String> sent = <String>[];

  @override
  Stream<DenialUserVerificationEvent> get userVerifications =>
      _verifications.stream;
  @override
  void submitUserVerification(
    int id, {
    required bool pin,
    required String secret,
  }) => sent.add(secret);
  @override
  void cancelUserVerification(int id) {}
  @override
  void openUserVerification(int id) {}
  @override
  void syncUserVerification() {}

  void ask(int id) => _verifications.add(
    DenialUserVerificationShown(
      DenialUserVerification(
        id: id,
        pinLength: 10,
        passwordAllowed: true,
        fingerprint: false,
        app: 'App',
        title: '',
        description: '',
      ),
    ),
  );

  void refuse(int id) =>
      _verifications.add(DenialUserVerificationRejected(id, Duration.zero));
}

/// How often an order was drawn. Every draw is another one, and the same in
/// each run of the tests.
class PadDraws {
  int count = 0;

  Random next() => Random(++count);
}

class _Settings implements SettingsStore {
  _Settings(this.settings, {required this.answers});

  final ShellSettings settings;

  /// The shell stands before the first settings do, for as long as this is
  /// false.
  final bool answers;

  @override
  Future<ShellSettings?> read() async =>
      answers ? settings : await Completer<ShellSettings?>().future;
  @override
  Future<void> write(ShellSettings settings) async {}
}

class _Wifi extends NetworkConnectivityController {
  @override
  NetworkConnectivityState build() => NetworkConnectivityState.initial();
}

class _Bluetooth extends BluetoothController {
  @override
  BluetoothState build() => BluetoothState.initial();
}

class _Airplane extends AirplaneModeController {
  @override
  AirplaneModeState build() => const AirplaneModeState(enabled: false);
}

class _Battery extends BatteryController {
  @override
  BatteryStatus build() => const BatteryStatus(capacity: 50, charging: false);
}

class _Notifications extends DesktopNotificationsController {
  @override
  DesktopNotificationsState build() => const DesktopNotificationsState();
}

/// A phone's PIN pads: the lock screen's while it is locked, else the sheets
/// over the shell. The emergency page lies over both.
class PinPadPhone {
  PinPadPhone(
    this.tester, {
    required this.shuffled,
    this.locked = true,
    bool simAsks = false,
    Directory? runtime,
    this.transparency = ShellTransparencyMode.off,
    this.settingsAnswer = true,
    bool promptAtOnce = true,
    bool finger = false,
    this.lockScreen,
    this.more = const [],
    this.notifications = _Notifications.new,
    this.lockPreview = NotificationPreviewMode.full,
    PadBridge? bridge,
    this.alone,
  }) : bridge = bridge ?? PadBridge(),
       authentication = PadAuthentication(
         promptAtOnce: promptAtOnce,
         finger: finger,
       ) {
    sim = SimPinPhone(
      locked: locked,
      asks: simAsks,
      environment: {'XDG_RUNTIME_DIR': ?runtime?.path},
      authentication: () => authentication,
    );
  }

  static final AppLocalizations words = lookupAppLocalizations(
    const Locale('en'),
  );

  final WidgetTester tester;
  final bool shuffled;
  final bool settingsAnswer;

  /// The lock screen's settings in place of [shuffled] alone.
  final ShellLockScreenSettings? lockScreen;
  final List<Override> more;
  final DesktopNotificationsController Function() notifications;
  final NotificationPreviewMode lockPreview;
  final bool locked;
  final ShellTransparencyMode transparency;
  final PadAuthentication authentication;
  final PadBridge bridge;

  /// Shown in place of the pads.
  final Widget? alone;
  final PadDraws draws = PadDraws();
  final FakeEmergency emergency = FakeEmergency();
  late final SimPinPhone sim;

  Future<void> start({Size size = const Size(1080, 2400)}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...sim.overrides,
          pinPadRandomProvider.overrideWithValue(draws.next),
          settingsStoreProvider.overrideWithValue(
            _Settings(
              ShellSettings(
                notifications: ShellNotificationSettings(
                  lockPreview: lockPreview,
                ),
                lockScreen:
                    lockScreen ??
                    ShellLockScreenSettings(shufflePinPad: shuffled),
              ),
              answers: settingsAnswer,
            ),
          ),
          // Nothing of the test reaches the machine's own services.
          denialBridgeProvider.overrideWithValue(bridge),
          networkConnectivityProvider.overrideWith(_Wifi.new),
          bluetoothProvider.overrideWith(_Bluetooth.new),
          airplaneModeProvider.overrideWith(_Airplane.new),
          batteryProvider.overrideWith(_Battery.new),
          clockProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 1, 1, 12)),
          ),
          weatherProvider.overrideWith((ref) => const Stream.empty()),
          mediaPlaybackProvider.overrideWith((ref) => const Stream.empty()),
          desktopNotificationsProvider.overrideWith(notifications),
          emergencyCallServiceProvider.overrideWithValue(emergency),
          emergencyQuietProvider.overrideWithValue(FakeQuiet()),
          ...more,
        ],
        child: Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: ShellTheme(
            data: ShellThemeData(transparencyMode: transparency),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: _Phone(locked: locked, alone: alone),
            ),
          ),
        ),
      ),
    );
  }

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(_Phone)));

  WidgetRef get ref => tester.element(find.byType(_Phone)) as WidgetRef;

  /// The session locks or unlocks behind the sheets.
  void lock({required bool locked}) =>
      (container.read(shellControllerProvider.notifier) as FakeLock).set(
        locked: locked,
      );

  SimPinState get simState => container.read(simPinProvider);

  /// Long enough for every fade and shake, not for a time limit.
  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Takes everything away and lets its last timers run out.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 6));
  }

  /// Opens the lock screen's PIN pad.
  Future<void> openPad() async {
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
  }

  /// What deniald tells when the last output goes off, and on again. [dark]
  /// runs in between.
  Future<void> darken([Future<void> Function()? dark]) async {
    Future<void> say(String state) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.lifecycle.name,
          const StringCodec().encodeMessage('AppLifecycleState.$state'),
          (_) {},
        );
    await say('hidden');
    await dark?.call();
    await say('resumed');
    // The first picture of the lit screen.
    await tester.pump();
  }

  /// The digits by place, row by row, as they stand there to be read.
  List<int> get digits {
    final seen = <(Offset, int)>[];
    for (var digit = 0; digit < 10; digit++) {
      final text = find.text('$digit').hitTestable();
      if (text.evaluate().isEmpty) continue;
      seen.add((tester.getCenter(text), digit));
    }
    seen.sort(
      (a, b) => (a.$1.dy - b.$1.dy).abs() < 8
          ? a.$1.dx.compareTo(b.$1.dx)
          : a.$1.dy.compareTo(b.$1.dy),
    );
    return [for (final (_, digit) in seen) digit];
  }

  /// The pad's dots with that many of ten filled.
  static Finder dots(int filled) => find.byWidgetPredicate(
    (widget) =>
        widget is Semantics &&
        widget.properties.label == words.lockPinProgress(filled, 10),
  );

  Future<void> tap(int digit) async {
    // The emergency page also shows the number dialled so far, above its keys.
    await tester.tap(find.text('$digit').hitTestable().last);
    await tester.pump();
  }

  Future<void> tapAll(Iterable<int> digits) async {
    for (final digit in digits) {
      await tap(digit);
    }
  }
}

class _Phone extends ConsumerWidget {
  const _Phone({required this.locked, this.alone});

  final bool locked;
  final Widget? alone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref
      ..watch(simPinProvider)
      ..watch(referenceShellProvider);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (alone case final alone?)
          alone
        else if (locked)
          const LockScreenLayer(unlockProgress: kAlwaysDismissedAnimation)
        else ...const [SimPinSheet(), UserVerificationSheet()],
        const EmergencyOverlay(),
      ],
    );
  }
}
