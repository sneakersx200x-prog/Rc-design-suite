// The sheet's strain-compatibility numbers, and what they cover.
//
// Two different things share a name on the column card, and this test keeps
// them apart:
//
//   - the cross-check the card shows, which `strainCompatCheck` computes live
//     for every row of every design;
//   - the sheet's own numbers, transcribed onto the result for the eight sites
//     the sheet carries, and used for parity, not for a verdict.
//
// The transcription used to fall back to zero for every other site, which in a
// table reads as "checked, and zero" - the same defect as a moment that was
// never entered printing as 0. It is null now, and the design counts how many
// rows the sheet covers so the gap is a number rather than a surprise.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/column_biaxial_check.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/footing_engine.dart';

void main() {
  final model = BuildingModel();
  final design = modelColumnDesign(
    model,
    ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
      fcu: sampleFootingsConfig.fcu,
      fy: sampleFootingsConfig.fy,
      seismicCaseComputed: false,
    ),
  );

  test('a site the sheet does not carry has no number, not a zero', () {
    // C4 is not one of the sheet's eight sites. Before this, its transcribed
    // capacity was 0.0 and a zero utilisation read as a pass.
    final c4 = design.groups.firstWhere((g) => g.code == 'C4-G1');
    expect(c4.scCapXKNm, isNull);
    expect(c4.scDeltaPct, isNull);

    // C1 is. The transcription is the sheet's number, kept as it stands.
    final c1 = design.groups.firstWhere((g) => g.code == 'C1-G1');
    expect(c1.scCapXKNm, isNotNull);
    expect(c1.scCapXKNm!, closeTo(221.84, 0.01));
  });

  test('the coverage is counted, not discovered row by row', () {
    // The sheet's own numbers are keyed by the sheet's column ids - 1, 2, 3, 8,
    // 9, 10, 15, 16, 17, 22, 23, 24 - and the model's columns are 1 to 12. So
    // six of this model's twelve columns carry the sheet's numbers, two groups
    // each: twelve rows of twenty-four, and the other twelve say nothing rather
    // than say zero.
    expect(design.groups.length, 24);
    expect(design.sheetStrainSites, 12);
  });

  test('the live cross-check computes on every row', () {
    // The gap is in the transcription only. The card's own check runs
    // everywhere, which is why the null above is honest rather than a hole in
    // the design.
    final c = design.config;
    for (final g in design.groups) {
      final r = strainCompatCheck(
        bMm: g.bMm,
        hMm: g.hMm,
        dPrimeMm: c.coverMm + g.stirrupDiaMm + g.barDiaMm / 2,
        barsFaceB: g.barsPerFaceB,
        barsFaceH: g.barsPerFaceH,
        barDiaMm: g.barDiaMm,
        fcu: c.fcu!,
        fy: c.fy!,
        puKN: g.puKN,
        mEqXKNm: g.mEqXKNm,
        mEqYKNm: g.mEqYKNm,
      );
      expect(r.valid, isTrue, reason: '${g.code} cross-check');
      expect(r.mCapXKNm, greaterThan(0), reason: '${g.code} capacity');
    }
  });
}
