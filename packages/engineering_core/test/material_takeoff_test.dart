import 'package:engineering_core/engineering_core.dart';
import 'package:test/test.dart';

/// The bill his workbook prints, sheet `الكميات BOQ` rows 70 to 86 of
/// `b501t1d4c_gk-fix.xlsx`, as displayed on 2026-12-25.
///
/// The volume inputs are the sheet's own cells. Where the file prints a rounded
/// number (its concrete volume shows as 362.8), the value used here is the one
/// that reproduces all four of its concrete-derived lines at once, 362.75; the
/// test asserts at one printed decimal, which is the precision the sheet shows.
MaterialTakeoffInputs hisFile() => MaterialTakeoffInputs(
  mix: MixDesign.compute(MixInputs.fromWorkbookB501t1d4c),
  concreteVolumeM3: 362.75, // D17, printed as 362.8
  mortarVolumeM3: 53.09, // D64
  plasterVolumeM3: 80.22, // D66, printed as 80.4 wet
  floorMortarVolumeM3: 28.37, // D68, printed as 28.4
  sandFillVolumeM3: 54.0, // D69
  externalWallVolumeM3: 153.9, // D56
  internalWallVolumeM3: 75.816, // D58
  masonryMortar: MortarMix.oneToFour, // Inputs C122
  plasterMortar: MortarMix.oneToThree, // Inputs C123
  externalBrick: BrickType.red25x12x6, // Inputs C81
  internalBrick: BrickType.hollowRed25x12x12, // Inputs C85
);

void main() {
  final t = MaterialTakeoff.compute(hisFile());

  test('cement matches rows 72 to 77', () {
    expect(t.cementConcreteT, closeTo(151.3, 0.1)); // D72
    expect(t.cementMasonryT, closeTo(18.9, 0.1)); // D73
    expect(t.cementPlasterT, closeTo(35.7, 0.1)); // D74
    expect(t.cementFloorT, closeTo(10.1, 0.1)); // D75
    expect(t.cementTotalT, closeTo(216.0, 0.1)); // D76
    expect(t.cementBags, closeTo(4320, 1)); // D77
  });

  test('sand matches rows 78 to 81', () {
    expect(t.sandConcreteM3, closeTo(150.1, 0.1)); // D78
    expect(t.sandMortarsM3, closeTo(159.2, 0.1)); // D79
    expect(t.sandFillM3, closeTo(54.0, 0.1)); // D80
    expect(t.sandTotalM3, closeTo(363.4, 0.1)); // D81
  });

  test('gravel, water and admixture match rows 82 to 84', () {
    expect(t.gravelM3, closeTo(261.3, 0.1)); // D82
    expect(t.waterM3, closeTo(70.7, 0.1)); // D83
    expect(t.admixtureKg, closeTo(0, 1e-9)); // D84
  });

  test('bricks match row 86', () {
    expect(t.bricksTotal, closeTo(86416, 1)); // D86
  });

  test('the lines add up the way the sheet adds them', () {
    expect(
      t.cementConcreteT + t.cementMasonryT + t.cementPlasterT + t.cementFloorT,
      closeTo(t.cementTotalT, 1e-12),
    );
    expect(
      t.sandConcreteM3 + t.sandMortarsM3 + t.sandFillM3,
      closeTo(t.sandTotalM3, 1e-12),
    );
    expect(t.bricksExternal + t.bricksInternal, closeTo(t.bricksTotal, 1e-12));
  });

  test('brick modules are the sheet\'s own, joint included', () {
    // (250+10)*(120+10)*(60+10) and (250+10)*(120+10)*(120+10).
    expect(BrickType.red25x12x6.moduleMm3, 260 * 130 * 70);
    expect(BrickType.hollowRed25x12x12.moduleMm3, 260 * 130 * 130);
    expect(BrickType.red25x12x6.bricksPerM3, closeTo(422.6535, 1e-3));
    expect(BrickType.aac60x20x25.moduleMm3, 603 * 253 * 203);
  });

  wallTests();

  test('the older snapshot of the same bill still reproduces', () {
    // build280: V_conc_w 292.1400227, walls 153.9 and 75.816.
    final old = MaterialTakeoff.compute(
      MaterialTakeoffInputs(
        mix: MixDesign.compute(MixInputs.fromWorkbookB501t1d4c),
        concreteVolumeM3: 292.1400227,
        mortarVolumeM3: 53.0421550295858,
        plasterVolumeM3: 80.2431,
        floorMortarVolumeM3: 28.35,
        sandFillVolumeM3: 54,
        externalWallVolumeM3: 153.9,
        internalWallVolumeM3: 75.816,
        masonryMortar: MortarMix.oneToFour,
        plasterMortar: MortarMix.oneToThree,
        externalBrick: BrickType.red25x12x6,
        internalBrick: BrickType.hollowRed25x12x12,
      ),
    );
    expect(old.cementConcreteT, closeTo(121.85, 0.01)); // 121.849983800693
    expect(old.gravelM3, closeTo(210.422, 0.01)); // 210.42238734324
    expect(old.bricksTotal, closeTo(86415.976, 0.01)); // 86415.976331361
  });
}

void wallTests() {
  final w = WallInputs(
    perimeterM: 54, // D52, 2*(15+12)
    wallHeightM: 2.6, // Inputs C82
    floors: 5, // Inputs C22
    openingsPercent: 20, // Inputs C83
    externalThicknessMm: 250, // Inputs C80
    internalWallLengthPerM2: 0.3, // Inputs C87
    planAreaM2: 180, // Layout E25, per floor; A_plan*n_floors = 900
    internalThicknessMm: 120, // Inputs C86
    plasterThicknessMm: 20, // Inputs C84
    floorMortarThicknessMm: 30, // Inputs C71
    sandFillThicknessMm: 60, // Inputs C73
    beamSoffitAreaM2: 432.2, // the sheet's own beam soffit term, D64
  ).compute();

  test('the wall rows of section 3 come out of the geometry', () {
    expect(w.externalAreaM2, closeTo(561.6, 0.1)); // D53
    expect(w.parapetAreaM2, closeTo(54.0, 0.1)); // D54
    expect(w.externalVolumeM3, closeTo(153.9, 0.1)); // D55
    expect(w.internalAreaM2, closeTo(631.8, 0.1)); // D56
    expect(w.internalVolumeM3, closeTo(75.816, 0.01)); // D57
    expect(w.tileAreaM2, closeTo(900, 0.1)); // D66
    expect(w.floorMortarM3, closeTo(28.35, 0.1)); // D67
    expect(w.sandFillM3, closeTo(54.0, 0.1)); // D68
    expect(w.plasterAreaM2, closeTo(3827, 1)); // D64
    expect(w.plasterVolumeM3, closeTo(80.4, 0.1)); // D65, wet
  });

  test('the mortar inside the brickwork is the wall less the bricks', () {
    final v = mortarVolumeM3(
      externalWallVolumeM3: w.externalVolumeM3,
      internalWallVolumeM3: w.internalVolumeM3,
      externalBrick: BrickType.red25x12x6,
      internalBrick: BrickType.hollowRed25x12x12,
    );
    expect(v, closeTo(53.0, 0.1)); // D63
  });

  test('the geometry route feeds the bill to the same numbers', () {
    final t2 = MaterialTakeoff.compute(
      MaterialTakeoffInputs(
        mix: MixDesign.compute(MixInputs.fromWorkbookB501t1d4c),
        concreteVolumeM3: 362.75,
        mortarVolumeM3: mortarVolumeM3(
          externalWallVolumeM3: w.externalVolumeM3,
          internalWallVolumeM3: w.internalVolumeM3,
          externalBrick: BrickType.red25x12x6,
          internalBrick: BrickType.hollowRed25x12x12,
        ),
        plasterVolumeM3: w.plasterVolumeM3,
        floorMortarVolumeM3: w.floorMortarM3,
        sandFillVolumeM3: w.sandFillM3,
        externalWallVolumeM3: w.externalVolumeM3,
        internalWallVolumeM3: w.internalVolumeM3,
        masonryMortar: MortarMix.oneToFour,
        plasterMortar: MortarMix.oneToThree,
        externalBrick: BrickType.red25x12x6,
        internalBrick: BrickType.hollowRed25x12x12,
      ),
    );
    expect(t2.cementTotalT, closeTo(216.0, 0.1));
    expect(t2.cementBags, closeTo(4320, 1));
    expect(t2.sandTotalM3, closeTo(363.4, 0.1));
    expect(t2.gravelM3, closeTo(261.3, 0.1));
    expect(t2.bricksTotal, closeTo(86416, 1));
  });
}
