import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/wall_engine.dart';

// The numbers in these tests are worked out by hand from the formulas in the
// sheet "الحوائط Walls" of build334, cell by cell, and written here as
// arithmetic rather than read back from the engine. If the engine and this
// arithmetic disagree, one of them is wrong and the test says so.

const config = WallConfig(
  fcu: 30,
  fy: 400,
  fcd: 15,
  dc: 16,
  dcs: 8,
  ka: 0.8,
  cbd: 0.85,
  cover: 25,
);

void main() {
  test('a short wall: every cell from the sheet, worked by hand', () {
    final w = designWall(
      const WallInput(
        id: 'W1',
        t: 200,
        length: 3000,
        height: 3000,
        lf: 3000,
        bracing: 1,
        rhoPct: 0.6,
        puKn: 800,
        m2Knm: 120,
        m1Knm: 60,
        k: 0.8,
      ),
      config,
    );

    // M, N, O, P
    expect(w.r, closeTo(1.0, 1e-9)); // H / Lf
    expect(w.k2, closeTo(0.5, 1e-9)); // 1.5 - r for class 1
    expect(w.he, closeTo(1500, 1e-9)); // k2 * H
    expect(w.lambda, closeTo(7.5, 1e-9)); // He / t

    // Q, R, S, T
    expect(w.shortLimit, 15);
    expect(w.kind, 'حائط قصير');
    expect(w.lambdaLimit, 40); // rho below 1 %
    expect(w.slendernessCheck, 'OK λ 7.50 ≤ 40');

    // U, V: a short wall carries no second-order moment.
    expect(w.delta, 0);
    expect(w.madd, 0);

    // W, X, Y
    expect(w.mi, closeTo(96, 1e-9)); // 0.4*60 + 0.6*120
    expect(w.emin, closeTo(150, 1e-9)); // 0.05 * 3000
    expect(w.md, closeTo(120, 1e-9)); // the largest of the four

    // Z, AA, AB, AC
    expect(w.ac, closeTo(600000, 1e-9));
    const kFactor = 1 - 0.375 * 0.375; // 1 - (0.8*3000/(32*200))^2
    // Pu is kN, the bracket is N/mm2: the area is 800 x 1000 / bracket, and
    // this line used to pin the number without the thousand (30.5 mm2 for a
    // wall whose As,min is then 0.2 mm2).
    expect(w.areq, closeTo(800 * 1000 / (0.8 * 0.35 * 30 * kFactor), 1e-6));
    expect(w.asMinTotalMm2, closeTo(0.005 * w.areq!, 1e-9));
    expect(w.asMax, closeTo(24000, 1e-9));

    // AD, AE, AF: capacity of Eq 6-56 and its check.
    expect(
      w.capacityKn,
      closeTo(0.8 * 0.35 * 30 * 600000 * kFactor / 1000, 1e-6),
    );
    expect(w.utilisation, closeTo(800 / w.capacityKn!, 1e-9));
    expect(w.capacityCheck, 'OK 0.18 (Eq 6-56, p 6-61)');

    // AH..AN: the section as a column.
    expect(w.dPrime, closeTo(41, 1e-9)); // cover + d_cs + d_c/2
    expect(w.z, closeTo(2918, 1e-9)); // L - 2 d'
    expect(w.asProvided, closeTo(3600, 1e-9)); // 0.6 % of Ac
    expect(w.asPerFace, closeTo(1800, 1e-9));
    expect(w.pb, closeTo(15 * 200 * 0.68 * 2959 / 1000, 1e-6));
    expect(
      w.p0,
      closeTo((15 * 600000 + (400 / 1.15 - 15) * 3600) / 1000, 1e-6),
    );

    // AO: Mcap below Pb is the steel's moment plus the concrete's share.
    final fyd = 400 / 1.15;
    final blockDepth = 0.68 * 2959;
    final mcb = 15 * 200 * blockDepth * (3000 - blockDepth) / 2 / 1000000;
    final steelMoment = 1800 * fyd * 2918 / 1000000;
    expect(w.mcb, closeTo(mcb, 1e-6));
    expect(w.mCap, closeTo(steelMoment + 800 / w.pb! * mcb, 1e-6));

    // AQ: the moment route clears, and a cleared route prints nothing.
    expect(w.momentCheck, '');
  });

  test('a slender wall carries Madd and names the shortfall when it fails', () {
    final w = designWall(
      const WallInput(
        id: 'W2',
        t: 200,
        length: 2000,
        height: 3000,
        lf: 3000,
        bracing: 2,
        rhoPct: 0.6,
        puKn: 1500,
        m2Knm: 90,
        m1Knm: 30,
        k: 2.0,
      ),
      config,
    );

    // r = 1.0, class 2: k2 = 1, He = 3000, lambda = 15, past the short limit of 10
    expect(w.k2, closeTo(1.0, 1e-9));
    expect(w.lambda, closeTo(15, 1e-9));
    expect(w.shortLimit, 10);
    expect(w.kind, 'حائط نحيف');
    expect(w.lambdaLimit, 30);
    expect(w.slendernessCheck, 'OK λ 15.00 ≤ 30');

    // A slender wall carries delta = lambda^2 t / 2000 and Madd = Pu delta / 1000.
    expect(w.delta, closeTo(15 * 15 * 200 / 2000, 1e-9));
    expect(w.madd, closeTo(1500 * w.delta! / 1000, 1e-9));

    // And this one is over its capacity, so the check must say FAIL with both numbers.
    expect(w.utilisation, greaterThan(1));
    expect(w.capacityCheck, startsWith('FAIL 1500 > '));
    expect(w.capacityCheck, contains('kN (Eq 6-56, p 6-61)'));
  });

  test('a missing input is REVIEW and names the input, never a number', () {
    final w = designWall(const WallInput(id: 'W3'), config);
    expect(w.capacityCheck, 'REVIEW: ادخل t | enter t (mm)');
    expect(w.momentCheck, 'REVIEW: ادخل t و L | enter t and L');
    expect(w.capacityKn, isNull);
    expect(w.mCap, isNull);
    expect(w.utilisation, isNull);
  });

  test('k outside 0.8, 1 or 2 is refused, because Eq 6-56 is defined for those', () {
    final w = designWall(
      const WallInput(
        id: 'W4',
        t: 200,
        length: 3000,
        height: 3000,
        lf: 3000,
        bracing: 1,
        puKn: 800,
        k: 1.5,
      ),
      config,
    );
    // The sheet refuses the capacity in AA and AD for a k outside 0.8/1/2, and
    // its own check cell then asks for the inputs again rather than inventing a
    // verdict. The app says the same thing in the same words.
    expect(w.capacityKn, isNull);
    expect(
      w.capacityCheck,
      'REVIEW: ادخل Pu و t و L و H و k | enter Pu, t, L, H and k',
    );
  });

  test('a wall whose kH/(32t) reaches 1 is out of the equation, not zero', () {
    final w = designWall(
      const WallInput(
        id: 'W5',
        t: 100,
        length: 3000,
        height: 4000,
        lf: 4000,
        bracing: 1,
        puKn: 500,
        k: 2.0,
      ),
      config,
    );
    // kH/(32t) = 2*4000/(32*100) = 2.5, so the bracket is negative.
    expect(w.capacityKn, isNull);
    expect(w.capacityCheck, contains('kH/(32t) ≥ 1'));
  });
}
