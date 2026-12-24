import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Clause numbers that are not printed on the page must not appear in the code as
// if they were. Two were found on 24 Dec 2026: 6-2-2-3-b-1 (the page lists the
// two cases of item «ب» as plain numbers) and 6-2-2-5 (the waffle clause is
// printed 6-2-3). A number in the source reads as a document.
void main() {
  test('no unprinted clause number is cited in lib', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final text = f.readAsStringSync();
      for (final bad in ['6-2-2-5', '6-2-2-3-b-1', '6-2-2-3-b-2']) {
        if (text.contains(bad)) offenders.add('${f.path}: $bad');
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('the waffle clause is cited as 6-2-3', () {
    final source = File('lib/ribbed_slab.dart').readAsStringSync();
    expect(source.contains('6-2-3 p.6-15'), isTrue);
  });
}
