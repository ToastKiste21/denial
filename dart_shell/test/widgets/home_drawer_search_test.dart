import 'dart:io';

import 'package:denial_desktop/src/launcher/home_drawer_places.dart';
import 'package:denial_desktop/src/launcher/widgets/home_app_drawer.dart';
import 'package:denial_desktop/src/state/reference_shell_controller.dart';
import 'package:denial_desktop/src/state/reference_shell_state.dart';
import 'package:denial_flutter_sdk/applications.dart';
import 'package:denial_flutter_sdk/environment.dart';
import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/settings.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:material_ui/material_ui.dart'
    show DefaultMaterialLocalizations, Material, MaterialType;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/settings_fixtures.dart';

class _Shell extends ReferenceShellController {
  @override
  ReferenceShellState build() =>
      ReferenceShellState.initial(ShellState.initial(locked: false));

  void lockNow() => state = state.copyWith(lockLayerVisible: true);

  @override
  void setKeyboardFieldRides(bool rides) {}
  @override
  void dismissEdgePanel() {}
}

void main() {
  late Directory home;
  setUp(() => home = Directory.systemTemp.createTempSync('drawer'));
  tearDown(() => home.deleteSync(recursive: true));

  String contacts() => '${home.path}/.local/share/contacts';
  void write(String path, [String text = '']) => File('${home.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  String card(String name, String number, {String more = ''}) =>
      'BEGIN:VCARD\r\nVERSION:3.0\r\nFN:$name\r\nN:Muster;Erika;;;\r\n'
      '${more}TEL;TYPE=CELL:$number\r\nEND:VCARD\r\n';

  group('Settings', () {
    final de = lookupAppLocalizations(const Locale('de'));
    final en = lookupAppLocalizations(const Locale('en'));
    List<String> pages(String query, [AppLocalizations? l10n]) => [
      for (final place in searchSettingsPages(l10n ?? de, query)) place.page,
    ];

    test('are found by their name and by everyday words', () {
      for (final (query, page) in [
        ('WLAN', 'wifi'),
        ('w-lan', 'wifi'),
        ('Klingelton', 'sound'),
        ('kopfhoerer', 'bluetooth'),
        ('nicht stören', 'notifications'),
        ('pin', 'security'),
        ('uhrzeit', 'time'),
        ('helligkeit', 'display'),
        ('barriere', 'accessibility'),
      ]) {
        expect(pages(query), contains(page), reason: query);
        expect(pages(query, en), contains(page), reason: query);
      }
    });

    test('come by name first, few, and by the start of a word', () {
      expect(pages('sp').first, isNot('display'));
      expect(pages('sprache').first, 'language');
      expect(pages('s').length, lessThanOrEqualTo(3));
      expect(pages('lautstaerke'), ['sound']);
      expect(pages('tooth'), isEmpty);
      expect(pages(''), isEmpty);
      expect(
        searchedSettingsPages.toSet().length,
        searchedSettingsPages.length,
      );
    });
  });

  test('contacts come from the cards the phone app has', () {
    write('.local/share/contacts/a.vcf', card('Zoe Bär', '+49 40 1234567'));
    write(
      '.local/share/contacts/cloud/b.vcf',
      '${card(r'Anna\, Dr.', 'tel:+49401;ext=2')}'
          'BEGIN:VCARD\nN:Muster;Max;;;\nitem1.TEL:0123\n 456\nEND:VCARD\n'
          'BEGIN:VCARD\nFN:No number\nEND:VCARD\n'
          'BEGIN:VCARD\nFN:Code\nTEL:*#06#\nEND:VCARD\n',
    );
    write('.local/share/contacts/cloud/deep/c.vcf', card('Deep', '1'));
    write('.local/share/contacts/.trash/d.vcf', card('Deleted', '1'));
    write('.local/share/contacts/note.txt', card('Text', '1'));
    final found = readContacts(contacts());
    expect(
      [for (final contact in found) '${contact.title}|${contact.number}'],
      ['Anna, Dr.|+49401', 'Max Muster|0123456', 'Zoe Bär|+49 40 1234567'],
    );
    expect(found.last.command, ['calls', 'tel:%2B49%2040%201234567']);
    expect(readContacts('${home.path}/none'), isEmpty);
  });

  test('files are found near first, without hidden ones and links', () {
    write('Documents/deep/Rechnung.pdf');
    write('Downloads/rechnung 2.pdf');
    write('letter.txt');
    write('.cache/rechnung.tmp');
    write('Documents/.rechnung.swp');
    Link('${home.path}/loop').createSync(home.path);
    String shown(FilePlace file) => '${file.detail}/${file.title}';
    expect(readFiles(home.path).map(shown), [
      '~/letter.txt',
      'Downloads/rechnung 2.pdf',
      'Documents/deep/Rechnung.pdf',
    ]);
    expect(readFiles(home.path, limit: 2), hasLength(2));
    expect(readFiles(home.path, depth: 1).map(shown), ['~/letter.txt']);
    expect(readFiles(home.path).last.command, [
      'gio',
      'open',
      '${home.path}/Documents/deep/Rechnung.pdf',
    ]);
  });

  test('the index reads when asked, and forgets', () async {
    write('Documents/Zoo.pdf');
    write('.local/share/contacts/a.vcf', card('Zoe', '+49 40 1234567'));
    final index = DrawerPlaceIndex(home: home.path, contactsFolder: contacts());
    addTearDown(index.dispose);
    Future<void> read() async {
      index.open();
      for (var i = 0; i < 500 && !index.complete; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(index.complete, isTrue);
    }

    expect(index.search('zo'), isEmpty);
    await read();
    expect(
      [for (final place in index.search('zo')) place.title],
      ['Zoe', 'Zoo.pdf'],
    );
    expect(index.search('z'), isEmpty);
    expect(index.search('4012').single.title, 'Zoe');
    index.clear();
    expect(index.search('zo'), isEmpty);
    // One forgotten while it read stays forgotten.
    index
      ..open()
      ..clear();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(index.search('zo'), isEmpty);
    await read();
    expect(index.search('zo'), hasLength(2));
  });

  testWidgets('the drawer shows them under the apps, and never locked', (
    tester,
  ) async {
    write('Documents/WLAN-Plan.pdf');
    write('.local/share/contacts/a.vcf', card('Wlady', '+49 40 1234567'));
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 1.75;
    addTearDown(tester.view.reset);
    final opened = <DrawerPlace>[];
    final launched = <HomeGridItem>[];
    final app = HomeGridItem.app(
      const DesktopApp(
        id: 'wlan-scanner.desktop',
        name: 'WLAN-Scanner',
        exec: 'scan',
        desktopPath: '/scan.desktop',
        categories: [],
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          startupEnvironmentProvider.overrideWithValue(
            StartupEnvironment({'HOME': home.path}),
          ),
          shellSettingsProvider.overrideWith(
            () => FixedSettings(const ShellSettings()),
          ),
          referenceShellProvider.overrideWith(_Shell.new),
        ],
        child: Localizations(
          locale: const Locale('de'),
          delegates: const [
            ...AppLocalizations.localizationsDelegates,
            DefaultMaterialLocalizations.delegate,
          ],
          child: ShellTheme(
            data: const ShellThemeData(),
            child: MediaQuery(
              data: MediaQueryData.fromView(tester.view),
              child: Material(
                type: MaterialType.transparency,
                child: Overlay(
                  initialEntries: [
                    OverlayEntry(
                      builder: (context) => HomeAppDrawer(
                        openness: const AlwaysStoppedAnimation(1),
                        slots: [app],
                        offHome: const [],
                        columns: 4,
                        onLaunch: (app, _) => launched.add(app),
                        onOpenPlace: (place, _) => opened.add(place),
                        onHold: (_, _, _) {},
                        onDrag: (_) {},
                        onDragEnd: (_) {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    Future<void> type(String text) async {
      await tester.enterText(find.byType(EditableText), text);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(find.text('WLAN'), findsNothing);
    await type('wla');
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('WLAN-Scanner'), lessThan(top('WLAN')));
    expect(top('WLAN'), lessThan(top('Wlady')));
    expect(top('Wlady'), lessThan(top('WLAN-Plan.pdf')));
    expect(find.text('Nichts gefunden').hitTestable(), findsNothing);

    // The search key opens the app; without one, the first place.
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(launched, [app]);
    await type('klingelton');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect((opened.single as SettingsPlace).page, 'sound');

    await type('wlady');
    await tester.tap(find.text('Wlady'));
    await tester.pump();
    expect((opened.last as ContactPlace).number, '+49 40 1234567');

    await type('wla');
    expect(find.text('Wlady'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeAppDrawer)),
    );
    (container.read(referenceShellProvider.notifier) as _Shell).lockNow();
    await tester.pump();
    expect(find.text('Wlady'), findsNothing);
    expect(find.text('WLAN-Plan.pdf'), findsNothing);
    expect(find.text('WLAN'), findsNothing);
    await type('wlad');
    expect(find.text('Wlady'), findsNothing);
  });
}
