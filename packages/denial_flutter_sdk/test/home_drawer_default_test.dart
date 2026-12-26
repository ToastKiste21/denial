import 'dart:io';

import 'package:denial_flutter_sdk/applications.dart';
import 'package:denial_flutter_sdk/environment.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the drawer is on for a phone never set up, and only there', () async {
    Future<bool> drawer(String? profile, {String? layout}) async {
      final home = Directory.systemTemp.createTempSync('home');
      if (layout != null) {
        File('${home.path}/config/denia-home/layout.json')
          ..createSync(recursive: true)
          ..writeAsStringSync(layout);
      }
      final container = ProviderContainer(
        overrides: [
          startupEnvironmentProvider.overrideWithValue(
            StartupEnvironment({
              'HOME': home.path,
              'XDG_CONFIG_HOME': '${home.path}/config',
              'XDG_DATA_DIRS': '${home.path}/none',
              'DENIAL_SHELL_PROFILE': ?profile,
            }),
          ),
        ],
      );
      try {
        container.listen(homeGridControllerProvider, (_, _) {});
        final grid = await container.read(homeGridControllerProvider.future);
        return grid.drawer;
      } finally {
        container.dispose();
        home.deleteSync(recursive: true);
      }
    }

    expect(await drawer('mobile'), isTrue);
    expect(await drawer(null), isFalse);
    expect(await drawer('mobile', layout: '{"drawer":false}'), isFalse);
    expect(await drawer('mobile', layout: '{corrupt json'), isFalse);
    expect(await drawer(null, layout: '{"drawer":true}'), isTrue);
  });
}
