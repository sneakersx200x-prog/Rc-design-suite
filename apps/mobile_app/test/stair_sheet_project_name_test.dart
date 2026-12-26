// The title block carries the project, or the sheet refuses.
//
// A drawing is filed by its project and its revision. An empty title block is a
// sheet nobody can trace back to a job, so it is refused by name instead of
// printing a blank line where the project goes.
//
// 'Test' is not refused. A project may be called Test, and the sheet is not the
// place to second-guess the name the user typed - the refusal is for no name at
// all, not for a name someone else would have chosen.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/report/stair_pdf.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/report/doc_l10n.dart';

void main() {
  test('an empty project name is refused, and the refusal says why', () {
    final refusal = StairPdfReport.emptyProjectRefusal('');
    expect(refusal, isNotNull);
    expect(refusal, contains('no project name'));
    // A refusal is a sentence a person can act on, not a blank title block.
    expect(refusal, contains('name'));
  });

  test('a name made of spaces is empty too', () {
    expect(StairPdfReport.emptyProjectRefusal('   '), isNotNull);
    expect(StairPdfReport.emptyProjectRefusal('\n\t '), isNotNull);
  });

  test('a name is not second-guessed', () {
    expect(StairPdfReport.emptyProjectRefusal('Test'), isNull);
    expect(StairPdfReport.emptyProjectRefusal('فيلا المعادي'), isNull);
    expect(StairPdfReport.emptyProjectRefusal('  Villa 12  '), isNull);
  });

  test(
    'the sheet itself refuses: build() throws, it does not print a blank',
    () async {
      const input = StairSpaceInput(floorHeightMm: 3000, openingLengthMm: 4800);
      final space = StairSpaceSolver.solve(input);
      final detail = StairDetailer.detail(
        spaceInput: input,
        base: const StairInput(fy: 420, fcu: 30, coverMm: 25),
        space: space,
      );
      // If the space itself were refused the test would pass for the wrong
      // reason: the design's refusal would be thrown before the name is read.
      expect(detail.refused, isFalse, reason: detail.refusal ?? '');
      expect(detail.marks, isNotEmpty);

      Object? thrown;
      try {
        await StairPdfReport(
          lang: DocLang.english,
          detail: detail,
          projectName: '   ',
          date: DateTime(2026, 12, 26),
        ).build();
      } catch (e) {
        thrown = e;
      }
      expect(thrown, isA<StairSheetRefused>());
      expect('$thrown', contains('no project name'));
    },
  );
}
