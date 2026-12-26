import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

// The effective depth is the distance from the tension face to the centroid of
// the bars that are drawn, not to the centre of a row the engine assumed.
//
// The engine used to assume one row at the bottom (with the sheet's bar
// diameter) and two at the top with a 25 mm gap. For 250 x 500 with 7T12 in
// 5+2 at the top that assumed 440.5 mm where the bars give 448.4, and at the
// bottom 459 where one row of 3T16 gives 457 - one number too low and one too
// high, and the drawing beside it showed neither.

void main() {
  const depth = 500.0, cover = 25.0, link = 10.0;

  test('7T12 in two rows: the depth comes off the rows, not one row', () {
    final layout = beamBarLayout(
      requiredMm2: 7 * 3.141592653589793 * 12 * 12 / 4,
      widthMm: 250,
      coverMm: cover,
      stirrupMm: link,
      sheetMm: const [12],
      nominalMaxAggMm: 20,
    );
    expect(layout.count, 7);
    expect(layout.rows, 2);
    expect(layout.perRow, 5);
    // row 1 centre 41 from the face, row 2 at 41 + 12 + 30 (b of cl 7-3-3-1),
    // and the centroid of 5 and 2 bars at 53.0 gives 447.0
    final d = beamLayerDepthMm(depthMm: depth, coverMm: cover, layout: layout);
    expect(d, closeTo(447.0, 0.1));
    // the one-row assumption the engine carried was 459
    expect(459 - d, closeTo(12.0, 0.1));
  });

  test('3T16 in one row: 457, and the engine assumed 459', () {
    final layout = beamBarLayout(
      requiredMm2: 3 * 3.141592653589793 * 16 * 16 / 4,
      widthMm: 250,
      coverMm: cover,
      stirrupMm: link,
      sheetMm: const [16],
      nominalMaxAggMm: 20,
    );
    expect(layout.rows, 1);
    final d = beamLayerDepthMm(depthMm: depth, coverMm: cover, layout: layout);
    expect(d, closeTo(457.0, 0.1));
  });

  test('the sample beam now designs at a depth its own bars give', () {
    final m = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    final d = designBeamLineWithLoads(
      m,
      m.beamLines.first,
      columnWidthM: 0.5,
      fcu: 30,
      fy: 420,
    )!;
    final design = d.design;
    // The section is the one Table 4-10 asks for at a 5 m span: 450 mm deep.
    // The window this test used to hold, 440 to 459.5 at the bottom, was the
    // depth of a 500 section and could not hold a 450 one; for the old numbers
    // to be right the beam would have to sit 50 mm deeper than the span/depth
    // rule asks, which is the fixed depth the card stopped using.
    expect(design.depthMm, closeTo(450, 0.5));
    // 450 less 25 cover, 10 link and half a T16: one row of bottom bars, from
    // the bars themselves.
    expect(design.dBottomMm, closeTo(450 - 25 - 10 - 8, 0.1));
    // The top steel sits a row lower than the bottom, inside the same cover
    // and link, so its d is the smaller of the two.
    expect(design.dTopMm, lessThan(design.dBottomMm));
    expect(design.dTopMm, greaterThan(450 - 25 - 10 - 40));
  });
}
