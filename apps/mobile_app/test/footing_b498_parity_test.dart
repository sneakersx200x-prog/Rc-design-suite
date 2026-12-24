// Parity against the Footings sheet of b498
// (sha256 153735a0766ec6c843df745e016e94cf11c50bd9204f17b0255054d27358c3ce),
// rows 11, 12, 13, 18, 19, 20, 25, 26, 27, the active rows where B = 1.
//
// This is the current file. footing_engine_test.dart's twelve-footing table is
// pinned to build311 (sha 28718e2c...), whose plan sizes are not in this file at
// all: row 11 was 2.05 x 2.05 on a 450 column and is 2.15 x 2.15 on a 500
// column here. That table still passes because the engine still reproduces it;
// it no longer describes his building. Re-pointing it is a separate job.
//
// The expected depths are the app's own chain. On seven of the nine rows it
// equals the workbook owner's corrected chain to 0.00 mm. On the two corner
// rows (11 and 13, D = 3) the app takes the smaller of 4-46-a and 4-46-b, as
// agreed, and lands 1.78 mm deeper than the corrected chain: 277.05 against
// 275.27, and 276.92 against 275.14. That is a known difference with its
// reason, not a tolerance: if the corrected chain turns out to be the one that
// is 1.78 mm out on a corner, this comment gets one line longer and no number
// here changes.
//
// His stored AA on these rows is 349.4113 / 484.6708 / 349.2198 / 424.6461 /
// 545.9055 / 424.6461 / 424.5866 / 544.9961 / 424.5866, and every one of them
// carries a division by beta (Y = 1.15 interior, 1.30 edge, 1.50 corner) that
// chapter 4's punching clause does not contain. Taken out of his numbers, his
// seven non-corner rows land on the same depths the app prints.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

class B498Row {
  const B498Row(
    this.code,
    this.type,
    this.pu,
    this.column,
    this.mx,
    this.my,
    this.size,
    this.pressure,
    this.dPunch,
    this.branch,
  );
  final String code;
  final FootingType type;
  final double pu, column, mx, my, size, pressure, dPunch;
  final String branch;
}

const List<B498Row> b498 = [
  B498Row(
    'F1',
    FootingType.corner,
    949.741,
    500,
    54.2347,
    80.3542,
    2.15,
    286.7146,
    277.05,
    '4-46-a',
  ),
  B498Row(
    'F2',
    FootingType.edge,
    1997.818,
    450,
    63.1329,
    44.950909,
    2.70,
    306.9965,
    412.30,
    '4-46-b',
  ),
  B498Row(
    'F3',
    FootingType.corner,
    949.741,
    500,
    53.8278,
    80.3542,
    2.15,
    286.4690,
    276.92,
    '4-46-a',
  ),
  B498Row(
    'F4',
    FootingType.edge,
    1632.865,
    500,
    40.821632,
    100.683,
    2.55,
    302.3172,
    358.94,
    '4-46-b',
  ),
  B498Row(
    'F5',
    FootingType.interior,
    2872.903,
    500,
    71.822564,
    71.822564,
    3.20,
    306.8591,
    500.99,
    '4-46-b',
  ),
  B498Row(
    'F6',
    FootingType.edge,
    1632.865,
    500,
    40.821632,
    100.683,
    2.55,
    302.3172,
    358.94,
    '4-46-b',
  ),
  B498Row(
    'F7',
    FootingType.edge,
    1632.865,
    500,
    40.821632,
    100.496,
    2.55,
    302.2495,
    358.88,
    '4-46-b',
  ),
  B498Row(
    'F8',
    FootingType.interior,
    2865.028,
    500,
    71.625689,
    71.625689,
    3.20,
    306.0180,
    500.13,
    '4-46-b',
  ),
  B498Row(
    'F9',
    FootingType.edge,
    1632.865,
    500,
    40.821632,
    100.496,
    2.55,
    302.2495,
    358.88,
    '4-46-b',
  ),
];

void main() {
  final design = FootingsDesign(
    const FootingsConfig(
      qAllow: 250,
      foundingDepth: 1.5,
      fcu: 30,
      fy: 400,
      serviceRatio: 1.44496908375492,
    ),
    [
      for (final r in b498)
        FootingInput(
          code: r.code,
          type: r.type,
          puKN: r.pu,
          columnBMm: r.column,
          columnHMm: r.column,
          mxKNm: r.mx,
          myKNm: r.my,
        ),
    ],
  );

  test('b498 plan sizes come out of the app chain', () {
    for (var i = 0; i < b498.length; i++) {
      final r = b498[i];
      final got = design.results[i];
      expect(got.sizeBM, closeTo(r.size, 0.005), reason: '${r.code} sizeB');
      expect(got.sizeLM, closeTo(r.size, 0.005), reason: '${r.code} sizeL');
      expect(
        got.maxPressure,
        closeTo(r.pressure, 0.05),
        reason: '${r.code} max pressure, sheet T',
      );
    }
  });

  test(
    'the net allowable is the iterated one, and the sheet single pass is kept',
    () {
      for (var i = 0; i < b498.length; i++) {
        final got = design.results[i];
        // The sheet sizes on the 600 mm assumption once; the design adopts
        // 714 mm, so the allowable it sized on was 0.80 kN/m2 too high.
        // The sheet's own pass is unchanged: it is the formula on the 600 mm
        // assumption, and nothing about the adopted thickness enters it.
        expect(
          got.netAllowableSheet,
          closeTo(218.80, 0.01),
          reason: 'sheet pass',
        );
        // The iterated allowable is NOT 218.00 any more, and the reason is the
        // thickness it is iterated on: the sheet adopted 714 mm because the
        // dowel's 40 phi was a term in the thickness, so its second pass
        // allowed 218.00. The engine adopts the clause's thickness - 500 mm on
        // these footings - which is THINNER than the 600 mm assumption, so the
        // iterated allowable is HIGHER than the sheet's pass, not lower:
        // engine 219.5 against 218.80. The direction is the assertion, because
        // it is what tells a reader which way the old number was wrong.
        // A footing adopted at exactly the 600 mm assumption gives the same
        // number on both passes, so the assertion is not strict: what must hold
        // is that the iterated allowable is never BELOW the sheet's pass, which
        // is what the sheet's 714 produced and what the clause's thinner
        // sections do not.
        expect(
          got.netAllowable,
          greaterThanOrEqualTo(got.netAllowableSheet - 1e-9),
          reason:
              'iterated pass: engine ${got.netAllowable}, sheet pass '
              '${got.netAllowableSheet} - a footing at or below the 600 mm '
              'assumption is allowed at least the sheet pass',
        );
        // Old: 714 on every footing. New: the clause's maximum - 300, the
        // column, the minimum thickness, or the depth check.
        expect(
          got.thicknessMm,
          lessThan(714),
          reason: 'adopted thickness ${got.thicknessMm} against the old 714',
        );
        expect(
          got.sizingPasses,
          greaterThanOrEqualTo(1),
          reason: 'one pass at least: the assumption, then the adopted size',
        );
      }
    },
  );

  test('b498 punching depth, branch and the corner difference', () {
    for (var i = 0; i < b498.length; i++) {
      final r = b498[i];
      final got = design.results[i];
      expect(
        got.dPunching,
        closeTo(r.dPunch, 0.02),
        reason: '${r.code} punching depth',
      );
      expect(got.punchGovernedBy, r.branch, reason: '${r.code} branch');
    }
  });
}
