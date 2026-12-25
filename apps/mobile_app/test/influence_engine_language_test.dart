import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The engines behind the influence screen say their verdicts in two
/// languages, and the screen picks one with `pickText`.
///
/// A refusal or a standing sentence is built with the engine's own numbers
/// inside it, so it cannot live in the dictionary: the twin has to be written
/// beside it. This test is what keeps the two halves together. It walks every
/// call, and it refuses:
///
///   - a pair that is not two sentences (an empty half, or an Arabic half with
///     no English twin);
///   - an English half that carries Arabic letters or an Arabic-Indic digit,
///     which would print a broken line inside an English screen;
///   - an Arabic sentence in these files that is not inside a pair at all.
const _engines = [
  'lib/influence/truss_custom.dart',
  'lib/influence/frame_model.dart',
  'lib/influence/frame_system.dart',
];

final _arabic = RegExp(r'[\u0600-\u06FF]');
final _arabicDigit = RegExp(r'[\u0660-\u0669]');

/// The text of every string literal in [src] between [start] and [end].
String _literals(String src, int start, int end) {
  final out = StringBuffer();
  var i = start;
  while (i < end) {
    final c = src[i];
    if (c == "'" || c == '"') {
      final quote = c;
      i++;
      while (i < end) {
        if (src[i] == r'\') {
          out.write(src[i]);
          i++;
          if (i < end) out.write(src[i]);
          i++;
          continue;
        }
        if (src[i] == quote) break;
        out.write(src[i]);
        i++;
      }
      out.write('\n');
    }
    i++;
  }
  return out.toString();
}

/// The two arguments of the `pickText(` call whose opening paren is at [open].
({int start, int end, String first, String second}) _call(
  String src,
  int open,
) {
  var depth = 0;
  var comma = -1;
  var i = open;
  for (; i < src.length; i++) {
    final c = src[i];
    if (c == '(') depth++;
    if (c == ')') {
      depth--;
      if (depth == 0) break;
    }
    if (c == ',' && depth == 1 && comma < 0) comma = i;
  }
  expect(i, lessThan(src.length), reason: 'unclosed pickText( call');
  expect(comma, greaterThan(open), reason: 'pickText( with one argument');
  return (
    start: open,
    end: i,
    first: _literals(src, open, comma),
    second: _literals(src, comma, i),
  );
}

void main() {
  for (final path in _engines) {
    test('$path: every judgement carries its twin', () {
      final src = File(path).readAsStringSync();

      final calls = <({int start, int end, String first, String second})>[];
      for (
        var at = src.indexOf('pickText(');
        at >= 0;
        at = src.indexOf('pickText(', at + 1)
      ) {
        calls.add(_call(src, at + 'pickText'.length));
      }
      expect(calls, isNotEmpty, reason: 'no paired sentence in $path');

      for (final c in calls) {
        expect(
          c.first.trim(),
          isNotEmpty,
          reason: '$path: a pair with no Arabic half at ${c.start}',
        );
        expect(
          c.second.trim(),
          isNotEmpty,
          reason: '$path: a pair with no English half at ${c.start}',
        );
        expect(
          _arabic.hasMatch(c.first),
          isTrue,
          reason:
              '$path: the first half of a pair carries no Arabic, so one of '
              'the two halves is in the wrong place at ${c.start}',
        );
        expect(
          _arabic.hasMatch(c.second),
          isFalse,
          reason:
              '$path: the English half carries Arabic letters at ${c.start}: '
              '${c.second.trim()}',
        );
        expect(
          _arabicDigit.hasMatch(c.second),
          isFalse,
          reason:
              '$path: the English half carries an Arabic-Indic digit at '
              '${c.start}: ${c.second.trim()}',
        );
      }

      // Nothing Arabic may sit outside a pair: a sentence with no twin is the
      // line that reads as one language inside the other.
      final masked = StringBuffer();
      var at = 0;
      for (final c in calls) {
        masked.write(src.substring(at, c.start));
        at = c.end + 1;
      }
      masked.write(src.substring(at));
      final loose = _literals(
        masked.toString(),
        0,
        masked.length,
      ).split('\n').where(_arabic.hasMatch).toList();
      expect(
        loose,
        isEmpty,
        reason:
            '$path: Arabic outside a pair - each of these needs an English '
            'twin beside it: ${loose.join(' | ')}',
      );
    });
  }
}
