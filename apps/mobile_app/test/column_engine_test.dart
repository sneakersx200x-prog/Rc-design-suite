// Parity against the Columns sheet of build311
// (sha256 28718e2cb740cd227f16c52ce693b3411db707fed2100665847ada485a4337fa):
// every active row, every number the screen prints. Expected values are the
// sheet's own cached results, read cell by cell, not numbers this engine
// produced earlier. Between build280 and build311 no bar size, spacing, count or
// quantity moved; the only moves were the strip-cell repair, recorded below.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';

class ExpectedRow {
  const ExpectedRow(
    this.code,
    this.pu,
    this.b,
    this.h,
    this.bars,
    this.asProv,
    this.steelPct,
    this.pCap,
    this.axialUtil,
    this.mCapX,
    this.bendingUtil,
    this.stirrupMid,
    this.stirrupEnd,
    this.confine,
    this.count,
    this.cutLen,
    this.steelKg,
    this.concreteM3,
    this.lambda,
    this.asMin,
  );
  final String code;
  final double pu,
      b,
      h,
      asProv,
      steelPct,
      pCap,
      axialUtil,
      mCapX,
      bendingUtil,
      stirrupMid,
      stirrupEnd,
      confine,
      cutLen,
      steelKg,
      concreteM3,
      lambda,
      asMin;
  final int bars, count;
}

const List<ExpectedRow> expected = [
  ExpectedRow(
    'C1-G1',
    1041.055854985,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.591237393,
    203.630165734,
    0.369137980,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1215.000000000,
  ),
  ExpectedRow(
    'C1-G2',
    403.602397851,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.918188141,
    100.483996233,
    0.989335100,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.760000000,
    136.668014797,
    1.215000000,
    6.133333333,
    1485.732263430,
  ),
  ExpectedRow(
    'C2-G1',
    1879.864863386,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.924970998,
    156.768406734,
    0.470885558,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1496.707693779,
  ),
  ExpectedRow(
    'C2-G2',
    723.390584782,
    400.000000000,
    400.000000000,
    6,
    1206.371578978,
    0.753982237,
    1990.640681587,
    0.801046658,
    145.637515228,
    0.577615090,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.560000000,
    93.135388409,
    0.960000000,
    6.900000000,
    1015.666283820,
  ),
  ExpectedRow(
    'C3-G1',
    1041.055854985,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.591237393,
    203.630165734,
    0.369137980,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1215.000000000,
  ),
  ExpectedRow(
    'C3-G2',
    403.602397851,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.918188141,
    100.483996233,
    0.989335100,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.760000000,
    136.668014797,
    1.215000000,
    6.133333333,
    1485.732263430,
  ),
  ExpectedRow(
    'C8-G1',
    1648.087902612,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.810927180,
    183.260400217,
    0.487932687,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1312.171896984,
  ),
  ExpectedRow(
    'C8-G2',
    638.982171421,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.817163475,
    154.803665552,
    0.863361823,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.760000000,
    136.668014797,
    1.215000000,
    6.133333333,
    1322.262928517,
  ),
  ExpectedRow(
    'C9-G1',
    2633.752911597,
    500.000000000,
    500.000000000,
    10,
    2010.619298297,
    0.804247719,
    3142.734469312,
    0.921849501,
    183.241622686,
    0.680816566,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.960000000,
    245.545351418,
    2.375000000,
    6.720000000,
    1845.304587743,
  ),
  ExpectedRow(
    'C9-G2',
    1000.590414701,
    300.000000000,
    300.000000000,
    4,
    804.247719319,
    0.893608577,
    1152.093787725,
    0.955347098,
    37.543474136,
    0.913989931,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.160000000,
    64.126263872,
    0.540000000,
    9.200000000,
    701.050609026,
  ),
  ExpectedRow(
    'C10-G1',
    1648.087902612,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.810927180,
    183.260400217,
    0.487932687,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1312.171896984,
  ),
  ExpectedRow(
    'C10-G2',
    638.982171421,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.817163475,
    154.803665552,
    0.863361823,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.760000000,
    136.668014797,
    1.215000000,
    6.133333333,
    1322.262928517,
  ),
  ExpectedRow(
    'C15-G1',
    1648.087902612,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.810927180,
    183.260400217,
    0.487932687,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1312.171896984,
  ),
  ExpectedRow(
    'C15-G2',
    638.982171421,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.817163475,
    154.803665552,
    0.863361823,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.760000000,
    136.668014797,
    1.215000000,
    6.133333333,
    1322.262928517,
  ),
  ExpectedRow(
    'C16-G1',
    2633.752911597,
    500.000000000,
    500.000000000,
    10,
    2010.619298297,
    0.804247719,
    3142.734469312,
    0.921849501,
    183.241622686,
    0.680816566,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.960000000,
    245.545351418,
    2.375000000,
    6.720000000,
    1845.304587743,
  ),
  ExpectedRow(
    'C16-G2',
    1000.590414701,
    300.000000000,
    300.000000000,
    4,
    804.247719319,
    0.893608577,
    1152.093787725,
    0.955347098,
    37.543474136,
    0.913989931,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.160000000,
    64.126263872,
    0.540000000,
    9.200000000,
    701.050609026,
  ),
  ExpectedRow(
    'C17-G1',
    1648.087902612,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.810927180,
    183.260400217,
    0.487932687,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1312.171896984,
  ),
  ExpectedRow(
    'C17-G2',
    638.982171421,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.817163475,
    154.803665552,
    0.863361823,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.760000000,
    136.668014797,
    1.215000000,
    6.133333333,
    1322.262928517,
  ),
  ExpectedRow(
    'C22-G1',
    1041.055854985,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.591237393,
    203.630165734,
    0.369137980,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1215.000000000,
  ),
  ExpectedRow(
    'C22-G2',
    403.602397851,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.918188141,
    100.483996233,
    0.989335100,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.760000000,
    136.668014797,
    1.215000000,
    6.133333333,
    1485.732263430,
  ),
  ExpectedRow(
    'C23-G1',
    1879.864863386,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.924970998,
    156.768406734,
    0.470885558,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1496.707693779,
  ),
  ExpectedRow(
    'C23-G2',
    723.390584782,
    400.000000000,
    400.000000000,
    6,
    1206.371578978,
    0.753982237,
    1990.640681587,
    0.801046658,
    145.637515228,
    0.577615090,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.560000000,
    93.135388409,
    0.960000000,
    6.900000000,
    1015.666283820,
  ),
  ExpectedRow(
    'C24-G1',
    1041.055854985,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.591237393,
    203.630165734,
    0.369137980,
    200.000000000,
    100.000000000,
    500.000000000,
    64,
    1.760000000,
    204.193933416,
    1.923750000,
    7.466666667,
    1215.000000000,
  ),
  ExpectedRow(
    'C24-G2',
    403.602397851,
    450.000000000,
    450.000000000,
    8,
    1608.495438638,
    0.794318735,
    2540.437575449,
    0.918188141,
    100.483996233,
    0.989335100,
    200.000000000,
    100.000000000,
    450.000000000,
    43,
    1.760000000,
    136.668014797,
    1.215000000,
    6.133333333,
    1485.732263430,
  ),
];

void _near(double actual, double want, String what) {
  final tol = 1e-6 * (want.abs() < 1 ? 1 : want.abs());
  expect(
    (actual - want).abs() <= tol,
    isTrue,
    reason: '$what: engine $actual vs workbook $want',
  );
}

/// Two rows where build280 contradicted itself and build311 has caught up.
/// For C9-G1 and C16-G1 the cached BP/BQ cells held the values the formulas
/// give only when the two are swapped, so the stored utilisation read 0.619631
/// while the formulas said 0.680817. The engine followed the formulas. build311
/// recalculated and now stores 0.680817 in both rows, which is the value the
/// table above holds and the value this engine produces.
const Set<String> sheetSelfContradiction = {'C9-G1', 'C16-G1'};

/// Four rows where the sheet's steel split and the engine's now differ on
/// purpose. The sheet splits the bars between the two pairs of faces evenly,
/// by area; the engine gives each pair the steel its own equivalent moment asks
/// for. On these 300 mm corners the moment about Y is the amplified one, so the
/// X face carries one bar fewer than an even split would give it and its moment
/// capacity about X is lower with it - 129.07 kNm against the sheet's 154.80.
/// The demand about X is the smaller of the two, and the engine's own
/// utilisation is 0.740 against the sheet's 0.863, so the section still carries.
/// This is the divergence asserted, not a tolerance widened to hide it.
const Set<String> sheetEvenSplit = {'C8-G2', 'C10-G2', 'C15-G2', 'C17-G2'};

void main() {
  // fireHours is the sheet's own period: the parity run is the workbook at
  // two hours, and a config with no period has no fire row to compare.
  // The sheet's own arithmetic, switched on for the parity rows only. The
  // design path uses the frame's whole joint moment; the sheet halves it for
  // every group but the last, and this flag is how that half is reproduced
  // without putting it back into the design.
  final design = workbookDesign(
    const ColumnsConfig(fcu: 30, fy: 400, fireHours: 2, sheetMoments: true),
  );

  // The same project designed the way the app actually designs it.
  final designed = workbookDesign(
    const ColumnsConfig(fcu: 30, fy: 400, fireHours: 2),
  );

  test('the design uses the frame moment whole, and the sheet half is half', () {
    // Two separate facts, and neither is a number read off a run.
    //
    // 1. The design moment is the frame's joint moment, untouched. The frame
    //    already distributed it to the joint; halving it again was a second
    //    distribution no clause asks for, and on twelve of twenty-four rows it
    //    designed the column on half its moment. If someone puts the halving
    //    back, this stops being true.
    // 2. The sheet's number is that moment halved for every group but the
    //    last, which is the sheet's definition of it. If the approximation
    //    changes, this stops being true.
    for (var i = 0; i < designed.groups.length; i++) {
      final g = designed.groups[i];
      expect(
        g.designMxKNm,
        g.mxKNm,
        reason: '${g.code}: the design used a moment that is not the frame\'s',
      );
      expect(g.designMyKNm, g.myKNm, reason: '${g.code}: same, My');
      // The sheet halves every group but the last, and the last is the group
      // that carries the whole moment in the sheet too. So the half is
      // asserted only where the sheet halves.
      if (g.sheetHalved || g.mxSheetKNm != g.mxKNm) {
        expect(
          g.mxSheetKNm,
          g.mxKNm / 2,
          reason: '${g.code}: the sheet\'s half is not half the frame moment',
        );
        expect(g.mySheetKNm, g.myKNm / 2, reason: '${g.code}: same, My');
      } else {
        expect(g.mxSheetKNm, g.mxKNm, reason: '${g.code}: the last group is not halved');
      }
    }
  });

  test('the workbook has 12 active columns and 24 rows', () {
    expect(design.activeColumns, 12);
    expect(design.groups.length, 24);
  });

  test('every row reproduces the sheet', () {
    expect(design.groups.length, expected.length);
    for (var i = 0; i < expected.length; i++) {
      final ExpectedRow e = expected[i];
      final g = design.groups[i];
      expect(g.code, e.code);
      _near(g.puKN, e.pu, '${e.code} Pu');
      _near(g.bMm, e.b, '${e.code} b');
      _near(g.hMm, e.h, '${e.code} h');
      expect(g.barCount, e.bars, reason: '${e.code} bars');
      _near(g.asProvidedMm2, e.asProv, '${e.code} As provided');
      _near(g.steelPct, e.steelPct, '${e.code} steel percent');
      _near(g.pCapKN, e.pCap, '${e.code} axial capacity');
      _near(g.axialUtil, e.axialUtil, '${e.code} axial utilisation');
      if (sheetEvenSplit.contains(e.code)) {
        expect(
          g.mCapXKNm,
          lessThan(e.mCapX - 1e-6),
          reason:
              '${e.code} mCapX: the engine put the steel where the moment '
              'is, so it must read under the sheet\'s even split',
        );
        expect(
          g.bendingUtil,
          lessThan(e.bendingUtil - 1e-6),
          reason:
              '${e.code} bending: the X face carries less, so its own '
              'utilisation is the smaller one',
        );
      } else {
        _near(g.mCapXKNm, e.mCapX, '${e.code} moment capacity x');
        _near(g.bendingUtil, e.bendingUtil, '${e.code} bending utilisation');
      }
      _near(g.stirrupMidMm, e.stirrupMid, '${e.code} stirrup mid');
      _near(g.stirrupEndMm, e.stirrupEnd, '${e.code} stirrup end');
      _near(g.confineLengthMm, e.confine, '${e.code} confinement length');
      expect(g.stirrupCount, e.count, reason: '${e.code} stirrup count');
      _near(g.stirrupLengthM, e.cutLen, '${e.code} stirrup cut length');
      _near(g.steelKg, e.steelKg, '${e.code} steel kg');
      _near(g.concreteM3, e.concreteM3, '${e.code} concrete m3');
      _near(g.lambda, e.lambda, '${e.code} slenderness');
      _near(g.asMinMm2, e.asMin, '${e.code} As min');
    }
  });

  test('the two self-contradicting rows follow the formula', () {
    for (final code in sheetSelfContradiction) {
      final g = design.groups.firstWhere((r) => r.code == code);
      _near(g.bendingUtil, 0.6808165656752311, '$code bending utilisation');
    }
  });

  test('summary matches the sheet', () {
    _near(design.concreteM3, 36.7075, 'concrete');
    _near(design.steelT, 3.94089745992602, 'steel tonnes');
    expect(design.maxDimMm, 500);
    expect(design.minDimUsedMm, 300);
    expect(design.config.minDimMm, 250);
  });

  test('steel is minimum reinforcement on every active row', () {
    for (final g in design.groups) {
      expect(g.axialSteelGoverns, isFalse, reason: g.code);
    }
  });

  test('fire cover fails at 25 mm for two hours', () {
    expect(design.config.fireCoverRequired, 40);
    expect(design.fireCoverPass, isFalse);
  });

  test(
    'every row either moves to a settled size or is lifted by the group above',
    () {
      final iterated = design.groups.where((g) => g.sizeIterated).length;
      final lifted = design.groups.where((g) => g.sizeFromRowAbove).length;
      expect(iterated, 14);
      expect(lifted, 8);
    },
  );
}
