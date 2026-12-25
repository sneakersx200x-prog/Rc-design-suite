import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Every sentence that carries a number is built by trf('...{0}...', [...]).
// The literal says how many slots it has; the call site says how many values it
// passes. When those disagree the sentence either prints a placeholder or drops
// a value the code computed, and neither shows up in any test that reads the
// dictionary: the Arabic is present, the key resolves, the screen renders.
//
// column_screen.dart passed the tie count to a sentence with three slots for as
// long as the sentence existed, so the count was computed and never printed.
//
// This walks the source, not the strings, and is the only check here that reads
// a call site.
//
// A call-site parser lies in one specific way: a trailing comma in a multi-line
// argument list reads as an extra empty argument. Every segment is trimmed and
// empty ones are dropped for that reason, and if this test ever reports an
// "extra argument" on a list whose last line ends with a comma, look there
// first.

/// The source of every Dart file under lib/, with its path.
Map<String, String> _sources() {
  final out = <String, String>{};
  for (final e in Directory('lib').listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    out[e.path] = e.readAsStringSync();
  }
  return out;
}

/// Reads a single-quoted literal starting at [i], returning its text and the
/// index just past the closing quote, or null when there is no literal there.
(String, int)? _literal(String s, int i) {
  if (i >= s.length || s[i] != "'") return null;
  final b = StringBuffer();
  var j = i + 1;
  while (j < s.length) {
    final c = s[j];
    if (c == r'\') {
      b.write(s.substring(j, j + 2));
      j += 2;
      continue;
    }
    if (c == "'") return (b.toString(), j + 1);
    b.write(c);
    j++;
  }
  return null;
}

int _skipSpace(String s, int i) {
  while (i < s.length && ' \t\n\r'.contains(s[i])) {
    i++;
  }
  return i;
}

/// Splits an argument list at its top-level commas, dropping empty segments.
List<String> _splitTop(String args) {
  final parts = <String>[];
  var depth = 0;
  final cur = StringBuffer();
  for (var i = 0; i < args.length; i++) {
    final c = args[i];
    if ('[({'.contains(c)) depth++;
    if (')]}'.contains(c)) depth--;
    if (c == ',' && depth == 0) {
      parts.add(cur.toString());
      cur.clear();
    } else {
      cur.write(c);
    }
  }
  parts.add(cur.toString());
  return parts.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
}

int _slotCount(String literal) {
  var max = -1;
  for (final m in RegExp(r'\{(\d+)\}').allMatches(literal)) {
    final n = int.parse(m.group(1)!);
    if (n > max) max = n;
  }
  return max + 1;
}

void main() {
  test('every trf literal gets as many arguments as it has slots', () {
    final problems = <String>[];
    for (final entry in _sources().entries) {
      final path = entry.key;
      final s = entry.value;
      for (final m in RegExp(r'\btrf\(\s*').allMatches(s)) {
        var i = m.end;
        final lit = StringBuffer();
        var ok = true;
        while (true) {
          final r = _literal(s, i);
          if (r == null) {
            ok = false;
            break;
          }
          lit.write(r.$1);
          i = _skipSpace(s, r.$2);
          if (i < s.length && s[i] == "'") continue;
          break;
        }
        if (!ok || i >= s.length || s[i] != ',') continue;
        i = _skipSpace(s, i + 1);
        if (i >= s.length || s[i] != '[') continue;
        var depth = 0;
        var j = i;
        while (j < s.length) {
          final c = s[j];
          if ('[({'.contains(c)) depth++;
          if (')]}'.contains(c)) {
            depth--;
            if (depth == 0) break;
          }
          j++;
        }
        final args = _splitTop(s.substring(i + 1, j));
        final slots = _slotCount(lit.toString());
        if (args.length != slots) {
          final line = '\n'.allMatches(s.substring(0, m.start)).length + 1;
          problems.add(
            '$path:$line  args=${args.length} slots=$slots  '
            ':: ${lit.toString()}',
          );
        }
      }
    }
    expect(
      problems,
      isEmpty,
      reason:
          'A trf literal and its call site disagree:\n${problems.join('\n')}',
    );
  });
}
