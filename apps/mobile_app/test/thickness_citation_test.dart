import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A citation is a claim about a page, and on printed p.6-4 two clauses sit one
// under the other: 6-2-1-2-1 is the minimum thickness - L/30, L/35, L/40 by
// support condition and the 80 and 120 mm floor - and 6-2-1-2-2 is the bending
// moments of the same page. The app cited 6-2-1-2-2 for the thickness in six
// places, and a reader who followed it landed on a clause that exists and says
// something else.
//
// This is the guard: a line that talks about thickness may not cite 6-2-1-2-2
// unless it also names 6-2-1-2-1, which is the only way the two can honestly
// share a sentence. The moment files cite 6-2-1-2-2 for the coefficients, which
// is what that clause is, and they carry no thickness word.
void main() {
  const thickness = r'L/30|L/35|L/40|thickness|minThickness|t_min|سمك|السماكة';

  test('no thickness line cites the bending-moments clause 6-2-1-2-2', () {
    final offenders = <String>[];
    for (final e in Directory('lib').listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      // The coefficient files cite 6-2-1-2-2 for the moments of the clause,
      // which is what it holds; they are the one place the number is right.
      if (e.path.endsWith('ribbed_span_moments.dart') ||
          e.path.endsWith('ribbed_cantilever.dart')) {
        continue;
      }
      final lines = e.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!line.contains('6-2-1-2-2')) continue;
        if (line.contains('6-2-1-2-1')) continue;
        // A citation and the word it stands for can be a few lines apart: the
        // clause is named once and the thickness is discussed around it.
        final from = i - 6 < 0 ? 0 : i - 6;
        final to = i + 7 > lines.length ? lines.length : i + 7;
        final window = lines.sublist(from, to).join('\n');
        if (!RegExp(thickness).hasMatch(window)) continue;
        offenders.add('${e.path}:${i + 1}: ${line.trim()}');
      }
    }
    expect(offenders, isEmpty, reason: 'the thickness floor is 6-2-1-2-1');
  });
}
