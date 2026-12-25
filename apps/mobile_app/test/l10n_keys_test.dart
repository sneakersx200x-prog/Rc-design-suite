import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/l10n.dart';

import 'full_project_fixture.dart';

// Every literal a screen hands to tr() is a key, or the screen prints English
// in Arabic.
//
// This used to check only literals of 60 characters or more, and its scanner
// started at the character after `tr(`, so a call with a comment between the
// paren and the literal parsed as nothing and was skipped in silence. It
// printed "checked 222 long sentences, 0 missing" over 311 literals that had no
// Arabic at all. A guard that checks a subset and reports zero is worse than no
// guard, because zero is the number everyone trusts.
//
// So: every call, every length, and a comment is not an excuse to skip. A
// literal with an interpolation cannot be a dictionary key, so it is counted
// and reported separately rather than passed over.

/// The value of one Dart string literal starting at [i] (at its opening quote).
/// Returns null when there is no literal there.
(String, int)? _stringAt(String src, int i) {
  var raw = false;
  if (src[i] == 'r' &&
      i + 1 < src.length &&
      (src[i + 1] == "'" || src[i + 1] == '"')) {
    raw = true;
    i++;
  }
  final q = src[i];
  final triple = src.startsWith(q * 3, i);
  i += triple ? 3 : 1;
  final end = triple ? q * 3 : q;
  final out = StringBuffer();
  while (i < src.length) {
    if (src.startsWith(end, i)) return (out.toString(), i + end.length);
    final c = src[i];
    if (c == r'\' && !raw) {
      i++;
      if (i >= src.length) break;
      final n = src[i];
      switch (n) {
        case 'n':
          out.write('\n');
          i++;
        case 't':
          out.write('\t');
          i++;
        case 'r':
          out.write('\r');
          i++;
        case 'u':
          if (i + 1 < src.length && src[i + 1] == '{') {
            final close = src.indexOf('}', i);
            out.writeCharCode(
              int.parse(src.substring(i + 2, close), radix: 16),
            );
            i = close + 1;
          } else {
            out.writeCharCode(
              int.parse(src.substring(i + 1, i + 5), radix: 16),
            );
            i += 5;
          }
        case 'x':
          out.writeCharCode(int.parse(src.substring(i + 1, i + 3), radix: 16));
          i += 3;
        default:
          out.write(n);
          i++;
      }
      continue;
    }
    if (!triple && c == '\n') break;
    out.write(c);
    i++;
  }
  return (out.toString(), i);
}

/// Whitespace and comments, which may sit between `tr(` and its literal.
int _skipTrivia(String src, int i) {
  while (i < src.length) {
    if (src[i] == ' ' || src[i] == '\t' || src[i] == '\n' || src[i] == '\r') {
      i++;
    } else if (src.startsWith('//', i)) {
      final j = src.indexOf('\n', i);
      i = j < 0 ? src.length : j + 1;
    } else if (src.startsWith('/*', i)) {
      final j = src.indexOf('*/', i);
      i = j < 0 ? src.length : j + 2;
    } else {
      break;
    }

  }
  return i;
}

/// The literal of a `tr(...)`/`trf(...)` call whose argument list opens at [i]:
/// adjacent string parts are one literal, as the compiler joins them.
String? _literalAt(String src, int i) {
  final parts = <String>[];
  while (true) {
    i = _skipTrivia(src, i);
    if (i >= src.length) break;
    final startsRaw =
        src[i] == 'r' &&
        i + 1 < src.length &&
        (src[i + 1] == "'" || src[i + 1] == '"');
    if (!startsRaw && src[i] != "'" && src[i] != '"') break;
    final got = _stringAt(src, i);
    if (got == null) break;
    parts.add(got.$1);
    i = got.$2;
  }
  return parts.isEmpty ? null : parts.join();
}

void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  test('every literal a screen translates is in the dictionary', () {
    final files =
        Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => !f.path.endsWith('l10n.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));

    var calls = 0;
    var dynamic = 0;
    final seen = <String>{};
    final missing = <String, List<String>>{};

    for (final f in files) {
      final src = f.readAsStringSync();
      for (final m in RegExp(r'\b(tr|trf)\s*\(').allMatches(src)) {
        final before = m.start == 0 ? ' ' : src[m.start - 1];
        if (RegExp(r'[A-Za-z0-9_.]').hasMatch(before)) continue;
        calls++;
        final lit = _literalAt(src, m.end);
        if (lit == null) {
          dynamic++;
          continue;
        }
        seen.add(lit);
        if (translations.containsKey(lit)) continue;
        final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
        missing.putIfAbsent(lit, () => []).add('${f.path}:$line');
      }
    }

    final sites = missing.values.fold<int>(0, (n, v) => n + v.length);
    final rows = missing.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    // ignore: avoid_print
    print(
      'tr() literals: $calls calls, ${seen.length} distinct, '
      '${missing.length} distinct with no Arabic entry at $sites call sites, '
      '$dynamic dynamic (not literals, cannot be keyed)',
    );
    for (final e in rows.take(40)) {
      final text = e.key.length > 70 ? '${e.key.substring(0, 70)}...' : e.key;
      // ignore: avoid_print
      print('  ${e.value.first}  "$text"');
    }
    expect(
      missing.keys,
      isEmpty,
      reason:
          '${missing.length} literals have no Arabic entry:\n'
          '${rows.map((e) => '${e.value.first}  ${e.key}').join('\n')}',
    );
  });
}
