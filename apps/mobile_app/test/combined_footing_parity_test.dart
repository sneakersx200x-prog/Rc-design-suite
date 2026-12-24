import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/combined_footing_engine.dart';

// His combined footing sheet, block by block, against the cells he prints.
//
// The inputs are his (Combined Footing cells C7 to C35): P1 and P2 1500 kN each,
// 5000 mm centre to centre, 500 x 500 columns, gamma_f 1.4, q_all 200 kN/m2,
// E_soil and K 20000, fcu 30, fy 400, t 800, B 2000, cover 75, bar 16. Every
// figure below is the cell he prints beside the same step.

void main() {
  test('geometry and centroid reproduce his cells', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    expect(d.sumServiceKn, closeTo(3000, 0.5)); // C51
    expect(d.resultantFromC1Mm, closeTo(2500, 0.5)); // C52
    expect(d.requiredAreaM2, closeTo(16.667, 0.001)); // C53
    expect(d.requiredLengthMm, closeTo(8333.333, 0.5)); // C54
    expect(d.lengthMm, closeTo(8350, 0.5)); // C55
    expect(d.selfWeightKn, closeTo(334, 0.5)); // C56
    expect(d.totalServiceKn, closeTo(3334, 0.5)); // C57
    expect(d.a1Mm, closeTo(1675, 0.5)); // C59
    expect(d.a2Mm, closeTo(1675, 0.5)); // C60
    expect(d.centroidFromC1Mm, closeTo(2500, 0.5)); // C61
    expect(d.eccentricityMm, closeTo(0, 0.5)); // C62
    expect(d.qAvgKnm2, closeTo(199.641, 0.001)); // C63
    expect(d.qMaxKnm2, closeTo(199.641, 0.001)); // C64
    expect(d.qMinKnm2, closeTo(199.641, 0.001)); // C65
    expect(d.utilisation, closeTo(0.998, 0.001)); // C66
    expect(d.effectiveDepthMm, closeTo(709, 0.5)); // C68
  });

  test('the rigidity gate reproduces his cells and says RIGID', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    expect(d.inertiaPerM, closeTo(0.043, 0.001)); // C73
    expect(d.relativeStiffnessKr, closeTo(6.427, 0.001)); // C74
    expect(d.betaPerM, closeTo(0.314, 0.001)); // C75
    expect(d.spanLimitMm, closeTo(5572.685, 1.0)); // C76
    expect(d.adjacentSpacingMm, closeTo(5000, 0.5)); // C77
    expect(d.rigid, isTrue); // C80
  });

  test('the ultimate pressure reproduces his cells', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    expect(d.totalUltimateKn, closeTo(4667.6, 0.5)); // C85
    expect(d.quMaxKnm2, closeTo(279.497, 0.001)); // C86
    expect(d.quMinKnm2, closeTo(279.497, 0.001)); // C87
  });

  test('the bearing pressure is inside the allowable, which his C67 says', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    expect(d.utilisation, lessThanOrEqualTo(1.0)); // C67 WITHIN LIMIT
  });

  test('the section table reproduces his twenty-one stations', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    expect(d.stripLoadKnm, closeTo(502.994, 0.001)); // C93
    // x, V and M, rows 93 to 113 of his sheet.
    const his = [
      [0.0, 0.0, 0.0],
      [417.5, 210.0, 43.837],
      [835.0, 420.0, 175.35],
      [1252.5, 630.0, 394.538],
      [1670.0, 840.0, 701.4],
      [2087.5, -1050.0, 229.688],
      [2505.0, -840.0, -164.85],
      [2922.5, -630.0, -471.712],
      [3340.0, -420.0, -690.9],
      [3757.5, -210.0, -822.412],
      [4175.0, 0.0, -866.25],
      [4592.5, 210.0, -822.413],
      [5010.0, 420.0, -690.9],
      [5427.5, 630.0, -471.713],
      [5845.0, 840.0, -164.85],
      [6262.5, 1050.0, 229.688],
      [6680.0, -840.0, 701.4],
      [7097.5, -630.0, 394.538],
      [7515.0, -420.0, 175.35],
      [7932.5, -210.0, 43.837],
      [8350.0, 0.0, 0.0],
    ];
    expect(d.sections.length, his.length);
    for (var k = 0; k < his.length; k++) {
      expect(
        d.sections[k].xMm,
        closeTo(his[k][0], 0.5),
        reason: 'station $k x',
      );
      expect(
        d.sections[k].vKn,
        closeTo(his[k][1], 0.5),
        reason: 'station $k V',
      );
      expect(
        d.sections[k].mKnm,
        closeTo(his[k][2], 1.0),
        reason: 'station $k M',
      );
    }
  });

  test('one-way shear reproduces his four sections and his ratio', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    expect(d.s1Mm, closeTo(716, 0.5)); // C117
    expect(d.s2Mm, closeTo(2634, 0.5)); // C118
    expect(d.s3Mm, closeTo(5716, 0.5)); // C119
    expect(d.s4Mm, closeTo(7634, 0.5)); // C120
    expect(d.vS1Kn, closeTo(360.144, 0.01)); // C121
    expect(d.vS2Kn, closeTo(-775.114, 0.01)); // C122
    expect(d.vS3Kn, closeTo(775.114, 0.01)); // C123
    expect(d.vS4Kn, closeTo(-360.144, 0.01)); // C124
    expect(d.vGovernKn, closeTo(775.114, 0.01)); // C125
    expect(d.quLongitudinalNmm2, closeTo(0.547, 0.001)); // C126
    expect(d.qcuNmm2, closeTo(0.716, 0.001)); // C127
    expect(d.shearRatioLongitudinal, closeTo(0.764, 0.001)); // C128
    expect(d.transverseProjectionMm, closeTo(750, 0.5)); // C129
    expect(d.transverseSectionMm, closeTo(41, 0.5)); // C130
    expect(d.quTransverseNmm2, closeTo(0.016, 0.001)); // C131
    expect(d.shearRatioTransverse, closeTo(0.023, 0.001)); // C132
  });

  test('punching reproduces his perimeter, load and ratio', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    expect(d.punchingPerimeterMm, closeTo(4227.389, 0.01)); // C138
    expect(d.punchingAreaM2, closeTo(1.462, 0.001)); // C139
    expect(d.netPressureAtColumnKnm2, closeTo(251.497, 0.001)); // C140
    expect(d.punchingLoadKn, closeTo(1732.392, 0.01)); // C141
    expect(d.qupNmm2, closeTo(0.578, 0.001)); // C142
    expect(d.qcupANmm2, closeTo(3.116, 0.001)); // C146
    // C147 is his 4-46-b without the bracket cap, C148 is the same number
    // written again as min(0.316 lambda_s sqrt(fcu/gamma_c), 1.70), and C149 is
    // the smaller of the two. The printed 4-46-c caps the bracket at 1.0, which
    // is exactly what C148 was doing by another route, so the engine's used
    // value is unchanged: 1.413 at fcu 30 either way. What changed is that the
    // cap is now stated as the cap, and alpha comes from the column's position
    // instead of a const 4.
    expect(d.qcupBNmm2, closeTo(1.413, 0.001)); // was C147 = 2.12, uncapped
    expect(d.qcupCNmm2, closeTo(1.70, 0.001)); // C148: the ceiling itself
    expect(d.qcupUsedNmm2, closeTo(1.413, 0.001)); // C149, unchanged
    expect(d.punchingRatio, closeTo(0.409, 0.001)); // C150
  });

  test('flexure along the length reproduces his cells exactly', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    expect(d.maxSaggingKnm, closeTo(705.606, 0.01)); // C156
    expect(d.maxHoggingKnm, closeTo(-866.25, 0.01)); // C157
    expect(d.flexureDepthMm, closeTo(717, 0.5)); // C159
    expect(d.stressBlockNmm2, closeTo(13.4, 0.01)); // C160
    expect(d.asBottomRequiredMm2, closeTo(2905.731, 0.01)); // C161
    expect(d.asMinMm2, closeTo(2400, 0.5)); // C165
    expect(d.stripMinMm2, closeTo(1131, 0.5)); // C166
    expect(d.asAdoptedMm2, closeTo(2905.731, 0.01)); // C167
    expect(d.barsLongitudinal, 15); // C168
    expect(d.barSpacingMm, closeTo(132.143, 0.01)); // C169
  });

  test('the transverse moment does NOT reproduce his cell, and that is reported', () {
    // His C171 carries 314.434 kNm/m. That is q_u times the FULL projection
    // (B - c_y)^2 / 2, twice the physical cantilever arm from the column face.
    // The app uses the physical arm, so its moment is a quarter of his. The two
    // are printed side by side on the page as a REVIEW until he decides which
    // arm he meant; nothing here is adjusted to match him.
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    expect(d.transverseArmMm, closeTo(750, 0.5));
    expect(d.transverseMomentKnmPerM, closeTo(78.609, 0.01));
    expect(d.transverseMomentWithHisArm, closeTo(314.434, 0.01));
    expect(
      d.transverseMomentKnmPerM * 4,
      closeTo(d.transverseMomentWithHisArm, 0.5),
    );
    expect(
      d.asTransverseAdoptedPerM,
      closeTo(1200, 0.5),
      reason: 'the app falls to the minimum',
    );
    expect(
      d.asTransversePerM,
      lessThan(1290.974),
      reason: 'his C172 comes from his own moment',
    );
  });

  test(
    'the top steel his sheet does not design is computed, and labelled as ours',
    () {
      final d = CombinedFootingDesign.tryFrom(
        const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
      )!;
      // From the top face, the same cover, and one bar diameter for the
      // footing: 16 mm top and bottom, so the detail carries a single size.
      expect(d.i.topBarMm, 16);
      expect(d.topDepthMm, closeTo(717, 0.5));
      expect(d.asTopRequiredMm2, closeTo(3590.11, 0.5));
      expect(d.barsTop, 18);
      expect(d.barSpacingTopMm, closeTo(108.8, 0.1));
      expect(d.barsTop * 3.14159265358979 * 16 * 16 / 4, closeTo(3619.1, 1));
      expect(
        d.asTopRequiredMm2,
        greaterThan(d.asMinMm2),
        reason: 'the hogging moment asks for more than the minimum',
      );
    },
  );

  test(
    'the strap beam is NOT REQUIRED at his e = 0, as his own sheet says',
    () {
      final d = CombinedFootingDesign.tryFrom(
        const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
      )!;
      expect(d.eccentricityMm, closeTo(0, 0.5)); // C62
      expect(d.strapMomentKnm, closeTo(0, 0.01)); // C188
      expect(d.strapClearSpanMm, closeTo(4500, 0.5)); // C189
      expect(d.strapShearKn, closeTo(0, 0.01)); // C190
      expect(d.strapDepthMm, closeTo(817, 0.5)); // C191
      expect(d.asStrapMm2, closeTo(0, 0.01)); // C192
      expect(d.strapRequired, isFalse); // C195
    },
  );

  test('with the resultant off centre the strap beam actually designs', () {
    // The same sheet with the property line clamped to 1000 mm, which puts the
    // resultant off the base centre: the block has to design, not just decline.
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(
        qAllKnm2: 200,
        fcu: 30,
        fy: 400,
        a1MaxMm: 1000,
      ),
    )!;
    expect(d.eccentricityMm, greaterThan(0));
    expect(d.strapRequired, isTrue);
    expect(d.strapMomentKnm, greaterThan(0));
    expect(d.strapShearKn, greaterThan(0));
    // His 400 x 900 strap cannot carry this moment as a singly reinforced beam,
    // and the engine says so rather than printing a steel of zero.
    expect(d.strapSectionAdequate, isFalse);
    expect(d.strapMomentKnm, greaterThan(d.strapMomentLimitKnm));
    expect(d.strapShearRatio, greaterThan(1.0));
  });
}
