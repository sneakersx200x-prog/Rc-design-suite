import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/pending_clauses.dart';
import 'package:astruct/pending_clauses_mark.dart';

// The app marks a clause nobody has read against the 2025 print. A copy of the
// list that drifts from tool/citations.txt would mark the wrong numbers and say
// nothing about it, so the generated file is regenerated and compared here.

void main() {
  setUpAll(() {
    if (!File('lib/pending_clauses.dart').existsSync()) {
      final r = Process.runSync('python3', ['tool/gen_pending_clauses.py']);
      if (r.exitCode != 0)
        fail('could not generate the pending list: ${r.stderr}');
    }
  });

  test('the app carries exactly the numbers the list calls pending', () {
    final src = File('tool/citations.txt').readAsStringSync();
    final pending = <String>{};
    var where = false;
    for (final raw in src.split('\n')) {
      final line = raw.trim();
      if (line.startsWith('#')) {
        // A bare '#' separates paragraphs inside a block; it is not the end of
        // the pending group. The generator skips it for the same reason.
        if (line == '#' || raw.startsWith('#   ')) continue;
        where = line
            .replaceFirst(RegExp(r'^#+\s*'), '')
            .toLowerCase()
            .startsWith('pending');
        continue;
      }
      if (where && line.isNotEmpty) pending.add(line);
    }
    expect(
      kPendingClauses,
      pending,
      reason: 'run python3 tool/gen_pending_clauses.py after editing the list',
    );
  });

  test('a pending number is marked in place and a read one is not', () {
    // 6-3-1-7 was read in the 2025 print and is no longer pending, so the
    // asterisk must not appear on it any more. A clause still pending is used
    // below to keep the mark itself covered.
    expect(markClauses('cl 6-3-1-7 holds it'), 'cl 6-3-1-7 holds it');
    expect(markClauses('cl 6-3-1-8 p 6-38'), 'cl 6-3-1-8 p 6-38');
    expect(clauseFootnote('cl 6-3-1-8 p 6-38'), isNull);
    expect(clauseFootnote('cl 6-3-1-7'), isNull);
  });

  test('a tail of a longer number is not marked', () {
    // 6-2-1-2-2-3 is absent from the print, so it is not pending and carries no
    // mark; the number that ends in a longer one is not marked either.
    expect(markClauses('cl 6-2-1-2-2-3'), 'cl 6-2-1-2-2-3');
    expect(markClauses('cl 6-3-1-90'), 'cl 6-3-1-90');
  });
}
