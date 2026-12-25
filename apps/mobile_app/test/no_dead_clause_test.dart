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
      //
      // A number in quotes, on a line that also names the page it is printed
      // on, is a quotation of the edition rather than a citation: the slab
      // guide records that the print carries «4-4-7-6» on p.6-76, a page of
      // chapter six. That is a fact about the book and a reader who follows it
      // finds the page. A bare number, or a quoted one with no page beside it,
      // is still a failure - which is the whole point: authority is claimed by
      // the page, and a quotation that names its page claims none.
      final quoted = RegExp(r'[«"\u201c][^»"\u201d]*[»"\u201d]');
      final page = RegExp(r'(p\.\s*\d+-\d+|ص\.\s*\d+-\d+)');
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        for (final m in RegExp(
          r'(?<![0-9-])4-4-\d[0-9-]*',
        ).allMatches(line)) {
          final isQuoted = quoted.allMatches(line).any(
            (q) => m.start >= q.start && m.end <= q.end,
          );
          if (isQuoted && page.hasMatch(line)) continue;
          offenders.add('${e.path}:${i + 1}: ${m.group(0)}');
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
