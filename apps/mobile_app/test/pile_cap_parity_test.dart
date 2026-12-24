import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/pile_cap_engine.dart';

/// Every expectation here is a cell of his `كاب خوازيق Pile Cap` sheet.
/// Nothing is rounded to make a check pass: where the app disagrees, the
/// test fails and says by how much.
void main() {
  final d = PileCapDesign.tryFrom(
    const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
  )!;

  test('inputs and depth reproduce his C7 to C25 and C77', () {
    expect(d.d, closeTo(1405, 0.5)); // C77
    expect(d.pileX.first, closeTo(780, 0.5)); // C28 through the 9-grid preset
    expect(d.centroidX, closeTo(2600, 0.5)); // C64
    expect(d.sumDx2, closeTo(19874400, 1)); // C66
    expect(d.sumDy2, closeTo(19874400, 1)); // C67
  });

  test('pile reactions reproduce his C68 to C71', () {
    expect(d.pileLoadMaxKn, closeTo(666.667, 0.01)); // C68
    expect(d.pileLoadMinKn, closeTo(666.667, 0.01)); // C69
    expect(d.sumQ, closeTo(6000, 0.01)); // C70
    // C71 is his sheet's 0.4444, and it is the ultimate pile load over the
    // allowable capacity: two different levels divided by each other. The
    // engine no longer produces it, because a ratio against an allowable needs
    // a service load and this input has none. His pile LOADS above are still
    // reproduced cell for cell; it is the ratio that was wrong.
    expect(d.pileRatio, isNull);
    expect(
      d.pileLoadMaxKn,
      closeTo(666.6666666666666, 1e-6),
    ); // C68-C70, unchanged
    // His sheet says the piles are within capacity, comparing the ultimate
    // pile load with the allowable capacity. Without a service load the engine
    // cannot say, and null is the honest answer: false would report a failed
    // check that was never run.
    expect(d.pilesWithinCapacity, isNull);
  });

  test('validation reproduces his C51, C53 and C57 to C59', () {
    expect(d.minEdgeDistance, closeTo(780, 0.5)); // C51
    expect(d.minSpacing, closeTo(1820, 0.5)); // C53
    expect(d.exMm, closeTo(0, 1e-9)); // C57
    expect(d.insideKern, isTrue); // C59
    expect(d.spacingOk, isTrue); // C54
    expect(d.edgeOk, isTrue); // C52
  });

  test('punching at the column reproduces his C78 to C89', () {
    expect(d.criticalPerimeter, closeTo(8020, 0.5)); // C78
    expect(d.pilesDeducted, closeTo(1.010722, 1e-5)); // C79
    expect(d.qUpColumn, closeTo(5326.185, 0.01)); // C80
    expect(d.qUpColumnStress, closeTo(0.472678, 1e-5)); // C81
    expect(d.lambdaS, closeTo(0.918504, 1e-5)); // C82
    expect(d.qCupA, closeTo(2.959983, 1e-5)); // C85
    expect(d.qCupB, closeTo(1.947037, 1e-5)); // C86
    // C87 and C88 in his sheet read 1.298025, and that is his C87 written as
    // 0.316 lambda_s sqrt(fcu/gamma_c): 4-46-b at a/b = 0.5, not the 1.70
    // N/mm2 ceiling of 4-46-c. It sits below both printed equations, so the
    // resistance was under-stated by 31 per cent at fcu 30. His corrected sheet
    // should read 1.70 here and the ratio should fall to the engine's; until it
    // does, the engine's value is pinned and his pre-fix number is recorded
    // above it rather than asserted.
    expect(
      d.qCupCap,
      closeTo(1.70, 1e-5),
      reason: '4-46-c is a flat 1.70 N/mm2, not a second 4-46-b',
    );
    expect(d.qCup, closeTo(1.70, 1e-5)); // 4-46-c governs
    expect(d.punchingRatio, closeTo(0.278046, 1e-5)); // was C89 = 0.364152
  });

  test('punching at the pile reproduces his C95 to C101', () {
    expect(d.pilePerimeter, closeTo(6298.893, 0.01)); // C95
    expect(d.qUpPileStress, closeTo(0.075330, 1e-5)); // C96
    expect(d.qCupPileA, closeTo(3.589187, 1e-5)); // C97
    expect(d.qCupPile, closeTo(1.70, 1e-5)); // was C100 = 1.298025
    expect(d.pilePunchingRatio, closeTo(0.044312, 1e-5)); // was C101 = 0.058034
  });

  test('one-way shear reproduces his C106 to C123', () {
    expect(d.shearSectionRight, closeTo(3205, 0.5)); // C106
    expect(d.shearSectionLeft, closeTo(-205, 0.5)); // C107
    expect(d.shearX, closeTo(2000, 0.5)); // C110
    expect(d.shearStressX, closeTo(0.273748, 1e-5)); // C112
    expect(d.qCu, closeTo(0.715542, 1e-5)); // C120
    expect(d.qUMax, closeTo(3.130495, 1e-5)); // C121
    expect(d.shearRatioX, closeTo(0.382574, 1e-5)); // C122
    expect(d.shearRatioY, closeTo(0.382574, 1e-5)); // C123
  });

  test('flexure reproduces his C129 to C145', () {
    expect(d.momentX, closeTo(6840, 0.5)); // C131
    expect(d.momentY, closeTo(6840, 0.5)); // C134
    expect(d.flexureDepth, closeTo(1415, 0.5)); // C135
    expect(d.k, closeTo(13.4, 1e-6)); // C136
    expect(d.asX, closeTo(14256.005, 0.5)); // C137
    expect(d.rMax, closeTo(0.189, 1e-9)); // C139
    expect(d.muMaxX, closeTo(39355.7346, 0.5)); // C140
    expect(d.barsX, 75); // C142
    expect(d.spacingX, closeTo(68.243243, 1e-4)); // C144
    expect(d.asMinPerMetre, closeTo(2250, 0.5)); // C237
  });

  test('strut and tie reproduces his C150 to C156', () {
    expect(d.strutArm, closeTo(2620, 0.5)); // C152
    expect(d.tanTheta, closeTo(0.540076, 1e-5)); // C153
    expect(d.thetaDeg, closeTo(28.372432, 1e-5)); // C154
    expect(d.tensionKn, closeTo(1234.393, 0.01)); // C155
    expect(d.compressionKn, closeTo(1402.915, 0.01)); // C156
  });

  test('bearing reproduces his C161 to C165', () {
    expect(d.bearingArea, closeTo(360000, 0.5)); // C161
    expect(d.bearingFactor, closeTo(2, 1e-9)); // C162
    expect(d.bearingCapacityKn, closeTo(9648, 0.5)); // C163
    expect(d.bearingRatio, closeTo(0.621891, 1e-5)); // C165
  });

  test('anchorage reproduces his C170 to C175', () {
    expect(d.fBu, closeTo(1.341641, 1e-5)); // C170
    expect(d.ld, closeTo(972.203, 0.01)); // C171
    expect(d.ldMin, closeTo(800, 0.5)); // C172
    expect(d.availableAnchorage, closeTo(1125, 0.5)); // C174
    expect(d.anchorageRatio, closeTo(0.864181, 1e-5)); // C175
  });

  test('cracking reproduces his C181 to C189', () {
    expect(d.asPerMetre, closeTo(4531.143, 0.01)); // C181
    expect(d.aCef, closeTo(212500, 0.5)); // C182
    expect(d.rhoR, closeTo(0.021323, 1e-5)); // C183
    expect(d.sRm, closeTo(143.795313, 1e-5)); // C184
    expect(d.momentService, closeTo(4885.714, 0.01)); // C185
    expect(d.fs, closeTo(162.823835, 1e-5)); // C186
    expect(d.epsSm, closeTo(0.000814119, 1e-8)); // C187
    expect(d.wk, closeTo(0.199013, 1e-5)); // C188
    expect(d.crackRatio, closeTo(0.995065, 1e-5)); // C189
  });

  diameterLoop();

  test('quantities reproduce his C287 to C291', () {
    expect(d.steelBottomKg, closeTo(1868.109, 0.01)); // C287
    expect(d.steelTopKg, closeTo(621.707, 0.01)); // C288
    expect(d.concreteM3, closeTo(40.56, 0.005)); // C290
    expect(d.formworkM2, closeTo(31.2, 0.005)); // C291
  });
}

void diameterLoop() {
  test('the diameter loop reproduces his C277 to C280', () {
    final d = PileCapDesign.tryFrom(
      const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
    )!;
    final o = d.barOptions();
    expect(o.length, 4);

    expect(o[0].diaMm, 16);
    expect(o[0].depthMm, closeTo(1417, 0.5)); // C277
    expect(o[0].aCefMm2, closeTo(207500, 0.5)); // D277
    expect(o[0].asCrackMm2, closeTo(21323.272, 0.01)); // E277
    expect(o[0].bars, 107); // G277
    expect(o[0].spacingMm, closeTo(47.641509, 1e-4)); // H277
    expect(o[0].asProvidedMm2, closeTo(21513.626, 0.01)); // I277
    expect(o[0].wkMm, closeTo(0.197146, 1e-5)); // J277
    expect(o[0].anchorageOk, isTrue); // L277

    expect(o[1].diaMm, 20);
    expect(o[1].depthMm, closeTo(1415, 0.5));
    expect(o[1].asCrackMm2, closeTo(23491.523, 0.01)); // E278
    expect(o[1].bars, 75); // G278
    expect(o[1].spacingMm, closeTo(68.243243, 1e-4)); // H278
    expect(o[1].asProvidedMm2, closeTo(23561.945, 0.01)); // I278
    expect(o[1].wkMm, closeTo(0.199013, 1e-5)); // J278

    expect(o[2].diaMm, 25);
    expect(o[2].bars, 54); // G279
    expect(o[2].wkMm, closeTo(0.193835, 1e-5)); // J279
    expect(o[2].anchorageOk, isFalse); // L279

    expect(o[3].diaMm, 32);
    expect(o[3].bars, 37); // G280
    expect(o[3].wkMm, closeTo(0.195032, 1e-5)); // J280
    expect(o[3].anchorageOk, isFalse); // L280
  });
}
