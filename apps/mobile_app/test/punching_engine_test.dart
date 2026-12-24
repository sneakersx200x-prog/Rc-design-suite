import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/punching_engine.dart';

// Two kinds of check live here, and they are not the same claim.
//
// The concentric block is checked against the numbers his own sheet prints in
// its cached cells for his own inputs (a 300, b 500, d 200, Qup 400, edge
// column), read out of b432 by hand: bo 1500, qcup 1.41319496177987, qup
// 1.33333333333333, capacity 423.95848853396. That is parity with his sheet.
//
// The exact method cannot be checked that way, because his sheet gates it off
// (C270 is 2 in his file, so M288 to M293 are blank). Its numbers below are my
// own arithmetic from the same formulas, which is a check that the port does
// what the formula says, not a check against his workbook.

void main() {
  const his = PunchInput(
    columnType: 2,
    aMm: 300,
    bMm: 500,
    dMm: 200,
    qupKn: 400,
    qKn: 300,
  );

  group('concentric block, against his cached cells', () {
    test('bo, alpha and lambda_s match Fig 4-13 and Eq 4-46', () {
      final d = his.design(const PunchConfig(fcu: 30))!;
      expect(d.boMm, closeTo(1500, 1e-9)); // C275
      expect(d.alpha, closeTo(3, 1e-12)); // C276
      expect(d.lambdaS, closeTo(1, 1e-12)); // C277
    });

    test('the three Eq 4-46 capacities and the one that governs', () {
      final d = his.design(const PunchConfig(fcu: 30))!;
      expect(d.qcupA, closeTo(2.1466252583998, 1e-12)); // C278
      expect(d.qcupB, closeTo(1.55451445795785, 1e-12)); // C279
      expect(d.qcupC, closeTo(1.41319496177987, 1e-12)); // C280
      expect(d.qcupUsed, closeTo(1.41319496177987, 1e-12)); // C281
    });

    test('qup, its ratio and the concentric capacity', () {
      final d = his.design(const PunchConfig(fcu: 30))!;
      expect(d.qupConcentric, closeTo(1.33333333333333, 1e-12)); // C282
      expect(d.ratioConcentric, closeTo(0.943488598101177, 1e-12)); // C283
      expect(d.capacityKn, closeTo(423.95848853396, 1e-9)); // C284
    });

    test('the simplified method of Eq 6-25, with its beta', () {
      final d = his.design(const PunchConfig(fcu: 30))!;
      expect(d.beta, closeTo(1.3, 1e-12)); // C290
      expect(d.qSimplified!, closeTo(1.3, 1e-12)); // C291
      expect(d.ratioSimplified!, closeTo(0.919901383148648, 1e-12)); // C293
      expect(d.maxQKn!, closeTo(326.121914256892, 1e-9)); // C294
    });

    test('the 1.70 cap governs when every term clears it', () {
      // A high fcu lifts all three terms of Eq 4-46 above the cap, so what is
      // left is the cap itself: C281 is MIN(a, b, c, 1.70).
      const highFcu = PunchConfig(fcu: 80, gammaC: 1.5);
      const block = PunchInput(
        columnType: 1,
        aMm: 300,
        bMm: 300,
        dMm: 100,
        qupKn: 100,
      );
      final d = block.design(highFcu)!;
      expect(d.qcupA, greaterThan(1.70));
      expect(d.qcupB, greaterThan(1.70));
      expect(d.qcupC, greaterThan(1.70));
      expect(d.qcupUsed, closeTo(1.70, 1e-12));
    });
  });

  group('the exact block is gated on an interior column', () {
    test('his own edge column prints interior only and nothing else', () {
      final d = his.design(const PunchConfig(fcu: 30))!;
      expect(d.exactActive, isFalse);
      expect(d.verdict, punchInteriorOnly);
      expect(d.b1Mm, isNull);
      expect(d.jcyMm4, isNull);
      expect(d.qExact, isNull);
    });

    test('a corner column prints the same sentence', () {
      const corner = PunchInput(
        columnType: 3,
        aMm: 300,
        bMm: 500,
        dMm: 200,
        qupKn: 400,
      );
      expect(
        corner.design(const PunchConfig(fcu: 30))!.verdict,
        punchInteriorOnly,
      );
    });

    test('an interior column with a blank M is never a pass', () {
      const interior = PunchInput(
        columnType: 1,
        aMm: 300,
        bMm: 500,
        dMm: 200,
        qupKn: 400,
        qKn: 300,
      );
      final d = interior.design(const PunchConfig(fcu: 30))!;
      expect(d.exactActive, isTrue);
      expect(d.verdict, punchMNotHeld);
      expect(d.qExact, isNull);
      for (final t in [1, 2, 3]) {
        final v = PunchInput(
          columnType: t,
          aMm: 300,
          bMm: 500,
          dMm: 200,
          qupKn: 400,
          qKn: 300,
        ).design(const PunchConfig(fcu: 30))!.verdict;
        expect(v, isNot(punchQOk));
      }
    });
  });

  group('the exact block, arithmetic from Eqs 6-20 to 6-23', () {
    const interior = PunchInput(
      columnType: 1,
      aMm: 300,
      bMm: 500,
      dMm: 200,
      qupKn: 400,
      qKn: 300,
      momentKnm: 50,
    );

    test('b1, b2, gamma_f and gamma_v', () {
      final d = interior.design(const PunchConfig(fcu: 30))!;
      expect(d.b1Mm!, closeTo(500, 1e-12)); // c1 + d
      expect(d.b2Mm!, closeTo(700, 1e-12)); // c2 + d
      expect(d.gammaF!, closeTo(0.6396167744512163, 1e-12));
      expect(d.gammaV!, closeTo(0.36038322554878366, 1e-12));
      expect(d.gammaF! + d.gammaV!, closeTo(1, 1e-12)); // Eq 6-21
    });

    test('Jcy with term 1 built as printed', () {
      final d = interior.design(const PunchConfig(fcu: 30))!;
      final a = interior.aMm, b = interior.bMm, dd = interior.dMm;
      final termOne = dd * math.pow((a + dd) / 6, 3);
      expect(d.termOneMm4!, closeTo(termOne, 1e-6));
      expect(d.jcyMm4!, closeTo(18282407407.407406, 1e-3));
      // The numerator reading is a different number, and the port must not have
      // drifted to it: the cube stays outside the division, as printed.
      final numerator =
          dd * math.pow(a + dd, 3) / 6 +
          math.pow(dd, 3) * (a + dd) / 6 +
          dd * math.pow(a + dd, 2) * (b + dd) / 2;
      expect(d.jcyMm4!, lessThan(numerator));
      expect(d.jcyMm4!, isNot(closeTo(numerator, 1e6)));
    });

    test('q exact, and the verdict it earns', () {
      final d = interior.design(const PunchConfig(fcu: 30))!;
      expect(d.qExact!, closeTo(0.87140028082596, 1e-12));
      expect(d.verdict, punchQOk);
      expect(d.termOneShare!, closeTo(d.termOneMm4! / d.jcyMm4!, 1e-15));
    });

    test('a moment that pushes q past qcup earns the over sentence', () {
      const heavy = PunchInput(
        columnType: 1,
        aMm: 300,
        bMm: 500,
        dMm: 200,
        qupKn: 400,
        qKn: 300,
        momentKnm: 300,
      );
      final d = heavy.design(const PunchConfig(fcu: 30))!;
      expect(d.qExact!, greaterThan(d.qcupUsed));
      expect(d.verdict, punchQOver);
    });

    test('the sentences are his, character for character', () {
      expect(punchInteriorOnly, 'ℹ داخلي فقط | interior only');
      expect(punchMNotHeld, 'ℹ REVIEW: M not held');
      expect(punchQOk, '✓ q ≤ qcup');
      expect(punchQOver, '⚠ q > qcup');
      expect(punchExactNote, contains('C_CD is defined in neither print'));
    });
  });
}
