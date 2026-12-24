// Parity against the Footings sheet of build311
// (sha256 28718e2cb740cd227f16c52ce693b3411db707fed2100665847ada485a4337fa):
// every active footing, every number the screen prints. Expected values are the
// sheet's own cached results, read cell by cell. No design number on this sheet
// moved between build280 and build311; the sheet added a per-face dowel block
// and changed its anchorage verdict text to the compression route.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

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

  test('every footing reproduces the sheet', () {
    for (var i = 0; i < expected.length; i++) {
      final e = expected[i];
      final f = design.results[i];
      expect(f.code, e.code);
      _near(f.serviceKN, e.service, '${e.code} service load');
      _near(f.sizeBM, e.sizeB, '${e.code} B');
      _near(f.sizeLM, e.sizeL, '${e.code} L');
      _near(f.maxPressure, e.maxPressure, '${e.code} max pressure');
      // The punching depth is the one number the engine no longer reproduces
      // from the sheet, and the reason is in the sheet's own formula, not in
      // the engine leaving it behind. Read from build334's Footings sheet:
      //
      //   AA11 divides by Y11 = CHOOSE(D11, beta_int, beta_edge, beta_cor),
      //   and Tables C34-C36 hold 1.15 / 1.30 / 1.50, which are 6-2-5-7-3's
      //   flat-slab factors; 4-2-2-3 has no beta.
      //   Z11 = qcup * MIN(1, 0.5 + min/max), a cap the printed 4-46-ب does not
      //   have, and it is unsafe above a 3:1 column.
      //   The sheet computes qcup live (Loads C12 = qp_k * SQRT(fcu/gam_c),
      //   Tables C33 = 0.316), so on fcu the sheet is right and the engine was
      //   the one that froze it into 1.41319496177987.
      //
      // So on the beta and the 1.0 cap the sheet and the engine were both
      // against the clause, and on fcu the engine alone was wrong. The engine
      // now follows 4-2-2-3 with alpha by column position; the sheet's number
      // is kept here, named as the sheet's, and the divergence is asserted with
      // its direction so neither side can drift silently.
      expect(
        f.dPunching,
        lessThan(e.dPunch),
        reason:
            '${e.code} d punching: the engine is ${f.dPunching} against the '
            "sheet's ${e.dPunch}. The engine must be the smaller one: it "
            'dropped the beta division and the 1.0 cap and reads fcu. If it is '
            'not, one of those three came back.',
      );
      _near(f.dShear, e.dShear, '${e.code} d shear');
      _near(f.dFlexure, e.dFlex, '${e.code} d flexure');
      _near(f.thicknessMm, e.t, '${e.code} thickness');
      _near(f.asMinTotalMm2, e.asMinTotalMm2, '${e.code} As min');
      _near(f.asB, e.asB, '${e.code} As B');
      _near(f.asL, e.asL, '${e.code} As L');
      _near(f.spacingB, e.spB, '${e.code} spacing B');
      expect(f.barsB, e.nB, reason: '${e.code} bars B');
      expect(f.barsL, e.nL, reason: '${e.code} bars L');
      _near(f.kgTotal, e.kg, '${e.code} steel kg');
      _near(f.concreteM3, e.conc, '${e.code} concrete');
      _near(f.leanM3, e.lean, '${e.code} lean concrete');
      _near(f.formworkM2, e.form, '${e.code} formwork');
      _near(f.excavationM3, e.exc, '${e.code} excavation');
      _near(f.backfillM3, e.back, '${e.code} backfill');
      _near(f.maxGrossPressure, e.qMax, '${e.code} max gross pressure');
      _near(f.utilisation, e.util, '${e.code} utilisation');
    }
  });

  test('anchorage sets the thickness on every footing', () {
    for (final f in design.results) {
      expect(f.thicknessGoverns, 'anchorage', reason: f.code);
    }
  });

  test('steel is the minimum on ten of twelve', () {
    final atMin = design.results
        .where((f) => !f.steelGovernsB && !f.steelGovernsL)
        .length;
    expect(atMin, 10);
  });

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

  test('summary matches the sheet', () {
    _near(design.totalSteelKg, 1544.9647348951926, 'steel');
    _near(design.totalConcreteM3, 52.78959, 'concrete');
    _near(design.totalExcavationM3, 170.4825, 'excavation');
    _near(
      design.results.fold<double>(0, (s, f) => s + f.leanM3),
      8.6215,
      'lean',
    );
    _near(
      design.results.fold<double>(0, (s, f) => s + f.formworkM2),
      84.252,
      'formwork',
    );
  });
}
