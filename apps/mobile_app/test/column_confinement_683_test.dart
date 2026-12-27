// cl 6-8-2-2-3, printed p.6-84 (PDF 277), read by eye: in the critical region
// s0 is the least of
//
//   8 x the smallest longitudinal bar at fy 420,
//   6 x at fy 500,
//   24 x the stirrup diameter,
//   half the least dimension of the section,
//   150 mm
//
// and the spacing elsewhere is 2 s0 capped at 200 mm, with the first stirrup at
// s0/2 from the beam-column interface.
//
// The 500 MPa case is the one that would have been missed by a rule that took
// 8 d_b unconditionally: on fy 500 steel it spaces the confinement a third
// wider than the clause allows, in the region that does the work.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';

void main() {
  test('fy 420 takes 8 d_b, and at 16 mm bars that governs', () {
    final r = seismicConfinementSpacing(
      smallestBarMm: 16,
      stirrupDiaMm: 8,
      leastSideMm: 400,
      fy: 420,
    );
    // 8 x 16 = 128 against 24 x 8 = 192, 400/2 = 200 and 150.
    expect(r.s0Mm, 128);
    expect(r.governedBy, contains('8'));
  });

  test('fy 500 takes 6 d_b, a third tighter on the same bars', () {
    final r = seismicConfinementSpacing(
      smallestBarMm: 16,
      stirrupDiaMm: 8,
      leastSideMm: 400,
      fy: 500,
    );
    expect(r.s0Mm, 96);
    expect(r.governedBy, contains('6'));
    // The unconditional 8 d_b rule would have printed 128 here.
    expect(r.s0Mm, lessThan(128));
  });

  test('a small section is governed by half its least dimension', () {
    final r = seismicConfinementSpacing(
      smallestBarMm: 16,
      stirrupDiaMm: 8,
      leastSideMm: 250,
      fy: 420,
    );
    // 128 against 192, 125 and 150: the section governs at 125.
    expect(r.s0Mm, 125);
  });

  test('a large bar brings the 150 mm floor into play', () {
    final r = seismicConfinementSpacing(
      smallestBarMm: 25,
      stirrupDiaMm: 10,
      leastSideMm: 600,
      fy: 420,
    );
    // 200 against 240, 300 and 150.
    expect(r.s0Mm, 150);
  });

  test('elsewhere it is 2 s0, capped at 200', () {
    expect(confinementSpacingElsewhere(96), 192);
    expect(confinementSpacingElsewhere(150), 200);
  });

  // cl 6-8-2, printed p.6-80 (PDF 271), in words: the column's critical region
  // at each end is the largest of a sixth of its clear height, its largest
  // section dimension, and 500 mm. Read from the sentence, not from figure
  // 6-35's dimensions - the figure only labels it t.
  test('the critical region is the largest of hu/6, the section and 500', () {
    // 3000 / 6 = 500, section 400: the sixth and the 500 tie.
    expect(confinementRegionMm(clearHeightMm: 3000, bMm: 400, hMm: 400), 500);
    // 3600 / 6 = 600 governs over a 500 square.
    expect(confinementRegionMm(clearHeightMm: 3600, bMm: 500, hMm: 500), 600);
    // A 700 x 400 column in a 3000 storey: the section governs at 700.
    expect(confinementRegionMm(clearHeightMm: 3000, bMm: 400, hMm: 700), 700);
    // A short storey: the 500 mm floor governs.
    expect(confinementRegionMm(clearHeightMm: 2400, bMm: 300, hMm: 300), 500);
  });

  // The wiring: a column the project says is seismic takes s0 in the critical
  // region and 2 s0 elsewhere, not the ordinary 15 phi / 100 at the ends. A
  // number computed and not used is a number nobody has.
  test('a seismic column takes the clause spacing, an unstated one does not', () {
    // ColumnsConfig carries no grades by design, so the no-arg workbookDesign
    // refuses and its groups are empty. The grades here are the sheet's own
    // 30/400 - the same two the rest of the workbook's fixtures are built on -
    // and they are what this test's 8 d_b and its floored 125 are measured at.
    final ordinary = workbookDesign(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400));
    final seismic = workbookDesign(
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400, seismic: true),
    );
    final o = ordinary.groups.first;
    final s = seismic.groups.first;
    // s0 for 16 mm bars, 8 mm stirrups, fy 400 and this section is 8 d_b =
    // 128, floored to the 5 mm step the schedule prints.
    expect(s.stirrupEndMm, 125);
    expect(s.stirrupMidMm, 200);
    // The ordinary rules are what an unstated column keeps, and here the
    // clause's s0 is LOOSER than the app's own 100 mm at the ends. That is the
    // clause's number, not the app's, and the direction is worth knowing: the
    // seismic rule is not always the tighter one, and claiming it is would be
    // as wrong as claiming the ordinary rule is.
    expect(o.stirrupEndMm, 100);
    expect(s.stirrupEndMm, isNot(o.stirrupEndMm));
  });
}
