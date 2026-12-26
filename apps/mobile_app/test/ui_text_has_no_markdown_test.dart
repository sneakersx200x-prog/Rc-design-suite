import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Arabic user-facing text is not markdown, and the app prints what it is given.
//
// The chapter-8 note carried `**` around four words to emphasise them. Nothing
// parses it: the tab printed the asterisks and the paragraph read as a smudge,
// and the words it was meant to lift were the ones a reader skipped. A mark
// that only works in a renderer that is not there is noise, and noise in a
// paragraph is worse than a plain sentence.
//
// The guard walks the app's own strings and counts, per file and per mark, how
// many Arabic strings still carry one. The count is held in
// tool/ui-markdown-baseline.txt: a file may go DOWN freely - that is the debt
// being paid - and a count that goes UP fails, because that is a new mark
// added to a page that cannot render it. The list is printed every run, so the
// number is in the log of every batch and cannot drift quietly.
//
// It looks at the strings that carry Arabic, because that is where the mistake
// was made and where a backtick or a double asterisk has no other job: in an
// English string a backtick can be a name and `__` can be a blank.

final RegExp _single = RegExp(r"'((?:[^'\\\n]|\\.)*)'");
final RegExp _double = RegExp(r'"((?:[^"\\\n]|\\.)*)"');
final RegExp _arabic = RegExp(r'[\u0600-\u06FF]');

const _marks = ['**', '__', '`'];

Map<String, int> _counts() {
  final counts = <String, int>{};
  for (final e in Directory('lib').listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    for (final line in e.readAsLinesSync()) {
      if (line.trimLeft().startsWith('//')) continue;
      final strings = [
        ..._single.allMatches(line).map((m) => m.group(1) ?? ''),
        ..._double.allMatches(line).map((m) => m.group(1) ?? ''),
      ];
      for (final s in strings) {
        if (!_arabic.hasMatch(s)) continue;
        for (final mark in _marks) {
          if (s.contains(mark)) {
            final key = '${e.path} $mark';
            counts[key] = (counts[key] ?? 0) + 1;
          }
        }
      }
    }
  }
  return counts;
}

Map<String, int> _baseline() {
  final f = File('tool/ui-markdown-baseline.txt');
  if (!f.existsSync()) return {};
  final out = <String, int>{};
  for (final line in f.readAsLinesSync()) {
    final t = line.trim();
    if (t.isEmpty || t.startsWith('#')) continue;
    final parts = t.split(RegExp(r'\s+'));
    if (parts.length < 3) continue;
    out['${parts[0]} ${parts[1]}'] = int.parse(parts[2]);
  }
  return out;
}

void main() {
  test('no Arabic string carries a mark the app cannot render', () {
    final now = _counts();
    final base = _baseline();
    final total = now.values.fold(0, (a, b) => a + b);

    // The whole list, every run: the number belongs in the log beside the
    // guard count, and a list that is only printed when it grows is a list
    // nobody reads.
    final report = [
      for (final k in (now.keys.toList()..sort())) '  $k ${now[k]}',
    ].join('\n');
    // ignore: avoid_print
    print(
      'MARKDOWN IN ARABIC STRINGS: $total sites in ${now.length} files\n'
      '$report',
    );

    final grown = <String>[];
    for (final e in now.entries) {
      final before = base[e.key] ?? 0;
      if (e.value > before) {
        grown.add('${e.key}: ${e.value} now, $before in the baseline');
      }
    }
    expect(
      grown,
      isEmpty,
      reason:
          'A new mark in an Arabic string is printed as written. Remove it, or '
          'fix it into plain words:\n${grown.join('\n')}',
    );
  });
}
