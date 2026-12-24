// The A_str/s floor on p.4-47 is not a clause this app has read.
//
// p.4-47 was read and it prints cl 4-2-3-4, redistribution of torsion moments
// in statically indeterminate structures - not a stirrup floor. The floor
// (1/6)(b/f_yst) is real: the workbook carries the same expression in
// Inputs!K189 and the number is unchanged. What is missing is the page, so the
// number may not be counted as a clause read off the print.
//
// Before this test, the floor carried TorsionSource.clause with the reference
// text "source withdrawn - pending page confirmation", so the card printed
// "code, verified" beside a reference that was not a clause number, and the
// closing count put it in the verified column. The state said the opposite of
// the note.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/torsion_engine.dart';
import 'package:astruct/torsion_screen.dart';

/// A beam with torsion, built here rather than taken from the shared case file:
/// this test is about the source of one number, not about the numbers.
TorsionInputs beam() => const TorsionInputs(
  widthMm: 300,
  depthMm: 700,
  effectiveDepthMm: 640,
  coverMm: 40,
  stirrupMm: 10,
  fcu: 30,
  fy: 420,
  fys: 420,
  torsionKNm: 40,
  shearStressMpa: 1.6,
  shearConcreteMpa: 1.1,
  type: TorsionType.equilibrium,
);

void main() {
  test('the A_str/s floor is not counted as a clause read off the print', () {
    final d = designTorsion(beam());
    final floor = d.quantities.firstWhere((q) => q.name == 'A_str/s,min');

    expect(
      floor.source.isPrintedCode,
      isFalse,
      reason: 'p.4-47 prints redistribution, not a stirrup floor',
    );
    expect(floor.source.kind, TorsionSourceKind.workbook);
    expect(
      floor.source.page,
      isEmpty,
      reason: 'a withdrawn page is not a page',
    );
    expect(floor.source.label, contains('Inputs!K189'));
    expect(floor.source.label, isNot(contains('ECP 203')));
  });

  test('the card prints the floor as a workbook value, not as code', () {
    final d = designTorsion(beam());
    final line = torsionReportLines(d)
        .firstWhere((l) => l.startsWith('A_str/s,min'));
    expect(line, contains('workbook value'));
    expect(line, isNot(contains('code, verified')));
  });

  test('the closing count moves the floor out of the verified column', () {
    final d = designTorsion(beam());
    final verified = d.quantities.where((q) => q.source.isPrintedCode).length;
    final summary = torsionSourceSummary(d);
    expect(summary, startsWith('$verified of ${d.quantities.length}'));
    expect(summary, contains('${d.quantities.length - verified}'));
    // The floor is one of the numbers the count no longer calls verified.
    expect(
      d.quantities
          .where((q) => q.name == 'A_str/s,min')
          .single
          .source
          .isPrintedCode,
      isFalse,
    );
  });
}
