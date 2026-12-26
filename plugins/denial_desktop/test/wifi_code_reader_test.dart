import 'dart:convert';
import 'dart:typed_data';

import 'package:denial_desktop/src/widgets/connectivity/wifi_code_reader.dart';
import 'package:test/test.dart';

List<int> record(String kind, List<int> rest) => [
  kind.codeUnitAt(0),
  ...Uint8List(4)..buffer.asByteData().setUint32(0, rest.length, Endian.little),
  ...rest,
];

Future<List<WifiCodeEvent>> read(List<List<int>> chunks) =>
    Stream.fromIterable(chunks).transform(const WifiCodeRecords()).toList();

void main() {
  test('records are read however they arrive', () async {
    final said = [
      ...record('P', [2, 0, 1, 0, 1, 2, 3, 4, 5, 6, 7, 8]),
      ...record('O', []),
      ...record('N', utf8.encode('Café')),
      ...record('?', [1, 2]),
      ...record('R', utf8.encode('why')),
      ...record('J', []),
    ];
    for (final chunks in [
      [said],
      [
        for (final byte in said) [byte],
      ],
    ]) {
      final events = await read(chunks);
      expect(events, hasLength(5));
      final picture = events.first as WifiCodePicture;
      expect([picture.width, picture.height], [2, 1]);
      expect(picture.bgra, [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(events[1], isA<WifiCodeOther>());
      expect((events[2] as WifiCodeNetwork).name, 'Café');
      expect((events[2] as WifiCodeNetwork).joinable, isTrue);
      expect((events[3] as WifiCodeRefused).why, 'why');
      expect(events[4], isA<WifiCodeJoined>());
    }
  });

  test('a picture larger than the first buffer is whole', () async {
    final pixels = Uint8List(480 * 640 * 4)..last = 9;
    final said = Uint8List.fromList(
      record('P', [0xe0, 1, 0x80, 2, ...pixels]) + record('T', []),
    );
    final events = await read([
      for (var at = 0; at < said.length; at += 65536)
        said.sublist(at, (at + 65536).clamp(0, said.length)),
    ]);
    expect((events.first as WifiCodePicture).bgra, pixels);
    expect(events.last, isA<WifiCodeTimedOut>());
  });

  test('what is no picture is left out, and what is no record ends it', () {
    expect(
      read([
        record('P', [2, 0, 2, 0, 1]),
      ]),
      completion(isEmpty),
    );
    expect(
      read([
        [80, 255, 255, 255, 255],
      ]),
      throwsFormatException,
    );
  });
}
