import 'dart:io';

import 'package:denial_desktop/src/state/secret_digits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('holds, corrects and hands over the digits once', () {
    final digits = SecretDigits(capacity: 4);
    [1, 2, 3, 4, 5].forEach(digits.add);
    expect(digits.length, 4, reason: 'no more than it has room for');
    digits
      ..removeLast()
      ..add(0);
    expect(digits.take(), '1230');
    expect(digits.isEmpty, isTrue);
    expect(digits.take(), '');
    digits
      ..add(7)
      ..clear();
    expect(digits.take(), '');
    digits.dispose();
    digits.dispose();
  });

  test('its page stays out of core dumps', () {
    final digits = SecretDigits();
    addTearDown(digits.dispose);
    expect(digits.guarded, isTrue);
    final start = digits.address;
    var inside = false;
    String? flags;
    for (final line in File('/proc/self/smaps').readAsLinesSync()) {
      final range = RegExp('^([0-9a-f]+)-([0-9a-f]+) ').firstMatch(line);
      if (range != null) {
        // The last mapping, vsyscall, lies beyond what an int holds.
        final from = int.tryParse(range[1]!, radix: 16);
        final to = int.tryParse(range[2]!, radix: 16);
        inside = from != null && to != null && from <= start && start < to;
      } else if (inside && line.startsWith('VmFlags:')) {
        flags = line;
      }
    }
    expect(flags, isNotNull);
    expect(flags!.split(' '), contains('dd'), reason: 'VM_DONTDUMP');
    expect(flags.split(' '), contains('wf'), reason: 'VM_WIPEONFORK');
  }, testOn: 'linux');
}
