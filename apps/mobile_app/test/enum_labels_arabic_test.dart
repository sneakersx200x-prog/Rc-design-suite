import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/l10n.dart';

// Some labels do not travel through a literal: an enum carries its own English
// and Arabic side by side, and the screen asks the enum for one of them. That
// puts the English out of reach of l10n_keys_test, which scans for tr('...')
// literals and can only count these as "dynamic, cannot be keyed".
//
// PARTIAL and NO ELEMENTS printed English on an Arabic screen for exactly that
// reason: the entry was missing from the dictionary and nothing was looking.
// Their Arabic was in the enum the whole time, unused.
//
// This walks every enum that declares `const X(this.en, this.ar)`, reads the
// pair off each of its values, and asserts the dictionary has an entry for the
// English side. It fails with the enum's name and the English string, because
// the next person needs to know which enum to open.

/// Every Dart file under lib/, by path.
Map<String, String> _sources() {
  final out = <String, String>{};
  for (final e in Directory('lib').listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    out[e.path] = e.readAsStringSync();
  }
  return out;
}

/// The text of the enum body that follows [from], up to its closing brace.
String _enumBody(String s, int from) {
  final open = s.indexOf('{', from);
  if (open < 0) return '';
  var depth = 0;
  for (var i = open; i < s.length; i++) {
    if (s[i] == '{') depth++;
    if (s[i] == '}') {
      depth--;
      if (depth == 0) return s.substring(open, i + 1);
    }
  }
  return s.substring(open);
}

void main() {
  test('every enum label with an English side has an Arabic entry', () {
    final missing = <String>[];
    final pairEnums = RegExp(r'enum\s+(\w+)[^{]*\{');
    for (final entry in _sources().entries) {
      final s = entry.value;
      for (final m in pairEnums.allMatches(s)) {
        final body = _enumBody(s, m.start);
        // Only the enums that carry the pair.
        if (!body.contains('this.en, this.ar')) continue;
        final name = m.group(1)!;
        for (final v in RegExp(
          r"\b\w+\('((?:[^'\\]|\\.)*)',\s*'",
        ).allMatches(body)) {
          final en = v.group(1)!;
          if (!translations.containsKey(en)) {
            missing.add('$name: "$en"  (${entry.key})');
          }
        }
      }
    }
    expect(
      missing,
      isEmpty,
      reason:
          'These enum labels have no Arabic entry, so they print English '
          'on an Arabic screen and no literal scan can see them:\n'
          '${missing.join('\n')}',
    );
  });
}
