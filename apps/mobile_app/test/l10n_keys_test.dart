import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/l10n.dart';

// A sentence that lives in two places drifts. The slab note did exactly that:
// the screen kept its own copy, the dictionary's key was edited, the lookup
// missed, and the Arabic screen printed the old English paragraph for a day.
//
// This walks every source file, pulls the literal out of every tr() call, and
// asserts that a long sentence is a key in the dictionary. Long means what a
// person reads as a sentence: 60 characters or more. Short labels are allowed
// to fall back, and a literal with an interpolation cannot be a key.

String _unescape(String raw) {
  final out = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final c = raw[i];
    if (c != r'\' || i + 1 >= raw.length) {
      out.write(c);
      continue;
    }
    final n = raw[++i];
    switch (n) {
      case 'n':
        out.write('\n');
      case 't':
        out.write('\t');
      case r'\':
        out.write(r'\');
      case "'":
        out.write("'");
      case '"':
        out.write('"');
      case 'u':
        final hex = raw.substring(i + 1, i + 5);
        out.writeCharCode(int.parse(hex, radix: 16));
        i += 4;
      default:
        out.write(n);
    }
  }
  return out.toString();
}

/// The literal of a tr('...') call starting at [start], concatenating adjacent
/// string parts, or null when it is not a plain literal.
String? _literalAt(String src, int start) {
  var i = start;
  final parts = <String>[];
  while (i < src.length) {
    while (i < src.length &&
        (src[i] == ' ' || src[i] == '\n' || src[i] == '\r')) {
      i++;
    }
    if (i >= src.length || src[i] != "'") break;
    i++;
    final buf = StringBuffer();
    while (i < src.length && src[i] != "'") {
      if (src[i] == r'\') {
        buf.write(src[i]);
        i++;
        if (i < src.length) {
          buf.write(src[i]);
          i++;
        }
        continue;
      }
      buf.write(src[i]);
      i++;
    }
    i++; // closing quote
    parts.add(buf.toString());
  }
  if (parts.isEmpty) return null;
  return _unescape(parts.join());
}

void main() {
  test('every long sentence a screen translates is in the dictionary', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    var checked = 0;
    final missing = <String>[];
    for (final f in files) {
      final src = f.readAsStringSync();
      for (final m in RegExp(r"\btrf?\(").allMatches(src)) {
        final lit = _literalAt(src, m.end);
        if (lit == null || lit.length < 60 || lit.contains(r'$')) continue;
        checked++;
        if (!translations.containsKey(lit)) {
          final line = '\n'.split('').isEmpty
              ? 0
              : src.substring(0, m.start).split('\n').length;
          missing.add(
            '${f.path}:$line  ${lit.substring(0, lit.length.clamp(0, 70))}...',
          );
        }
      }
    }
    // ignore: avoid_print
    print('checked $checked long sentences, ${missing.length} missing');
    expect(missing, isEmpty, reason: missing.join('\n'));
  });
}
