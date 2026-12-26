// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get settingsApplicationThemingEnabled =>
      'Unterstützte Apps im Denial-Design anzeigen';

  @override
  String get settingsApplicationThemingDescription =>
      'Wendet das Denial-Design auf unterstützte Apps an. Derzeit unterstützt: Kitty.';

  @override
  String get settingsApplicationThemingReapply => 'Neu anwenden';

  @override
  String get settingsScrollingLayoutSwapTitle => 'Tauschen im Scroll-Layout';

  @override
  String get settingsScrollingLayoutPreserveSwapSizes =>
      'Fenstergrößen beim Tauschen behalten';

  @override
  String get settingsScrollingLayoutPreserveSwapSizesDescription =>
      'Beim Tauschen von Spalten mit nur einem Fenster auf derselben Arbeitsfläche und demselben Bildschirm behält jedes Fenster seine Breite, bei vertikalen Streifen stattdessen seine Höhe. Geteilte Spalten behalten ihre Größe.';

  @override
  String get shellPresentationDesktop => 'Desktopansicht';

  @override
  String get shellPresentationMobile => 'Mobilansicht';

  @override
  String get homeResizeWidget => 'Widget-Größe ändern';

  @override
  String get homeFolderDefaultName => 'Ordner';

  @override
  String get homeFolderGames => 'Spiele';

  @override
  String get homeFolderInternet => 'Internet';

  @override
  String get homeFolderOffice => 'Büro';

  @override
  String get homeFolderGraphics => 'Grafik';

  @override
  String get homeFolderMedia => 'Medien';

  @override
  String get homeFolderDevelopment => 'Entwicklung';

  @override
  String get homeFolderEducation => 'Bildung';

  @override
  String get homeFolderScience => 'Wissenschaft';

  @override
  String get homeFolderSystem => 'System';

  @override
  String get homeFolderUtilities => 'Werkzeuge';

  @override
  String get homeFolderSettings => 'Einstellungen';

  @override
  String get homeFolderRename => 'Ordner umbenennen';

  @override
  String homeFolderApps(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Apps',
      one: '1 App',
    );
    return '$name, $_temp0';
  }

  @override
  String get actionCancel => 'Abbrechen';

  @override
  String get actionDismiss => 'Schließen';

  @override
  String get screenshotSelectionHint =>
      'Bereich durch Ziehen wählen · Esc bricht ab';

  @override
  String get anchorBottomCenter => 'Unten mittig';

  @override
  String get anchorBottomLeft => 'Unten links';

  @override
  String get anchorBottomRight => 'Unten rechts';

  @override
  String get anchorCenter => 'Mitte';

  @override
  String get anchorCenterLeft => 'Mitte links';

  @override
  String get anchorCenterRight => 'Mitte rechts';

  @override
  String get anchorTopCenter => 'Oben mittig';

  @override
  String get anchorTopLeft => 'Oben links';

  @override
  String get anchorTopRight => 'Oben rechts';

  @override
  String get batteryCapacityUnavailable => '--';

  @override
  String get batteryCharging => 'Wird aufgeladen';

  @override
  String get batteryDischarging => 'Wird entladen';

  @override
  String batteryGraphMarker(String label, String value) {
    return '$label $value';
  }

  @override
  String get batteryIdle => 'Inaktiv';

  @override
  String get batteryNotCharging => 'Lädt nicht';

  @override
  String batteryLowNotificationBody(int percent) {
    return 'Akku bei $percent %. Bitte Ladegerät anschließen.';
  }

  @override
  String batteryLastNotificationBody(int percent) {
    return 'Akku bei $percent %. Das Gerät schaltet sich gleich aus. Offenes speichern und Ladegerät anschließen.';
  }

  @override
  String batteryAlarmNotificationBody(String time) {
    return 'Der Wecker um $time klingelt nur, wenn das Gerät an ist.';
  }

  @override
  String get batteryLowNotificationTitle => 'Akku schwach';

  @override
  String get batteryCriticalNotificationTitle => 'Akku fast leer';

  @override
  String batteryStateAndPercent(String state, int percent) {
    return '$state $percent %';
  }

  @override
  String get batteryTitle => 'Akku';

  @override
  String get bluetoothAllow => 'Erlauben';

  @override
  String bluetoothAllowPairing(String deviceName) {
    return 'Kopplung mit $deviceName erlauben?';
  }

  @override
  String get bluetoothAllowService => 'Bluetooth-Dienst erlauben?';

  @override
  String bluetoothAvailableSignal(int signal) {
    return 'Verfügbar · $signal dBm';
  }

  @override
  String get bluetoothBlocked => 'Blockiert';

  @override
  String get bluetoothCloseDetails => 'Bluetooth-Details schließen';

  @override
  String get bluetoothCodeDisplayed => 'Code wird angezeigt';

  @override
  String bluetoothConfirmCode(String code) {
    return 'Bestätige, dass beide Geräte $code anzeigen.';
  }

  @override
  String bluetoothConfirmDevice(String deviceName) {
    return '$deviceName bestätigen';
  }

  @override
  String bluetoothConnectDeviceStatus(String deviceName, String status) {
    return '$deviceName verbinden, $status';
  }

  @override
  String get bluetoothConnectedConfiguring =>
      'Verbunden · Dienste werden eingerichtet';

  @override
  String bluetoothDevicesConnected(int count) {
    return 'Verbundene Geräte: $count';
  }

  @override
  String get bluetoothDismissError => 'Bluetooth-Fehler schließen';

  @override
  String bluetoothEnterPasskey(String deviceName) {
    return 'Code für $deviceName eingeben';
  }

  @override
  String bluetoothEnterPasskeyOnDevice(String deviceName) {
    return 'Diesen Code auf $deviceName eingeben';
  }

  @override
  String bluetoothEnterPin(String deviceName) {
    return 'PIN für $deviceName eingeben';
  }

  @override
  String bluetoothEnterPinOnDevice(String deviceName) {
    return 'Diese PIN auf $deviceName eingeben';
  }

  @override
  String get bluetoothLoadingService => 'Bluetooth-Dienst wird geladen …';

  @override
  String get bluetoothNoAdapter => 'Kein Bluetooth-Adapter';

  @override
  String get bluetoothNoAdapterDescription =>
      'Sobald ein Adapter erkannt wird, schaltet Denial die Steuerung frei.';

  @override
  String get bluetoothNoAdapterShort => 'Kein Adapter';

  @override
  String get bluetoothNoDevices => 'Keine Geräte gefunden';

  @override
  String get bluetoothNoDevicesDescription =>
      'Starte eine Suche und mache das andere Gerät sichtbar.';

  @override
  String get bluetoothShowUnnamedDevices => 'Namenlose Geräte anzeigen';

  @override
  String get bluetoothOff => 'Bluetooth ist aus';

  @override
  String get bluetoothOffDescription =>
      'Einschalten, um gekoppelte Geräte und Geräte in der Nähe zu sehen.';

  @override
  String get bluetoothOperationFailed => 'Bluetooth-Vorgang fehlgeschlagen.';

  @override
  String bluetoothPairDevice(String deviceName) {
    return '$deviceName koppeln';
  }

  @override
  String get bluetoothPairedTrusted => 'Gekoppelt · vertraut';

  @override
  String get bluetoothPasskey => 'Bluetooth-Kopplungscode';

  @override
  String get bluetoothPasskeyPrivacy =>
      'Der Kopplungscode wird einmalig an BlueZ gesendet und von Denial nicht gespeichert.';

  @override
  String bluetoothPasskeyProgress(String code, int enteredDigits) {
    return '$code · $enteredDigits von 6 Ziffern eingegeben.';
  }

  @override
  String get bluetoothPasskeyRequirements =>
      'Gib einen Kopplungscode mit bis zu 6 Ziffern ein.';

  @override
  String get bluetoothPinCode => 'Bluetooth-PIN';

  @override
  String get bluetoothPinPrivacy =>
      'Die PIN wird einmalig an BlueZ gesendet und von Denial nicht gespeichert.';

  @override
  String get bluetoothPinRequirements => 'Gib eine PIN mit 1–16 Zeichen ein.';

  @override
  String get bluetoothRecognizeDevice =>
      'Fahre nur fort, wenn du dieses Gerät kennst.';

  @override
  String get bluetoothReject => 'Ablehnen';

  @override
  String bluetoothRemoveDevice(String deviceName) {
    return '$deviceName entfernen';
  }

  @override
  String get bluetoothSameCode => 'denselben Code';

  @override
  String get bluetoothScanningDescription =>
      'Geräte in der Nähe erscheinen automatisch.';

  @override
  String get bluetoothServiceUnavailable => 'BlueZ ist nicht verfügbar';

  @override
  String get bluetoothServiceUnavailableDescription =>
      'Die Bluetooth-Steuerung ist wieder verfügbar, sobald der Dienst startet.';

  @override
  String get bluetoothServiceUnavailableShort => 'Bluetooth nicht verfügbar';

  @override
  String get bluetoothStopScanning => 'Suche nach Bluetooth-Geräten beenden';

  @override
  String bluetoothStopTrustingDevice(String deviceName) {
    return '$deviceName nicht mehr vertrauen';
  }

  @override
  String get bluetoothSubmit => 'Senden';

  @override
  String bluetoothTrustDevice(String deviceName) {
    return '$deviceName vertrauen';
  }

  @override
  String bluetoothTrustServiceDevice(String deviceName) {
    return 'Fahre nur fort, wenn du $deviceName vertraust.';
  }

  @override
  String bluetoothWaitingForDevice(String code) {
    return '$code · Warten auf das andere Gerät.';
  }

  @override
  String get brightnessTitle => 'Helligkeit';

  @override
  String get celsiusUnit => '°C';

  @override
  String get chargeProtocolFast => 'SCHNELL';

  @override
  String get chargeProtocolPowerDelivery => 'PD';

  @override
  String get chargeProtocolPps => 'PPS';

  @override
  String get chargeProtocolVooc => 'VOOC';

  @override
  String get clipboardCloseHistory => 'Zwischenablageverlauf schließen';

  @override
  String get clipboardClearAll => 'Alle löschen';

  @override
  String get clipboardDelete => 'Löschen';

  @override
  String get clipboardDeleteItem => 'Eintrag aus der Zwischenablage löschen';

  @override
  String get clipboardDragToClose =>
      'Zwischenablage zum Schließen an ihren Rand ziehen';

  @override
  String get clipboardEmptyDescription =>
      'Kopierte Texte, Bilder und Dateien erscheinen hier.';

  @override
  String get clipboardEmptyTitle => 'Noch nichts kopiert';

  @override
  String get clipboardFileSelection => 'Dateiauswahl';

  @override
  String get clipboardHistoryLockedDescription =>
      'Der Inhalt der Zwischenablage bleibt verborgen, solange die Sitzung gesperrt ist.';

  @override
  String get clipboardHistoryLockedTitle => 'Verlauf ist gesperrt';

  @override
  String get clipboardImageFileThumbnail => 'Vorschaubild der Bilddatei';

  @override
  String get clipboardImagePreview => 'Bildvorschau der Zwischenablage';

  @override
  String get clipboardItemHint =>
      'Aktivieren, um den Eintrag in die aktive App einzufügen. Ziehen, um ihn abzulegen.';

  @override
  String clipboardItemSemantics(String type, String preview) {
    return 'Zwischenablage, $type. $preview';
  }

  @override
  String get clipboardPin => 'Anheften';

  @override
  String get clipboardPinItem => 'Eintrag der Zwischenablage anheften';

  @override
  String get clipboardNoSearchResultsDescription =>
      'Versuche ein anderes Wort, einen anderen Dateityp oder eine andere App.';

  @override
  String get clipboardNoSearchResultsTitle => 'Nichts gefunden';

  @override
  String get clipboardPreviewUnavailable => 'Vorschau nicht verfügbar';

  @override
  String get clipboardTypeFiles => 'DATEIEN';

  @override
  String get clipboardTypeImage => 'BILD';

  @override
  String get clipboardTypeText => 'TEXT';

  @override
  String get clipboardUnpin => 'Lösen';

  @override
  String get clipboardUnpinItem => 'Eintrag der Zwischenablage lösen';

  @override
  String get clipboardUnavailableDescription =>
      'Der Verlaufsdienst des Systems hat nicht geantwortet.';

  @override
  String get clipboardUnavailableTitle => 'Zwischenablage nicht verfügbar';

  @override
  String get commonBluetooth => 'Bluetooth';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonChecking => 'Wird geprüft …';

  @override
  String get commonConnecting => 'Wird verbunden …';

  @override
  String get commonError => 'Fehler';

  @override
  String get commonLimited => 'Eingeschränkt';

  @override
  String get commonLoading => 'Wird geladen …';

  @override
  String get commonNotConnected => 'Nicht verbunden';

  @override
  String get commonOff => 'Aus';

  @override
  String get commonOn => 'An';

  @override
  String get commonOnline => 'Online';

  @override
  String get commonOpening => 'Wird geöffnet …';

  @override
  String get commonRetry => 'Wiederholen';

  @override
  String get commonScanning => 'Suche läuft …';

  @override
  String commonTitleAndBody(String title, String body) {
    return '$title. $body';
  }

  @override
  String commonTitleAndSubtitle(String title, String subtitle) {
    return '$title, $subtitle';
  }

  @override
  String get commonUnavailable => 'Nicht verfügbar';

  @override
  String get commonVolume => 'Lautstärke';

  @override
  String get commonWifi => 'WLAN';

  @override
  String currentMilliamps(int value) {
    return '$value mA';
  }

  @override
  String get currentMilliampsUnavailable => '-- mA';

  @override
  String desktopActivateWindow(String windowTitle) {
    return '$windowTitle aktivieren';
  }

  @override
  String get desktopAudioOutputDevicesDescription =>
      'Wähle, wo der Ton des Desktops ausgegeben wird.';

  @override
  String get desktopAudioOutputDevicesTitle => 'Ausgabegeräte';

  @override
  String get desktopAudioOutputDevicesUnavailable =>
      'Audioausgabegeräte sind nicht verfügbar.';

  @override
  String get desktopAudioOutputDeviceNotConnected => 'Nicht verbunden';

  @override
  String get desktopApplicationAudioUnavailable =>
      'App-Ton ist nicht verfügbar.';

  @override
  String desktopApplicationSearchResults(int visible, int total) {
    return '$visible von $total Apps';
  }

  @override
  String get desktopApplicationSuggestionsTitle => 'Vorschläge';

  @override
  String get desktopApplicationVolumeDescription =>
      'Lautstärke einzelner Apps anpassen.';

  @override
  String get settingsNavigationYou => 'Du';

  @override
  String get settingsYouDescription => 'Ganz nach deinem Geschmack.';

  @override
  String get settingsYouPreview => 'Dein Profil im Dashboard';

  @override
  String get settingsYouChoosePhoto => 'Foto wählen';

  @override
  String get settingsYouDefaultPhoto => 'Standardbild verwenden';

  @override
  String get settingsYouDisplayName => 'Anzeigename';

  @override
  String get settingsYouNameHint =>
      'Leer lassen, um den Kontonamen zu verwenden.';

  @override
  String get settingsYouAccountName => 'Kontonamen verwenden';

  @override
  String get settingsYouSave => 'Namen speichern';

  @override
  String get settingsYouSaved => 'Name gespeichert.';

  @override
  String get settingsYouImageError =>
      'Dieses Foto lässt sich nicht verwenden. Wähle ein Bild im Format PNG, JPEG, WebP, GIF oder BMP mit weniger als 16 MB.';

  @override
  String get settingsYouSaveError =>
      'Dein Profil konnte nicht gespeichert werden. Bitte versuche es erneut.';

  @override
  String get settingsYouLoadError => 'Dein Profil konnte nicht geladen werden.';

  @override
  String get desktopCurrentUser => 'Konto';

  @override
  String get desktopMixerTitle => 'Mixer';

  @override
  String get desktopApplicationVolumeTitle => 'App-Lautstärke';

  @override
  String get desktopApplicationsTitle => 'Apps';

  @override
  String get desktopChooseWallpaper => 'Hintergrundbild wählen';

  @override
  String get desktopClearApplicationSearch => 'App-Suche leeren';

  @override
  String get desktopCloseApplicationAudio => 'App-Lautstärke schließen';

  @override
  String get desktopCloseAudioOutputDevices => 'Ausgabegeräte schließen';

  @override
  String desktopConnectDevice(String deviceName) {
    return '$deviceName verbinden';
  }

  @override
  String get desktopDashboardTitle => 'Dashboard';

  @override
  String desktopDisconnectDevice(String deviceName) {
    return '$deviceName trennen';
  }

  @override
  String get desktopLoadingAudioOutputDevices =>
      'Ausgabegeräte werden geladen …';

  @override
  String get desktopEnableBluetoothForDevices =>
      'Bluetooth einschalten, um Geräte zu sehen.';

  @override
  String desktopFeatureAvailability(String feature, String availability) {
    return '$feature: $availability';
  }

  @override
  String get desktopGpuLabel => 'GPU';

  @override
  String get desktopGpuPresetAutomatic => 'Automatisch';

  @override
  String get desktopGpuPresetHigh => 'Hoch';

  @override
  String get desktopGpuPresetLow => 'Niedrig';

  @override
  String desktopInstalledApplications(int count) {
    return 'Installierte Apps: $count';
  }

  @override
  String desktopLaunchApplication(String applicationName) {
    return '$applicationName starten';
  }

  @override
  String get desktopLoadingApplications => 'Apps werden geladen …';

  @override
  String get desktopNoApplicationAudio => 'Keine App gibt gerade Ton aus.';

  @override
  String get desktopNoAudioOutputDevices =>
      'Keine Audioausgabegeräte gefunden.';

  @override
  String get desktopNoApplicationsFound => 'Keine Apps gefunden';

  @override
  String get homeSearchNothingFound => 'Nichts gefunden';

  @override
  String get settingsPageMobile => 'Mobilfunk';

  @override
  String get settingsPageSound => 'Ton und Vibration';

  @override
  String get settingsPageStorage => 'Speicher';

  @override
  String get settingsPageStyle => 'Hintergrundbild und Stil';

  @override
  String get settingsPageSecurity => 'Sperrbildschirm und Sicherheit';

  @override
  String get settingsPagePrivacy => 'Datenschutz';

  @override
  String get settingsPageLocation => 'Standort';

  @override
  String get settingsPageApps => 'Apps';

  @override
  String get settingsPageLanguage => 'Sprache und Tastatur';

  @override
  String get settingsPageTime => 'Datum und Uhrzeit';

  @override
  String get settingsPageAccessibility => 'Bedienungshilfen';

  @override
  String get settingsPageUpdates => 'Updates';

  @override
  String get settingsPageAbout => 'Über dieses Handy';

  @override
  String get desktopOpenApplicationAudio => 'App-Lautstärke öffnen';

  @override
  String get desktopOpenNotificationCenter => 'Benachrichtigungen öffnen';

  @override
  String desktopOpenNotificationCenterUnread(int count) {
    return 'Benachrichtigungen öffnen · $count ungelesen';
  }

  @override
  String get desktopOpenPowerControls => 'Ein-/Aus-Menü öffnen';

  @override
  String get desktopPboBalanced => 'Ausgewogen';

  @override
  String get desktopPboLabel => 'PBO';

  @override
  String get desktopPboPerformance => 'Leistung';

  @override
  String get desktopPboSilent => 'Leise';

  @override
  String get desktopPowerModesTitle => 'Energiemodi';

  @override
  String get desktopPowerModesUnavailable =>
      'Energiemodi sind nicht verfügbar.';

  @override
  String get desktopRefreshApplicationAudio => 'App-Ton aktualisieren';

  @override
  String get desktopRefreshAudioOutputDevices => 'Ausgabegeräte aktualisieren';

  @override
  String get desktopRefreshBluetooth => 'Bluetooth-Geräte aktualisieren';

  @override
  String get desktopRefreshPowerModes => 'Energiemodi aktualisieren';

  @override
  String desktopRestoreWindow(String windowTitle) {
    return '$windowTitle wiederherstellen';
  }

  @override
  String get desktopScanBluetooth => 'Nach Bluetooth-Geräten suchen';

  @override
  String get desktopSelectAudioOutputDevice => 'Audioausgabegerät wählen';

  @override
  String get desktopScanningBluetoothDevices =>
      'Bluetooth-Geräte werden gesucht …';

  @override
  String get desktopSearchApplications => 'Apps suchen';

  @override
  String get desktopSystemProfile => 'Systemprofil';

  @override
  String get desktopSystemProfileBalanced => 'Ausgewogen';

  @override
  String get desktopSystemProfilePerformance => 'Leistung';

  @override
  String get desktopSystemProfilePowerSaver => 'Energiesparmodus';

  @override
  String get desktopTurnBluetoothOff => 'Bluetooth ausschalten';

  @override
  String get desktopTurnBluetoothOn => 'Bluetooth einschalten';

  @override
  String desktopVolumeForApplication(String applicationName) {
    return 'Lautstärke für $applicationName';
  }

  @override
  String frameMilliseconds(String value) {
    return '~$value ms';
  }

  @override
  String get frameMillisecondsUnavailable => '--.- ms';

  @override
  String frameShellPhases(String build, String raster, String gap) {
    return 'UI $build  R $raster  GAP $gap';
  }

  @override
  String frameShellRendering(int refreshRate) {
    return 'SHELL · $refreshRate HZ · RENDER';
  }

  @override
  String frameShellStats(String average, String maximum, int overBudget) {
    return 'Ø $average  MAX $maximum  ÜBER $overBudget';
  }

  @override
  String get frameShellWaiting => 'SHELL · WARTET';

  @override
  String launchOpeningApplication(String applicationName) {
    return '$applicationName wird geöffnet';
  }

  @override
  String localApplicationNotRegistered(String appId) {
    return 'Die lokale App „$appId“ ist nicht registriert.';
  }

  @override
  String get lockAuthenticating => 'Wird geprüft …';

  @override
  String get lockAuthenticationResponse => 'Antwort zur Anmeldung';

  @override
  String get lockAuthenticationUnavailable => 'Anmeldung ist nicht verfügbar.';

  @override
  String get lockCpuLabel => 'CPU';

  @override
  String get lockDesktopModeEnabled => 'Desktopmodus aktiv';

  @override
  String get lockDesktopPromptDescription =>
      'Gib dein Passwort ein, um diese Desktop-Sitzung zu entsperren.';

  @override
  String get lockHideOnScreenKeyboard => 'Bildschirmtastatur ausblenden';

  @override
  String get lockKeyboardBackspace => 'Rücktaste';

  @override
  String get lockKeyboardLetters => 'Buchstaben';

  @override
  String get lockKeyboardShift => 'Umschalttaste';

  @override
  String get lockKeyboardSpace => 'Leertaste';

  @override
  String get lockKeyboardSymbols => 'Symbole';

  @override
  String get lockMetricUnavailable => '--';

  @override
  String lockNextAlarm(String time) {
    return 'Wecker $time';
  }

  @override
  String get lockOnScreenKeyboard => 'Bildschirmtastatur';

  @override
  String get lockPamVerified => 'Identität bestätigt';

  @override
  String get lockPasswordObscured => 'Passwort, verdeckt';

  @override
  String lockPerformanceMetric(String label, String value) {
    return '$label: $value';
  }

  @override
  String get lockPerformanceStatusLabel => 'Leistungsstatus des Desktops';

  @override
  String get lockPleaseWait => 'Bitte warten …';

  @override
  String get lockPressEnter => 'Mit Eingabetaste entsperren';

  @override
  String lockRetryInMinutes(int minutes) {
    return 'Neuer Versuch in $minutes min';
  }

  @override
  String get lockCheckUnanswered => 'PIN-Prüfung antwortet nicht';

  @override
  String get lockPinNotAccepted => 'PIN nicht angenommen';

  @override
  String lockRetryInSeconds(int seconds) {
    return 'Neuer Versuch in $seconds s';
  }

  @override
  String get lockScreenSemanticsLabel => 'Desktop-Sperrbildschirm';

  @override
  String get lockShowOnScreenKeyboard => 'Bildschirmtastatur einblenden';

  @override
  String get lockSignInSemantics => 'Bei Denial anmelden';

  @override
  String lockTemperature(int temperature) {
    return '$temperature °C';
  }

  @override
  String get lockTryAgain => 'Erneut versuchen';

  @override
  String get lockUnlock => 'Entsperren';

  @override
  String get lockUnlockDenial => 'Denial entsperren';

  @override
  String get lockWaitingForAuthentication => 'Warten auf Anmeldung …';

  @override
  String get lockWelcomeBack => 'Willkommen zurück';

  @override
  String longDate(String weekday, int day, String month) {
    return '$weekday, $day. $month';
  }

  @override
  String get mediaControls => 'Mediensteuerung';

  @override
  String get mediaNext => 'Nächster Titel';

  @override
  String get mediaNowPlaying => 'Läuft gerade';

  @override
  String get mediaPause => 'Pausieren';

  @override
  String get mediaPlay => 'Abspielen';

  @override
  String get mediaPrevious => 'Vorheriger Titel';

  @override
  String mediaBackSeconds(int seconds) {
    return '$seconds Sekunden zurück';
  }

  @override
  String mediaForwardSeconds(int seconds) {
    return '$seconds Sekunden vor';
  }

  @override
  String mediaNextPlayer(int count) {
    return 'Nächster von $count Playern';
  }

  @override
  String get mediaSilence => 'Stille …';

  @override
  String get metricAverage => 'Ø';

  @override
  String get metricCpu => 'CPU';

  @override
  String get metricMaximum => 'MAX';

  @override
  String get metricMinimum => 'MIN';

  @override
  String get metricNow => 'JETZT';

  @override
  String get monthApril => 'April';

  @override
  String get monthAprilShort => 'Apr.';

  @override
  String get monthAugust => 'August';

  @override
  String get monthAugustShort => 'Aug.';

  @override
  String get monthDecember => 'Dezember';

  @override
  String get monthDecemberShort => 'Dez.';

  @override
  String get monthFebruary => 'Februar';

  @override
  String get monthFebruaryShort => 'Feb.';

  @override
  String get monthJanuary => 'Januar';

  @override
  String get monthJanuaryShort => 'Jan.';

  @override
  String get monthJuly => 'Juli';

  @override
  String get monthJulyShort => 'Juli';

  @override
  String get monthJune => 'Juni';

  @override
  String get monthJuneShort => 'Juni';

  @override
  String get monthMarch => 'März';

  @override
  String get monthMarchShort => 'März';

  @override
  String get monthMay => 'Mai';

  @override
  String get monthMayShort => 'Mai';

  @override
  String get monthNovember => 'November';

  @override
  String get monthNovemberShort => 'Nov.';

  @override
  String get monthOctober => 'Oktober';

  @override
  String get monthOctoberShort => 'Okt.';

  @override
  String get monthSeptember => 'September';

  @override
  String get monthSeptemberShort => 'Sept.';

  @override
  String get notificationDismiss => 'Benachrichtigung schließen';

  @override
  String get notificationGeneric => 'Benachrichtigung';

  @override
  String notificationGroupCollapse(String applicationName) {
    return 'Benachrichtigungen von $applicationName einklappen';
  }

  @override
  String notificationGroupExpand(int count, String applicationName) {
    return '$count Benachrichtigungen von $applicationName anzeigen';
  }

  @override
  String notificationGroupHeader(String applicationName, int count) {
    return '$applicationName · $count';
  }

  @override
  String get notificationIncomingCall => 'Eingehender Anruf';

  @override
  String notificationMessage(String sender, String text) {
    return '$sender: $text';
  }

  @override
  String get notificationNew => 'Neue Benachrichtigung';

  @override
  String notificationOpen(String summary) {
    return '$summary öffnen';
  }

  @override
  String notificationProgress(int percent) {
    return 'Fortschritt: $percent %';
  }

  @override
  String notificationSemantics(String applicationName, String summary) {
    return '$applicationName: $summary';
  }

  @override
  String notificationSemanticsWithBody(
    String applicationName,
    String summary,
    String body,
  ) {
    return '$applicationName: $summary. $body';
  }

  @override
  String get notificationsAllQuiet => 'Alles ruhig';

  @override
  String get notificationsClearAll => 'Alle Benachrichtigungen löschen';

  @override
  String get notificationsCleared => 'Benachrichtigungen gelöscht';

  @override
  String get notificationsClearUndo => 'Rückgängig';

  @override
  String get notificationsCloseCenter => 'Benachrichtigungen schließen';

  @override
  String get notificationsDisableDoNotDisturb => '„Nicht stören“ ausschalten';

  @override
  String get notificationsDoNotDisturbSemantics =>
      '„Nicht stören“ ist an. Normale Banner bleiben stumm. Kritische Benachrichtigungen können trotzdem erscheinen.';

  @override
  String get notificationsEmptyDescription =>
      'Neue Benachrichtigungen erscheinen hier.';

  @override
  String get notificationsEnableDoNotDisturb => '„Nicht stören“ einschalten';

  @override
  String get notificationsLoadingPolicy => '„Nicht stören“ wird geladen';

  @override
  String get notificationsLockPrivacy =>
      'Benachrichtigungsinhalte auf dem Sperrbildschirm';

  @override
  String get notificationsNone => 'Keine Benachrichtigungen';

  @override
  String get notificationsOnLockScreen => 'Auf Sperrbildschirm';

  @override
  String get notificationsPreviewApplicationOnly => 'Nur App';

  @override
  String get notificationsPreviewFull => 'Alles';

  @override
  String get notificationsPreviewHidden => 'Verborgen';

  @override
  String notificationsPreviewModeSemantics(String mode) {
    return 'Vorschau auf dem Sperrbildschirm: $mode';
  }

  @override
  String notificationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Benachrichtigungen',
      one: '1 Benachrichtigung',
    );
    return '$_temp0';
  }

  @override
  String get notificationsDoNotDisturbOn => '„Nicht stören“ ist an';

  @override
  String get notificationsPreviewCount => 'Nur App und Anzahl';

  @override
  String get notificationsQuietMode => 'Nicht stören · Kritisches kommt durch';

  @override
  String get notificationsTitle => 'Benachrichtigungen';

  @override
  String notificationsUnread(int count) {
    return 'Ungelesene Benachrichtigungen: $count';
  }

  @override
  String numberValue(int value) {
    return '$value';
  }

  @override
  String get oskAlt => 'Alt';

  @override
  String get oskAltKey => 'ALT';

  @override
  String get oskArrowDown => 'Nach unten';

  @override
  String get oskArrowLeft => 'Nach links';

  @override
  String get oskArrowRight => 'Nach rechts';

  @override
  String get oskArrowUp => 'Nach oben';

  @override
  String get oskBackspace => 'Rücktaste';

  @override
  String get oskCapsLock => 'Feststelltaste';

  @override
  String get oskControl => 'Strg';

  @override
  String get oskControlKey => 'STRG';

  @override
  String get oskDelete => 'Entfernen';

  @override
  String get oskDeleteKey => 'ENTF';

  @override
  String get oskEmoji => 'Emoji';

  @override
  String get oskEmojiActivities => 'Aktivitäten';

  @override
  String get oskEmojiFlags => 'Flaggen';

  @override
  String get oskEmojiFood => 'Essen und Trinken';

  @override
  String get oskEmojiNature => 'Tiere und Natur';

  @override
  String get oskEmojiNoneYet => 'Hier erscheinen die Emoji, die du tippst';

  @override
  String get oskEmojiObjects => 'Gegenstände';

  @override
  String get oskEmojiPeople => 'Menschen';

  @override
  String get oskEmojiRecent => 'Zuletzt benutzt';

  @override
  String get oskEmojiSmileys => 'Smileys';

  @override
  String get oskEmojiSymbols => 'Symbole';

  @override
  String get oskEmojiTravel => 'Reisen und Orte';

  @override
  String get oskEnd => 'Ende';

  @override
  String get oskEndKey => 'ENDE';

  @override
  String get oskEnter => 'Eingabetaste';

  @override
  String get oskEscape => 'Escape';

  @override
  String get oskEscapeKey => 'ESC';

  @override
  String get oskForgetAllWords => 'Alle vergessen';

  @override
  String oskForgetWord(String word) {
    return '„$word“ vergessen';
  }

  @override
  String get oskHome => 'Pos 1';

  @override
  String get oskHomeKey => 'POS1';

  @override
  String get oskLetters => 'Buchstaben';

  @override
  String get oskLettersKey => 'ABC';

  @override
  String get oskMoreSymbols => 'Weitere Symbole';

  @override
  String get oskMoreSymbolsKey => '=<';

  @override
  String get oskNumbersAndSymbols => 'Zahlen und Symbole';

  @override
  String get oskNumbersAndSymbolsKey => '?123';

  @override
  String get oskPageDown => 'Bild ab';

  @override
  String get oskPageDownKey => 'BILD↓';

  @override
  String get oskPageUp => 'Bild auf';

  @override
  String get oskPageUpKey => 'BILD↑';

  @override
  String get oskShift => 'Umschalttaste';

  @override
  String get oskShortcutKeys => 'Sondertasten';

  @override
  String get oskSpace => 'Leertaste';

  @override
  String get oskTab => 'Tabulator';

  @override
  String get oskTabKey => 'TAB';

  @override
  String outputBrightnessSemantics(String outputName) {
    return 'Helligkeit: $outputName';
  }

  @override
  String outputSoftwareDimmingSemantics(String outputName) {
    return 'Software-Dimmung: $outputName';
  }

  @override
  String outputSoftwareDimmingUnavailable(String outputName) {
    return 'Software-Dimmung: $outputName (nicht verfügbar)';
  }

  @override
  String get outputVolumeSemantics => 'Ausgabelautstärke';

  @override
  String get overviewNoWindows => 'Keine Fenster';

  @override
  String get overviewCloseAll => 'Alle schließen';

  @override
  String percentCompact(int percent) {
    return '$percent %';
  }

  @override
  String get percentSign => '%';

  @override
  String percentValue(int percent) {
    return '$percent Prozent';
  }

  @override
  String get powerActionHibernate => 'Ruhezustand';

  @override
  String get powerActionHibernateDescription =>
      'Sitzung auf dem Datenträger sichern';

  @override
  String get powerActionLock => 'Sperren';

  @override
  String get powerActionLockDescription => 'Sitzung sofort sperren';

  @override
  String get powerActionLogOut => 'Abmelden';

  @override
  String get powerActionLogOutDescription => 'Denial-Sitzung beenden';

  @override
  String get powerActionPowerOff => 'Ausschalten';

  @override
  String get powerActionPowerOffDescription => 'Gerät herunterfahren';

  @override
  String get powerActionRestart => 'Neu starten';

  @override
  String get powerActionRestartDescription => 'Gerät neu starten';

  @override
  String get powerActionSuspend => 'Bereitschaft';

  @override
  String get powerActionSuspendDescription =>
      'Sitzung im Arbeitsspeicher halten';

  @override
  String powerAuthenticationRequired(String description) {
    return 'Anmeldung nötig · $description';
  }

  @override
  String powerBlockedBy(String blocker) {
    return 'Eine App verhindert diese Aktion: $blocker';
  }

  @override
  String get powerConfirmLogOutBody =>
      'Deine grafische Sitzung wird beendet. Speichere vorher deine Arbeit in offenen Apps.';

  @override
  String get powerConfirmLogOutTitle => 'Von Denial abmelden?';

  @override
  String get powerConfirmPowerOffBody =>
      'Alle Apps werden geschlossen und das Gerät wird ausgeschaltet.';

  @override
  String get powerConfirmPowerOffTitle => 'Gerät ausschalten?';

  @override
  String get powerConfirmRestartBody =>
      'Alle Apps werden geschlossen und das Betriebssystem wird neu gestartet.';

  @override
  String get powerConfirmRestartTitle => 'Gerät neu starten?';

  @override
  String powerDelayNotice(String details) {
    return 'Eine App kann Bereitschaft oder Ausschalten kurz verzögern: $details';
  }

  @override
  String get powerPermissionDenied => 'Für diese Sitzung nicht berechtigt';

  @override
  String get powerPermissionUnavailable => 'Sitzungsdienst nicht verfügbar';

  @override
  String get powerPermissionUnsupported =>
      'Von diesem System nicht unterstützt';

  @override
  String get powerSessionBusy => 'Systemanfrage wird ausgeführt …';

  @override
  String get powerSessionClose => 'Energie- und Sitzungssteuerung schließen';

  @override
  String get powerSessionDescription => 'Wähle, was Denial tun soll';

  @override
  String get powerSessionLoading =>
      'Systemfunktionen und Blockierungen werden gelesen …';

  @override
  String get powerSessionRefresh => 'Energiefunktionen aktualisieren';

  @override
  String get powerSessionRequestError =>
      'Das System konnte die Anfrage nicht ausführen.';

  @override
  String get powerSessionSemantics => 'Energie- und Sitzungssteuerung';

  @override
  String get powerSessionTitle => 'Energie & Sitzung';

  @override
  String get powerSessionUnavailable =>
      'Die Energiesteuerung des Systems ist nicht verfügbar. Sperren und Abmelden übernimmt Denial weiterhin selbst.';

  @override
  String powerWatts(int watts) {
    return '$watts W';
  }

  @override
  String powerWattsDecimal(String watts) {
    return '$watts W';
  }

  @override
  String get rotateScreen => 'Bildschirm drehen';

  @override
  String get quickSettingsAirplaneMode => 'Flugmodus';

  @override
  String get airplaneModeCellularMayBeOn => 'Mobilfunk evtl. an';

  @override
  String get quickSettingsFlashlight => 'Taschenlampe';

  @override
  String get quickSettingsAutoRotate => 'Autom. drehen';

  @override
  String get quickSettingsScreenRecording => 'Bildschirmvideo';

  @override
  String get quickSettingsRecording => 'Aufnahme läuft';

  @override
  String get quickSettingsBalanced => 'Ausgewogen';

  @override
  String get quickSettingsBatterySaver => 'Energiesparmodus';

  @override
  String get quickSettingsClose => 'Schnelleinstellungen schließen';

  @override
  String get quickSettingsControls => 'Steuerung';

  @override
  String get quickSettingsHighPerformance => 'Hohe Leistung';

  @override
  String get quickSettingsKeyboard => 'Tastatur';

  @override
  String get quickSettingsMoreSettings => 'Weitere Einstellungen';

  @override
  String get quickSettingsDisplay => 'Bildschirm';

  @override
  String get quickSettingsColor => 'Farbe';

  @override
  String get quickSettingsExtraDim => 'Extradunkel';

  @override
  String get quickSettingsAutomaticBrightness => 'Automatische Helligkeit';

  @override
  String get quickSettingsSavedDevices => 'Gespeicherte Bluetooth-Geräte';

  @override
  String get quickSettingsNearbyDevices => 'Geräte in der Nähe';

  @override
  String get quickSettingsSavedNetworks => 'Gespeicherte Netzwerke';

  @override
  String get quickSettingsNormal => 'Aus';

  @override
  String quickSettingsNotificationsCount(int count) {
    return 'Benachrichtigungen · $count';
  }

  @override
  String get quickSettingsOneAppActive => 'Eine App aktiv';

  @override
  String quickSettingsOpenDetails(String title) {
    return 'Details zu $title öffnen';
  }

  @override
  String get quickSettingsOpenOnScreen => 'Bildschirmtastatur öffnen';

  @override
  String get quickSettingsPerformance => 'Leistung';

  @override
  String get quickSettingsSettingsUnavailable =>
      'Einstellungen sind nicht verfügbar.';

  @override
  String get quickSettingsNightLight => 'Nachtlicht';

  @override
  String get quickSettingsNightLightSun => 'Sonnenuntergang bis -aufgang';

  @override
  String get quickSettingsNfc => 'NFC';

  @override
  String get quickSettingsAndroidOff => 'Android ist aus';

  @override
  String get quickSettingsRestartAndroid => 'Android neu starten';

  @override
  String get quickSettingsNoAnswer => 'Keine Antwort';

  @override
  String get quickSettingsNotSetUp => 'Nicht eingerichtet';

  @override
  String get quickSettingsChecking => 'Wird geprüft …';

  @override
  String get quickSettingsSwitching => 'Wird geschaltet …';

  @override
  String get quickSettingsHotspot => 'Hotspot';

  @override
  String get quickSettingsWifiOff => 'WLAN ist aus';

  @override
  String get quickSettingsDarkTheme => 'Dunkles Design';

  @override
  String get quickSettingsScreenshot => 'Bildschirmfoto';

  @override
  String get quickSettingsEditShown => 'Angezeigt';

  @override
  String get quickSettingsEditShownHint =>
      'Tippen entfernt eine Kachel, Halten und Ziehen verschiebt sie. Der Haken oben speichert.';

  @override
  String get quickSettingsEditMore => 'Weitere Kacheln';

  @override
  String get quickSettingsEditMoreHint => 'Tippen fügt eine Kachel oben hinzu.';

  @override
  String get quickSettingsEditAllShown => 'Alle Kacheln sind angezeigt.';

  @override
  String get quickSettingsSound => 'Ton';

  @override
  String get quickSettingsSoundPlaysOn => 'Ton läuft über';

  @override
  String get quickSettingsSoundPlaysHere => 'Ton läuft hier';

  @override
  String get quickSettingsSoundSpeaker => 'Eingebauter Lautsprecher';

  @override
  String get quickSettingsSoundHeadphones => 'Kopfhörer';

  @override
  String get quickSettingsSoundConnectHint =>
      'Kopfhörer oder Auto erscheinen hier, sobald sie verbunden sind.';

  @override
  String get quickSettingsSoundChoose => 'Auswählen, wo der Ton läuft';

  @override
  String get quickSettingsDesktopAsk => 'Ansicht wie am Computer einschalten?';

  @override
  String get quickSettingsDesktopWayBack => 'So kommst du zurück:';

  @override
  String get quickSettingsDesktopWayBackClock =>
      'Oben rechts auf die kleine Uhr tippen';

  @override
  String get quickSettingsDesktopWayBackPhone =>
      'Dann auf das Handy-Symbol tippen';

  @override
  String get quickSettingsDontAskAgain => 'Nicht mehr fragen';

  @override
  String get quickSettingsTurnOn => 'Einschalten';

  @override
  String get quickSettingsSilent => 'Nicht stören';

  @override
  String get settingsAboutArchitecture =>
      'Flutter ist keine Schicht, die auf einem anderen Compositor liegt. Es gehört zum Fundament des Compositors.';

  @override
  String get settingsAboutCollaboration =>
      'Entstanden in fortlaufender Zusammenarbeit mit KI-Modellen, vor allem Sol 6.1 und Opus 5.5.';

  @override
  String get settingsAboutCreditLabel => 'IDEE, LEITUNG & TESTS';

  @override
  String get settingsAboutCreditName => 'Doctor Logix';

  @override
  String get settingsAboutDescription =>
      'Denial gibt Flutter ein anderes Leben. Die Desktop-Szene gehört ihm selbst: die Shell, ihre Bewegungen und das Zusammensetzen der Wayland-Apps.';

  @override
  String get settingsAboutLogoSemanticsLabel => 'Denial-Schriftzug';

  @override
  String get settingsAboutPageSemanticsLabel => 'Über Denial';

  @override
  String get settingsAboutTagline => 'Ein Flutter-nativer Wayland-Compositor.';

  @override
  String get settingsAccentPickerRouteLabel =>
      'Akzentfarbe der Oberfläche wählen';

  @override
  String get settingsAccentPickerWheelLabel => 'Akzentfarbe der Oberfläche';

  @override
  String get settingsAnimateLockScreen => 'Sperrbildschirm animieren';

  @override
  String get settingsAnimateLockScreenDescription =>
      'Kurze Einblendanimation auf dem Desktop; die Anmeldung ist trotzdem sofort möglich.';

  @override
  String get settingsAnimationSpeed => 'Animationstempo';

  @override
  String settingsAnimationSpeedValue(int percent) {
    return '$percent % Tempo';
  }

  @override
  String get settingsAnimationsDescription =>
      'Schließeffekte wählen und festlegen, wie schnell sich die Oberfläche bewegt.';

  @override
  String get settingsAnimationsSection => 'Animationen';

  @override
  String get settingsAnimationsTitle =>
      'Bewegung, die zu deinem Desktop passt.';

  @override
  String get settingsAppearanceDescription =>
      'Änderungen sind sofort auf dem ganzen Desktop sichtbar.';

  @override
  String get settingsAppearanceSection => 'Darstellung';

  @override
  String get settingsAppearanceTitle => 'Mach den Desktop zu deinem.';

  @override
  String get settingsApplicationAudioDescription =>
      'Aktive Audiostreams einzeln regeln.';

  @override
  String get settingsApplicationAudioTitle => 'App-Ton';

  @override
  String get settingsApplicationCategoryAppearance => 'Darstellung';

  @override
  String get settingsApplicationCategoryPreferences => 'Einstellungen';

  @override
  String get settingsApplicationCategorySystem => 'System';

  @override
  String get settingsApplicationSemanticsLabel => 'Denial-Einstellungen';

  @override
  String get settingsApplicationTitle => 'Einstellungen';

  @override
  String get settingsAudioDescription =>
      'Gesamtausgabe und einzelne App-Streams regeln.';

  @override
  String get settingsAudioSection => 'Audio';

  @override
  String get settingsAudioTitle => 'Audio für den ganzen Desktop.';

  @override
  String get settingsAudioUnavailable => 'App-Ton ist nicht verfügbar.';

  @override
  String get settingsAutomaticDisplayPowerDescription =>
      'Bildschirme nach einer Zeit ohne Aktivität ausschalten.';

  @override
  String get settingsAutomaticDisplayPowerTitle => 'Bildschirmabschaltung';

  @override
  String get settingsAutomaticDisplayPowerToggle =>
      'Bildschirme automatisch ausschalten';

  @override
  String get settingsAutomaticDisplayPowerToggleDescription =>
      'Angeschlossene Bildschirme bei Inaktivität ausschalten.';

  @override
  String get settingsAutomaticIdleTitle => 'Aktionen bei Inaktivität';

  @override
  String get settingsPowerButtonTitle => 'Ein-/Aus-Taste';

  @override
  String get settingsPowerButtonAction => 'Aktion';

  @override
  String get settingsPowerButtonDescription =>
      'Festlegen, was beim Drücken der Ein-/Aus-Taste passiert.';

  @override
  String get settingsPowerButtonSuspend => 'Bereitschaft';

  @override
  String get settingsPowerButtonHibernate => 'Ruhezustand';

  @override
  String get settingsPowerButtonHibernateUnavailable =>
      'Ruhezustand (nicht verfügbar)';

  @override
  String get settingsPowerButtonDpms => 'Bildschirme ausschalten (DPMS)';

  @override
  String get settingsPowerButtonPowerOff => 'Ausschalten';

  @override
  String get settingsPowerButtonLongPress => 'Langes Drücken';

  @override
  String get settingsPowerButtonLongPressDescription =>
      'Festlegen, was beim Halten der Ein-/Aus-Taste passiert. Handys zeigen immer das Ein-/Aus-Menü.';

  @override
  String get settingsPowerButtonLongPressNothing => 'Nichts tun';

  @override
  String get settingsPowerButtonLongPressMenu => 'Ein-/Aus-Menü anzeigen';

  @override
  String get settingsAutomaticLockToggle => 'Automatisch sperren';

  @override
  String get settingsAutomaticLockToggleDescription =>
      'Bei Inaktivität den Sperrbildschirm zeigen und eine Anmeldung verlangen.';

  @override
  String get settingsAutomaticSuspendToggle => 'Automatische Bereitschaft';

  @override
  String get settingsAutomaticSuspendToggleDescription =>
      'Die Sitzung bleibt im Speicher; nach längerer Inaktivität wird Strom gespart.';

  @override
  String get settingsSuspendMode => 'Bereitschaftsart';

  @override
  String get settingsSuspendModeDescription =>
      'Festlegen, wie Linux den Speicher mit Strom versorgt. Gilt für jede Bereitschaft, solange Denial aktiv ist.';

  @override
  String get settingsSuspendModeS2idle => 'Leerlauf (s2idle)';

  @override
  String get settingsSuspendModeShallow => 'Standby (shallow)';

  @override
  String get settingsSuspendModeDeep => 'Suspend-to-RAM (deep)';

  @override
  String get settingsSuspendModeUnavailable => 'Nicht verfügbar';

  @override
  String get settingsAvailable => 'Verfügbar';

  @override
  String get settingsAvailableNetworksDescription =>
      'WLANs in der Nähe und gespeicherte WLANs.';

  @override
  String get settingsAvailableNetworksTitle => 'Verfügbare Netzwerke';

  @override
  String get settingsBatteryChargeCycles => 'Ladezyklen';

  @override
  String get settingsBatteryChargeEnd => 'Stopp';

  @override
  String get settingsBatteryChargeLevel => 'Ladestand';

  @override
  String get settingsBatteryChargeLimit => 'Ladegrenze';

  @override
  String get settingsBatteryChargeLimitDescription =>
      'Weniger voll laden, um den Akku zu schonen.';

  @override
  String settingsBatteryChargeLimitEndDescription(int percent) {
    return 'Laden bei $percent % beenden, um den Akku zu schonen.';
  }

  @override
  String get settingsBatteryChargeLimitLevelsReadOnly =>
      'Die Schwellenwerte kommen vom System und lassen sich über UPower nicht ändern.';

  @override
  String get settingsBatteryChargeLimitOptimizedDescription =>
      'Die Firmware wählt ein akkuschonendes Ladeverhalten.';

  @override
  String settingsBatteryChargeLimitStartEndDescription(int start, int end) {
    return 'Unter $start % wieder laden und bei $end % beenden, um den Akku zu schonen.';
  }

  @override
  String get settingsBatteryChargeStart => 'Start';

  @override
  String get settingsBatteryCritical => 'Akku fast leer';

  @override
  String get settingsBatteryDevice => 'Gerät';

  @override
  String settingsBatteryDuration(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get settingsBatteryEmpty => 'Leer';

  @override
  String get settingsBatteryFirmwareOptimized => 'Firmware-optimiert';

  @override
  String get settingsBatteryFullCapacity => 'Volle Kapazität';

  @override
  String settingsBatteryFullCapacityValue(String full, String design) {
    return '$full / $design Wh';
  }

  @override
  String get settingsBatteryFullyCharged => 'Voll geladen';

  @override
  String get settingsBatteryHealth => 'Zustand';

  @override
  String get settingsBatteryInformationTitle => 'Akkuinformationen';

  @override
  String get settingsBatteryLeadAcid => 'Blei-Säure';

  @override
  String get settingsBatteryLithiumIon => 'Lithium-Ionen';

  @override
  String get settingsBatteryLithiumIronPhosphate => 'Lithium-Eisenphosphat';

  @override
  String get settingsBatteryLithiumPolymer => 'Lithium-Polymer';

  @override
  String get settingsBatteryLoading => 'Akkudaten werden gelesen …';

  @override
  String get settingsBatteryLow => 'Akku schwach';

  @override
  String get settingsBatteryNickelCadmium => 'Nickel-Cadmium';

  @override
  String get settingsBatteryNickelMetalHydride => 'Nickel-Metallhydrid';

  @override
  String get settingsBatteryNoSystemBattery => 'Kein Systemakku gefunden.';

  @override
  String get settingsBatteryOnBatteryPower => 'Akkubetrieb';

  @override
  String get settingsBatteryPendingCharge => 'Wartet auf Laden';

  @override
  String get settingsBatteryPendingDischarge => 'Wartet auf Entladen';

  @override
  String get settingsBatteryPluggedIn => 'Netzbetrieb';

  @override
  String get settingsBatteryPowerRate => 'Leistung';

  @override
  String get settingsBatteryRefreshing => 'Wird aktualisiert …';

  @override
  String get settingsBatterySerial => 'Seriennummer';

  @override
  String get settingsBatteryServiceUnavailable =>
      'Akkudaten von UPower sind nicht verfügbar.';

  @override
  String get settingsBatteryStoredEnergy => 'Energieinhalt';

  @override
  String get settingsBatteryTechnology => 'Technologie';

  @override
  String get settingsBatteryTemperature => 'Temperatur';

  @override
  String get settingsBatteryTimeRemaining => 'Restlaufzeit';

  @override
  String get settingsBatteryTimeToFull => 'Zeit bis voll';

  @override
  String get settingsBatteryUnknownDevice => 'Systemakku';

  @override
  String get settingsBatteryUpdateFailed =>
      'UPower konnte die Akkueinstellungen nicht aktualisieren oder ändern.';

  @override
  String get settingsBatteryVoltage => 'Spannung';

  @override
  String settingsBatteryWattHours(String value) {
    return '$value Wh';
  }

  @override
  String get settingsBackdropBlur => 'Hintergrundunschärfe';

  @override
  String get settingsBackdropBlurDescription =>
      'Zeichnet Inhalte hinter durchscheinenden Fenstern und Panels weich. Höhere Qualität belastet die GPU stärker.';

  @override
  String get settingsBackdropBlurEnabled => 'Hintergrund weichzeichnen';

  @override
  String get settingsBackdropBlurEnabledDescription =>
      'Nur dort weichzeichnen, wo der Desktop durchscheinen kann.';

  @override
  String get settingsBackdropBlurIntensity => 'Unschärfequalität';

  @override
  String get settingsBackdropBlurLevelShitty => 'Mies';

  @override
  String get settingsBackdropBlurLevelFast => 'Schnell';

  @override
  String get settingsBackdropBlurLevelGood => 'Gut';

  @override
  String get settingsBackdropBlurLevelBest => 'Beste';

  @override
  String get settingsBackdropBlurOpacityThreshold =>
      'Mindestdeckkraft für Unschärfe';

  @override
  String get settingsGlassAppearance => 'Glasdarstellung';

  @override
  String get settingsGlassShellOpacity => 'Glasdeckkraft Oberfläche';

  @override
  String get settingsGlassWindowOpacity => 'Glasdeckkraft Fenster';

  @override
  String get settingsGlassAppPanelOpacity => 'Deckkraft App-Leisten';

  @override
  String get settingsTransparencyTitle => 'Transparenzmaterial';

  @override
  String get settingsTypographyTitle => 'Typografie';

  @override
  String get settingsTransparencyOff => 'Aus';

  @override
  String get settingsTransparencyBlur => 'Unschärfe';

  @override
  String get settingsTransparencyGlass => 'Glas';

  @override
  String get settingsTransparencyOffDescription =>
      'Durchscheinende Flächen bleiben klar, der Desktop dahinter wird nicht bearbeitet.';

  @override
  String get settingsTransparencyBlurDescription =>
      'Die schnelle gaußsche Hintergrundunschärfe von Denial verwenden.';

  @override
  String get settingsTransparencyGlassDescription =>
      'Bricht den scharfen Desktop durch eine mattierte, in der Akzentfarbe getönte Linse mit gerichtetem Kantenlicht.';

  @override
  String get settingsGlassFrost => 'Mattierung';

  @override
  String get settingsGlassQuality => 'Renderqualität';

  @override
  String get settingsGlassThickness => 'Optische Dicke';

  @override
  String get settingsGlassRefraction => 'Lichtbrechung';

  @override
  String get settingsGlassDispersion => 'Farbzerstreuung';

  @override
  String get settingsGlassSaturation => 'Sättigung';

  @override
  String get settingsGlassAccentTint => 'Akzenttönung';

  @override
  String get settingsGlassBrightness => 'Leuchtkraft';

  @override
  String get settingsGlassLightAngle => 'Lichtrichtung';

  @override
  String get settingsGlassLightIntensity => 'Lichtstärke';

  @override
  String get settingsGlassEdgeStrength => 'Kantenglanz';

  @override
  String get settingsBackdropDimming => 'Hintergrund abdunkeln';

  @override
  String get settingsBarGeometryDescription =>
      'Den Platz für die Systemleiste des Desktops anpassen.';

  @override
  String get settingsBarGeometryTitle => 'Maße der Systemleiste';

  @override
  String get settingsBarThickness => 'Leistendicke';

  @override
  String get settingsBluetoothAdapterDescription => 'Aktueller Adapter';

  @override
  String get settingsBluetoothDescription =>
      'Bluetooth verwalten und gekoppelte Geräte oder Geräte in der Nähe verbinden.';

  @override
  String get settingsBluetoothDevicesDescription =>
      'Gekoppelte Bluetooth-Geräte und Geräte in der Nähe.';

  @override
  String get settingsBluetoothDevicesTitle => 'Geräte';

  @override
  String get settingsBluetoothEnabled => 'Bluetooth verwenden';

  @override
  String get settingsBluetoothEnabledDescription =>
      'Denial darf Bluetooth-Geräte suchen und verbinden.';

  @override
  String get settingsBluetoothRadioTitle => 'Bluetooth-Funk';

  @override
  String get settingsBluetoothSection => 'Bluetooth';

  @override
  String get settingsBluetoothTitle => 'Bluetooth-Geräte.';

  @override
  String get settingsBluetoothUnavailable =>
      'Die Bluetooth-Steuerung ist nicht verfügbar.';

  @override
  String get settingsBrightness => 'Helligkeit';

  @override
  String get settingsCardOpacity => 'Kartendeckkraft';

  @override
  String get settingsClockScale => 'Uhrgröße';

  @override
  String get settingsCloseEffectExplosion => 'Explosion';

  @override
  String get settingsCloseEffectFade => 'Ausblenden';

  @override
  String get settingsCloseEffectImplode => 'Implosion';

  @override
  String get settingsCloseEffectNone => 'Keiner';

  @override
  String get settingsColorPickerCloseSemanticsLabel => 'Farbauswahl schließen';

  @override
  String get settingsColorPickerDone => 'Fertig';

  @override
  String get settingsColorPickerInstructions =>
      'Farbe im Farbrad wählen oder genaue Werte eingeben.';

  @override
  String get settingsColorInputTitle => 'Farbwerte';

  @override
  String get settingsColorInputRgb => 'RGB';

  @override
  String get settingsColorInputHsl => 'HSL';

  @override
  String get settingsColorInputHex => 'HEX';

  @override
  String get settingsColorInputRed => 'Rot';

  @override
  String get settingsColorInputGreen => 'Grün';

  @override
  String get settingsColorInputBlue => 'Blau';

  @override
  String get settingsColorInputHue => 'Farbton';

  @override
  String get settingsColorInputSaturation => 'Sättigung';

  @override
  String get settingsColorInputLightness => 'Helligkeit';

  @override
  String get settingsColorInputHexValue => 'Hex-Farbe';

  @override
  String get settingsColorInputNudgeHint =>
      '↑↓ für Einerschritte · mit Umschalt 10er';

  @override
  String get settingsColorInputRgbError => 'RGB-Werte von 0 bis 255 verwenden.';

  @override
  String get settingsColorInputHslError => 'H 0–360 und S/L 0–100 verwenden.';

  @override
  String get settingsColorInputHexError => '3 oder 6 Hex-Ziffern verwenden.';

  @override
  String get settingsColorPickerReset => 'Zurücksetzen';

  @override
  String get settingsColorPickerRouteLabel =>
      'Akzentfarbe der Oberfläche wählen';

  @override
  String get settingsColorPickerTitle => 'Akzentfarbe';

  @override
  String get settingsColorWheelNextHue => 'Nächster Farbton';

  @override
  String get settingsColorWheelPreviousHue => 'Vorheriger Farbton';

  @override
  String get settingsColorWheelSemanticsLabel => 'Akzentfarbe der Oberfläche';

  @override
  String get settingsConnect => 'Verbinden';

  @override
  String get settingsConnected => 'Verbunden';

  @override
  String get settingsConnectedDisplaysDescription =>
      'Auflösung, Bildwiederholrate und Skalierung für jeden Bildschirm.';

  @override
  String get settingsConnectedDisplaysTitle => 'Angeschlossene Bildschirme';

  @override
  String get settingsCursorSize => 'Zeigergröße';

  @override
  String get settingsCursorTitle => 'Mauszeiger';

  @override
  String get settingsCursorTheme => 'Zeigerdesign';

  @override
  String get settingsCursorImport => 'Zeiger-ZIP importieren';

  @override
  String get settingsCursorImporting => 'Wird importiert …';

  @override
  String get settingsCursorImportFailed =>
      'Das Zeigerdesign konnte nicht importiert werden.';

  @override
  String get settingsCursorRemove => 'Importiertes Zeigerdesign entfernen';

  @override
  String get settingsCursorRemoveFailed =>
      'Das importierte Zeigerdesign konnte nicht entfernt werden.';

  @override
  String get settingsCursorAllowApplications =>
      'Apps dürfen eigene Mauszeiger zeigen';

  @override
  String get settingsCursorAllowApplicationsDescription =>
      'Wayland- und X11-Apps können eigene Zeiger mitbringen. Ausgeschaltet gilt immer das in Denial gewählte Zeigerdesign.';

  @override
  String get settingsDashboardOverlayDescription =>
      'Position des Dashboards festlegen.';

  @override
  String get settingsDashboardOverlayTitle => 'Dashboard';

  @override
  String get settingsDisconnect => 'Trennen';

  @override
  String get settingsApplying => 'Wird übernommen …';

  @override
  String get settingsApplyDisplayConfiguration => 'Übernehmen';

  @override
  String get settingsDisplayApplyPersistentHint =>
      'Beim Behalten werden diese Sitzung und outputs.conf aktualisiert.';

  @override
  String get settingsDisplayApplySessionHint =>
      'Beim Behalten gelten die Änderungen für diese Sitzung.';

  @override
  String get settingsDisplayConfirmationTitle =>
      'Diese Einstellungen behalten?';

  @override
  String settingsDisplayConfirmationMessage(int seconds) {
    return 'Die vorherigen Bildschirmeinstellungen werden in $seconds s automatisch wiederhergestellt.';
  }

  @override
  String get settingsDisplayKeepChanges => 'Behalten';

  @override
  String get settingsDisplayRevertNow => 'Rückgängig';

  @override
  String get settingsDisplayArrangementSemantics =>
      'Editor für die Monitoranordnung';

  @override
  String get settingsDisplayCanvasPanHint =>
      'Freie Fläche ziehen, um die Ansicht zu verschieben. Mit dem Mausrad zoomen.';

  @override
  String get settingsDisplayCanvasPanSemantics =>
      'Verschiebbare Monitoransicht';

  @override
  String get settingsDisplayArrangementTitle => 'Monitorkonfiguration';

  @override
  String get settingsDisplayEnabled => 'Bildschirm verwenden';

  @override
  String get settingsDisplayEnabledDescription =>
      'Diesen Monitor in den Desktop einbeziehen. Mindestens ein Bildschirm muss eingeschaltet bleiben.';

  @override
  String get settingsDisplayBrightnessDescription =>
      'Helligkeit des Hauptbildschirms anpassen.';

  @override
  String get settingsDisplayBrightnessTitle => 'Helligkeit';

  @override
  String settingsDisplayDetails(
    int width,
    int height,
    String refreshRate,
    String scale,
  ) {
    return '$width × $height · $refreshRate Hz · $scale×';
  }

  @override
  String get settingsDisplayInformationUnavailable =>
      'Bildschirminformationen sind nicht verfügbar.';

  @override
  String get settingsDisplaysDescription =>
      'Angeschlossene Bildschirme ansehen und Helligkeit regeln.';

  @override
  String get settingsDisplaysSection => 'Bildschirm & Video';

  @override
  String get settingsDisplaysTitle => 'Bildschirme und Video.';

  @override
  String settingsDisplayPosition(int x, int y) {
    return 'Position $x, $y';
  }

  @override
  String get settingsDisplayPrimary => 'Hauptbildschirm';

  @override
  String get settingsDisplayPrimaryAutomatic =>
      'Automatisch (höchste Bildwiederholrate)';

  @override
  String get settingsDisplayPrimaryHint =>
      'Die Oberfläche öffnet sich auf dem Hauptbildschirm. „Automatisch“ nimmt den eingeschalteten Bildschirm mit der höchsten Bildwiederholrate.';

  @override
  String get settingsDisplayRefreshRate => 'Bildwiederholrate';

  @override
  String get settingsDisplayResolution => 'Auflösung';

  @override
  String get settingsDisplayRotation => 'Drehung';

  @override
  String get settingsDisplayRotationNormal => 'Querformat';

  @override
  String get settingsDisplayRotation90 => '90° nach links';

  @override
  String get settingsDisplayRotation180 => 'Kopfüber';

  @override
  String get settingsDisplayRotation270 => '90° nach rechts';

  @override
  String get settingsDisplayScrollingLayoutAxis => 'Achse des Scroll-Layouts';

  @override
  String get settingsDisplayScrollingLayoutAxisDescription =>
      'Festlegen, wie Fenster im Scroll-Layout auf diesem Bildschirm angeordnet werden.';

  @override
  String get settingsDisplayScrollingLayoutAxisAuto =>
      'Automatisch (folgt der Drehung)';

  @override
  String get settingsDisplayScrollingLayoutAxisHorizontal => 'Horizontal';

  @override
  String get settingsDisplayScrollingLayoutAxisVertical => 'Vertikal';

  @override
  String get settingsDisplayScale => 'Skalierung';

  @override
  String get settingsDisplayScaleInvalid =>
      'Einen Wert von 50 bis 600 eingeben.';

  @override
  String get settingsDisplayScalePreset => 'Vorgaben';

  @override
  String get settingsDisplayScaleRange =>
      '50–600 % eingeben. Werte werden auf die nächste unterstützte Skalierung gerundet. Unter 100 % kann das Bild weicher wirken.';

  @override
  String get settingsDisplayVariableRefreshRate =>
      'Variable Bildwiederholrate (VRR)';

  @override
  String get settingsDisplayVariableRefreshRateDescription =>
      'Bildwiederholrate des Monitors an die dargestellten Inhalte anpassen.';

  @override
  String get settingsDisplayZoomFit => 'Alle Monitore einpassen';

  @override
  String get settingsDisplayZoomIn => 'Vergrößern';

  @override
  String settingsDisplayZoomLevel(int percent) {
    return 'Zoom der Ansicht $percent %';
  }

  @override
  String get settingsDisplayZoomOut => 'Verkleinern';

  @override
  String get settingsLoadingDisplays => 'Monitorkonfiguration wird geladen …';

  @override
  String get settingsMonitorDragHint =>
      'Zum Anordnen ziehen oder mit den Pfeiltasten verschieben.';

  @override
  String settingsMonitorSemantics(String name) {
    return 'Monitor $name';
  }

  @override
  String get settingsEdgeDistance => 'Randabstand';

  @override
  String get settingsFocusedWindows => 'Aktive Fenster';

  @override
  String get settingsFontCatalogLoading => 'Schriften werden gesucht …';

  @override
  String get settingsFontDescription =>
      'Systemstandard oder eine installierte Schrift für die Denial-Oberfläche verwenden.';

  @override
  String get settingsFontFamily => 'Schriftart';

  @override
  String get settingsFontSystemDefault => 'Systemstandard';

  @override
  String get settingsFocusedWindowBorder =>
      'Rand des aktiven Fensters hervorheben';

  @override
  String get settingsFocusedWindowBorderDescription =>
      'Ausgeschaltet haben aktive und inaktive Fenster dieselbe Randfarbe.';

  @override
  String get settingsHeaderContext => 'DENIAL / SYSTEM';

  @override
  String get settingsHeaderLogoSemanticsLabel => 'Denial';

  @override
  String get settingsHeight => 'Höhe';

  @override
  String get settingsHoverTrigger => 'Am Bildschirmrand öffnen';

  @override
  String get settingsHoverTriggerDescription =>
      'Dieses Panel einblenden, wenn der Zeiger seinen Bildschirmrand erreicht.';

  @override
  String get settingsHudOverlayDescription =>
      'Position der Lautstärke- und Helligkeitsanzeige festlegen.';

  @override
  String get settingsHudOverlayTitle => 'Pegelanzeige';

  @override
  String get settingsDisplayOffTimeout => 'Bildschirme ausschalten nach';

  @override
  String get settingsIdleInhibitDescription =>
      'App-Aktivität wie Videowiedergabe kann diese Zeiten vorübergehend anhalten.';

  @override
  String get settingsIdleInhibitSemantics =>
      'Apps dürfen Aktionen bei Inaktivität anhalten';

  @override
  String get settingsInactivityTimeout => 'Zeit bis zur Inaktivität';

  @override
  String get settingsLockTimeout => 'Sperren nach';

  @override
  String get settingsLauncherOverlayDescription =>
      'Position der App-Übersicht festlegen.';

  @override
  String get settingsLauncherOverlayTitle => 'Apps';

  @override
  String get settingsLanguageDescription =>
      '„Systemstandard“ folgt der Sprache deines Desktops. Änderungen gelten sofort.';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageInterfaceTitle => 'Sprache der Oberfläche';

  @override
  String get settingsLanguageSection => 'Sprache';

  @override
  String get settingsLanguageSelectorSemantics =>
      'Sprache der Denial-Oberfläche';

  @override
  String get settingsLanguageGerman => 'Deutsch';

  @override
  String get settingsLanguageSimplifiedChinese => '简体中文';

  @override
  String get settingsLanguageSystemDefault => 'Systemstandard';

  @override
  String get settingsLanguageTitle => 'Wähle die Sprache für Denial.';

  @override
  String get settingsKeyboardSection => 'Eingabe';

  @override
  String get settingsKeyboardTitle =>
      'Die physische Tastatur für Flutter, Wayland und Xwayland einrichten.';

  @override
  String get settingsKeyboardLayoutsTitle => 'Layouts und Varianten';

  @override
  String get settingsKeyboardLayoutsDescription =>
      'Layouts in der Reihenfolge des Wechsels eingeben. Eine Variante folgt nach einem Doppelpunkt, zum Beispiel us, de:nodeadkeys.';

  @override
  String get settingsKeyboardLayoutsLabel => 'Layouts';

  @override
  String get settingsKeyboardLayoutsHint => 'us, de:nodeadkeys';

  @override
  String get settingsKeyboardOptionsLabel => 'XKB-Optionen';

  @override
  String get settingsKeyboardOptionsHint => 'compose:menu, caps:escape';

  @override
  String get settingsKeyboardOptionsDescription =>
      'Kommagetrennte Optionen für Compose-Taste, Tastenkürzel zum Gruppenwechsel, Belegung der Feststelltaste und anderes XKB-Verhalten.';

  @override
  String get settingsKeyboardRepeatTitle => 'Tastenwiederholung';

  @override
  String get settingsKeyboardRepeatDelay => 'Verzögerung';

  @override
  String get settingsKeyboardRepeatRate => 'Tempo';

  @override
  String get settingsKeyboardSwitchingTitle => 'Layoutwechsel';

  @override
  String get settingsKeyboardActiveLayout => 'Aktives Layout';

  @override
  String get settingsKeyboardSwitchingShortcut =>
      'Super+Leertaste wählt das nächste Layout, zusammen mit Umschalt das vorherige.';

  @override
  String get settingsKeyboardApply => 'Einstellungen übernehmen';

  @override
  String get settingsKeyboardApplying => 'Wird übernommen …';

  @override
  String get settingsKeyboardLoading =>
      'Tastaturkonfiguration des Compositors wird gelesen …';

  @override
  String get settingsKeyboardInvalidLayouts =>
      'Mindestens ein gültiges XKB-Layout eingeben.';

  @override
  String get settingsTouchpadSection => 'Eingabe';

  @override
  String get settingsTouchpadTitle =>
      'Verhalten von Maus und Touchpad anpassen.';

  @override
  String get settingsTouchpadTapToClick => 'Tippen zum Klicken';

  @override
  String get settingsTouchpadTapToClickDescription =>
      'Tippen auf das Touchpad löst die primäre Maustaste aus.';

  @override
  String get settingsTouchpadNaturalScroll => 'Zwei-Finger-Scrollen umkehren';

  @override
  String get settingsTouchpadNaturalScrollDescription =>
      'Inhalte bewegen sich in dieselbe Richtung wie deine Finger.';

  @override
  String get settingsTouchpadScrollSpeed => 'Finger-Scrolltempo';

  @override
  String get settingsTouchpadScrollingLayoutSwipeSpeed =>
      'Wischtempo im Scroll-Layout';

  @override
  String get settingsMousePointerSpeed => 'Mauszeigertempo';

  @override
  String get settingsMouseAcceleration => 'Mausbeschleunigung';

  @override
  String get settingsMouseAccelerationDescription =>
      'Schnellere Bewegungen tragen den Zeiger weiter. Ausgeschaltet folgt er genau deiner Hand.';

  @override
  String get settingsShortcutsSection => 'Tastenkürzel';

  @override
  String get settingsShortcutsTitle =>
      'Festlegen, was Denial bei einem Tastenkürzel tut.';

  @override
  String settingsShortcutsConfigured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tastenkürzel',
      one: '1 Tastenkürzel',
      zero: 'Keine Tastenkürzel',
    );
    return '$_temp0';
  }

  @override
  String get settingsShortcutsAdd => 'Hinzufügen';

  @override
  String get settingsShortcutsLoading =>
      'Tastenkürzel werden vom Compositor gelesen …';

  @override
  String get settingsShortcutsUnavailable =>
      'Die Tastenkürzel-Konfiguration des Compositors ist nicht verfügbar.';

  @override
  String get settingsShortcutsRetry => 'Wiederholen';

  @override
  String get settingsShortcutsEmpty =>
      'Keine Tastenkürzel eingerichtet. Füge eines hinzu, um eine Aktion schneller zu erreichen.';

  @override
  String settingsShortcutsRowSemantics(String shortcut, String action) {
    return '$shortcut, $action';
  }

  @override
  String settingsShortcutsDeleteTooltip(String shortcut) {
    return '$shortcut löschen';
  }

  @override
  String get settingsShortcutEditorAddTitle => 'Tastenkürzel hinzufügen';

  @override
  String get settingsShortcutEditorEditTitle => 'Tastenkürzel bearbeiten';

  @override
  String get settingsShortcutEditorDescription =>
      'Tastenkürzel eingeben und wählen, was es ausführt. Der Compositor prüft es vor dem Speichern.';

  @override
  String get settingsShortcutEditorShortcutLabel => 'Tastenkürzel';

  @override
  String get settingsShortcutEditorShortcutHint => 'Super+K';

  @override
  String get settingsShortcutEditorShortcutExample =>
      'Beispiele: Super+K · Ctrl+Alt+Backspace · ThreeFingerSwipeLeft';

  @override
  String get settingsShortcutEditorSupportedInputs => 'Mögliche Eingaben';

  @override
  String get settingsShortcutEditorTargetLabel => 'Führt aus';

  @override
  String get settingsShortcutEditorTargetAction => 'Denial-Aktion';

  @override
  String get settingsShortcutEditorTargetApplication => 'App';

  @override
  String get settingsShortcutEditorTargetProgram => 'Programm';

  @override
  String get settingsShortcutEditorTargetShell => 'Shell-Befehl';

  @override
  String get settingsShortcutEditorProgramDescription =>
      'Ein Programm direkt ohne Shell ausführen. Jedes Argument wird genau wie eingegeben übergeben.';

  @override
  String get settingsShortcutEditorProgramLabel => 'Programm';

  @override
  String get settingsShortcutEditorProgramHint => 'foot';

  @override
  String get settingsShortcutEditorArgumentsLabel => 'Argumente';

  @override
  String get settingsShortcutEditorAddArgument => 'Neues Argument';

  @override
  String get settingsShortcutEditorNoArguments => 'Keine Argumente';

  @override
  String settingsShortcutEditorArgumentLabel(int index) {
    return 'Argument $index';
  }

  @override
  String get settingsShortcutEditorArgumentHint => '--option';

  @override
  String settingsShortcutEditorRemoveArgument(int index) {
    return 'Argument $index entfernen';
  }

  @override
  String get settingsShortcutEditorShellDescription =>
      'Einen Befehl über sh -c ausführen. Shell-Variablen, Pipes, Umleitungen und Befehlsketten werden unterstützt.';

  @override
  String get settingsShortcutEditorShellCommandLabel => 'Shell-Befehl';

  @override
  String get settingsShortcutEditorShellCommandHint =>
      'grim -g \"\$(slurp)\" ~/Pictures/capture.png';

  @override
  String get settingsShortcutEditorChooseAction => 'Aktion wählen';

  @override
  String get settingsShortcutEditorChooseApplication => 'App wählen';

  @override
  String settingsShortcutApplicationTarget(String desktopFileId) {
    return 'App · $desktopFileId';
  }

  @override
  String get settingsShortcutEditorValidating =>
      'Prüfung durch den Compositor …';

  @override
  String settingsShortcutEditorValid(String shortcut) {
    return 'Erkannt als $shortcut';
  }

  @override
  String settingsShortcutEditorConflict(String shortcut, String action) {
    return '$shortcut ist bereits belegt: $action.';
  }

  @override
  String get settingsShortcutEditorSearch => 'Suchen';

  @override
  String get settingsShortcutEditorNoResults => 'Keine passenden Einträge.';

  @override
  String get settingsShortcutEditorBack => 'Zurück zum Tastenkürzel-Editor';

  @override
  String get settingsShortcutEditorDone => 'Fertig';

  @override
  String get settingsShortcutEditorCancel => 'Abbrechen';

  @override
  String get settingsShortcutEditorSave => 'Speichern';

  @override
  String get settingsShortcutEditorSaving => 'Wird gespeichert …';

  @override
  String get settingsShortcutEditorDelete => 'Löschen';

  @override
  String get settingsShortcutGestureThreeFingerSwipeUp =>
      '3 Finger nach oben wischen';

  @override
  String get settingsShortcutGestureThreeFingerSwipeLeft =>
      '3 Finger nach links wischen';

  @override
  String get settingsShortcutGestureThreeFingerSwipeRight =>
      '3 Finger nach rechts wischen';

  @override
  String get settingsShortcutGestureFourFingerSwipeLeft =>
      '4 Finger nach links wischen';

  @override
  String get settingsShortcutGestureFourFingerSwipeRight =>
      '4 Finger nach rechts wischen';

  @override
  String get settingsShortcutGestureFourFingerSwipeUp =>
      '4 Finger nach oben wischen';

  @override
  String get settingsShortcutGestureFourFingerSwipeDown =>
      '4 Finger nach unten wischen';

  @override
  String get settingsShortcutInputCategoryModifier => 'Zusatztasten';

  @override
  String get settingsShortcutInputCategoryNavigation => 'Navigation';

  @override
  String get settingsShortcutInputCategoryEditing => 'Bearbeiten';

  @override
  String get settingsShortcutInputCategoryPunctuation => 'Satzzeichen';

  @override
  String get settingsShortcutInputCategoryFunction => 'Funktion';

  @override
  String get settingsShortcutInputCategoryMedia => 'Medien';

  @override
  String get settingsShortcutInputCategoryHardware => 'Hardware';

  @override
  String get settingsShortcutInputCategorySpecial => 'Spezial';

  @override
  String get settingsShortcutInputCategoryGesture => 'Geste';

  @override
  String get settingsShortcutActionShutdown => 'Denial beenden';

  @override
  String get settingsShortcutActionOpenApplications => 'App-Übersicht öffnen';

  @override
  String get settingsShortcutActionOpenDashboard => 'Dashboard öffnen';

  @override
  String get settingsShortcutActionOpenSettings => 'Einstellungen öffnen';

  @override
  String get settingsShortcutActionOpenOverview => 'Übersicht öffnen';

  @override
  String get settingsShortcutActionToggleVerticalMaximize =>
      'Vertikal maximieren';

  @override
  String get settingsShortcutActionWindowSwitcher => 'Fenster wechseln';

  @override
  String get settingsShortcutActionOpenClipboard => 'Zwischenablage öffnen';

  @override
  String get settingsShortcutActionCaptureRegion => 'Bereich aufnehmen';

  @override
  String get settingsShortcutActionCloseWindow => 'Fenster schließen';

  @override
  String get settingsShortcutActionMinimizeWindow => 'Fenster minimieren';

  @override
  String get settingsShortcutActionMinimizeAllWindows =>
      'Alle Fenster minimieren';

  @override
  String get settingsShortcutActionToggleMaximize => 'Maximieren ein/aus';

  @override
  String get settingsShortcutActionToggleFullscreen => 'Vollbild ein/aus';

  @override
  String get settingsShortcutActionToggleWindowAlwaysOnTop =>
      'Immer im Vordergrund ein/aus';

  @override
  String get settingsShortcutActionReleasePointer => 'Zeiger freigeben';

  @override
  String get settingsShortcutActionLockScreen => 'Bildschirm sperren';

  @override
  String get settingsShortcutActionVolumeUp => 'Lautstärke erhöhen';

  @override
  String get settingsShortcutActionVolumeDown => 'Lautstärke verringern';

  @override
  String get settingsShortcutActionVolumeMute => 'Ton ein/aus';

  @override
  String get settingsShortcutActionBrightnessUp => 'Helligkeit erhöhen';

  @override
  String get settingsShortcutActionBrightnessDown => 'Helligkeit verringern';

  @override
  String get settingsShortcutActionNextKeyboardLayout =>
      'Nächstes Tastaturlayout';

  @override
  String get settingsShortcutActionPreviousKeyboardLayout =>
      'Vorheriges Tastaturlayout';

  @override
  String get settingsShortcutActionFocusLeft => 'Fokus auf Fenster links';

  @override
  String get settingsShortcutActionFocusRight => 'Fokus auf Fenster rechts';

  @override
  String get settingsShortcutActionFocusUp => 'Fokus auf Fenster oben';

  @override
  String get settingsShortcutActionFocusDown => 'Fokus auf Fenster unten';

  @override
  String get settingsShortcutActionSwapLeft => 'Fenster nach links tauschen';

  @override
  String get settingsShortcutActionSwapRight => 'Fenster nach rechts tauschen';

  @override
  String get settingsShortcutActionSwapUp => 'Fenster nach oben tauschen';

  @override
  String get settingsShortcutActionSwapDown => 'Fenster nach unten tauschen';

  @override
  String get settingsShortcutActionPreviousWorkspace =>
      'Vorherige Arbeitsfläche';

  @override
  String get settingsShortcutActionNextWorkspace => 'Nächste Arbeitsfläche';

  @override
  String get settingsShortcutActionMoveToPreviousWorkspace =>
      'Fenster auf vorherige Arbeitsfläche verschieben';

  @override
  String get settingsShortcutActionMoveToNextWorkspace =>
      'Fenster auf nächste Arbeitsfläche verschieben';

  @override
  String settingsShortcutActionSwitchWorkspace(int workspace) {
    return 'Zu Arbeitsfläche $workspace wechseln';
  }

  @override
  String settingsShortcutActionMoveToWorkspace(int workspace) {
    return 'Fenster auf Arbeitsfläche $workspace verschieben';
  }

  @override
  String get settingsLayoutDescription =>
      'Abstände um normale und maximierte Fenster festlegen.';

  @override
  String get settingsLayoutSection => 'Desktop-Layout';

  @override
  String get settingsLayoutTitle => 'Gib jedem Fenster Raum zum Atmen.';

  @override
  String get settingsWindowLayoutDescription =>
      'Beim Stapeln dürfen sich Fenster überlappen. Kacheln teilt den Desktop dynamisch auf. Scrollen folgt dem Fokus entlang eines Streifens; dessen Achse wird je Bildschirm eingestellt und folgt standardmäßig der Drehung.';

  @override
  String get settingsWindowLayoutDwindle => 'Kacheln';

  @override
  String get settingsWindowLayoutStacking => 'Stapeln';

  @override
  String get settingsWindowLayoutScrolling => 'Scrollen';

  @override
  String get settingsWindowLayoutTitle => 'Fensterlayout';

  @override
  String get settingsScrollingLayoutWheelTitle => 'Super + Mausrad';

  @override
  String get settingsScrollingLayoutWheelDescription =>
      'Halte Super gedrückt und drehe das Mausrad, um den Fensterstreifen zu scrollen.';

  @override
  String get settingsScrollingLayoutWheelSpeed => 'Mausradtempo';

  @override
  String get settingsScrollingLayoutWheelUpDirection => 'Rad nach oben scrollt';

  @override
  String get settingsScrollingLayoutWheelUpLeft => 'Links';

  @override
  String get settingsScrollingLayoutWheelUpRight => 'Rechts';

  @override
  String get settingsWorkspacesTitle => 'Arbeitsflächen';

  @override
  String get settingsWorkspacesEnable => 'Arbeitsflächen einschalten';

  @override
  String get settingsWorkspacesDescription =>
      'Jeder Bildschirm wechselt seine Arbeitsflächen unabhängig. Minimierte Fenster bleiben auf allen Arbeitsflächen ihres Bildschirms erreichbar.';

  @override
  String get settingsWorkspaceCount => 'Anzahl Arbeitsflächen';

  @override
  String get settingsWorkspaceSwitchingOrientation => 'Wechselrichtung';

  @override
  String get settingsWorkspaceSwitchingHorizontal => 'Horizontal';

  @override
  String get settingsWorkspaceSwitchingVertical => 'Vertikal';

  @override
  String workspaceLabel(int workspace) {
    return 'Arbeitsfläche $workspace';
  }

  @override
  String get workspaceActive => 'aktiv';

  @override
  String get workspaceOccupied => 'belegt';

  @override
  String get workspaceEmpty => 'leer';

  @override
  String get settingsLiveBadge => 'LIVE';

  @override
  String get settingsLiveChangesSemanticsLabel =>
      'Änderungen werden sofort angewendet';

  @override
  String get settingsLoadingAudio => 'App-Ton wird geladen …';

  @override
  String get settingsLockBackdropDescription =>
      'Abdunklung und Unschärfe des Hintergrundbilds bei gesperrtem Bildschirm einstellen.';

  @override
  String get settingsLockBackdropTitle => 'Hintergrund';

  @override
  String get settingsLockInformationDescription =>
      'Wähle, welche Angaben vor der Anmeldung sichtbar bleiben.';

  @override
  String get settingsLockInformationTitle => 'Desktop-Status';

  @override
  String get settingsLockMotionDescription =>
      'Den Desktop-Sperrbildschirm beim Erscheinen animieren.';

  @override
  String get settingsLockMotionTitle => 'Sperrbildschirm-Animation';

  @override
  String get settingsLockPreviewDate => 'Donnerstag, 23. Juli';

  @override
  String get settingsLockPreviewSemantics => 'Sperrbildschirm-Vorschau';

  @override
  String get settingsLockPreviewStatus => 'CPU 18 % · GPU 12 % · 52 °C';

  @override
  String get settingsLockPreviewTime => '22:41';

  @override
  String get settingsLockScreenDescription =>
      'Auf dem Hauptbildschirm meldest du dich an, weitere Bildschirme bleiben ruhig und zeigen nur Informationen.';

  @override
  String get settingsLockScreenSection => 'Sperrbildschirm';

  @override
  String get settingsLockScreenTitle =>
      'Ein Sperrbildschirm für den Desktop, kein aufgeblasenes Handy.';

  @override
  String get settingsMasterOutputDescription =>
      'Die aktuelle Ausgabelautstärke des Desktops einstellen.';

  @override
  String get settingsMasterOutputTitle => 'Gesamtausgabe';

  @override
  String get settingsMaximizedSpacingDescription =>
      'Einen schmalen Rand um maximierte Fenster lassen.';

  @override
  String get settingsMaximizedSpacingTitle => 'Abstand bei Maximierung';

  @override
  String get settingsDeveloperAutoReloadDescription =>
      'Denial überwacht den Arbeitsbereich und lädt erfolgreiche Änderungen am Quellcode neu. Verfügbar, wenn die native Werkzeugbrücke installiert ist.';

  @override
  String get settingsDeveloperAutoReloadTitle =>
      'Bei Dateiänderungen neu laden';

  @override
  String get settingsDeveloperBuildOptimized => 'Optimiert bauen & aktivieren';

  @override
  String get settingsDeveloperBuildRecoveryDescription =>
      'Aus dem aktuellen Arbeitsbereich eine optimierte Shell bauen oder zu einer funktionierenden Oberfläche zurückkehren, ohne die Wayland-Sitzung neu zu starten.';

  @override
  String get settingsDeveloperBuildRecoveryTitle => 'Build & Wiederherstellung';

  @override
  String get settingsDeveloperDescription =>
      'Bearbeite den kompletten Flutter-Desktop, lade ihn live neu und mache daraus einen optimierten Build.';

  @override
  String get settingsDeveloperDiagnosticsTitle => 'Verbindung & Diagnose';

  @override
  String get settingsDeveloperEditorAttachDescription =>
      'Öffne den Arbeitsbereich der Flutter-Shell in VSCodium, wähle unter „Run and Debug“ den Eintrag „Attach to Denial live UI“ und speichere geänderte Dart-Dateien, um den Desktop neu zu laden. Änderungen am nativen Compositor erfordern einen normalen Neubau.';

  @override
  String get settingsDeveloperEnableDescription =>
      'Den gewählten Arbeitsbereich mit dem Dart-VM-Dienst für VSCodium und die Flutter-Werkzeuge ausführen.';

  @override
  String get settingsDeveloperEnableTitle => 'Live-Entwicklung einschalten';

  @override
  String get settingsDeveloperGeneration => 'Generation';

  @override
  String get settingsDeveloperHotReload => 'Hot Reload';

  @override
  String get settingsDeveloperHotRestart => 'Hot Restart';

  @override
  String get settingsDeveloperLiveControlsTitle => 'Live-Sitzung';

  @override
  String get settingsDeveloperModeCustom => 'Optimiert (eigen)';

  @override
  String get settingsDeveloperModeLive => 'Live-Entwicklung';

  @override
  String get settingsDeveloperModeOfficial => 'Optimiert (offiziell)';

  @override
  String get settingsDeveloperModeUnavailable => 'Wird verbunden';

  @override
  String get settingsDeveloperNoDiagnostics => 'Keine Diagnosemeldungen.';

  @override
  String get settingsDeveloperPerformanceWarning =>
      'Die Live-Entwicklung nutzt eine JIT-Flutter-Engine mit Debug-Prüfungen. Bildausgabe und Spieleleistung sind schlechter, bis du zu einem optimierten Build zurückkehrst.';

  @override
  String get settingsDeveloperRefreshStatus => 'Status aktualisieren';

  @override
  String get settingsDeveloperRestoreOfficial => 'Offizielle Oberfläche laden';

  @override
  String get settingsDeveloperRevertLastWorking => 'Letzte lauffähige laden';

  @override
  String get settingsDeveloperRuntimeTitle => 'Flutter-Shell-Laufzeit';

  @override
  String get settingsDeveloperSection => 'Entwicklung';

  @override
  String get settingsDeveloperSetupAction => 'Bearbeitbare Oberfläche anlegen';

  @override
  String get settingsDeveloperSetupDescription =>
      'Den zur Version passenden Denial-Quellcode von GitHub nach ~/DenialUI klonen, mit der festgelegten Toolchain vorbereiten und die Live-Entwicklung starten.';

  @override
  String get settingsDeveloperSetupRunning =>
      'Die bearbeitbare Oberfläche wird vorbereitet. Die Shell wechselt automatisch, sobald sie bereit ist …';

  @override
  String get settingsDeveloperSetupUnavailable =>
      'Installiere denial-ui-development, um die automatische Einrichtung zu nutzen.';

  @override
  String get settingsDeveloperUseWorkspace => 'Arbeitsbereich verwenden';

  @override
  String get settingsDeveloperVmServiceTitle => 'Dart-VM-Dienst';

  @override
  String get settingsDeveloperWaitingForStatus =>
      'Warten auf den nativen Laufzeitstatus …';

  @override
  String get settingsDeveloperWorkspaceDescription =>
      'Wähle ein Flutter-Projekt mit pubspec.yaml und lib/main.dart. Änderungen am Quellcode können jeden Teil der Shell-Oberfläche ersetzen, der kein neues natives Protokoll braucht.';

  @override
  String get settingsDeveloperWorkspaceFieldLabel =>
      'Arbeitsbereich mit Flutter-Quellcode';

  @override
  String get settingsDeveloperWorkspaceHint => '/home/name/DenialUI/dart_shell';

  @override
  String get settingsDeveloperWorkspaceNotReady => 'Einrichtung nötig';

  @override
  String get settingsDeveloperWorkspaceReady => 'Bereit';

  @override
  String get settingsDeveloperWorkspaceTitle => 'Quellcode-Arbeitsbereich';

  @override
  String get settingsEnvironmentAdd => 'Hinzufügen';

  @override
  String get settingsEnvironmentAddedStatus => 'Für gestartete Apps gesetzt';

  @override
  String get settingsEnvironmentAddModeDescription =>
      'Setzt genau diesen Wert, wenn Denial eine App startet. Ein leerer Wert bleibt als leere Zeichenkette erhalten.';

  @override
  String get settingsEnvironmentAllApplications => 'Alle Apps';

  @override
  String get settingsEnvironmentAllApplicationsDescription =>
      'Standardumgebung beim Start';

  @override
  String settingsEnvironmentApplicationInherited(int count) {
    return 'Geerbte allgemeine Regeln: $count';
  }

  @override
  String get settingsEnvironmentApplicationSearchHint =>
      'Apps oder Desktop-IDs suchen';

  @override
  String get settingsEnvironmentApplicationsTitle => 'Apps';

  @override
  String get settingsEnvironmentApplicationsUnavailable =>
      'Installierte Apps konnten nicht geladen werden.';

  @override
  String get settingsEnvironmentBackToApplications => 'Zurück zu den Apps';

  @override
  String get settingsEnvironmentCancel => 'Abbrechen';

  @override
  String get settingsEnvironmentClearScope => 'Leeren';

  @override
  String settingsEnvironmentDeleteVariable(String variable) {
    return '$variable löschen';
  }

  @override
  String settingsEnvironmentEditVariable(String variable) {
    return '$variable bearbeiten';
  }

  @override
  String get settingsEnvironmentEditorDescription =>
      'Lege einen Wert fest, lass ihn leer, um eine leere Zeichenkette zu übergeben, oder wähle „Entfernen“, um die Variable nicht an die App weiterzugeben.';

  @override
  String settingsEnvironmentEditorEditTitle(String variable) {
    return '$variable bearbeiten';
  }

  @override
  String get settingsEnvironmentEditorTitle => 'Regel hinzufügen';

  @override
  String get settingsEnvironmentEmptyDescription =>
      'Füge oben eine Variable hinzu, um die Umgebung künftig gestarteter Apps zu ändern.';

  @override
  String get settingsEnvironmentEmptyTitle => 'Keine Regeln';

  @override
  String get settingsEnvironmentEmptyValue => 'Leere Zeichenkette';

  @override
  String get settingsEnvironmentHiddenStatus =>
      'Für gestartete Apps ausgeblendet';

  @override
  String get settingsEnvironmentHide => 'Ausblenden';

  @override
  String get settingsEnvironmentHideModeDescription =>
      'Entfernt eine geerbte Variable unmittelbar vor dem exec-Aufruf. Die App verhält sich, als wäre der Name nie exportiert worden.';

  @override
  String get settingsEnvironmentNameDuplicate =>
      'Für diese Variable gibt es schon eine Regel.';

  @override
  String get settingsEnvironmentNameHint => 'z. B. MOZ_ENABLE_WAYLAND';

  @override
  String get settingsEnvironmentNameInvalid =>
      'Nur Buchstaben, Ziffern und Unterstriche verwenden, am Anfang keine Ziffer.';

  @override
  String get settingsEnvironmentNameLabel => 'Variablenname';

  @override
  String get settingsEnvironmentNameRequired => 'Gib einen Variablennamen ein.';

  @override
  String get settingsEnvironmentOverridesDefault =>
      'Ersetzt die Regel für alle Apps';

  @override
  String get settingsEnvironmentModeAdd => 'Variable setzen';

  @override
  String get settingsEnvironmentModeHide => 'Variable ausblenden';

  @override
  String get settingsEnvironmentRemoveDescription =>
      'Denial entfernt diese geerbte Variable vor dem Start der App.';

  @override
  String get settingsEnvironmentRemoveLabel => 'Aus gestarteten Apps entfernen';

  @override
  String get settingsEnvironmentRemovedValue => 'Aus der App-Umgebung entfernt';

  @override
  String get settingsEnvironmentScopeDescription =>
      'Diese Regeln gelten nur für Apps und Tastenkürzel-Befehle, die Denial startet. Sie wirken ab dem nächsten Start, nicht auf XDG-Autostart-Einträge, systemd-Dienste, D-Bus-Dienste oder Denial selbst.';

  @override
  String get settingsEnvironmentScopeTitle => 'Geltungsbereich';

  @override
  String get settingsEnvironmentSection => 'Apps';

  @override
  String get settingsEnvironmentTitle =>
      'Passe die Umgebung der Apps an, die Denial startet.';

  @override
  String get settingsEnvironmentUpdate => 'Variable ändern';

  @override
  String get settingsEnvironmentUnavailableApplication =>
      'Nicht verfügbare App';

  @override
  String get settingsEnvironmentValueHint => 'z. B. 1';

  @override
  String get settingsEnvironmentValueLabel => 'Wert';

  @override
  String get settingsEnvironmentValueNul =>
      'Werte dürfen kein NUL-Zeichen enthalten.';

  @override
  String get settingsEnvironmentValueTooLong => 'Der Wert ist zu lang.';

  @override
  String settingsEnvironmentVariablesStatus(int count) {
    return '$count eingerichtet';
  }

  @override
  String get settingsEnvironmentVariablesTitle => 'Eingerichtete Regeln';

  @override
  String settingsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get settingsNavigationAbout => 'Info';

  @override
  String get settingsNavigationAnimations => 'Animationen';

  @override
  String get settingsNavigationAppearance => 'Darstellung';

  @override
  String get settingsNavigationAudio => 'Audio';

  @override
  String get settingsNavigationBluetooth => 'Bluetooth';

  @override
  String get settingsNavigationDesktopLayout => 'Desktop-Layout';

  @override
  String get settingsNavigationDeveloper => 'Entwicklung';

  @override
  String get settingsNavigationEnvironment => 'App-Umgebung';

  @override
  String get settingsNavigationDisplays => 'Bildschirm & Video';

  @override
  String get settingsNavigationLanguage => 'Sprache';

  @override
  String get settingsNavigationKeyboard => 'Tastatur';

  @override
  String get settingsNavigationTouchpad => 'Maus & Touchpad';

  @override
  String get settingsNavigationShortcuts => 'Tastenkürzel';

  @override
  String get settingsNavigationLockScreen => 'Sperrbildschirm';

  @override
  String get settingsNavigationNetwork => 'Netzwerk';

  @override
  String get settingsNavigationOverlays => 'Overlays';

  @override
  String get settingsNavigationPower => 'Energie';

  @override
  String get settingsNavigationSection => 'Einstellungen';

  @override
  String get settingsNetworkDescription =>
      'WLAN verwalten und mit Netzwerken in der Nähe verbinden.';

  @override
  String get settingsNetworkSection => 'Netzwerk';

  @override
  String get settingsNetworkStatusCaptivePortal => 'Anmeldung nötig';

  @override
  String get settingsNetworkStatusConnecting => 'Wird verbunden …';

  @override
  String get settingsNetworkStatusDisabled => 'WLAN ist aus';

  @override
  String get settingsNetworkStatusDisconnected => 'Nicht verbunden';

  @override
  String get settingsNetworkStatusLimited => 'Eingeschränkte Verbindung';

  @override
  String get settingsNetworkStatusLocal => 'Nur lokales Netzwerk';

  @override
  String get settingsNetworkStatusOnline => 'Online';

  @override
  String get settingsNetworkStatusUnavailable => 'Netzwerk nicht verfügbar';

  @override
  String get settingsNetworkTitle => 'Netzwerkverbindungen.';

  @override
  String get settingsNetworkUnavailable =>
      'Die Netzwerksteuerung ist nicht verfügbar.';

  @override
  String get settingsNoApplicationAudio => 'Keine App gibt gerade Ton aus.';

  @override
  String get settingsNoBluetoothDevices => 'Keine Bluetooth-Geräte gefunden.';

  @override
  String get settingsNoNetworks => 'Keine Netzwerke gefunden.';

  @override
  String get settingsNotificationOverlayDescription =>
      'Position der Benachrichtigungsbanner festlegen.';

  @override
  String get settingsNotificationOverlayTitle => 'Benachrichtigungen';

  @override
  String get settingsOneHour => '1 Stunde';

  @override
  String get settingsOuterPadding => 'Außenabstand';

  @override
  String get settingsOutputVolume => 'Ausgabelautstärke';

  @override
  String get settingsOverlaysDescription =>
      'Position und Größe von App-Übersicht, Benachrichtigungen und Systemanzeigen festlegen.';

  @override
  String get settingsOverlaysSection => 'Overlays';

  @override
  String get settingsOverlaysTitle => 'Bedienelemente dort, wo sie hingehören.';

  @override
  String get settingsPaired => 'Gekoppelt';

  @override
  String get settingsPanelMotionDescription =>
      'Tempo und Weg der Übergänge von App-Übersicht und Dashboard anpassen.';

  @override
  String get settingsPanelMotionTitle => 'Panel-Animation';

  @override
  String get settingsPanelOpacity => 'Panel-Deckkraft';

  @override
  String get settingsPanelTravel => 'Bewegungsweg';

  @override
  String get settingsPasswordRequired => 'Passwort erforderlich';

  @override
  String settingsPercent(int percent) {
    return '$percent %';
  }

  @override
  String settingsPixels(int pixels) {
    return '$pixels px';
  }

  @override
  String get settingsPowerDescription =>
      'Einstellen, wann sich der Bildschirm ausschaltet und was das verhindert.';

  @override
  String get settingsPowerSection => 'Energie';

  @override
  String get settingsPowerTitle => 'Energieverwaltung, die sich dir anpasst.';

  @override
  String get settingsRefresh => 'Aktualisieren';

  @override
  String get settingsResetPage => 'Seite zurücksetzen';

  @override
  String get settingsScan => 'Suchen';

  @override
  String get settingsScanning => 'Suche läuft …';

  @override
  String get settingsScreenAnchor => 'Bildschirmposition';

  @override
  String get settingsShapeDescription =>
      'Skaliert alle Ecken der Oberfläche und erhält dabei die Abstufung zwischen Fenstern, Panels, Karten und Bedienelementen.';

  @override
  String get settingsShapeTitle => 'Form';

  @override
  String get settingsCornerRoundness => 'Eckenrundung';

  @override
  String get settingsColorSchemeTitle => 'Farbschema';

  @override
  String get settingsColorSchemeDark => 'Dunkel';

  @override
  String get settingsColorSchemeLight => 'Hell';

  @override
  String get settingsColorSchemeNoPreference => 'Keine Vorgabe';

  @override
  String get settingsColorSchemeDescription =>
      'Dasselbe Farbschema für Denial und unterstützte Apps verwenden.';

  @override
  String get settingsColorSchemeNoPreferenceDescription =>
      'Denial behält die dunkle Standarddarstellung, Apps wählen ihr Farbschema selbst.';

  @override
  String get settingsShellAccentChoose => 'Akzentfarbe wählen';

  @override
  String get settingsShellAccentCustom => 'Eigene Farbe';

  @override
  String get settingsShellAccentDescription =>
      'Die Akzentfarbe hebt aktive Fenster, Bedienelemente und aktive Bereiche der Oberfläche hervor.';

  @override
  String get settingsShellAccentTitle => 'Akzentfarbe';

  @override
  String get settingsShellAccentWallpaper => 'Aus Hintergrundbild';

  @override
  String get settingsShowSystemStatus =>
      'Leistungs- und Energiestatus anzeigen';

  @override
  String get settingsShowSystemStatusDescription =>
      'CPU, GPU, Akku und Temperatur auf dem Desktop-Sperrbildschirm anzeigen.';

  @override
  String settingsSignalStrength(int strength) {
    return 'Signal: $strength %';
  }

  @override
  String get settingsStorageLocation =>
      'Speicherort der Einstellungen:\n~/.config/denial/settings.json';

  @override
  String get settingsSystemBarCloneHint =>
      'Jeder ausgewählte Bildschirm bekommt eine eigene Leiste. Sie erstreckt sich nie über mehrere Bildschirme.';

  @override
  String get settingsSystemBarDescription =>
      'Die Leiste an einem beliebigen Rand platzieren und auf jedem ausgewählten Bildschirm unabhängig anzeigen.';

  @override
  String settingsSystemBarDisplayDetails(int width, int height, String scale) {
    return '$width × $height · $scale×';
  }

  @override
  String settingsSystemBarDisplayNotSelectedSemantics(String displayName) {
    return 'Systemleiste wird auf $displayName nicht angezeigt';
  }

  @override
  String settingsSystemBarDisplaySelectedSemantics(String displayName) {
    return 'Systemleiste wird auf $displayName angezeigt';
  }

  @override
  String get settingsSystemBarDisplaysLabel => 'BILDSCHIRME';

  @override
  String settingsSystemBarDisplaysSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bildschirme ausgewählt',
      one: '1 Bildschirm ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get settingsSystemBarEdgeBottom => 'Unten';

  @override
  String get settingsSystemBarEdgeLabel => 'RAND';

  @override
  String get settingsSystemBarEdgeLeft => 'Links';

  @override
  String get settingsSystemBarEdgeRight => 'Rechts';

  @override
  String get settingsSystemBarEdgeTop => 'Oben';

  @override
  String get settingsSystemBarLastDisplayHint =>
      'Wähle erst einen anderen Bildschirm aus, bevor du diesen entfernst.';

  @override
  String get settingsSystemBarMainDisplay => 'HAUPT';

  @override
  String get settingsSystemBarTitle => 'Desktop-Systemleiste';

  @override
  String get settingsSystemBarUnavailable =>
      'Bildschirminformationen sind noch nicht verfügbar.';

  @override
  String get settingsTwoHours => '2 Stunden';

  @override
  String get settingsSuspendTimeout => 'Bereitschaft nach';

  @override
  String get settingsUnfocusedWindows => 'Inaktive Fenster';

  @override
  String get settingsUseSystemWallpaper => 'Hintergrundbild des Systems';

  @override
  String get settingsUseSystemWallpaperDescription =>
      'Der Sperrbildschirm übernimmt Änderungen am Hintergrundbild und die Zuordnung je Bildschirm.';

  @override
  String get settingsWallpaperChoose => 'Ändern';

  @override
  String get settingsWallpaperDescription =>
      'Wähle das Bild hinter der Oberfläche und auf dem Sperrbildschirm.';

  @override
  String get settingsWallpaperPreviewSemantics =>
      'Vorschau des aktuellen Hintergrundbilds';

  @override
  String get settingsWallpaperTitle => 'Hintergrundbild';

  @override
  String get settingsWidth => 'Breite';

  @override
  String get settingsWifiEnabled => 'WLAN verwenden';

  @override
  String get settingsWifiEnabledDescription =>
      'Denial darf nach WLAN-Netzwerken suchen und sich damit verbinden.';

  @override
  String get settingsWifiTitle => 'WLAN';

  @override
  String get settingsWindowCloseEffectDescription =>
      'Wähle die Animation beim Schließen eines Desktop-Fensters.';

  @override
  String get settingsWindowCloseEffectTitle => 'Effekt beim Schließen';

  @override
  String get settingsWindowMinimizationDescription =>
      'Minimierte Fenster als Live-Vorschau auf dem Desktop behalten oder bis zum Wiederherstellen über den Bildschirmrand hinausgleiten lassen.';

  @override
  String get settingsWindowMinimizationDesktop => 'Auf dem Desktop';

  @override
  String get settingsWindowMinimizationOffscreen => 'Außerhalb';

  @override
  String get settingsWindowMinimizationTitle => 'Minimierte Fenster';

  @override
  String get settingsWindowOpacityDescription =>
      'Deckkraft aktiver und inaktiver Fenster einstellen.';

  @override
  String get settingsWindowOpacityTitle => 'Fensterdeckkraft';

  @override
  String shortDate(String weekday, int day, String month) {
    return '$weekday., $day. $month';
  }

  @override
  String statusBarLiveTime(String time) {
    return '$time · LIVE';
  }

  @override
  String get statusUnknown => 'Unbekannt';

  @override
  String get statusWaiting => 'Wartet';

  @override
  String temperatureCelsius(int temperature) {
    return '$temperature °C';
  }

  @override
  String get thermalSensorCpu => 'CPU';

  @override
  String get thermalSensorExp2 => 'EXP2';

  @override
  String get thermalSensorPmic => 'PMIC';

  @override
  String get thermalSensorSvooc => 'SVOOC';

  @override
  String timeHoursMinutes(String hour, String minute) {
    return '$hour:$minute';
  }

  @override
  String get valueUnavailable => '--.-';

  @override
  String voltageVolts(String voltage) {
    return '$voltage V';
  }

  @override
  String get callVolumeTitle => 'Anruflautstärke';

  @override
  String get volumeTitle => 'Lautstärke';

  @override
  String get wallpaperAlignBottom => 'Unten';

  @override
  String get wallpaperAlignHorizontalCenter => 'Horizontal zentriert';

  @override
  String get wallpaperAlignLeft => 'Links';

  @override
  String get wallpaperAlignRight => 'Rechts';

  @override
  String get wallpaperAlignTop => 'Oben';

  @override
  String get wallpaperAlignVerticalCenter => 'Vertikal zentriert';

  @override
  String get wallpaperAllDisplays => 'Alle Bildschirme';

  @override
  String get wallpaperApplyAllDisplays => 'Auf alle Bildschirme anwenden';

  @override
  String wallpaperApplyCandidate(String wallpaperName) {
    return '$wallpaperName anwenden';
  }

  @override
  String wallpaperApplyDisplay(String displayName) {
    return 'Auf $displayName anwenden';
  }

  @override
  String get wallpaperCloseSelector => 'Hintergrundbildauswahl schließen';

  @override
  String get wallpaperDarkness => 'Abdunklung des Hintergrundbilds';

  @override
  String get wallpaperDarknessShort => 'Abdunklung';

  @override
  String get wallpaperDecodeError =>
      'Dieses Hintergrundbild konnte nicht gelesen werden.';

  @override
  String get wallpaperDefault => 'Standard';

  @override
  String wallpaperDimensions(int width, int height) {
    return '$width × $height';
  }

  @override
  String get wallpaperFinding => 'Hintergrundbilder werden gesucht …';

  @override
  String wallpaperFolderHint(String directory) {
    return 'Eigene Hintergrundbilder kannst du in $directory ablegen.';
  }

  @override
  String get wallpaperImageServerUnavailable =>
      'Online-Hintergrundbilder sind nicht verfügbar. Lokale funktionieren weiterhin.';

  @override
  String get wallpaperPreviousPage => 'Vorherige Seite mit Hintergrundbildern';

  @override
  String get wallpaperNextPage => 'Nächste Seite mit Hintergrundbildern';

  @override
  String wallpaperPageNumber(int page) {
    return 'Seite $page';
  }

  @override
  String wallpaperPageOfTotal(int page, int total) {
    return 'Seite $page von $total';
  }

  @override
  String get wallpaperLayout => 'Vorschau-Layout';

  @override
  String get wallpaperLayoutGallery => 'Galerie';

  @override
  String get wallpaperLayoutGalleryDescription =>
      'Hintergrundbilder vollständig anzeigen';

  @override
  String get wallpaperLayoutStrips => 'Streifen';

  @override
  String get wallpaperLayoutStripsDescription =>
      'Hintergrundbilder als Streifen anzeigen';

  @override
  String get wallpaperMobileBackToSelection =>
      'Zurück zur Auswahl der Hintergrundbilder';

  @override
  String get wallpaperMobileCenterPosition => 'Zentrieren';

  @override
  String get wallpaperMobileChoose => 'Hintergrundbild wählen';

  @override
  String get wallpaperMobileDone => 'Fertig';

  @override
  String get wallpaperMobileHideControls => 'Bedienelemente ausblenden';

  @override
  String get wallpaperMobileHorizontalPosition => 'Horizontal';

  @override
  String get wallpaperMobilePosition => 'Position';

  @override
  String get wallpaperMobilePositionHint =>
      'Hintergrundbild ziehen, dann die Position fein anpassen';

  @override
  String get wallpaperMobileShowControls => 'Bedienelemente einblenden';

  @override
  String get wallpaperMobileTitle => 'Hintergrundbild';

  @override
  String get wallpaperMobileVerticalPosition => 'Vertikal';

  @override
  String get wallpaperNoneFound => 'Keine Hintergrundbilder gefunden';

  @override
  String get wallpaperSearchHint => 'Hintergrundbilder suchen';

  @override
  String get wallpaperSearchSemantics => 'Hintergrundbilder suchen';

  @override
  String get wallpaperServiceUnavailable =>
      'Hintergrundbild-Dienst nicht verfügbar';

  @override
  String get wallpaperSpanAlignment => 'Bildposition';

  @override
  String get wallpaperTarget => 'Ziel';

  @override
  String get weekdayFriday => 'Freitag';

  @override
  String get weekdayFridayShort => 'Fr';

  @override
  String get weekdayMonday => 'Montag';

  @override
  String get weekdayMondayShort => 'Mo';

  @override
  String get weekdaySaturday => 'Samstag';

  @override
  String get weekdaySaturdayShort => 'Sa';

  @override
  String get weekdaySunday => 'Sonntag';

  @override
  String get weekdaySundayShort => 'So';

  @override
  String get weekdayThursday => 'Donnerstag';

  @override
  String get weekdayThursdayShort => 'Do';

  @override
  String get weekdayTuesday => 'Dienstag';

  @override
  String get weekdayTuesdayShort => 'Di';

  @override
  String get weekdayWednesday => 'Mittwoch';

  @override
  String get weekdayWednesdayShort => 'Mi';

  @override
  String get wifiAuthorizationMayBeRequired =>
      'Eventuell ist eine Freigabe nötig.';

  @override
  String get wifiCloseDetails => 'WLAN-Details schließen';

  @override
  String wifiConnectNetwork(String networkName, String status, int strength) {
    return 'Mit $networkName verbinden, $status, Signal $strength %';
  }

  @override
  String wifiDisconnectNetwork(String networkName) {
    return 'Verbindung mit $networkName trennen';
  }

  @override
  String get wifiDismissError => 'WLAN-Fehler schließen';

  @override
  String wifiEditNetwork(String networkName) {
    return '$networkName bearbeiten';
  }

  @override
  String get wifiEditSignIn => 'Anmeldung bearbeiten';

  @override
  String get wifiEnterpriseSetUpInSettings => 'In den Einstellungen einrichten';

  @override
  String wifiForgetNetwork(String networkName) {
    return '$networkName vergessen';
  }

  @override
  String get wifiHardwareBlocked => 'WLAN per Hardware gesperrt';

  @override
  String get wifiHardwareBlockedDescription =>
      'Schalte den WLAN-Schalter am Gerät ein, um fortzufahren.';

  @override
  String get wifiHardwareDisabled => 'WLAN-Hardware ausgeschaltet';

  @override
  String get wifiLimitedConnection => 'Eingeschränkte Verbindung';

  @override
  String get wifiLoadingService => 'Netzwerkdienst wird geladen …';

  @override
  String get wifiLocalConnection => 'Lokales Netzwerk';

  @override
  String get wifiLocalOnly => 'Nur lokal';

  @override
  String wifiNamedStatus(String networkName, String status) {
    return '$networkName · $status';
  }

  @override
  String get wifiNoAdapter => 'Kein WLAN-Adapter';

  @override
  String get wifiNoAdapterDescription =>
      'Die WLAN-Steuerung erscheint, sobald ein Adapter verfügbar ist.';

  @override
  String get wifiNoNetworks => 'Keine Netzwerke gefunden';

  @override
  String get wifiNoNetworksDescription =>
      'Starte eine Suche, um Netzwerke in der Nähe zu finden.';

  @override
  String get wifiOff => 'WLAN ist aus';

  @override
  String get wifiOffDescription =>
      'Einschalten, um Netzwerke in der Nähe zu sehen.';

  @override
  String get wifiOperationFailed => 'WLAN-Vorgang fehlgeschlagen.';

  @override
  String wifiPasswordField(String networkName) {
    return 'Passwort für $networkName';
  }

  @override
  String wifiPasswordFor(String networkName) {
    return 'Gib das Passwort für $networkName ein';
  }

  @override
  String get wifiPasswordRequirements =>
      'Gib ein Passwort mit mindestens 8 Zeichen ein.';

  @override
  String get wifiPermissionLimited =>
      'Netzwerkberechtigungen sind eingeschränkt.';

  @override
  String get wifiSavedOutOfRange => 'Gespeichert · außer Reichweite';

  @override
  String wifiSavedWithSecurity(String security) {
    return 'Gespeichert · $security';
  }

  @override
  String get wifiScanCode => 'QR-Code scannen';

  @override
  String get wifiScanCodeHint => 'Halte die Kamera auf den QR-Code des WLANs';

  @override
  String get wifiScanCodeAgain => 'Anderen Code scannen';

  @override
  String wifiCodeJoinQuestion(String networkName) {
    return 'Mit $networkName verbinden?';
  }

  @override
  String wifiCodeNotJoinable(String networkName) {
    return 'Mit diesem Code geht keine Verbindung zu $networkName.';
  }

  @override
  String get wifiCodeOther => 'Dieser QR-Code gehört zu keinem WLAN.';

  @override
  String wifiCodeRefused(String reason) {
    return 'Nicht verbunden: $reason';
  }

  @override
  String get wifiCodeNoCamera => 'Die Kamera lässt sich gerade nicht benutzen.';

  @override
  String get wifiScanNetworks => 'Nach WLAN-Netzwerken suchen';

  @override
  String get wifiScanningDescription =>
      'Netzwerke in der Nähe erscheinen automatisch.';

  @override
  String get wifiScanningNetworks => 'WLAN-Netzwerke werden gesucht …';

  @override
  String get wifiSecurityEnhancedOpen => 'Enhanced Open';

  @override
  String get wifiSecurityEnterprise => 'Enterprise';

  @override
  String get wifiSecurityOpen => 'Offen';

  @override
  String get wifiSecurityUnsupported => 'Sicherheit nicht unterstützt';

  @override
  String get wifiSecurityWep => 'WEP';

  @override
  String get wifiSecurityWpa3Personal => 'WPA3-Personal';

  @override
  String get wifiSecurityWpaPersonal => 'WPA/WPA2-Personal';

  @override
  String get wifiServiceUnavailable => 'Netzwerkdienst ist nicht verfügbar';

  @override
  String get wifiServiceUnavailableDescription =>
      'Die WLAN-Steuerung ist wieder verfügbar, sobald der Netzwerkdienst startet.';

  @override
  String get wifiServiceUnavailableShort => 'Netzwerk nicht verfügbar';

  @override
  String get wifiSignInRequired => 'Anmeldung nötig';

  @override
  String get wifiSignIn => 'Anmelden';

  @override
  String get wifiSignInNotificationTitle => 'Beim Netzwerk anmelden';

  @override
  String wifiSignInNotificationBody(String network) {
    return '$network: Internet erst nach Anmeldung.';
  }

  @override
  String get wifiSignInNotificationBodyUnnamed =>
      'Internet gibt es hier erst nach der Anmeldung.';

  @override
  String get modemFailedNotificationTitle => 'Mobilfunk ausgefallen';

  @override
  String get modemFailedNotificationBody =>
      'Keine Anrufe, SMS und mobilen Daten. Auch Notrufe gehen nicht.';

  @override
  String wifiSignInFailed(String networkName) {
    return 'Anmeldung bei $networkName fehlgeschlagen. Prüfe Identität, Passwort, Domain und Zertifikat.';
  }

  @override
  String wifiSignInNoAnswer(String networkName) {
    return 'Der Anmeldeserver von $networkName hat nicht geantwortet.';
  }

  @override
  String wifiSignInSettingsUnusable(String networkName) {
    return 'Die Anmeldeeinstellungen für $networkName ließen sich nicht verwenden. Prüfe die Zertifikatsdateien.';
  }

  @override
  String get wifiTurnOff => 'WLAN ausschalten';

  @override
  String get wifiTurnOn => 'WLAN einschalten';

  @override
  String get wifiWepRequirements =>
      'WEP-Schlüssel müssen 5 bis 64 Zeichen lang sein.';

  @override
  String windowSwitcherPosition(int position, int total) {
    return '$position / $total';
  }

  @override
  String windowSwitcherSelected(String windowTitle) {
    return '$windowTitle ausgewählt';
  }

  @override
  String windowUntitled(int windowId) {
    return 'Fenster $windowId';
  }

  @override
  String get settingsGlassAdvanced => 'Glas anpassen';

  @override
  String get settingsGlassReset => 'Glas zurücksetzen';

  @override
  String get settingsGlassTuningDescription =>
      'Änderungen wirken sofort. Die Standardwerte entsprechen dem ursprünglichen Glaseffekt.';

  @override
  String get settingsGlassBevelWidth => 'Fasenbreite';

  @override
  String get settingsGlassRefractionDepth => 'Brechungstiefe';

  @override
  String get settingsGlassRimWidth => 'Glanzbreite';

  @override
  String get settingsGlassRimFalloff => 'Glanzabfall';

  @override
  String get settingsGlassOppositeLight => 'Licht an Gegenkante';

  @override
  String settingsGlassRimPixels(String width) {
    return '$width px';
  }

  @override
  String get lockFingerprintNotRecognized => 'Fingerabdruck nicht erkannt';

  @override
  String get fingerprintSection => 'Fingerabdruck';

  @override
  String get fingerprintPinPrompt =>
      'Gib deine PIN ein, um Fingerabdrücke zu verwalten.';

  @override
  String get fingerprintPin => 'PIN';

  @override
  String get fingerprintContinue => 'Weiter';

  @override
  String get fingerprintDescription =>
      'Entsperre Denial mit deinen eingerichteten Fingern.';

  @override
  String get fingerprintEmptyTitle => 'Keine Fingerabdrücke eingerichtet';

  @override
  String get fingerprintEmptyDescription =>
      'Wähle unten einen Finger, um deinen ersten Fingerabdruck einzurichten.';

  @override
  String get fingerprintChooseFinger => 'Finger auswählen';

  @override
  String get fingerprintEnroll => 'Fingerabdruck einrichten';

  @override
  String get fingerprintAdd => 'Fingerabdruck hinzufügen';

  @override
  String get fingerprintPinNotSet => 'Richte zuerst eine PIN ein.';

  @override
  String get fingerprintExpired => 'Gib deine PIN erneut ein, um fortzufahren.';

  @override
  String get fingerprintPreparing => 'Fingerabdrucksensor wird vorbereitet …';

  @override
  String get fingerprintTouchSensor =>
      'Lege den gewählten Finger auf den Sensor und hebe ihn wieder an.';

  @override
  String get fingerprintEnrolled =>
      'Fingerabdruck eingerichtet. Du kannst Denial jetzt damit entsperren.';

  @override
  String get fingerprintCancelled => 'Einrichtung abgebrochen.';

  @override
  String get fingerprintDuplicate =>
      'Dieser Fingerabdruck ist schon eingerichtet. Wähle einen anderen Finger.';

  @override
  String get fingerprintRetry =>
      'Hebe den Finger an und lege ihn etwas versetzt erneut auf den Sensor.';

  @override
  String get fingerprintUnavailable =>
      'Vorgang fehlgeschlagen. Prüfe den Fingerabdrucksensor und versuche es erneut.';

  @override
  String fingerprintProgress(int completed, int total) {
    return '$completed von $total Scans';
  }

  @override
  String get fingerprintLeftThumb => 'Linker Daumen';

  @override
  String get fingerprintLeftIndex => 'Linker Zeigefinger';

  @override
  String get fingerprintLeftMiddle => 'Linker Mittelfinger';

  @override
  String get fingerprintLeftRing => 'Linker Ringfinger';

  @override
  String get fingerprintLeftLittle => 'Linker kleiner Finger';

  @override
  String get fingerprintRightThumb => 'Rechter Daumen';

  @override
  String get fingerprintRightIndex => 'Rechter Zeigefinger';

  @override
  String get fingerprintRightMiddle => 'Rechter Mittelfinger';

  @override
  String get fingerprintRightRing => 'Rechter Ringfinger';

  @override
  String get fingerprintRightLittle => 'Rechter kleiner Finger';

  @override
  String get mobileData => 'Mobile Daten';

  @override
  String get mobileConnected => 'Verbunden';

  @override
  String get mobileDisconnected => 'Nicht verbunden';

  @override
  String get mobileUnavailable => 'Mobilfunk nicht verfügbar';

  @override
  String get mobileChangeFailed => 'Umschalten fehlgeschlagen';

  @override
  String get simPinTitle => 'SIM-PIN eingeben';

  @override
  String get simPinUnlock => 'SIM entsperren';

  @override
  String get simPinLater => 'Später';

  @override
  String get simPukRequired =>
      'SIM verlangt die PUK. Wende dich an deinen Anbieter.';

  @override
  String get simLocked => 'SIM gesperrt';

  @override
  String simPinRetries(int count) {
    return 'Verbleibende Versuche: $count';
  }

  @override
  String get simPinStarting =>
      'Mobilfunk startet …\nDu kannst die PIN schon eingeben.';

  @override
  String get simPinChecking => 'PIN wird geprüft …';

  @override
  String get simPinWrong => 'Falsche SIM-PIN';

  @override
  String get simPinLastTry =>
      'Nur noch 1 Versuch. Nach einer falschen PIN\nbraucht die SIM die PUK.';

  @override
  String get simPinWrongLastTry =>
      'Falsche SIM-PIN. Nur noch 1 Versuch,\ndanach braucht die SIM die PUK.';

  @override
  String get simPinNoAnswer =>
      'Keine Antwort von der SIM.\nGib die PIN noch einmal ein.';

  @override
  String get simMissing => 'Keine SIM-Karte';

  @override
  String get simUnlocking => 'SIM wird entsperrt …';

  @override
  String get simPukNeeded => 'SIM braucht die PUK';

  @override
  String get lockShortcutHold => 'Zum Auslösen gedrückt halten';

  @override
  String lockShortcutUnlock(String app) {
    return 'Entsperren, um $app zu öffnen';
  }

  @override
  String get emergencyCall => 'Notruf';

  @override
  String get emergencyDialHint => '112 oder 110 wählen';

  @override
  String get emergencyFire => 'Feuerwehr, Rettungsdienst';

  @override
  String get emergencyPolice => 'Polizei';

  @override
  String get emergencyDialButton => 'Anrufen';

  @override
  String emergencyOnlyNumbers(String numbers) {
    return 'Hier gehen nur Notrufnummern: $numbers';
  }

  @override
  String get emergencyUntested =>
      'Nicht geprüft: Mit diesem Handy hat noch nie jemand einen Notruf ausprobiert. Ist ein anderes Telefon da, nimm das.';

  @override
  String get emergencyPreparing => 'Mobilfunk wird eingeschaltet …';

  @override
  String get emergencyWaitingModem =>
      'Der Mobilfunk startet noch. Der Notruf geht raus, sobald es geht.';

  @override
  String get emergencyDialing => 'Wird gewählt … Das Handy sucht ein Netz.';

  @override
  String get emergencyRinging => 'Es klingelt';

  @override
  String get emergencyConnected => 'Verbunden';

  @override
  String get emergencyAgain => 'Nicht durchgekommen. Neuer Versuch …';

  @override
  String emergencyAttempt(int count) {
    return 'Versuch $count';
  }

  @override
  String get emergencySimLocked =>
      'Ohne SIM-PIN nimmt das Netz den Anruf vielleicht nicht an. Gib sie ein, dann wird sofort neu gewählt.';

  @override
  String get emergencyNoSim =>
      'Keine SIM-Karte. In Deutschland nimmt das Netz den Notruf nur mit SIM-Karte an.';

  @override
  String get emergencyOtherPhone => 'Nimm sofort ein anderes Telefon.';

  @override
  String get emergencyNoModem => 'Kein Notruf mit diesem Handy möglich';

  @override
  String get emergencyModemOff =>
      'Der Mobilfunk ist auf diesem Handy abgeschaltet.';

  @override
  String get emergencyModemBlocked =>
      'Der Mobilfunk ist nach einem Fehler gesperrt.';

  @override
  String get emergencyModemFailed =>
      'Der Mobilfunk ist ausgefallen. Ein Neustart kann helfen, er dauert etwa eine Minute.';

  @override
  String get emergencyFailed => 'Der Notruf kam nicht durch';

  @override
  String get emergencyTryAgain => 'Noch einmal versuchen';

  @override
  String get emergencyNoSound =>
      'Dieses Handy überträgt keinen Ton. Bleib dran und hol dir ein anderes Telefon.';

  @override
  String get emergencySoundUnproven =>
      'Ob man dich hört, ist auf diesem Handy nicht geprüft.';

  @override
  String get emergencyEnded => 'Gespräch beendet';

  @override
  String get emergencyCancelled => 'Notruf abgebrochen';

  @override
  String get emergencyStayReachable =>
      'Behalte das Handy bei dir: Die Leitstelle ruft vielleicht zurück.';

  @override
  String get emergencyNoCallback =>
      'Zurückrufen kann dich die Leitstelle erst, wenn die SIM-PIN eingegeben ist.';

  @override
  String get emergencyCallAgain => 'Noch einmal anrufen';

  @override
  String get emergencyHoldToEnd => 'Zum Auflegen halten';

  @override
  String get emergencySpeaker => 'Lautsprecher';

  @override
  String get emergencyCallback => 'Rückruf';

  @override
  String get emergencyAnswer => 'Annehmen';

  @override
  String get emergencyDecline => 'Ablehnen';

  @override
  String get emergencyRehearsal => 'Übung, kein Notruf';

  @override
  String get emergencyReturn => 'Notruf läuft – zurück';

  @override
  String get emergencyUsePhone => 'Handy nebenbei benutzen';

  @override
  String get emergencyClose => 'Schließen';

  @override
  String get lockCallUnlock => 'Zum Fortfahren entsperren';

  @override
  String get settingsShortcutActionResizeGrowWidth => 'Fenster breiter machen';

  @override
  String get settingsShortcutActionResizeShrinkWidth =>
      'Fenster schmaler machen';

  @override
  String get settingsShortcutActionResizeGrowHeight => 'Fenster höher machen';

  @override
  String get settingsShortcutActionResizeShrinkHeight =>
      'Fenster niedriger machen';

  @override
  String get settingsShortcutActionResetWindowHeight =>
      'Fensterhöhe zurücksetzen';

  @override
  String get settingsShortcutActionResetWindowWidth =>
      'Fensterbreite zurücksetzen';

  @override
  String get settingsAppearanceTheme => 'Design';

  @override
  String get settingsAppearanceWindows => 'Fenster';

  @override
  String get settingsAppearanceTransparency => 'Transparenz';

  @override
  String get settingsAppearanceAdvancedEffects => 'Erweiterte Effekte';

  @override
  String get settingsAppearanceAdvancedEffectsDescription =>
      'Farbe, Optik, Beleuchtung und Rendering.';

  @override
  String get settingsAppearanceCompositingDescription =>
      'Genau festlegen, wo der Effekt wirkt.';

  @override
  String get settingsAppearanceColorEffects => 'Farbe';

  @override
  String get settingsAppearanceOptics => 'Optik';

  @override
  String get settingsAppearanceLighting => 'Beleuchtung';

  @override
  String get settingsAppearanceRendering => 'Rendering';

  @override
  String get settingsAppearanceCursorAdvanced => 'Mauszeiger von Apps';

  @override
  String get settingsAppearanceActions => 'Aktionen zur Darstellung';

  @override
  String get settingsResetAppearance => 'Darstellung zurücksetzen';

  @override
  String get settingsResetGlassEffects => 'Glaseffekte zurücksetzen';

  @override
  String get settingsWallpaperDefault => 'Denial-Standard';

  @override
  String get settingsWallpaperLive => 'Live- / App-Hintergrundbild';

  @override
  String get settingsWallpaperStatic => 'Statisches Hintergrundbild';

  @override
  String get settingsWallpaperLiveDescription =>
      'Eine Hintergrundbild-App zeichnet diesen Desktop. Ein Ersatzbild auszuwählen beendet sie nicht.';

  @override
  String get settingsWallpaperChooseFallback => 'Ersatzbild auswählen';

  @override
  String get settingsWallpaperPreviewUnavailable => 'Vorschau nicht verfügbar';

  @override
  String get settingsWallpaperFallback => 'Ersatzbild';

  @override
  String settingsWallpaperDisplay(String name) {
    return 'Bildschirm · $name';
  }

  @override
  String get settingsWallpaperApplied => 'Aktives Hintergrundbild';

  @override
  String get settingsShortcutProviderUnavailable => 'Anbieter nicht verfügbar';

  @override
  String get welcomeStart => 'Willkommen';

  @override
  String get welcomeGetStarted => 'Los geht’s';

  @override
  String get welcomeStartDescription =>
      'Fühl dich wie zu Hause. Wir zeigen dir die wichtigsten Tastenkürzel, helfen dir bei der Wahl eines Fensterlayouts und richten den Desktop nach deinem Geschmack ein. Alles lässt sich später in den Einstellungen ändern.';

  @override
  String get welcomeTitle => 'Willkommen bei Denial';

  @override
  String get welcomeShortcuts => 'Tastenkürzel';

  @override
  String get welcomeLayout => 'Layout';

  @override
  String get welcomeAppearance => 'Darstellung';

  @override
  String get welcomeSupport => 'Unterstützen';

  @override
  String get welcomeNext => 'Weiter';

  @override
  String get welcomePrevious => 'Zurück';

  @override
  String get welcomeFinish => 'Denial verwenden';

  @override
  String get welcomeExitSetup => 'Einrichtung beenden';

  @override
  String get welcomeExit => 'Beenden';

  @override
  String get welcomeCancel => 'Abbrechen';

  @override
  String get welcomeExitMessage =>
      'Die Einrichtung erscheint nicht noch einmal. Du kannst sie über die App-Übersicht öffnen.';

  @override
  String get welcomeIntro =>
      'Ein anderer Desktop. Ein paar Tasten, und er gehört dir.';

  @override
  String get welcomeShortcutsDescription =>
      'Das ist deine aktuelle Belegung. Du kannst sie später unter Einstellungen → Tastenkürzel ändern.';

  @override
  String get welcomeKill => 'Aktives Fenster beenden / schließen';

  @override
  String get welcomeMove => 'Fenster verschieben';

  @override
  String get welcomeResize => 'Fenstergröße ändern';

  @override
  String get welcomeMoveGesture => 'Super + Ziehen mit linker Maustaste';

  @override
  String get welcomeResizeGesture => 'Super + Ziehen mit rechter Maustaste';

  @override
  String get welcomePointerHint =>
      'Halte Super (die Windows-Taste) gedrückt und ziehe an einer beliebigen Stelle des Fensters. Diese Zeigergesten sind fest eingebaut.';

  @override
  String get welcomeUnbound => 'Nicht belegt';

  @override
  String get welcomeRetry => 'Wiederholen';

  @override
  String get welcomeShortcutsError =>
      'Deine Tastenkürzel konnten nicht geladen werden.';

  @override
  String get welcomeLayoutTitle => 'Platz für deine Art zu arbeiten.';

  @override
  String get welcomeInstant =>
      'Probier etwas aus. Dein Desktop ändert sich sofort.';

  @override
  String get welcomeStackingDescription =>
      'Fenster frei platzieren und überlappen lassen.';

  @override
  String get welcomeDwindleDescription =>
      'Fenster ordnen sich in einem ausgewogenen, verzweigten Layout an.';

  @override
  String get welcomeScrollingDescription =>
      'Ein fließendes Band aus Fenstern, das immer weiter wachsen kann.';

  @override
  String get welcomeAppearanceTitle => 'Ein Desktop, der zu dir passt.';

  @override
  String get welcomeMaterial => 'Fenstermaterial';

  @override
  String get welcomeGlass => 'Glas';

  @override
  String get welcomeBlur => 'Unschärfe';

  @override
  String get welcomeNothing => 'Ohne';

  @override
  String get welcomeTheme => 'Design';

  @override
  String get welcomeLight => 'Hell';

  @override
  String get welcomeDark => 'Dunkel';

  @override
  String get welcomeSupportTitle => 'Hilf mit, Denial weiterzubringen.';

  @override
  String get welcomeSupportDescription =>
      'Denial entsteht mit Sorgfalt, Neugier und der Überzeugung, dass ein Desktop auch anders sein kann. Wenn du dich hier zu Hause fühlst, hilft deine Unterstützung, dass es weiter wächst.';

  @override
  String get welcomeSupportOptional =>
      'Immer freiwillig. Danke, dass Denial einen Platz auf deinem Desktop hat.';

  @override
  String get welcomeDonate => 'Spenden';

  @override
  String get welcomeSponsors => 'GitHub Sponsors';

  @override
  String get welcomeRepository => 'Denial auf GitHub ansehen';

  @override
  String get welcomeLinksPending => 'Spendenlinks sind bald verfügbar.';

  @override
  String get welcomeLinkError =>
      'Der Browser konnte nicht geöffnet werden. Bitte versuche es erneut.';

  @override
  String get welcomeSaveError =>
      'Der Abschluss der Einrichtung konnte nicht gespeichert werden. Bitte versuche es erneut.';

  @override
  String get welcomeWorkspaceDisabled =>
      'Arbeitsflächen sind derzeit ausgeschaltet. Schalte sie unter Einstellungen → Layout ein, um diese Tastenkürzel zu verwenden.';

  @override
  String get welcomeDesktopUsage => 'Desktop-Grundlagen';

  @override
  String get welcomeWorkspaces => 'Arbeitsflächen';

  @override
  String get welcomeTiling => 'Kacheln und Tastatursteuerung';

  @override
  String get polkitRunCommandAsAdministrator =>
      'Administratorrechte erforderlich.';

  @override
  String polkitRunCommandAsUser(String user) {
    return 'Um diesen Befehl als $user auszuführen, ist eine Authentifizierung erforderlich.';
  }

  @override
  String get polkitAuthenticationRequired =>
      'Authentifizierung ist erforderlich.';

  @override
  String get polkitAuthenticationUnavailable =>
      'Authentifizierung ist nicht verfügbar.';

  @override
  String get polkitPassword => 'Passwort';

  @override
  String get polkitVerifying => 'Wird geprüft …';

  @override
  String get polkitPreparing => 'Wird vorbereitet …';

  @override
  String get polkitCapsLock => 'Feststelltaste';

  @override
  String get polkitConfirm => 'Bestätigen';

  @override
  String get polkitContinue => 'Weiter';

  @override
  String get polkitClose => 'Schließen';

  @override
  String get polkitLocked => 'Vorübergehend gesperrt';

  @override
  String get accessAllow => 'Erlauben';

  @override
  String get accessAllowOnce => 'Einmal erlauben';

  @override
  String get accessAlwaysAllow => 'Immer erlauben';

  @override
  String get accessDecline => 'Ablehnen';

  @override
  String get accessNeverAllow => 'Nie erlauben';

  @override
  String get accessDeclineOnce => 'Einmal ablehnen';

  @override
  String get accessUnknownApp => 'Eine App';

  @override
  String get pluginsAppTitle => 'Denial-Plugins';

  @override
  String get pluginsTitle => 'Plugins';

  @override
  String get pluginsInstalled => 'Installiert';

  @override
  String get pluginsDiscover => 'Entdecken';

  @override
  String get pluginsActivity => 'Aktivität';

  @override
  String get pluginsLibrary => 'Bibliothek';

  @override
  String get pluginsPreferences => 'Einstellungen';

  @override
  String get pluginsSearchInstalled => 'Installierte suchen';

  @override
  String get pluginsSearch => 'Plugins suchen';

  @override
  String get pluginsClearSearch => 'Suche löschen';

  @override
  String get pluginsAddTooltip =>
      'Plugin über einen Repository-Link hinzufügen';

  @override
  String get pluginsAddToolbar => 'Plugin hinzufügen';

  @override
  String get pluginsMoreActions => 'Weitere Aktionen';

  @override
  String get pluginsRefresh => 'Aktualisieren';

  @override
  String get pluginsInstalledTitle => 'Installierte Plugins';

  @override
  String get pluginsInstalledDescription =>
      'Wähle die Plugins, aus denen dein Desktop besteht.';

  @override
  String get pluginsNoneInstalled => 'Keine Plugins installiert';

  @override
  String get pluginsNoneInstalledDescription =>
      'Entdecke Plugins für deinen Desktop oder füge eines über einen Repository-Link hinzu.';

  @override
  String get pluginsDiscoverAction => 'Plugins entdecken';

  @override
  String get pluginsUseDefaults => 'Denial-Standard verwenden';

  @override
  String get pluginsNoMatches => 'Keine passenden Plugins';

  @override
  String get pluginsNoMatchesDescription =>
      'Versuche einen anderen Namen oder lösche die Suche.';

  @override
  String get pluginsAutomaticTitle => 'Automatisch enthalten';

  @override
  String get pluginsAutomaticDescription =>
      'Deine ausgewählten Plugins brauchen diese, um zu funktionieren.';

  @override
  String get pluginsDiscoverMore => 'Weitere Plugins entdecken';

  @override
  String get pluginsPreparingDesktop => 'Dein Desktop wird vorbereitet';

  @override
  String get pluginsPreparingDescription =>
      'Denial bereitet alles vor. Du kannst dieses Fenster offen lassen oder später wiederkommen.';

  @override
  String get pluginsTryAgain => 'Erneut versuchen';

  @override
  String get pluginsFallbackDescription =>
      'Passe deinen Desktop mit diesem Plugin an.';

  @override
  String get pluginsSelected => 'Ausgewählt';

  @override
  String get pluginsNotSelected => 'Nicht ausgewählt';

  @override
  String get pluginsDesktopOptions => 'Desktop-Optionen';

  @override
  String get pluginsDesktopOptionsDescription =>
      'Updates, Kompatibilität und Wiederherstellung';

  @override
  String get pluginsCheckUpdates => 'Nach Plugin-Updates suchen';

  @override
  String get pluginsCheckCompatibility => 'Kompatibilität prüfen';

  @override
  String get pluginsUndo => 'Letzte Änderung rückgängig';

  @override
  String get pluginsRestore => 'Standard-Desktop wiederherstellen';

  @override
  String get pluginsCheckSelection => 'Prüfe deine Auswahl';

  @override
  String get pluginsStartupFailed =>
      'Gespeicherte Plugins konnten nicht starten';

  @override
  String get pluginsChangeFailed =>
      'Änderung konnte nicht abgeschlossen werden';

  @override
  String get pluginsSelectionChanged => 'Deine Auswahl hat sich geändert';

  @override
  String get pluginsPaused => 'Deine Plugins sind pausiert';

  @override
  String get pluginsPendingReady => 'Ausstehende Aktionen sind bereit';

  @override
  String get pluginsPreparingSupport => 'Plugin-Unterstützung wird vorbereitet';

  @override
  String get pluginsViewDetails => 'Details ansehen';

  @override
  String get pluginsDiscard => 'Verwerfen';

  @override
  String get pluginsSwitchNow => 'Jetzt wechseln';

  @override
  String get pluginsDismissError => 'Fehler schließen';

  @override
  String get pluginsInProgress => 'In Arbeit';

  @override
  String get pluginsDiscoverTitle => 'Plugins entdecken';

  @override
  String get pluginsDiscoverDescription =>
      'Füge neue Funktionen hinzu und gestalte den Desktop nach deinem Geschmack.';

  @override
  String get pluginsNothingFound => 'Noch nichts gefunden';

  @override
  String get pluginsNothingFoundDescription =>
      'Versuche eine andere Suche oder füge ein Plugin über seinen Repository-Link hinzu.';

  @override
  String get pluginsOfficial => 'Für Denial gemacht';

  @override
  String get pluginsCommunity => 'Aus der Community';

  @override
  String get pluginsRefreshDiscoveries => 'Plugin-Liste aktualisieren';

  @override
  String get pluginsNoCommunity =>
      'Noch sind keine Community-Plugins aufgeführt. Füge ein Plugin über seinen Repository-Link hinzu.';

  @override
  String get pluginsAddRepository => 'Aus Repository hinzufügen';

  @override
  String get pluginsAddRepositoryDescription =>
      'Installiere ein Plugin über einen Git-Link direkt aus der Quelle.';

  @override
  String get pluginsAddLink => 'Über Link hinzufügen';

  @override
  String get pluginsDiscoveryFailed =>
      'Einige Plugins konnten nicht geladen werden. Aktualisiere die Liste noch einmal.';

  @override
  String get pluginsByDenial => 'Von Denial';

  @override
  String get pluginsCommunityPlugin => 'Community-Plugin';

  @override
  String get pluginsSelectedDesktop => 'Für deinen Desktop ausgewählt';

  @override
  String get pluginsSelect => 'Plugin auswählen';

  @override
  String get pluginsRecentActivity => 'Letzte Aktivitäten';

  @override
  String get pluginsActivityDescription =>
      'Installationsfortschritt und Änderungen an deinem Desktop.';

  @override
  String get pluginsNoActivity => 'Noch keine Aktivität';

  @override
  String get pluginsNoActivityDescription =>
      'Plugin-Installationen und Änderungen am Desktop erscheinen hier.';

  @override
  String get pluginsCompleted => 'Abgeschlossen';

  @override
  String get pluginsNeedsAttention => 'Eingreifen nötig';

  @override
  String get pluginsNoCandidates =>
      'In diesem Repository wurden keine passenden Plugin-Pakete gefunden.';

  @override
  String get pluginsBringNew => 'Bring etwas Neues mit.';

  @override
  String get pluginsTrustDescription =>
      'Füge einen Repository-Link ein, um die Plugins darin zu finden. Plugins werden Teil deines Desktops, wähle also Code, dem du vertraust.';

  @override
  String get pluginsLocalDirectory => 'Lokaler Paket- oder Repository-Ordner';

  @override
  String get pluginsRepositoryLink => 'Repository-Link';

  @override
  String get pluginsAdvancedOptions => 'Erweiterte Optionen';

  @override
  String get pluginsGitRef => 'Branch, Tag oder Commit (optional)';

  @override
  String get pluginsLocalDevelopment => 'Lokale Entwicklung';

  @override
  String get pluginsUseLocal => 'Lokalen Entwicklungs-Checkout verwenden';

  @override
  String get pluginsChoose => 'Plugin wählen';

  @override
  String get pluginsIncludeDependencies =>
      'Alles, was dieses Plugin braucht, wird automatisch hinzugefügt.';

  @override
  String get pluginsFinding => 'Plugins werden gesucht …';

  @override
  String get pluginsFind => 'Plugins suchen';

  @override
  String get pluginsAdd => 'Plugin hinzufügen';

  @override
  String get pluginsYourPlugins => 'Deine Plugins';

  @override
  String get pluginsLogLoadFailed =>
      'Das Build-Protokoll konnte nicht geladen werden.';

  @override
  String get pluginsTechnicalDetails => 'Technische Details';

  @override
  String get pluginsBuildLog => 'Build-Protokoll';

  @override
  String get pluginsNoBuildOutput =>
      'Es wurde keine Build-Ausgabe aufgezeichnet.';

  @override
  String get pluginsClose => 'Schließen';

  @override
  String get pluginsDone => 'Fertig';

  @override
  String get pluginsApply => 'Plugins anwenden';

  @override
  String get pluginsBuild => 'Plugins bauen';

  @override
  String get pluginsCheckChanges => 'Änderungen prüfen';

  @override
  String get pluginsEnable => 'Plugin einschalten';

  @override
  String get pluginsDisable => 'Plugin ausschalten';

  @override
  String get pluginsUpdate => 'Plugins aktualisieren';

  @override
  String get pluginsRebuild => 'Plugins neu bauen';

  @override
  String get pluginsSetup => 'Plugins einrichten';

  @override
  String get pluginsChooseDefaults => 'Standard-Plugins wählen';

  @override
  String get pluginsActivityFallback => 'Plugin-Aktivität';

  @override
  String get pluginsWorking => 'Deine Änderungen werden bearbeitet';

  @override
  String get pluginsApplyChanges => 'Übernehmen';

  @override
  String get pluginsApplyPending => 'Ausstehendes anwenden';

  @override
  String get pluginsApplySelectionUpdates =>
      'Wende deine geänderte Auswahl und ausstehende Updates auf deinen Desktop an.';

  @override
  String get pluginsApplySelection =>
      'Wende deine geänderte Plugin-Auswahl auf deinen Desktop an.';

  @override
  String get pluginsApplyUnchanged =>
      'Deine Schalter sind unverändert. Ausstehende Plugin-Updates müssen noch auf deinen Desktop angewendet werden.';

  @override
  String get pluginsStaleSelection =>
      'Die Auswahl wurde an anderer Stelle geändert. Verwirf deinen Entwurf, um die neueste Auswahl zu laden.';

  @override
  String get pluginsUpdated => 'Denial wurde aktualisiert.';

  @override
  String get pluginsFailureVersion =>
      'Deine gespeicherten Plugins wurden für eine andere Denial-Version gebaut. Baue sie mit den passenden installierten Build-Werkzeugen neu.';

  @override
  String get pluginsFailurePanel =>
      'Es ist mehr als eine Desktop-Leiste ausgewählt. Lass nur eine eingeschaltet und wende die Änderungen dann erneut an.';

  @override
  String get pluginsFailureConflict =>
      'Mehrere Plugins bieten dieselbe Funktion. Wähle eines aus und wende die Änderungen dann erneut an. Die Details nennen die betroffenen Plugins.';

  @override
  String get pluginsFailureMissing =>
      'Eine nötige Desktop-Funktion fehlt. Schalte ein Plugin ein, das sie bietet, und wende die Änderungen dann erneut an.';

  @override
  String get pluginsFailureLogin =>
      'Melde dich einmal bei Denial ab und wieder an, um das Update abzuschließen. Deine Auswahl ist gespeichert.';

  @override
  String get pluginsFailureWorker =>
      'Der Hintergrundvorgang wurde unerwartet beendet. Sieh unter „Aktivität“ nach, bevor du es erneut versuchst.';

  @override
  String get pluginsFailureDownload =>
      'Ein Download ist fehlgeschlagen. Prüfe deine Verbindung und versuche es erneut.';

  @override
  String get pluginsFailureGeneric =>
      'Diese Änderung konnte nicht abgeschlossen werden. Die Ursache steht in den Details.';

  @override
  String get pluginsToolsUnavailable =>
      'Die Plugin-Werkzeuge sind vorübergehend nicht verfügbar. Neuer Versuch folgt automatisch.';

  @override
  String get pluginsDartCompatible => 'Passende Dart-Version erforderlich';

  @override
  String get pluginsDartRequired => 'Dart ist erforderlich';

  @override
  String get pluginsToolsAttention => 'Problem mit den Plugin-Werkzeugen';

  @override
  String get pluginsSetupFailed =>
      'Die Vorbereitung konnte nicht abgeschlossen werden. Details stehen unter „Aktivität“. Versuche es danach erneut.';

  @override
  String get pluginsWaitingStart => 'Wartet auf den Start';

  @override
  String get pluginsCloseWhileWorking =>
      'Du kannst dieses Fenster schließen. Es geht im Hintergrund weiter.';

  @override
  String get pluginsPreparingPlugins => 'Deine Plugins werden vorbereitet';

  @override
  String get pluginsCheckingCompatibility =>
      'Plugin-Kompatibilität wird geprüft';

  @override
  String get pluginsPreparingBuild => 'Desktop-Build wird vorbereitet';

  @override
  String get pluginsCompilingSources => 'Dart-Quellen werden kompiliert';

  @override
  String get pluginsOptimizing => 'Nativer Code wird optimiert und erzeugt';

  @override
  String get pluginsPreparingAssets => 'Ressourcen werden vorbereitet';

  @override
  String get pluginsLoadingDesktop => 'Dein gespeicherter Desktop wird geladen';

  @override
  String get pluginsCompilingDesktop => 'Dein Desktop wird kompiliert';

  @override
  String get pluginsVerifyingDesktop => 'Dein Desktop wird geprüft';

  @override
  String get pluginsSwitchingPause => 'Wechsel, sobald du eine Pause machst';

  @override
  String get pluginsApplyingDesktop =>
      'Dein Desktop wird angewendet und geprüft';

  @override
  String get pluginsVerifyingTools => 'Plugin-Werkzeuge werden geprüft';

  @override
  String get pluginsPreparingTools => 'Plugin-Werkzeuge werden vorbereitet';

  @override
  String get pluginsConfigurationDescription =>
      'Wähle Plugins aus deiner Bibliothek und wende die Änderungen dann gemeinsam an. Denial bereitet alles vor, was dein Desktop braucht.\n\nDu kannst Plugins auch über einen Repository-Link hinzufügen. Frühere funktionierende Desktops bleiben im Desktop-Menü verfügbar.';

  @override
  String pluginsSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ausgewählt',
      one: '1 ausgewählt',
      zero: '0 ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String pluginsSwitchSemantics(String name) {
    return 'Plugin $name';
  }

  @override
  String pluginsCandidateLabel(String name, String path) {
    return '$name · $path';
  }

  @override
  String pluginsStepsComplete(int completed, int total) {
    return '$completed von $total Schritten abgeschlossen';
  }

  @override
  String pluginsStep(int step, int total, String label) {
    return 'Schritt $step von $total · $label';
  }

  @override
  String pluginsElapsed(String stage, String clock) {
    return '$stage · $clock vergangen';
  }

  @override
  String pluginsInstalledVersion(String version) {
    return 'Denial $version ist installiert.';
  }

  @override
  String pluginsRebuildDescription(String introduction) {
    return '$introduction Baue deine Plugins neu, um sie mit allen Einstellungen zurückzuholen. Abmelden ist nicht nötig.';
  }

  @override
  String pluginsDartIncompatible(String installed, String constraint) {
    return 'Dart $installed ist installiert, Denial braucht aber $constraint. Installiere ein passendes Dart-Paket, stelle sicher, dass dart im PATH liegt, und versuche es dann erneut.';
  }

  @override
  String pluginsDartInstall(String expected) {
    return 'Installiere Dart über die Paketverwaltung deines Systems. Denial empfiehlt Dart $expected. Stelle sicher, dass dart im PATH liegt, und versuche es dann erneut.';
  }

  @override
  String pluginsProviderConflict(
    String feature,
    String plugins,
    String owner,
    int maximum,
  ) {
    return '$feature wird von $plugins bereitgestellt. $owner erlaubt höchstens $maximum Anbieter. Schalte vor dem Anwenden überzählige Plugins aus.';
  }

  @override
  String pluginsProviderMissing(String owner, int minimum, String feature) {
    return '$owner braucht mindestens $minimum Anbieter für $feature. Schalte vor dem Anwenden ein passendes Plugin ein.';
  }

  @override
  String pluginsInvalidDeclaration(String plugins) {
    return 'Ungültige Kompatibilitätsangaben: $plugins. Die Ursache steht in den Details.';
  }

  @override
  String get pluginsFailureDeclaration =>
      'Mit den Kompatibilitätsangaben der Plugins stimmt etwas nicht. Prüfe deine Auswahl und die Details, bevor du die Änderungen erneut anwendest.';

  @override
  String get pluginsDesktopFeature => 'Desktop';

  @override
  String get inputDeckTitle => 'Tastatur- & Touchpad-Bildschirm';

  @override
  String get inputDeckHeading => 'Tastatur & Touchpad';

  @override
  String get inputDeckEnable =>
      'Touchscreen als Tastatur und Touchpad verwenden';

  @override
  String get inputDeckUnavailable =>
      'Schließe einen Touchscreen an, um diesen Modus einzurichten.';

  @override
  String inputDeckEnableDescription(String output) {
    return '$output für Eingaben verwenden, sobald ein weiterer Bildschirm verfügbar ist. Trenne den externen Bildschirm, um zum Tablet-Modus zurückzukehren.';
  }

  @override
  String get inputDeckWaiting =>
      'Bereit, sobald ein zweiter Bildschirm verbunden und eingeschaltet ist.';

  @override
  String get inputDeckTouchDisplay => 'Touchscreen';

  @override
  String get inputDeckTouchDisplayDescription =>
      'Bildschirm für Tastatur- und Touchpad-Eingaben.';

  @override
  String get inputDeckKeyboardSize => 'Tastaturgröße';

  @override
  String get inputDeckTouchpadWidth => 'Touchpad-Breite';

  @override
  String get inputDeckTouchpadHeight => 'Touchpad-Höhe';

  @override
  String get inputDeckPointerSpeed => 'Zeigertempo';

  @override
  String get inputDeckNaturalScroll => 'Natürliches Scrollen';

  @override
  String get inputDeckNaturalScrollDescription =>
      'Der Inhalt folgt der Bewegung deiner Finger.';

  @override
  String get inputDeckCpuChart => 'CPU-Diagramm';

  @override
  String get inputDeckCpuDescription =>
      'Prozessorauslastung über der Tastatur anzeigen.';

  @override
  String get inputDeckGpuCharts => 'GPU-Diagramme';

  @override
  String get inputDeckGpuDescription =>
      'Auslastung der GPUs anzeigen, die sie melden.';

  @override
  String get inputDeckUseAsDisplay => 'Als Bildschirm nutzen';

  @override
  String get inputDeckTouchpad => 'Touchpad';

  @override
  String get inputDeckTouchpadHint =>
      'Touchpad. Ein Finger bewegt den Zeiger. Tippen zum Klicken. Zwei Finger scrollen, mit zwei Fingern tippen für Rechtsklick. Doppeltippen und halten zum Ziehen.';

  @override
  String get inputDeckLeftClick => 'Linksklick';

  @override
  String get inputDeckRightClick => 'Rechtsklick';

  @override
  String get lockPinAfterRestart => 'PIN nach Neustart nötig';

  @override
  String get lockPinAfterFingerprints =>
      'Zu viele Fehlversuche mit dem Fingerabdruck';

  @override
  String get lockEnterPin => 'PIN eingeben';

  @override
  String lockEnterPinToOpen(String applicationName) {
    return 'PIN eingeben, um $applicationName zu öffnen';
  }

  @override
  String lockPinProgress(int entered, int length) {
    return 'PIN, $entered von $length Ziffern eingegeben';
  }

  @override
  String get lockPinObscured => 'PIN, verdeckt';

  @override
  String get lockWrongPin => 'Falsche PIN';

  @override
  String get lockUsePassword => 'Passwort verwenden';

  @override
  String get lockUsePin => 'PIN verwenden';

  @override
  String get lockPinDelete => 'Löschen';

  @override
  String get settingsLockPinTitle => 'PIN';

  @override
  String get settingsLockPinLabel => 'Mit PIN entsperren';

  @override
  String get settingsLockPinDescription =>
      'Gib auf dem Sperrbildschirm eine kurze PIN aus Ziffern statt deines Passworts ein. Das Passwort entsperrt weiterhin, und überall sonst wird nach wie vor danach gefragt.';

  @override
  String settingsLockPinOn(int length) {
    return 'An, $length Ziffern';
  }

  @override
  String get settingsLockPinOff => 'Aus';

  @override
  String get settingsLockPinSetUp => 'PIN einrichten';

  @override
  String get settingsLockPinChange => 'PIN ändern';

  @override
  String get settingsLockPinRemove => 'PIN entfernen';

  @override
  String get settingsLockPinSave => 'PIN speichern';

  @override
  String get settingsLockPinPassword => 'Kontopasswort';

  @override
  String get settingsLockPinNew => 'Neue PIN';

  @override
  String get settingsLockPinConfirm => 'PIN bestätigen';

  @override
  String get settingsLockPinLengthHint => '4 bis 12 Ziffern';

  @override
  String get settingsLockPinMismatch => 'Die PINs stimmen nicht überein';

  @override
  String get settingsLockPinWrongPassword => 'Falsches Passwort';

  @override
  String get settingsLockPinUnavailable =>
      'Die PIN konnte nicht geändert werden. Versuche es erneut.';

  @override
  String timeTwelveHour(String hour, String minute, String period) {
    return '$hour:$minute $period';
  }

  @override
  String get timeMorning => 'AM';

  @override
  String get timeAfternoon => 'PM';

  @override
  String get settingsNavigationPermissions => 'Berechtigungen';

  @override
  String get settingsPermissionsSection => 'Berechtigungen';

  @override
  String get settingsPermissionsTitle =>
      'Lege fest, was Apps dürfen. Eine App erscheint hier, sobald sie einmal gefragt hat.';

  @override
  String get settingsPermissionsKeyboardShortcutsTitle => 'Tastenkürzel';

  @override
  String get settingsPermissionsKeyboardShortcutsDescription =>
      'Solange sie den Fokus hat, erhält eine erlaubte App auch die Tasten, die Denial für eigene Tastenkürzel nutzt, zum Beispiel Super.';

  @override
  String get settingsPermissionsNone => 'Noch hat keine App gefragt.';

  @override
  String get settingsPermissionsUnavailable =>
      'Berechtigungen können nicht gelesen werden: Der Berechtigungsspeicher des Portals ist nicht verfügbar.';

  @override
  String get settingsPermissionsSaveFailed =>
      'Die Änderung konnte nicht gespeichert werden.';

  @override
  String get settingsPermissionAsk => 'Fragen';

  @override
  String get settingsPermissionAllow => 'Immer erlauben';

  @override
  String get settingsPermissionDeny => 'Nie erlauben';

  @override
  String get colorTuningAction => 'Farben anpassen';

  @override
  String get colorTuningDesktop => 'Desktop';

  @override
  String get colorTuningNoApp => 'Fenster antippen';

  @override
  String get colorTuningBase => 'Look';

  @override
  String get colorTuningNoBase => 'Keiner';

  @override
  String get colorTuningBefore => 'Vorher';

  @override
  String get colorTuningReset => 'Zurücksetzen';

  @override
  String get colorTuningClose => 'Schließen';

  @override
  String get colorTuningShadows => 'Tiefen';

  @override
  String get colorTuningMidtones => 'Mitteltöne';

  @override
  String get colorTuningHighlights => 'Lichter';

  @override
  String get colorTuningExposure => 'Belichtung';

  @override
  String get colorTuningContrast => 'Kontrast';

  @override
  String get colorTuningSaturation => 'Sättigung';

  @override
  String get colorTuningVibrance => 'Dynamik';

  @override
  String get colorTuningWarmth => 'Wärme';

  @override
  String get colorTuningTint => 'Tönung';

  @override
  String get colorTuningFailed => 'Die Farben konnten nicht geändert werden.';

  @override
  String get colorPresetWarm => 'Warm';

  @override
  String get colorPresetCool => 'Kühl';

  @override
  String get colorPresetLogix => 'Logix';

  @override
  String get colorPresetMatte => 'Matt';

  @override
  String get colorPresetFilm => 'Film';

  @override
  String get colorPresetNight => 'Nacht';

  @override
  String get colorPresetMono => 'Mono';

  @override
  String get colorTuningPresets => 'Vorgaben';

  @override
  String get moveToMonitor => 'Auf den Monitor verschieben';

  @override
  String get setupWelcome => 'Willkommen';

  @override
  String get setupLanguageBody => 'Wähle deine Sprache.';

  @override
  String get setupWifiTitle => 'WLAN';

  @override
  String get setupWifiBody =>
      'Verbinde dich jetzt oder später über die Schnelleinstellungen.';

  @override
  String get setupTimeZoneTitle => 'Zeitzone';

  @override
  String get setupTimeZoneSearch => 'Stadt suchen';

  @override
  String get setupPersonTitle => 'Über dich';

  @override
  String get setupName => 'Dein Name';

  @override
  String get setupUsername => 'Benutzername';

  @override
  String get setupUsernameRules =>
      'Kleinbuchstaben, Ziffern, - und _, mit einem Buchstaben am Anfang.';

  @override
  String get setupNameRules => 'Gib einen Namen ohne Doppelpunkt ein.';

  @override
  String get setupPasswordTitle => 'Passwort';

  @override
  String get setupPasswordBody =>
      'Es entsperrt das Gerät und erlaubt Änderungen am System.';

  @override
  String get setupPassword => 'Passwort';

  @override
  String get setupPasswordAgain => 'Passwort wiederholen';

  @override
  String get setupPasswordMismatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get setupPinTitle => 'Entsperr-PIN';

  @override
  String get setupPinBody =>
      'Sechs Ziffern entsperren das Gerät schneller als das Passwort. Du kannst das überspringen und später in den Einstellungen nachholen.';

  @override
  String get setupPin => 'Sechs Ziffern wählen';

  @override
  String get setupPinAgain => 'Noch einmal eingeben';

  @override
  String get setupPinNotSet =>
      'Das Konto ist bereit, aber die PIN wurde nicht gesetzt. Lege sie in den Einstellungen fest.';

  @override
  String get setupPinMismatch => 'Die PINs stimmen nicht überein.';

  @override
  String get setupFingerprintTitle => 'Fingerabdruck';

  @override
  String get setupFingerprintBody =>
      'Entsperre mit einem Finger auf dem Sensor. Du kannst das überspringen und später in den Einstellungen nachholen.';

  @override
  String get setupFingerprintAdd => 'Fingerabdruck hinzufügen';

  @override
  String get setupFingerprintHold =>
      'Halte den Finger auf den Kreis, bis sich der Ring bewegt, und hebe ihn dann an.';

  @override
  String get setupDeviceTitle => 'Gerätename';

  @override
  String get setupDeviceBody =>
      'Andere Geräte sehen diesen Namen über WLAN, Bluetooth und USB.';

  @override
  String get setupBack => 'Zurück';

  @override
  String get setupNext => 'Weiter';

  @override
  String get setupSkip => 'Überspringen';

  @override
  String get setupFinish => 'Fertig';

  @override
  String get setupStarting => 'Wird gestartet …';

  @override
  String get setupNotAllowed => 'Die Einrichtung darf hier kein Konto anlegen.';

  @override
  String setupStartFailed(String reason) {
    return 'Das Gerät ist nicht mit deinem Konto gestartet: $reason';
  }

  @override
  String setupFailed(String reason) {
    return 'Das Konto wurde nicht angelegt: $reason';
  }

  @override
  String get setupEncryptionTitle => 'Deine Daten sind nicht verschlüsselt';

  @override
  String get setupEncryptionTrustZone =>
      'Die TrustZone dieses Geräts, der Teil des Chips, der den Schlüssel verwahrt, scheint nicht zu funktionieren. Ohne Verschlüsselung fortfahren? Dann kann jeder, der das Gerät in der Hand hat, deine Daten lesen. Wie du sie später verschlüsselst, steht in den Einstellungen.';

  @override
  String get setupEncryptionFailed =>
      'Deine Daten konnten nicht verschlüsselt werden. Ohne Verschlüsselung fortfahren? Dann kann jeder, der das Gerät in der Hand hat, deine Daten lesen. Wie du sie später verschlüsselst, steht in den Einstellungen.';

  @override
  String get setupEncryptionNoTrustZoneTitle => 'Keine sichere Verschlüsselung';

  @override
  String get setupEncryptionNoTrustZone =>
      'Diesem Gerät fehlt die Hardware oder ihr Treiber, um deine Daten sicher zu verschlüsseln. Sie lassen sich nur mit deiner PIN verschlüsseln, und die kann knacken, wer das Gerät und genug Zeit hat. Fortfahren?';

  @override
  String get setupEncryptionContinue => 'Fortfahren';

  @override
  String get setupEncryptionSkip => 'Ohne Verschlüsselung';

  @override
  String get setupEncryptionRetry => 'Erneut versuchen';

  @override
  String get setupRecoveryTitle => 'Wiederherstellungsschlüssel';

  @override
  String get setupRecoveryBody =>
      'Falls die PIN deine Daten einmal nicht mehr öffnet, etwa weil Android oder ein Firmware-Update die TrustZone des Geräts geleert hat, öffnet sie ein Wiederherstellungsschlüssel trotzdem. Wer den Schlüssel hat, kann deine Daten aber ebenfalls öffnen: Überspringst du diesen Schritt, wird keiner erstellt.';

  @override
  String get setupRecoveryWriteDown =>
      'Schreib diese 48 Ziffern auf und bewahre sie getrennt vom Gerät auf. Sie erscheinen nur jetzt, und das Gerät behält keine Kopie.';

  @override
  String get setupRecoverySkip => 'Ohne Schlüssel';

  @override
  String get setupRecoveryCreate => 'Schlüssel erstellen';

  @override
  String get setupRecoveryDone => 'Ich habe ihn notiert';

  @override
  String setupEncryptionReason(String reason) {
    return 'Was schiefging: $reason';
  }

  @override
  String setupRecoveryFailed(String reason) {
    return 'Der Wiederherstellungsschlüssel wurde nicht erstellt: $reason';
  }

  @override
  String get userVerificationTitle => 'Bestätige, dass du es bist';

  @override
  String userVerificationAsksPin(String applicationName) {
    return '$applicationName fragt nach deiner PIN';
  }

  @override
  String userVerificationAsksPassword(String applicationName) {
    return '$applicationName fragt nach deinem Passwort';
  }

  @override
  String get userVerificationWrongPassword => 'Falsches Passwort';

  @override
  String get userVerificationConfirm => 'Bestätigen';

  @override
  String get lockEditorHint =>
      'Uhr ziehen zum Verschieben, mit zwei Fingern Größe ändern';

  @override
  String get lockEditorSwapSides => 'Seiten tauschen';

  @override
  String get lockEditorReset => 'Zurücksetzen';

  @override
  String get lockEditorCancel => 'Abbrechen';

  @override
  String get lockEditorDone => 'Fertig';

  @override
  String get lockEditorPinPad => 'PIN-Tasten';

  @override
  String get lockEditorNotifications => 'Benachrichtigungen';

  @override
  String get lockEditorPortrait =>
      'Drehe das Tablet ins Querformat, um den Sperrbildschirm zu bearbeiten';

  @override
  String get mobilePowerTapToRestart => 'Zum Neustarten erneut tippen';

  @override
  String get mobilePowerTapToPowerOff => 'Zum Ausschalten erneut tippen';

  @override
  String get mobilePowerMenuSemantics => 'Ein-/Aus-Menü';

  @override
  String get homeEditorAddPage => 'Seite hinzufügen';

  @override
  String get homeEditorRemovePage => 'Seite entfernen';

  @override
  String get homeEditorDrawer => 'App-Übersicht';

  @override
  String get homeEditorDrawerDetail =>
      'Auf dem Startbildschirm nach oben wischen, um alle Apps zu sehen';

  @override
  String get homeEditorNewApps => 'Neue Apps auf den Startbildschirm';

  @override
  String get homeEditorNewAppsDetail =>
      'Wenn aus, warten neue Apps in der App-Übersicht';

  @override
  String get homeEditorSharedRow => 'Feste untere Reihe';

  @override
  String get homeEditorSharedRowDetail =>
      'Die untere Reihe bleibt beim Seitenwechsel stehen';

  @override
  String get homeEditorDone => 'Fertig';

  @override
  String get homeDrawerSemantics => 'Alle Apps';

  @override
  String get homeAppMenuAppInfo => 'App-Info';

  @override
  String get homeAppMenuRemoveFromHome => 'Vom Startbildschirm entfernen';

  @override
  String get homeAppMenuRemoveFromFolder => 'Aus dem Ordner nehmen';

  @override
  String get powerActionRestartDenial => 'Denial-Neustart';

  @override
  String get powerActionRestartDenialDescription =>
      'Denial neu starten; offene Apps werden geschlossen';

  @override
  String get powerConfirmRestartDenialTitle => 'Denial neu starten?';

  @override
  String get powerConfirmRestartDenialBody =>
      'Offene Apps werden geschlossen und Denial startet neu.';

  @override
  String get mobilePowerTapToRestartDenial =>
      'Erneut tippen, um Denial neu zu starten. Offene Apps werden geschlossen.';

  @override
  String get triggerPointsTile => 'Schultertasten';

  @override
  String get triggerPointsHint =>
      'Ziehe L und R dorthin, wo die jeweilige Schultertaste tippen soll. Zum Entfernen gedrückt halten.';

  @override
  String get triggerPointsReset => 'Beide entfernen';

  @override
  String get weatherConditionClear => 'Klar';

  @override
  String get weatherConditionPartlyCloudy => 'Teils bewölkt';

  @override
  String get weatherConditionCloudy => 'Bewölkt';

  @override
  String get weatherConditionFog => 'Nebel';

  @override
  String get weatherConditionDrizzle => 'Nieselregen';

  @override
  String get weatherConditionRain => 'Regen';

  @override
  String get weatherConditionSnow => 'Schnee';

  @override
  String get weatherConditionStorm => 'Gewitter';

  @override
  String get homeEditorWidgets => 'Widgets';

  @override
  String get homeEditorWidgetsDetail =>
      'Widgets zum Startbildschirm hinzufügen';

  @override
  String get homeWidgetPickerTitle => 'Widgets';

  @override
  String get homeWidgetPickerEmpty => 'Keine Widgets verfügbar';

  @override
  String get homeWidgetPickerRefresh => 'Widgets aktualisieren';

  @override
  String get homeWidgetRemove => 'Entfernen';

  @override
  String get homeWidgetConfigure => 'Konfigurieren';

  @override
  String get homeWidgetTapToStart => 'Zum Starten tippen';

  @override
  String get homeWidgetUnavailable => 'Widget nicht verfügbar';

  @override
  String get homeWidgetNeedsSetup => 'Zum Einrichten tippen';

  @override
  String get selectionActionCopy => 'Kopieren';

  @override
  String get selectionActionCut => 'Ausschneiden';

  @override
  String get selectionActionPaste => 'Einfügen';

  @override
  String get selectionActionSelectAll => 'Alles auswählen';

  @override
  String get selectionActionDismiss => 'Auswahlaktionen ausblenden';
}
