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
    final d = CombinedFootingDesign(const CombinedFootingInput());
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
    final d = CombinedFootingDesign(const CombinedFootingInput());
    expect(d.inertiaPerM, closeTo(0.043, 0.001)); // C73
    expect(d.relativeStiffnessKr, closeTo(6.427, 0.001)); // C74
    expect(d.betaPerM, closeTo(0.314, 0.001)); // C75
    expect(d.spanLimitMm, closeTo(5572.685, 1.0)); // C76
    expect(d.adjacentSpacingMm, closeTo(5000, 0.5)); // C77
    expect(d.rigid, isTrue); // C80
  });

  test('the ultimate pressure reproduces his cells', () {
    final d = CombinedFootingDesign(const CombinedFootingInput());
    expect(d.totalUltimateKn, closeTo(4667.6, 0.5)); // C85
    expect(d.quMaxKnm2, closeTo(279.497, 0.001)); // C86
    expect(d.quMinKnm2, closeTo(279.497, 0.001)); // C87
  });

  test('the bearing pressure is inside the allowable, which his C67 says', () {
    final d = CombinedFootingDesign(const CombinedFootingInput());
    expect(d.utilisation, lessThanOrEqualTo(1.0)); // C67 WITHIN LIMIT
  });
}
