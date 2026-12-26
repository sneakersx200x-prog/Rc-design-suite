import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Four defects that no rendering test can see, and that a reader sees at once:
// a word written one way on one screen and another way on the next, a number a
// reader has to guess the meaning of, and two spaces where a sign belongs.
//
// The rules are named functions rather than regexes inside the loop, because a
// guard has to be proved in both directions: the text it must catch, and the
// correct text it must leave alone. A guard that fires on «الغطاء» would be
// switched off the first time it did.
//
// What this does not do: judge Arabic. It checks the words that were actually
// wrong, and it leaves the rest of the copy to a reader.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  /// A line as a person reads it: comments are not copy.
  List<String> copyLines() {
    final out = <String>[];
    for (final f in files) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        out.add('${f.path}:${i + 1} $line');
      }
    }
    return out;
  }

  List<String> offences(bool Function(String) rule) => [
    for (final line in copyLines())
      if (rule(line)) line.trim(),
  ];

  // ---- the rules -------------------------------------------------------

  /// «غطا» without its hamza. The hamza is what makes it «غطاء», so the letter
  /// after the alef is the whole test: «غطاء» passes, «غطا » does not.
  bool bareCover(String text) => RegExp('غطا(?!ء)').hasMatch(text);

  /// A number printed with a thousands separator: 1.445 read as 1,445 is off
  /// by a thousand, and no engineering figure can afford that.
  bool groupedNumber(String text) => RegExp(r'[0-9],[0-9]{3}').hasMatch(text);

  /// «اتقرأ» is read; «اتقرا» is the same word with its hamza dropped, and it
  /// sits on the sentence that tells the engineer whether to trust a clause.
  bool bareRead(String text) => RegExp('اتقرا(?!ء)').hasMatch(text);

  /// The plural of جدول is جداول.
  bool wrongPlural(String text) =>
      text.contains('الجدولات') || text.contains('جدولات ');

  /// Two Arabic words joined by a gap instead of by « = » or « : ».
  bool doubleSpace(String text) =>
      RegExp('[\u0621-\u064a]  +[\u0621-\u064a]').hasMatch(text);

  // ---- the app ---------------------------------------------------------

  test('the cover is written with its hamza, everywhere', () {
    final bad = offences(bareCover);
    expect(bad, isEmpty, reason: 'غطا without its hamza:\n${bad.join('\n')}');
  });

  test('no engineering number is printed with a thousands separator', () {
    final bad = offences(groupedNumber);
    expect(
      bad,
      isEmpty,
      reason: 'a grouped number in copy:\n${bad.join('\n')}',
    );
  });

  test('the read word keeps its hamza', () {
    final bad = offences(bareRead);
    expect(bad, isEmpty, reason: 'اتقرا without its hamza:\n${bad.join('\n')}');
  });

  test('the plural of جدول is جداول', () {
    final bad = offences(wrongPlural);
    expect(bad, isEmpty, reason: 'wrong plural:\n${bad.join('\n')}');
  });

  test('no copy runs two Arabic words together with a double space', () {
    final bad = offences(doubleSpace);
    expect(bad, isEmpty, reason: 'double space in copy:\n${bad.join('\n')}');
  });

  // ---- the guard itself ------------------------------------------------

  test('the cover rule catches the defect and passes the correct word', () {
    // The two directions, because a guard that cannot fail is a lie and a
    // guard that fails on correct text is a guard somebody switches off.
    expect(bareCover("'Cover': 'غطا الديمومة'"), isTrue);
    expect(bareCover("'Cover': 'الغطا الخرساني'"), isTrue);
    expect(bareCover("'Cover': 'غطاء الديمومة'"), isFalse);
    expect(bareCover("'Cover': 'الغطاء الخرساني'"), isFalse);
    expect(bareCover("'Cover': 'غطاء'"), isFalse);
    // The hamza not on the alef is a different letter and not this defect.
    expect(bareCover('غطاء الكمرة والقواعد'), isFalse);
  });

  test('the read word is caught without its hamza and passed with it', () {
    expect(bareRead('اللي اتقرا منها'), isTrue);
    expect(bareRead('لسه ما اتقراش'), isTrue);
    expect(bareRead('اللي اتقرأ منها'), isFalse);
    expect(bareRead('لسه ما اتقرأش من الصفحة'), isFalse);
    expect(bareRead('مقروء من صفحة الكود'), isFalse);
  });

  test('the other three rules catch their defect and pass clean text', () {
    expect(groupedNumber('M = 1,445 kNm'), isTrue);
    expect(groupedNumber('M = 1.445 kNm'), isFalse);
    expect(groupedNumber('1,250,000 mm2'), isTrue);

    expect(wrongPlural('الجدولات تطبع نطاقاً'), isTrue);
    expect(wrongPlural('الجداول تطبع نطاقاً'), isFalse);

    expect(doubleSpace("'وصلة العمود  مقترحة'"), isTrue);
    expect(doubleSpace("'وصلة العمود: مقترحة'"), isFalse);
    expect(doubleSpace("'العمق الفعّال = العمق ناقص الغطاء'"), isFalse);
  });
}
