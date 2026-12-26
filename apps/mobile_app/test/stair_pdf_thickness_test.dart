// What the sheet says about the waist, in the words it prints.
//
// The design tab shows the adopted thickness, the number auto mode replaced and
// the verdict. A sheet that printed only the entered thickness would carry the
// difference off the phone and onto a site, where the man building it reads one
// number and the design was made on another.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/stair_pdf.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/report/doc_l10n.dart';

StairPdfReport _report({
  required StairThicknessMode mode,
  required double thicknessMm,
}) {
  const space = StairSpaceInput();
  return StairPdfReport(
    lang: DocLang.english,
    detail: StairDetailer.detail(
      spaceInput: space,
      base: StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        thicknessMm: thicknessMm,
        thicknessMode: mode,
      ),
      space: StairSpaceSolver.solve(space),
    ),
    projectName: 'Test',
    date: DateTime(2026, 12, 24),
  );
}

void main() {
  test(
    'auto: the sheet prints the adopted waist and what it was raised from',
    () {
      final r = _report(mode: StairThicknessMode.auto, thicknessMm: 60);
      final line = r.thicknessLine();
      final required = r.detail.flights.first.design.minThicknessMm;

      expect(line, contains('Waist adopted:'));
      expect(line, contains('auto: raised from 60 mm by the minimum'));
      // The adopted value is the one printed, not the entered one.
      expect(line, contains('${required.ceil()} mm'));
      // The verdict, its limit and the clause.
      expect(line, contains('Thickness check: PASS'));
      expect(line, contains(required.toStringAsFixed(0)));
      expect(line, contains('6-2-1-2-1'));
    },
  );

  test('manual: the sheet prints a failing check with the waist it needs', () {
    final r = _report(mode: StairThicknessMode.manual, thicknessMm: 60);
    final line = r.thicknessLine();
    final required = r.detail.flights.first.design.minThicknessMm;

    expect(line, contains('F1 60 mm'));
    expect(line, isNot(contains('raised from')));
    expect(line, contains('Thickness check: FAIL'));
    expect(
      line,
      contains('t = 60 < ${required.toStringAsFixed(0)} mm required'),
    );
    expect(line, contains('6-2-1-2-1'));
  });

  test('every flight on the sheet gets its own waist in the line', () {
    final r = _report(mode: StairThicknessMode.auto, thicknessMm: 60);
    for (final f in r.detail.flights) {
      expect(r.thicknessLine(), contains('F${f.index} '));
    }
  });
}
