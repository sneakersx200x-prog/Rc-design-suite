// The deflection calculation, checked against a hand calculation.
//
// Every number below is computed twice: once by lib/beam_deflection.dart and once
// here from the printed equations, written out with the arithmetic in the open.
// The two do not share a function, so they cannot agree by construction - which
// is the only kind of agreement that says anything.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_deflection.dart';

void main() {
  // A round section and round loads, so every intermediate is checkable.
  const b = 250.0;
  const h = 500.0;
  const d = 460.0;
  const span = 5000.0;
  const wDead = 10.0; // kN/m
  const wLive = 8.0; // kN/m
  const fcu = 30.0;
  const fy = 400.0;
  const eN = 25000.0; // N/mm2
  const n = 8.0; // modular ratio
  const as = 800.0; // mm2, tension steel at mid-span
  const asDash = 200.0; // mm2, compression steel at mid-span
  const sustained = 0.25;
  const zeta1 = 2.0; // the duration at the time the deflection is measured
  const zeta2 = 1.4; // the duration at the time the finishes go in
  const factor = 5 / 384; // simply supported at both ends, from analysis

  final r = beamDeflection(
    const BeamDeflectionInputs(
      widthMm: b,
      depthMm: h,
      effectiveDepthMm: d,
      spanMm: span,
      asMm2: as,
      asDashMm2: asDash,
      fcu: fcu,
      fy: fy,
      eNmm2: eN,
      modularRatio: n,
      wDeadKnm: wDead,
      wLiveKnm: wLive,
      sustainedLiveFraction: sustained,
      zeta1: zeta1,
      zeta2: zeta2,
      supportFactor: factor,
    ),
  );

  test('I_g is b h^3 / 12 and M_cr is f_ctr I_g / y_t, Eq 4-71', () {
    final ig = b * math.pow(h, 3) / 12;
    final fctr = 0.6 * math.sqrt(fcu); // Eq 4-71-b, f_y <= 500
    final mCr = fctr * ig / (h / 2);
    expect(r.igMm4, closeTo(ig, 1e-6));
    expect(r.mCrKNm, closeTo(mCr / 1e6, 1e-9));
    // The section as computed, in the open: 2.604e9 mm4 and 34.2 kN.m.
    expect(r.igMm4, closeTo(2604166666.6667, 1e-3));
    expect(r.mCrKNm, closeTo(34.233, 0.001));
  });

  test(
    'I_cr is the transformed cracked section, solved from b x^2/2 = n As (d-x)',
    () {
      final nAs = n * as;
      final a2 = b / 2;
      final x = (-nAs + math.sqrt(nAs * nAs + 4 * a2 * nAs * d)) / (2 * a2);
      final icr = b * math.pow(x, 3) / 3 + nAs * math.pow(d - x, 2);
      expect(r.icrMm4, closeTo(icr, 1e-6));
      // x = 130.0 mm on this section, so the cracked inertia is a fifth of the
      // gross one - which is what makes Eq 4-70 matter.
      expect(x, closeTo(129.98, 0.01));
      expect(r.icrMm4, lessThan(r.igMm4 / 2));
    },
  );

  test('the effective inertia is I_g while the moment is under M_cr, and falls '
      'towards I_cr as it passes it, Eq 4-70', () {
    // M = w L^2 / 8 with w in kN/m and L in mm gives kN.mm; the equation takes
    // N.mm.
    // w in kN/m is N/mm, so w L^2 / 8 is N.mm and the kN.m value is that over
    // 1e6: 31.25 and 56.25 on this span.
    final maDeadNmm = wDead * span * span / 8;
    final maDeadLiveNmm = (wDead + wLive) * span * span / 8;
    expect(r.maDeadKNm, closeTo(maDeadNmm / 1e6, 1e-9));
    expect(r.maDeadLiveKNm, closeTo(maDeadLiveNmm / 1e6, 1e-9));

    double ie(double maKNm) {
      final maNmm = maKNm * 1e6;
      final mCrNmm = r.mCrKNm * 1e6;
      if (maNmm <= mCrNmm) return r.igMm4;
      final ratio = math.pow(mCrNmm / maNmm, 3).toDouble();
      return ratio * r.igMm4 + (1 - ratio) * r.icrMm4;
    }

    expect(r.ieDeadMm4, closeTo(ie(maDeadNmm / 1e6), 1e-6));
    expect(r.ieDeadLiveMm4, closeTo(ie(maDeadLiveNmm / 1e6), 1e-6));
    // Dead alone (31.25 kN.m) is under M_cr 34.23, so that one is whole; dead
    // plus live (56.25) is over it, so that one is cracked.
    expect(r.ieDeadMm4, closeTo(r.igMm4, 1e-6));
    expect(r.ieDeadLiveMm4, lessThan(r.igMm4));
  });

  test(
    'the elastic deflection is 5/384 w L^4 / (E I), and the live part is the '
    'difference, Eq 4-77',
    () {
      double delta(double w, double ie) =>
          factor * w * math.pow(span, 4) / (eN * ie);
      expect(r.deltaDeadMm, closeTo(delta(wDead, r.ieDeadMm4), 1e-9));
      expect(
        r.deltaDeadLiveMm,
        closeTo(delta(wDead + wLive, r.ieDeadLiveMm4), 1e-9),
      );
      expect(r.deltaLiveMm, closeTo(r.deltaDeadLiveMm - r.deltaDeadMm, 1e-9));
      expect(r.deltaLiveSustainedMm, closeTo(r.deltaLiveMm * sustained, 1e-9));
    },
  );

  test('the creep factor is zeta / (1 + 50 mu-dash), Eq 4-73, and the '
      'incremental deflection is Eq 4-80', () {
    final muDash = asDash / (b * d);
    final a1 = zeta1 / (1 + 50 * muDash);
    final a2 = zeta2 / (1 + 50 * muDash);
    expect(r.alpha1, closeTo(a1, 1e-12));
    expect(r.alpha2, closeTo(a2, 1e-12));
    final incr =
        (r.deltaDeadMm + r.deltaLiveSustainedMm) * (a1 - a2) +
        (r.deltaLiveMm - r.deltaLiveSustainedMm);
    expect(r.deltaIncrementalMm, closeTo(incr, 1e-9));
  });

  test('the two limits are L/250 on the total and L/480 after the finishes, '
      'Eqs 4-74 and 4-78', () {
    expect(r.totalCheck.allowedMm, closeTo(span / 250, 1e-9));
    expect(r.incrementalCheck.allowedMm, closeTo(span / 480, 1e-9));
    expect(r.totalCheck.deltaMm, r.deltaDeadLiveMm);
    expect(r.incrementalCheck.deltaMm, r.deltaIncrementalMm);
    // And the whole chain on this span, worked by hand: I_g 2.604e9 mm4,
    // M_cr 34.23 kN.m, I_cr 879.9e6, dead 31.25 kN.m (under M_cr, so whole) and
    // dead plus live 56.25 (over it, so I_e 1.268e9); delta 4.62 mm total and
    // 3.68 mm after the finishes, against 20.0 and 10.4 allowed.
    expect(r.deltaDeadMm, closeTo(1.25, 0.005));
    expect(r.deltaDeadLiveMm, closeTo(4.62, 0.02));
    expect(r.deltaIncrementalMm, closeTo(3.68, 0.03));
    expect(r.totalCheck.ok, isTrue);
    expect(r.incrementalCheck.ok, isTrue);
  });

  test('a sustained-live fraction is not the live share of the factored load', () {
    // The two quantities both look like «the live share» and they are not the
    // same: this one is the part of the live load that stays on, so 0 gives no
    // sustained live at all and 1 gives all of it. A deflection that read his
    // C37 (0.2490, the live share of the factored load) here would be a
    // different number and would still look reasonable.
    BeamDeflection withFraction(double f) => beamDeflection(
      BeamDeflectionInputs(
        widthMm: b,
        depthMm: h,
        effectiveDepthMm: d,
        spanMm: span,
        asMm2: as,
        asDashMm2: asDash,
        fcu: fcu,
        fy: fy,
        eNmm2: eN,
        modularRatio: n,
        wDeadKnm: wDead,
        wLiveKnm: wLive,
        sustainedLiveFraction: f,
        zeta1: zeta1,
        zeta2: zeta2,
        supportFactor: factor,
      ),
    );
    // The incremental deflection is not monotonic in the fraction - more
    // sustained live moves load from the (delta_L - delta_Ls) term to the creep
    // term - so the assertion is that the numbers differ, not which is larger.
    expect(
      withFraction(0).deltaIncrementalMm,
      isNot(closeTo(withFraction(0.5).deltaIncrementalMm, 1e-6)),
    );
    expect(
      withFraction(1).deltaIncrementalMm,
      isNot(closeTo(withFraction(0.5).deltaIncrementalMm, 1e-6)),
    );
  });
}
