// The deflection engine's parts, each against its own equation.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/slab_deflection.dart';

void main() {
  test('f_ctr is 0.6 sqrt(fcu) up to fy 500 and 0.37 above it', () {
    // Eq 4-71-b and 4-71-c, p. 4-60.
    expect(fctrNmm2(fcu: 25, fy: 400), closeTo(0.6 * 5, 1e-9));
    expect(fctrNmm2(fcu: 25, fy: 500), closeTo(0.6 * 5, 1e-9));
    expect(fctrNmm2(fcu: 25, fy: 520), closeTo(0.37 * 5, 1e-9));
  });

  test('M_cr is f_ctr I_g over y_t', () {
    // Eq 4-71-a: a 1000 mm strip, 140 mm deep, fcu 25, fy 400.
    const b = 1000.0, h = 140.0;
    final ig = b * h * h * h / 12;
    final mCr = mCrNmm(fcu: 25, fy: 400, igMm4: ig, ytMm: h / 2);
    expect(mCr, closeTo(3.0 * ig / 70, 1e-6));
  });

  test('I_e is I_g below cracking and moves toward I_cr above it', () {
    // Eq 4-70.
    const ig = 2.0e8, icr = 6.0e7;
    expect(
      effectiveInertiaMm4(
        mCrNmmValue: 5.0e6,
        maNmm: 4.0e6,
        igMm4: ig,
        icrMm4: icr,
      ),
      closeTo(ig, 1e-6),
      reason: 'below the cracking moment the section is whole',
    );
    final atCrack = effectiveInertiaMm4(
      mCrNmmValue: 5.0e6,
      maNmm: 5.0e6,
      igMm4: ig,
      icrMm4: icr,
    );
    expect(atCrack, closeTo(ig, 1e-6));
    final wellCracked = effectiveInertiaMm4(
      mCrNmmValue: 5.0e6,
      maNmm: 2.0e7,
      igMm4: ig,
      icrMm4: icr,
    );
    // ratio 0.25, cubed 0.015625: 0.015625 ig + 0.984375 icr
    expect(wellCracked, closeTo(0.015625 * ig + 0.984375 * icr, 1.0));
  });

  test('the continuous member takes 0.70 mid and 0.15 at each end', () {
    // Eq 4-72-a and 4-72-b.
    expect(
      continuousInertiaMm4(midMm4: 100, end1Mm4: 60, end2Mm4: 40),
      closeTo(0.70 * 100 + 0.15 * (60 + 40), 1e-9),
    );
    expect(
      continuousInertiaMm4(midMm4: 100, end1Mm4: 60),
      closeTo(0.85 * 100 + 0.15 * 60, 1e-9),
    );
  });

  test('the creep factor is zeta over one plus fifty mu', () {
    // Eq 4-73, with the four zeta values of p. 4-62.
    expect(
      creepFactor(zeta: LoadDuration.fiveYearsOrMore.zeta, muDash: 0),
      closeTo(2.00, 1e-9),
    );
    expect(
      creepFactor(zeta: LoadDuration.twelveMonths.zeta, muDash: 0.01),
      closeTo(1.40 / 1.5, 1e-9),
    );
    expect(LoadDuration.threeMonths.zeta, 1.00);
    expect(LoadDuration.sixMonths.zeta, 1.20);
  });

  test(
    'the added deflection multiplies the creep difference, not the rest',
    () {
      // Eq 4-80: [delta_D + delta_Ls](a1 - a2) + (delta_L - delta_Ls).
      final d = deltaIncrementalMm(
        deltaDeadMm: 10,
        deltaLiveSustainedMm: 4,
        deltaLiveMm: 6,
        alpha1: 2.0,
        alpha2: 1.0,
      );
      expect(d, closeTo((10 + 4) * 1.0 + (6 - 4), 1e-9));
    },
  );

  test('the live instant is dead plus live less dead', () {
    // Eq 4-77.
    expect(
      instantLiveDeflectionMm(deadPlusLiveMm: 18, deadMm: 11),
      closeTo(7, 1e-9),
    );
  });

  test('the limits are the five of pp. 4-63 and 4-64', () {
    expect(kLimitTotal.divisor, 250);
    expect(kLimitCantilever.divisor, 450);
    expect(kLimitLiveInstant.divisor, 360);
    expect(kLimitAfterFinishesAffected.divisor, 480);
    expect(kLimitAfterFinishesFree.divisor, 240);
    // L is the short span for a two-way slab: 5000/250 = 20 mm.
    expect(kLimitTotal.of(5000), closeTo(20, 1e-9));
  });

  test('the cracked inertia is a section analysis, and it says so', () {
    // 1000 by 140, d 115, As 500 mm2, n 8. The neutral axis is where the
    // transformed first moments balance, so it sits between 0 and d and the
    // inertia is less than the whole section's.
    final icr = crackedInertiaMm4(
      bMm: 1000,
      dMm: 115,
      asMm2: 500,
      modularRatio: 8,
    );
    expect(icr, isNot(isNaN));
    expect(icr, lessThan(1000 * 140 * 140 * 140 / 12));
    expect(icr, greaterThan(0));
  });
}
