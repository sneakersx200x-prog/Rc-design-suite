// A sentence in the reader's language is not laid out left to right.
//
// A TextPainter with TextDirection.ltr lays an Arabic string out in Latin
// order, and an Arabic sentence reorders its own punctuation when it is laid
// out that way: «إنت رسمتها: شاشة الكمرات» printed as «إ:ت رسمتها؛ شاشة
// الكمرات», which reads as two strings run together and is not a sentence in
// any language. The defect is invisible to every other guard - the string is
// in the dictionary, the screen renders, the widget tree is right - and it is
// found by eye, on a screen, weeks later.
//
// The rule this holds: a TextPainter that paints translated text, or text with
// Arabic in it, may not name TextDirection.ltr. `isArabic ? rtl : ltr` is the
// shape that is correct, and a painter that measures Latin-only text - a
// dimension, a symbol, a number - keeps ltr and is left alone.
//
// The scan reads the source rather than the render because the painter is
// built inside a paint() call, which no widget test ever sees.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The painter's own parentheses, so a block is one call and not a file.
String _block(String src, int open) {
  var depth = 0;
  var i = open;
  while (i < src.length) {
    final c = src[i];
    if (c == '(') depth++;
    if (c == ')') {
      depth--;
      if (depth == 0) return src.substring(open, i + 1);
    }
    i++;
  }
  return src.substring(open);
}

bool _hasArabic(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

void main() {
  test('no painter lays translated or Arabic text out left to right', () {
    final offenders = <String>[];
    final root = Directory('lib');
    for (final f in root.listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      var at = src.indexOf('TextPainter(');
      while (at >= 0) {
        final block = _block(src, at + 'TextPainter'.length);
        // A ternary that picks the direction from the language is the shape
        // this guard asks for; a fixed ltr beside translated text is not.
        final ltr = block.contains('TextDirection.ltr') &&
            !block.contains('isArabic ?');
        final translated = block.contains('tr(') || _hasArabic(block);
        if (ltr && translated) {
          final line = src.substring(0, at).split('\n').length;
          final first = block.split('\n').first.trim();
          offenders.add('${f.path}:$line  $first');
        }
        at = src.indexOf('TextPainter(', at + 1);
      }
    }
    // ignore: avoid_print
    print('painters laying translated text out LTR: ${offenders.length}');
    for (final o in offenders) {
      // ignore: avoid_print
      print('  $o');
    }
    expect(offenders, isEmpty);
  });
}
