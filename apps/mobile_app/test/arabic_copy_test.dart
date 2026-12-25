import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Two defects that no rendering test can see, and that a reader sees at once.
//
// They are the same defect twice: a word written one way on one screen and
// another way on the next, and a number a reader has to guess the meaning of.
// Both were found in the app, both were fixed, and this is the guard that they
// do not come back one string at a time.
//
// What it does not do: judge Arabic. It checks the words that were actually
// wrong, and it leaves the copy to a reader.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  /// A line as a person reads it: comments are not copy.
  List<(String, int)> copyLines() {
    final out = <(String, int)>[];
    for (final f in files) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        out.add(('${f.path}:${i + 1} $line', i + 1));
      }
    }
    return out;
  }

  test('the cover is written with its hamza, everywhere', () {
    // «غطا» and «غطاء» were both in the app: the aggregate screen wrote one,
    // the cover module the other, and the reader met the same word twice.
    final bad = <String>[];
    for (final (line, _) in copyLines()) {
      if (RegExp('غطا(?!ء)').hasMatch(line)) bad.add(line.trim());
    }
    expect(bad, isEmpty, reason: 'غطا without its hamza:\n${bad.join('\n')}');
  });

  test('no engineering number is printed with a thousands separator', () {
    // 1.445 kNm read as 1,445 is off by a thousand, and a comma in an
    // engineering figure is never a thousands mark the reader can afford.
    final bad = <String>[];
    for (final (line, _) in copyLines()) {
      if (RegExp(r'[0-9],[0-9]{3}').hasMatch(line)) bad.add(line.trim());
    }
    expect(
      bad,
      isEmpty,
      reason: 'a grouped number in copy:\n${bad.join('\n')}',
    );
  });

  test('the plural of جدول is جداول', () {
    final bad = <String>[];
    for (final (line, _) in copyLines()) {
      if (line.contains('الجدولات') || line.contains('جدولات ')) {
        bad.add(line.trim());
      }
    }
    expect(bad, isEmpty, reason: 'wrong plural:\n${bad.join('\n')}');
  });

  test('no copy runs two Arabic words together with a double space', () {
    // A double space was used as a separator between a name and its
    // definition, which reads as a typo on a screen and worse in a report. The
    // separator is « = » when it defines, and « : » when it is a status.
    final bad = <String>[];
    for (final (line, _) in copyLines()) {
      if (RegExp('[\u0621-\u064a]  +[\u0621-\u064a]').hasMatch(line)) {
        bad.add(line.trim());
      }
    }
    expect(bad, isEmpty, reason: 'double space in copy:\n${bad.join('\n')}');
  });
}
