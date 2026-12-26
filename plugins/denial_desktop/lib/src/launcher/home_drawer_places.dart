import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show IconData, Icons;

import 'package:denial_flutter_sdk/localization.dart';

/// Something the drawer's search finds beside the apps, shown under them.
@immutable
sealed class DrawerPlace {
  const DrawerPlace({required this.title, required this.detail});

  final String title;

  /// Which one it is, in smaller letters under the title.
  final String detail;

  IconData get icon;

  /// Tells it from every other place.
  String get id;
}

/// A page of Settings.
class SettingsPlace extends DrawerPlace {
  const SettingsPlace({
    required this.page,
    required super.title,
    required super.detail,
  });

  final String page;

  @override
  IconData get icon => Icons.settings_rounded;
  @override
  String get id => 'settings:$page';
}

/// A number of a contact.
class ContactPlace extends DrawerPlace {
  const ContactPlace({required super.title, required super.detail});

  /// As its card has it.
  String get number => detail;

  @override
  IconData get icon => Icons.person_rounded;
  @override
  String get id => 'contact:$title:$number';

  /// Shows [number] on the phone app's keypad. As a link it can be nothing
  /// but a number, and only the user calls it.
  List<String> get command => ['calls', 'tel:${Uri.encodeComponent(number)}'];
}

/// A file in the user's home.
class FilePlace extends DrawerPlace {
  FilePlace({required this.path, required super.detail})
    : super(title: _nameOf(path));

  final String path;

  @override
  String get id => 'file:$path';

  List<String> get command => ['gio', 'open', path];

  @override
  IconData get icon => switch (_endingOf(path).toLowerCase()) {
    '.jpg' ||
    '.jpeg' ||
    '.png' ||
    '.gif' ||
    '.webp' ||
    '.heic' ||
    '.svg' => Icons.image_rounded,
    '.mp3' ||
    '.ogg' ||
    '.opus' ||
    '.flac' ||
    '.m4a' ||
    '.wav' => Icons.music_note_rounded,
    '.mp4' || '.mkv' || '.webm' || '.mov' => Icons.movie_rounded,
    _ => Icons.insert_drive_file_rounded,
  };
}

/// A text in the ways people write it: `ä` as `ae` and as `a`, and a hyphen
/// or none.
@immutable
class SearchText {
  factory SearchText(String text) {
    final small = text.trim().toLowerCase().replaceAll('-', '');
    String spelled(String a, String o, String u) => small
        .replaceAll('ä', a)
        .replaceAll('ö', o)
        .replaceAll('ü', u)
        .replaceAll('ß', 'ss');
    return SearchText._([
      small,
      spelled('ae', 'oe', 'ue'),
      spelled('a', 'o', 'u'),
    ]);
  }

  const SearchText._(this._ways);

  final List<String> _ways;

  static final _letter = RegExp(r'[\p{L}\p{N}]', unicode: true);

  /// How well it answers [query], best first, or null when it does not: it
  /// starts with it, a word in it does, it contains it.
  int? rank(SearchText query) {
    int? best;
    for (final (way, text) in _ways.indexed) {
      final wanted = query._ways[way];
      if (wanted.isEmpty) return null;
      for (
        var at = text.indexOf(wanted);
        at >= 0;
        at = text.indexOf(wanted, at + 1)
      ) {
        final rank = at == 0
            ? 0
            : _letter.hasMatch(text[at - 1])
            ? 2
            : 1;
        if (best == null || rank < best) best = rank;
      }
    }
    return best;
  }
}

/// The pages of Settings by the names the page list gives them, and the
/// words people use for what is on them, in English and German. Settings has
/// a search of its own that goes further, to each row of a page.
class _Page {
  const _Page(this.id, this.title, this.words);

  final String id;
  final String Function(AppLocalizations l10n) title;
  final String words;
}

final _pages = <_Page>[
  _Page(
    'wifi',
    (l10n) => l10n.commonWifi,
    'wifi, wlan, internet, router, netzwerk, network, wireless, drahtlos',
  ),
  _Page(
    'mobile',
    (l10n) => l10n.settingsPageMobile,
    'mobilfunk, mobile daten, mobile data, sim, handynetz, 4g, 5g, lte, '
        'cellular, roaming, internet',
  ),
  _Page(
    'bluetooth',
    (l10n) => l10n.commonBluetooth,
    'kopfhörer, headphones, headset, lautsprecher, speaker, koppeln, pair',
  ),
  _Page(
    'hotspot',
    (l10n) => l10n.quickSettingsHotspot,
    'tethering, internet teilen, share internet',
  ),
  _Page(
    'display',
    (l10n) => l10n.quickSettingsDisplay,
    'bildschirm, anzeige, screen, display, helligkeit, brightness, dunkel, '
        'dark, nachtlicht, night light, blaulicht, blue light, größe, size',
  ),
  _Page(
    'sound',
    (l10n) => l10n.settingsPageSound,
    'ton, klang, lautstärke, volume, klingelton, ringtone, vibration, audio, '
        'stumm, mute, haptik, haptics',
  ),
  _Page(
    'notifications',
    (l10n) => l10n.notificationsTitle,
    'benachrichtigungen, mitteilungen, meldungen, banner, alerts, '
        'nicht stören, do not disturb, ruhe, quiet',
  ),
  _Page(
    'power',
    (l10n) => l10n.settingsPowerSection,
    'strom, energie, energy, standby, suspend, einschalttaste, power button, '
        'timeout',
  ),
  _Page(
    'battery',
    (l10n) => l10n.batteryTitle,
    'akku, batterie, laden, charging, ladestand, energiesparen, battery saver',
  ),
  _Page(
    'storage',
    (l10n) => l10n.settingsPageStorage,
    'speicherplatz, festplatte, disk space, freier platz, free space',
  ),
  _Page(
    'style',
    (l10n) => l10n.settingsPageStyle,
    'hintergrundbild, wallpaper, background, design, theme, thema, aussehen, '
        'appearance, farbe, color, colour, schriftart, font, ecken, corners',
  ),
  _Page(
    'security',
    (l10n) => l10n.settingsPageSecurity,
    'sicherheit, sperre, sperrbildschirm, lock screen, pin, code, '
        'fingerabdruck, fingerprint, entsperren, unlock',
  ),
  _Page(
    'privacy',
    (l10n) => l10n.settingsPagePrivacy,
    'datenschutz, privatsphäre, privacy, passwörter, passwords',
  ),
  _Page(
    'location',
    (l10n) => l10n.settingsPageLocation,
    'standort, ortung, gps, location, position',
  ),
  _Page(
    'permissions',
    (l10n) => l10n.settingsPermissionsSection,
    'berechtigungen, rechte, erlauben, erlaubnis, allow, permissions',
  ),
  _Page(
    'apps',
    (l10n) => l10n.settingsPageApps,
    'programme, anwendungen, applications, programs, standard-apps, '
        'default apps, deinstallieren, uninstall',
  ),
  _Page(
    'language',
    (l10n) => l10n.settingsPageLanguage,
    'sprache, language, tastatur, keyboard, autokorrektur, autocorrect, '
        'wörterbuch, dictionary, vorschläge, suggestions',
  ),
  _Page(
    'time',
    (l10n) => l10n.settingsPageTime,
    'uhr, uhrzeit, datum, zeitzone, clock, date, time zone',
  ),
  _Page(
    'accessibility',
    (l10n) => l10n.settingsPageAccessibility,
    'barrierefreiheit, bedienungshilfen, accessibility, bewegung, animationen, '
        'reduce motion, kontrast, contrast',
  ),
  _Page(
    'updates',
    (l10n) => l10n.settingsPageUpdates,
    'aktualisieren, aktualisierung, softwareupdate, upgrade',
  ),
  _Page(
    'about',
    (l10n) => l10n.settingsPageAbout,
    'geräteinfo, device info, modell, model, version, seriennummer',
  ),
];

/// Every page of Settings the search knows, by its id.
@visibleForTesting
Iterable<String> get searchedSettingsPages => _pages.map((page) => page.id);

/// The pages of Settings that answer [query], those it names first.
List<SettingsPlace> searchSettingsPages(
  AppLocalizations l10n,
  String query, {
  int limit = 3,
}) {
  final wanted = SearchText(query);
  return _best(
    _pages,
    (page) {
      // Only the start of a word: people type `pin`, not `appinfo`.
      final named = SearchText(page.title(l10n)).rank(wanted);
      if (named != null && named < 2) return named;
      final meant = SearchText(page.words).rank(wanted);
      return meant != null && meant < 2 ? 2 : null;
    },
    limit,
    (page) => SettingsPlace(
      page: page.id,
      title: page.title(l10n),
      detail: l10n.settingsApplicationTitle,
    ),
  );
}

List<R> _best<T, R>(
  Iterable<T> all,
  int? Function(T item) rankOf,
  int limit,
  R Function(T item) show,
) {
  final ranks = List.generate(3, (_) => <T>[]);
  for (final item in all) {
    if (rankOf(item) case final rank?) ranks[rank].add(item);
  }
  return [
    for (final item in ranks.expand((rank) => rank).take(limit)) show(item),
  ];
}

/// The contacts and file names a search looks through. They are read when
/// one begins and forgotten with it: nothing of them stays in the shell, and
/// nothing is read while the phone is locked.
class DrawerPlaceIndex extends ChangeNotifier {
  DrawerPlaceIndex({required this.home, required this.contactsFolder});

  /// One letter would find nearly every one.
  static const int minimumQuery = 2;

  final String home;
  final String contactsFolder;

  List<(ContactPlace, SearchText)>? _contacts;
  List<(FilePlace, SearchText)>? _files;
  int _serial = 0;
  bool _reading = false;
  bool _disposed = false;

  /// Everything was looked through.
  bool get complete => _contacts != null && _files != null;

  // Apart from the object, which cannot go to another isolate.
  static Future<List<ContactPlace>> _contactsIn(String folder) =>
      Isolate.run(() => readContacts(folder), debugName: 'contact search');
  static Future<List<FilePlace>> _filesIn(String home) =>
      Isolate.run(() => readFiles(home), debugName: 'file search');

  void open() {
    if (_reading || _disposed) return;
    _reading = true;
    final serial = _serial;
    // A folder on a filesystem that hangs holds back only itself.
    _contactsIn(contactsFolder).then(
      (found) {
        if (serial != _serial) return;
        _contacts = [
          for (final contact in found) (contact, SearchText(contact.title)),
        ];
        notifyListeners();
      },
      onError: (Object error) {
        if (serial != _serial) return;
        _contacts = const [];
        notifyListeners();
      },
    );
    _filesIn(home).then(
      (found) {
        if (serial != _serial) return;
        _files = [for (final file in found) (file, SearchText(file.title))];
        notifyListeners();
      },
      onError: (Object error) {
        if (serial != _serial) return;
        _files = const [];
        notifyListeners();
      },
    );
  }

  void clear() {
    _serial++;
    _reading = false;
    _contacts = null;
    _files = null;
  }

  List<DrawerPlace> search(String query) {
    if (query.trim().length < minimumQuery) return const [];
    final wanted = SearchText(query);
    final digits = _digits(query);
    return [
      ..._best(
        _contacts ?? const <(ContactPlace, SearchText)>[],
        (entry) =>
            entry.$2.rank(wanted) ??
            (digits.length > 2 && _digits(entry.$1.number).contains(digits)
                ? 2
                : null),
        4,
        (entry) => entry.$1,
      ),
      ..._best(
        _files ?? const <(FilePlace, SearchText)>[],
        (entry) => entry.$2.rank(wanted),
        5,
        (entry) => entry.$1,
      ),
    ];
  }

  /// Those of a query that is a number, else none.
  static String _digits(String text) =>
      RegExp(r'^[\d\s+()./-]+$').hasMatch(text)
      ? text.replaceAll(RegExp(r'\D'), '')
      : '';

  @override
  void dispose() {
    _disposed = true;
    clear();
    super.dispose();
  }
}

String _nameOf(String path) => path.substring(path.lastIndexOf('/') + 1);

/// With its dot; empty without one.
String _endingOf(String path) {
  final name = _nameOf(path);
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(dot) : '';
}

bool _hidden(FileSystemEntity entry) => _nameOf(entry.path).startsWith('.');

List<FileSystemEntity> _entries(Directory folder) {
  try {
    return folder
        .listSync(followLinks: false)
        .where((entry) => !_hidden(entry))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
  } on FileSystemException {
    return const [];
  }
}

/// The numbers in [folder]'s vCards and in those of its collections, one
/// level down, by the contacts' names: the same ones the phone app has.
@visibleForTesting
List<ContactPlace> readContacts(String folder) {
  const largest = 32 * 1024 * 1024;
  final top = _entries(Directory(folder));
  final cards = [
    ...top.whereType<File>(),
    for (final collection in top.whereType<Directory>())
      ..._entries(collection).whereType<File>(),
  ].where((file) => _endingOf(file.path).toLowerCase() == '.vcf');
  final found = <String, ContactPlace>{};
  for (final card in cards) {
    try {
      if (card.lengthSync() > largest) continue;
      for (final contact in _parseCards(
        utf8.decode(card.readAsBytesSync(), allowMalformed: true),
      )) {
        found.putIfAbsent(contact.id, () => contact);
      }
    } on FileSystemException {
      // One that cannot be read is not found.
    }
  }
  return found.values.toList()
    ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
}

Iterable<ContactPlace> _parseCards(String text) sync* {
  var name = '';
  var parts = '';
  final numbers = <String>[];
  // A line that starts with a space or tab goes on with the one before.
  final lines = text.replaceAll(RegExp(r'\r?\n[ \t]'), '').split('\n');
  for (final line in lines) {
    final colon = line.indexOf(':');
    if (colon < 0) continue;
    final key = line
        .substring(0, colon)
        .split(';')
        .first
        .split('.')
        .last
        .trim()
        .toUpperCase();
    final value = line.substring(colon + 1).trim();
    switch (key) {
      case 'BEGIN' when value.toUpperCase() == 'VCARD':
        name = parts = '';
        numbers.clear();
      case 'FN' when name.isEmpty:
        name = _unescaped(value);
      case 'N' when parts.isEmpty:
        final [family, given, ...] = [
          ...value.split(RegExp(r'(?<!\\);')),
          '',
          '',
        ];
        parts = _unescaped('$given $family').trim();
      case 'TEL':
        final bare = value.toLowerCase().startsWith('tel:')
            ? value.substring(4).split(';').first
            : value;
        final number = _unescaped(bare);
        if (RegExp(r'^\+?[\d\s()./-]*\d[\d\s()./-]*$').hasMatch(number)) {
          numbers.add(number);
        }
      case 'END' when value.toUpperCase() == 'VCARD':
        final shown = name.isEmpty ? parts : name;
        if (shown.isEmpty) continue;
        for (final number in numbers) {
          yield ContactPlace(title: shown, detail: number);
        }
    }
  }
}

String _unescaped(String value) => value
    .replaceAll(RegExp(r'\\[nN]'), ' ')
    .replaceAllMapped(RegExp(r'\\(.)'), (match) => match[1]!)
    .trim();

/// The files in [home] and its folders, those nearest first. Hidden ones are
/// left out, and links are not followed. It stops at [limit] files or after
/// [time], so a huge home only costs its deepest ones.
@visibleForTesting
List<FilePlace> readFiles(
  String home, {
  int limit = 20000,
  int depth = 8,
  Duration time = const Duration(seconds: 5),
}) {
  final watch = Stopwatch()..start();
  final files = <FilePlace>[];
  var folders = [Directory(home)];
  for (var level = 0; level < depth && folders.isNotEmpty; level++) {
    final next = <Directory>[];
    for (final folder in folders) {
      if (watch.elapsed > time) return files;
      final within = folder.path == home
          ? '~'
          : folder.path.substring(home.length + 1);
      for (final entry in _entries(folder)) {
        if (entry is File) {
          if (files.length == limit) return files;
          files.add(FilePlace(path: entry.path, detail: within));
        } else if (entry is Directory &&
            _nameOf(entry.path) != 'node_modules') {
          next.add(entry);
        }
      }
    }
    folders = next;
  }
  return files;
}
