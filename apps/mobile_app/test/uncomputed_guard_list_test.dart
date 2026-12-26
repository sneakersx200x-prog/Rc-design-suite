import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A counter, not a gate.
//
// The family of defects this counts is a guard on a value that may not have
// been computed, sitting in front of a verdict: `x > 0 ? 'PASS' : ...`. It
// reads the absence as a small number, so the row either passes on a figure
// nobody worked out or disappears without a word. The definition it violates is
// written at the head of lib/design/element_status.dart.
//
// This test prints every site it finds and the count. It does not fail: a gate
// that stops the build for a shape that is sometimes right gets switched off,
// and a counter that is printed every run is what makes the number go down.
// The count is the thing to watch - a commit that adds one is a commit to look
// at, and nothing more.

/// The verdict words this app uses on a row, as literals.
const List<String> _verdictWords = [
  "'PASS'",
  "'FAIL'",
  "'REVIEW'",
  "'OK'",
  '"PASS"',
  '"FAIL"',
  '"REVIEW"',
  '"OK"',
  'CheckVerdict.pass',
  'CheckVerdict.fail',
  'CheckVerdict.review',
];

/// The guard shapes: a comparison of something against zero.
final RegExp _guard = RegExp(r'(>|>=)\s*0(\.0+)?\s*(\)|&&|\|\||,|;|\?)');

void main() {
  test('every guard on zero in front of a verdict is listed and counted', () {
    final hits = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final rel = entity.path.replaceAll(r'\', '/');
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!_guard.hasMatch(line)) continue;
        // The verdict can be on the same line or the next two: a ternary is
        // often written over three lines.
        final window = lines.skip(i).take(3).join(' ');
        if (!_verdictWords.any(window.contains)) continue;
        hits.add('$rel:${i + 1}  ${line.trim()}');
      }
    }
    // ignore: avoid_print
    print('guards on zero in front of a verdict: ${hits.length}');
    for (final h in hits) {
      // ignore: avoid_print
      print('  $h');
    }
    expect(hits, isNotNull);
  });
}
