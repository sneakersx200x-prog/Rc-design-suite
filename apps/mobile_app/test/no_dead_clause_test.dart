import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A clause number in the printed code is a claim about a page, and the page is
// the only authority for it. Chapter 4 of the 2025 print carries 4-1, 4-2 and
// 4-3, and the layout sheet's deflection waiver cited 4-4-1-3 in eight places
// for table (4-10), the L/t ratios and the fy correction - none of which is a
// clause: the table and the ratios are cl. 4-3-1-3 (p. 4-65) and the two-way
// route is Eq 4-82 of cl. 4-3-1-3-2 (p. 4-66).
//
// The chapter is not the rule, though. 4-4-7-6 «البلاطات الخرسانية المسلحة» is
// printed on p.6-76, on a chapter-6 page, because the print numbers a child as
// <item>-<parent>: p.6-75 prints 4-7-6 and its children 1-4-7-6, 2-4-7-6 and
// 3-4-7-6, and p.6-76 carries the fourth. Read on the page, 2026-12-25.
//
// So a 4-4-x citation is checked against the register, which carries a page or
// a reason for every number in it, and never against the chapter the prefix
// looks like. That is also why this test reads tool/citations.txt instead of
// carrying its own list: the list would be a second register, and the two would
// disagree.

/// The numbers tool/citations.txt carries as live: everything outside the
/// absent and old-edition groups. A number in those groups is a claim that no
/// page prints it, so it must not license a citation.
Set<String> _liveNumbers(String path) {
  final known = <String>{};
  var dead = false;
  for (final line in File(path).readAsLinesSync()) {
    // A wrapped sentence inside a group header is prose, not a header.
    if (line.startsWith('#   ')) continue;
    final text = line.trim();
    if (text.startsWith('#')) {
      final head = text.replaceFirst(RegExp(r'^#+\s*'), '').toLowerCase();
      dead = head.startsWith('absent') || head.startsWith('old edition');
      continue;
    }
    if (text.isEmpty || dead) continue;
    known.add(text.split('|').first.trim());
  }
  return known;
}

void main() {
  test('no source file cites a 4-4 clause the register does not carry', () {
    final known = _liveNumbers('tool/citations.txt');
    final offenders = <String>[];
    for (final e in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      // The register itself is not a citation of anything. citation_status.dart
      // exists to say which numbers the print carries and which it does not,
      // so its 'absent' entries are the record of the defect this test is
      // about - reading them as citations made the file that documents the
      // dead clause the only offender for it.
      if (e.path.endsWith('citation_status.dart')) continue;
      final text = e.readAsStringSync();
      // Chapter 4 is cited as 4-x; the fire clauses of chapter two read
      // 2-4-4-3, so a bare 4-4 after a digit is a different clause and not a
      // dead one. The look-behind is what keeps this test off those.
      for (final m in RegExp(r'(?<![0-9-])4-4-\d[0-9-]*').allMatches(text)) {
        final number = m.group(0).toString();
        if (known.contains(number)) continue;
        offenders.add('${e.path}: $number');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'clauses of 4-4 that no page in the register carries: '
          '$offenders',
    );
  });

  test('the waiver table cites the clause the page carries', () {
    final engine = File('lib/layout_engine.dart').readAsStringSync();
    expect(engine, contains('Table (4-10), p. 4-65'));
    expect(engine, contains('cl. 4-3-1-3'));
    expect(engine, contains('Eq 4-82 of'));
    expect(engine, contains('cl. 4-3-1-3-2'));
  });
}
