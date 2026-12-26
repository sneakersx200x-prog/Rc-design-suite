import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/doc_l10n.dart';

// Every phrase a writer prints has to be in the dictionary, and this is how the
// count is kept honest while the dictionary is filled: a file is listed as done
// only when every phrase it prints is translated, and a done file that loses an
// entry fails here.
//
// The scan mirrors what the shell does to a string before it looks it up: the
// adjacent literals Dart glues together are one sentence, and the numbers in it
// are cut to {} so 'required 4 bars' and 'required 6 bars' are one entry.

class _Phrase {
  _Phrase(this.file, this.key);
  final String file;
  final String key;

  // A failing expect that prints 'Instance of _Phrase' tells nobody which
  // phrase is missing.
  @override
  String toString() => '$file | $key';
}

final _digits = RegExp(r'-?\d+(\.\d+)?');
final _interpolation = RegExp(r'\$\{[^}]*\}');
final _plainInterpolation = RegExp(r'\$[A-Za-z_]\w*');
final _literal = RegExp(r"(?:\s*)'((?:[^'\\\n]|\\.)*)'");
final _arabic = RegExp(r'[\u0600-\u06FF]');
final _words = RegExp(r"[A-Za-z][A-Za-z'\-]+");

/// The sentences in one writer, keyed the way the dictionary keys them.
List<String> phrasesIn(String source) {
  final body = source
      .split('\n')
      .map((l) => l.trimLeft().startsWith('//') ? '' : l.split('//').first)
      .join('\n');
  final out = <String>[];
  var i = 0;
  while (i < body.length) {
    if (body[i] != "'") {
      i++;
      continue;
    }
    final parts = <String>[];
    var j = i;
    while (true) {
      final m = _literal.matchAsPrefix(body, j);
      if (m == null) break;
      parts.add(_unescape(m.group(1)!));
      j = m.end;
    }
    if (parts.isNotEmpty) {
      final s = parts.join();
      if (_isProse(s)) {
        final key = _key(s);
        if (!out.contains(key)) out.add(key);
      }
      i = j;
      continue;
    }
    i++;
  }
  return out;
}

/// A literal as Dart reads it: the escapes are gone, so `\u00D7` is the
/// multiplication sign the page gets and not the six characters in the source.
String _unescape(String s) => s
    .replaceAllMapped(
      RegExp(r'\\u([0-9A-Fa-f]{4})'),
      (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)),
    )
    .replaceAll(r'\\', '\\')
    .replaceAll(r"\'", "'")
    .replaceAll(r'\"', '"');

bool _isProse(String s) {
  if (s.trim().isEmpty) return false;
  // A literal that still carries a brace after the interpolation is cut out is
  // half of an expression, not a sentence.
  if (RegExp(r'[{}]').hasMatch(s.replaceAll(_interpolation, ''))) return false;
  if (_arabic.hasMatch(s)) return false;
  if (_plainInterpolation.hasMatch(s)) return false;
  if (RegExp(r'\.(dart|pdf|png|ttf|otf)$').hasMatch(s)) return false;
  // A map key or an identifier ('strip.section') is one word with a dot in it,
  // and it is not a sentence anybody reads.
  if (!RegExp(r'\s').hasMatch(s.trim())) return false;
  // 'dart:math' and its like are imports, not sentences.
  if (RegExp(r'^[a-z]+:[a-z_]+$').hasMatch(s.trim())) return false;
  final bare = s.replaceAll(_interpolation, '');
  return _words.allMatches(bare).length >= 2;
}

String _key(String s) =>
    s.replaceAll(_interpolation, '{}').replaceAll(_digits, '{}');

void main() {
  /// The writers whose every phrase is translated. A file joins this list when
  /// its coverage is complete, and never leaves it.
  const done = <String>{
    'wind_pdf.dart',
    'column_drawing_pdf.dart',
    'schedule_pdf.dart',
    'set_pdf.dart',
    'sections_pdf.dart',
    'seismic_pdf.dart',
    'wall_pdf.dart',
    'stair_pdf.dart',
    'punch_pdf.dart',
    'footing_pdf.dart',
    'geotech_pdf.dart',
    'boq_pdf.dart',
    'beam_pdf.dart',
    'column_pdf.dart',
    'slab_pdf.dart',
    'inputs_pdf.dart',
    'combined_footing_pdf.dart',
    'pile_cap_pdf.dart',
  };

  test('every phrase of a finished writer is in the dictionary', () {
    final files =
        Directory('lib/report')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('_pdf.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    final missing = <_Phrase>[];
    var total = 0;
    for (final f in files) {
      final name = f.uri.pathSegments.last;
      for (final key in phrasesIn(f.readAsStringSync())) {
        total++;
        if (docArabicOf(key) == null) missing.add(_Phrase(name, key));
      }
    }
    final doneMissing = missing.where((m) => done.contains(m.file)).toList();
    final report = StringBuffer()
      ..writeln(
        'phrases: $total, translated: ${total - missing.length}, '
        'missing: ${missing.length}',
      );
    for (final file in done) {
      final n = missing.where((m) => m.file == file).length;
      report.writeln('  $file: $n missing');
    }
    // ignore: avoid_print
    print(report);
    expect(
      doneMissing,
      isEmpty,
      reason:
          'a finished writer prints a phrase the dictionary does not carry:\n'
          '${doneMissing.map((m) => '${m.file}  ${m.key}').join('\n')}',
    );
  });

  test('the dictionary never carries a phrase twice under two keys', () {
    // A key that differs by a long dash, a curly apostrophe or a trailing space
    // is a translation that will never be found. The two sides of a merge are
    // where that happens.
    final seen = <String, String>{};
    for (final e in docAr.entries) {
      final bare = e.key
          .replaceAll('\u2014', '-')
          .replaceAll('\u2013', '-')
          .replaceAll('\u2019', "'")
          .trim();
      expect(
        seen.containsKey(bare),
        isFalse,
        reason: 'two keys for one sentence: "${seen[bare]}" and "${e.key}"',
      );
      seen[bare] = e.key;
    }
  });
}
