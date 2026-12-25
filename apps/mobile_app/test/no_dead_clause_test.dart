import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A clause number in the printed code is a claim about a page. Chapter 4 of the
// 2025 print carries 4-1, 4-2 and 4-3 and no 4-4 at all, so a citation to
// 4-4-x is a page that does not exist: it reads as authority and carries none.
//
// The layout sheet's deflection waiver cited 4-4-1-3 in eight places for table
// (4-10), the L/t ratios and the fy correction. The table is in cl. 4-3-1-3
// (p. 4-65) and the two-way route that follows it is Eq 4-82 of cl. 4-3-1-3-2
// (p. 4-66). This test is the guard: the dead number may not come back.

void main() {
  test('no source file cites a clause of chapter 4-4', () {
    final offenders = <String>[];
    for (final e in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      final lines = e.readAsStringSync().split('\n');
      // Chapter 4 is cited as 4-x; the fire clauses of chapter two read
      // 2-4-4-3, so a bare 4-4 after a digit is a different clause and not a
      // dead one. The look-behind is what keeps this test off those.
      for (var i = 0; i < lines.length; i++) {
        // A line that quotes the edition's own numbering is not a citation.
        // The slab guide records one: the print carries «4-4-7-6» on p.6-76, a
        // page of chapter six, and its note says so. That is a fact about the
        // book, not a claim to authority, so it is marked and skipped: a
        // citation is dead when the file asks a reader to go and read it.
        if (lines[i].contains('PRINT-ANOMALY')) continue;
        final m = RegExp(
          r'(?<![0-9-])4-4-\d[0-9-]*',
        ).allMatches(lines[i]);
        for (final hit in m) {
          offenders.add('${e.path}:${i + 1}: ${hit.group(0)}');
        }
      }
    }
    expect(offenders, isEmpty, reason: 'clauses that do not exist: $offenders');
  });

  test('the waiver table cites the clause the page carries', () {
    final engine = File('lib/layout_engine.dart').readAsStringSync();
    expect(engine, contains('Table (4-10), p. 4-65'));
    expect(engine, contains('cl. 4-3-1-3'));
    expect(engine, contains('Eq 4-82 of'));
    expect(engine, contains('cl. 4-3-1-3-2'));
  });
}
