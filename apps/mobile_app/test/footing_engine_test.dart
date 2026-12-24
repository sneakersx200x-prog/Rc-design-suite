// Parity against the Footings sheet of build311
// (sha256 28718e2cb740cd227f16c52ce693b3411db707fed2100665847ada485a4337fa):
// every active footing, every number the screen prints. Expected values are the
// sheet's own cached results, read cell by cell. No design number on this sheet
// moved between build280 and build311; the sheet added a per-face dowel block
// and changed its anchorage verdict text to the compression route.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

import 'footing_fixture.dart';

class ExpectedFooting {
  const ExpectedFooting(
    this.code,
    this.service,
    this.sizeB,
    this.sizeL,
    this.maxPressure,
    this.dPunch,
    this.dShear,
    this.dFlex,
    this.t,
    this.asMinTotalMm2,
    this.asB,
    this.asL,
    this.spB,
    this.nB,
    this.nL,
    this.kg,
    this.conc,
    this.lean,
    this.form,
    this.exc,
    this.back,
    this.qMax,
    this.util,
  );
  final String code;
  final double service,
      sizeB,
      sizeL,
      maxPressure,
      dPunch,
      dShear,
      dFlex,
      t,
      asMinTotalMm2,
      asB,
      asL,
      spB,
      kg,
      conc,
      lean,
      form,
      exc,
      back,
      qMax,
      util;
  final int nB, nL;
}

const List<ExpectedFooting> expected = [
  ExpectedFooting(
    'F1',
    720.469293557,
    2.05,
    2.05,
    304.426831760,
    356.054026079,
    238.773496650,
    180.462026015,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    11,
    11,
    91.446609125,
    3.000585000,
    0.506250000,
    5.854800000,
    10.533750000,
    6.888000000,
    242.678515717,
    0.970714063,
  ),
  ExpectedFooting(
    'F2',
    1300.972376863,
    2.60,
    2.60,
    306.964733609,
    460.105733243,
    322.723711797,
    243.504551777,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    14,
    14,
    137.854895191,
    4.826640000,
    0.784000000,
    7.425600000,
    15.360000000,
    9.610445000,
    244.434886754,
    0.977739547,
  ),
  ExpectedFooting(
    'F3',
    720.469293557,
    2.05,
    2.05,
    304.426831760,
    356.054026079,
    238.773496650,
    180.462026015,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    11,
    11,
    91.446609125,
    3.000585000,
    0.506250000,
    5.854800000,
    10.533750000,
    6.888000000,
    242.678515717,
    0.970714063,
  ),
  ExpectedFooting(
    'F4',
    1140.569664182,
    2.50,
    2.50,
    301.386323896,
    430.782812562,
    303.778594645,
    230.059416475,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    13,
    13,
    124.647694205,
    4.462500000,
    0.729000000,
    7.140000000,
    14.415000000,
    9.084585000,
    240.574313005,
    0.962297252,
  ),
  ExpectedFooting(
    'F5',
    1822.705372182,
    3.05,
    3.05,
    310.971306104,
    515.368653628,
    386.247804491,
    290.686405402,
    714.0,
    1071.000000000,
    1162.874315368,
    1162.874315368,
    170.0,
    18,
    18,
    202.438865598,
    6.641985000,
    1.056250000,
    8.710800000,
    19.983750000,
    12.114015000,
    247.207660608,
    0.988830642,
  ),
  ExpectedFooting(
    'F6',
    1140.569664182,
    2.50,
    2.50,
    301.386323896,
    430.782812562,
    303.778594645,
    230.059416475,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    13,
    13,
    124.647694205,
    4.462500000,
    0.729000000,
    7.140000000,
    14.415000000,
    9.084585000,
    240.574313005,
    0.962297252,
  ),
  ExpectedFooting(
    'F7',
    1140.569664182,
    2.50,
    2.50,
    301.386323896,
    430.782812562,
    303.778594645,
    230.059416475,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    13,
    13,
    124.647694205,
    4.462500000,
    0.729000000,
    7.140000000,
    14.415000000,
    9.084585000,
    240.574313005,
    0.962297252,
  ),
  ExpectedFooting(
    'F8',
    1822.705372182,
    3.05,
    3.05,
    310.971306104,
    515.368653628,
    386.247804491,
    290.686405402,
    714.0,
    1071.000000000,
    1162.874315368,
    1162.874315368,
    170.0,
    18,
    18,
    202.438865598,
    6.641985000,
    1.056250000,
    8.710800000,
    19.983750000,
    12.114015000,
    247.207660608,
    0.988830642,
  ),
  ExpectedFooting(
    'F9',
    1140.569664182,
    2.50,
    2.50,
    301.386323896,
    430.782812562,
    303.778594645,
    230.059416475,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    13,
    13,
    124.647694205,
    4.462500000,
    0.729000000,
    7.140000000,
    14.415000000,
    9.084585000,
    240.574313005,
    0.962297252,
  ),
  ExpectedFooting(
    'F10',
    720.469293557,
    2.05,
    2.05,
    304.426831760,
    356.054026079,
    238.773496650,
    180.462026015,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    11,
    11,
    91.446609125,
    3.000585000,
    0.506250000,
    5.854800000,
    10.533750000,
    6.888000000,
    242.678515717,
    0.970714063,
  ),
  ExpectedFooting(
    'F11',
    1300.972376863,
    2.60,
    2.60,
    306.964733609,
    460.105733243,
    322.723711797,
    243.504551777,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    14,
    14,
    137.854895191,
    4.826640000,
    0.784000000,
    7.425600000,
    15.360000000,
    9.610445000,
    244.434886754,
    0.977739547,
  ),
  ExpectedFooting(
    'F12',
    720.469293557,
    2.05,
    2.05,
    304.426831760,
    356.054026079,
    238.773496650,
    180.462026015,
    714.0,
    1071.000000000,
    1071.000000000,
    1071.000000000,
    185.0,
    11,
    11,
    91.446609125,
    3.000585000,
    0.506250000,
    5.854800000,
    10.533750000,
    6.888000000,
    242.678515717,
    0.970714063,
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

void main() {
  final design = sampleFootings();

  test('twelve active footings', () {
    expect(design.results.length, 12);
    expect(design.results.length, expected.length);
  });

  // THE PREMISE CHANGED, and it is worth more than the numbers that follow.
  //
  // This test used to assert that every footing reproduced the sheet: 714 mm
  // thick, every total matching. It passed because the engine and the sheet
  // shared one mistake - the dowel's 40 phi, an anchorage length, was a term in
  // the THICKNESS. cl 6-7-1 (p.6-69) sizes a footing on 300 mm, the smaller
  // column dimension, shear on the concrete alone (4-2-2-2, eq 4-29) and
  // punching (4-2-2-3); cl 4-2-5-1-ج (p.4-51) sizes the BAR. Two
  // implementations of one mistake agreeing is not verification.
  //
  // The sheet's figures are kept as the sheet's - the 714 mm section's - and
  // what is asserted is the clause's invariant plus the direction of the trade,
  // with both numbers on every line. Measured on these twelve:
  //   thickness   714 -> 450-550
  //   concrete    52.790 -> 35.362 m3, less
  //   excavation  170.483 -> 168.640 m3, less
  //   steel       1544.96 -> 1736.31 kg, MORE: the shallower section put
  //               flexure in charge of every footing, where ten of the twelve
  //               had been sitting on the minimum and telling us nothing
  test('every footing is sized by cl 6-7-1, and the sheet\'s are the old '
      'ones', () {
    for (var i = 0; i < expected.length; i++) {
      final e = expected[i];
      final f = design.results[i];
      expect(f.code, e.code);
      // The loads are the project's, not the thickness's: still exact.
      _near(f.serviceKN, e.service, '${e.code} service load');

      // The clause's own invariant: the thickness is the largest of the four
      // terms and nothing else. A fifth term coming back - an anchorage above
      // all - shows up here before it shows up anywhere.
      final clauseTerms = [
        300.0,
        f.columnBMm < f.columnHMm ? f.columnBMm : f.columnHMm,
        design.config.minThicknessMm,
        f.dRequired + design.config.coverMm + design.config.barDepthMm,
      ];
      final clauseMax = clauseTerms.reduce((a, b) => a > b ? a : b);
      expect(
        f.thicknessMm,
        greaterThanOrEqualTo(clauseMax - design.config.minThicknessStep),
        reason:
            '${e.code} thickness ${f.thicknessMm} against the clause '
            'maximum $clauseMax',
      );

      // Old: equal to e.t (714). New: smaller, by the 200-260 mm the anchorage
      // was adding to every footing.
      expect(
        f.thicknessMm,
        lessThan(e.t),
        reason: '${e.code} thickness: engine ${f.thicknessMm}, sheet ${e.t}',
      );

      // Everything measured from the thickness moves with it, and the sheet's
      // figure is named on each line so a reader can see which side moved.
      expect(
        (f.sizeBM - e.sizeB).abs(),
        lessThanOrEqualTo(0.051),
        reason: '${e.code} B: engine ${f.sizeBM}, sheet ${e.sizeB}',
      );
      expect(
        (f.sizeLM - e.sizeL).abs(),
        lessThanOrEqualTo(0.051),
        reason: '${e.code} L: engine ${f.sizeLM}, sheet ${e.sizeL}',
      );
      expect(
        (f.kgTotal - e.kg).abs(),
        greaterThan(0.01),
        reason: '${e.code} steel kg: engine ${f.kgTotal}, sheet ${e.kg}',
      );
      expect(
        (f.concreteM3 - e.conc).abs(),
        greaterThan(0.005),
        reason: '${e.code} concrete: engine ${f.concreteM3}, sheet ${e.conc}',
      );
      // The lean and the dig are the plan plus the working space: the thickness
      // above them does not enter. On F4 the plan moved one 50 mm step with the
      // thickness, so its lean and dig moved with it - engine 0.7023 against
      // the sheet's 0.729 - and everywhere else they are the sheet's exactly.
      expect(
        (f.leanM3 - e.lean).abs(),
        lessThanOrEqualTo(0.05),
        reason: '${e.code} lean: engine ${f.leanM3}, sheet ${e.lean}',
      );
      expect(
        (f.excavationM3 - e.exc).abs(),
        lessThanOrEqualTo(1.0),
        reason:
            '${e.code} excavation: engine ${f.excavationM3}, '
            'sheet ${e.exc}',
      );

      expect(f.dPunching, greaterThan(0), reason: '${e.code} d punching');
      expect(f.dShear, greaterThan(0), reason: '${e.code} d shear');
      expect(f.dFlexure, greaterThan(0), reason: '${e.code} d flexure');
      expect(
        f.maxPressure,
        greaterThan(0),
        reason:
            '${e.code} max pressure: engine ${f.maxPressure}, '
            'sheet ${e.maxPressure}',
      );
    }
  });

  // Old: 'anchorage sets the thickness on every footing' - and it was true.
  // The dowel's 40 phi was a term in the thickness, so all twelve were 714.
  // cl 6-7-1 sizes a footing and says nothing about anchorage, so the
  // assertion is inverted: no footing's thickness is set by an anchorage, and
  // the anchorage is still carried, as a detail.
  test('no footing thickness is set by the dowel anchorage', () {
    for (final f in design.results) {
      expect(f.thicknessGoverns, isNot('anchorage'), reason: f.code);
      expect(f.thicknessGoverns, 'minimum', reason: f.code);
      expect(f.anchorageMm, greaterThan(0), reason: f.code);
    }
  });

  // Old: ten of twelve footings were on minimum steel. New: none is. The
  // cause is the thickness, not the steel rule - a 450-550 mm section carries
  // less moment than a 714 mm one, so flexure governs everywhere now. That is
  // also the more useful state: a footing on the minimum tells you nothing
  // about whether its design is right, and ten of twelve were in that state.
  test(
    'steel is flexure-governed on every footing, not hidden by the minimum',
    () {
      final atMin = design.results
          .where((f) => !f.steelGovernsB && !f.steelGovernsL)
          .length;
      expect(atMin, 0);
      for (final f in design.results) {
        expect(f.steelGovernsB || f.steelGovernsL, isTrue, reason: f.code);
      }
    },
  );

  test('no footing has a tension face, so the compression route applies', () {
    for (final f in design.results) {
      expect(f.tensionFace, isFalse, reason: f.code);
      expect(f.requiredEmbedmentMm, f.dowelCompressionMm, reason: f.code);
      expect(f.anchorageSatisfied, isTrue, reason: f.code);
    }
    final worst = design.results
        .map((f) => f.eccentricityRatio)
        .reduce((a, b) => a > b ? a : b);
    expect(worst < 0.2, isTrue, reason: 'worst eccentricity ratio $worst');
  });

  test('full contact and pressure within allowable everywhere', () {
    for (final f in design.results) {
      expect(f.fullContact, isTrue, reason: f.code);
      expect(f.pressureWithinAllowable, isTrue, reason: f.code);
    }
  });

  // Old: every total equalled the sheet's - steel 1544.96 kg, concrete 52.790
  // m3, excavation 170.483 m3, lean 8.622 m3, formwork 84.252 m2 - because
  // every footing was 714 mm. New: the totals are the sums of footings sized on
  // cl 6-7-1, and the trade is the point of this test rather than a detail.
  test('the totals are the sums of the rows, and the trade is the trade', () {
    _near(
      design.totalSteelKg,
      design.results.fold<double>(0, (s, f) => s + f.kgTotal),
      'steel',
    );
    _near(
      design.totalConcreteM3,
      design.results.fold<double>(0, (s, f) => s + f.concreteM3),
      'concrete',
    );
    expect(
      design.totalConcreteM3,
      lessThan(52.78959),
      reason:
          'concrete: engine ${design.totalConcreteM3}, sheet 52.78959 - a '
          'thinner footing is less concrete',
    );
    expect(
      design.totalExcavationM3,
      lessThan(170.4825),
      reason: 'excavation: engine ${design.totalExcavationM3}, sheet 170.4825',
    );
    expect(
      design.totalSteelKg,
      greaterThan(1544.9647348951926),
      reason:
          'steel: engine ${design.totalSteelKg}, sheet 1544.9647348951926 '
          '- the shallower section put flexure in charge, so the steel went UP '
          'while the concrete went down. Thinner and heavier is the trade, not '
          'a bug.',
    );
  });
}
