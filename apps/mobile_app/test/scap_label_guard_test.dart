import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A number on a screen with no label reads as a verified number.
//
// ColumnGroupResult carries the strain-compatibility capacity the workbook
// computes beside its bilinear check (scCapXKNm, scCapYKNm), and the sheet
// itself labels that cross-check NOT VERIFIED - the 12-step secant solve was
// never reproduced here. It is not shown anywhere today. The day someone shows
// it, it has to carry its state in the same row, or a reader takes a number
// nobody verified for a check that passed.
//
// This test is the alarm for that day: the field may not appear in a widget
// without the word that says what it is.

void main() {
  test('scCap is not printed anywhere without its state label', () {
    final offenders = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final text = f.readAsStringSync();
      if (!text.contains('scCap')) continue;
      if (f.path.endsWith('column_engine.dart')) continue;
      // A widget that shows the number has to say what it is on the same row:
      // either the NOT VERIFIED label or a sentence naming the cross-check.
      final labelled = text.contains('NOT VERIFIED') ||
          text.contains('not verified') ||
          text.contains('unverified');
      if (!labelled) offenders.add(f.path);
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'scCap is shown in ${offenders.join(', ')} with no state label. Add '
          'the NOT VERIFIED wording beside the number, or leave it out of the '
          'screen: a number without its state is read as verified.',
    );
  });
}
