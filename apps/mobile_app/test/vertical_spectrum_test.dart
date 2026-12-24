// Table (8-5) p.124 and Eqs (8-6) to (8-9) p.124, computed by hand.
//
// The vertical spectrum is not the horizontal curve with a factor: it is a
// flat 3.0 a_vg gamma_I eta_v with its own T_B 0.05, T_C 0.15 and T_D 1.0, and
// no R. The numbers below are written out longhand from the printed equations.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/seismic_engine.dart';

void main() {
  const avg = 0.15;
  const gammaI = 1.2;
  const etaV = 0.70;

  test('table (8-5): a_vg is 0.45 of a_g for type 1 and 0.90 for type 2', () {
    expect(SeismicActions.verticalAgRatio(SpectralType.type1), 0.45);
    expect(SeismicActions.verticalAgRatio(SpectralType.type2), 0.90);
  });

  test('eq (8-6): at T = 0 the value is a_vg gamma_I, with no 3.0 yet', () {
    final v = SeismicActions.verticalElastic(
      t: 0,
      avg: avg,
      gammaI: gammaI,
      etaV: etaV,
    );
    expect(v, closeTo(0.15 * 1.2, 1e-12));
  });

  test('eq (8-6) at T = T_B reaches the plateau of eq (8-7)', () {
    final atTb = SeismicActions.verticalElastic(
      t: 0.05,
      avg: avg,
      gammaI: gammaI,
      etaV: etaV,
    );
    expect(atTb, closeTo(3.0 * 0.15 * 1.2 * 0.70, 1e-12));
  });

  test('eq (8-7): flat between 0.05 and 0.15', () {
    for (final t in [0.05, 0.10, 0.15]) {
      expect(
        SeismicActions.verticalElastic(
          t: t,
          avg: avg,
          gammaI: gammaI,
          etaV: etaV,
        ),
        closeTo(0.378, 1e-12),
      );
    }
  });

  test('eq (8-8): falls as T_C / T between 0.15 and 1.0', () {
    final v = SeismicActions.verticalElastic(
      t: 0.30,
      avg: avg,
      gammaI: gammaI,
      etaV: etaV,
    );
    expect(v, closeTo(0.378 * 0.15 / 0.30, 1e-12));
  });

  test('eq (8-9): falls as T_C T_D / T^2 past 1.0 s', () {
    final v = SeismicActions.verticalElastic(
      t: 2.0,
      avg: avg,
      gammaI: gammaI,
      etaV: etaV,
    );
    expect(v, closeTo(0.378 * 0.15 * 1.0 / 4.0, 1e-12));
  });

  test('past 4 s the page has no equation and the answer is null', () {
    expect(
      SeismicActions.verticalElastic(
        t: 4.5,
        avg: avg,
        gammaI: gammaI,
        etaV: etaV,
      ),
      isNull,
    );
  });

  test('the vertical base shear is S_ve at T1 times the weight, no lambda', () {
    // 3.0 x 0.15 x 1.2 x 0.70 = 0.378 g, times 1000 kN of weight.
    expect(
      SeismicActions.verticalBaseShearKN(
        t: 0.10,
        avg: avg,
        gammaI: gammaI,
        etaV: etaV,
        weightKN: 1000,
      ),
      closeTo(378.0, 1e-9),
    );
  });

  test('past 4 s the vertical base shear is null, not zero', () {
    expect(
      SeismicActions.verticalBaseShearKN(
        t: 5.0,
        avg: avg,
        gammaI: gammaI,
        etaV: etaV,
        weightKN: 1000,
      ),
      isNull,
    );
  });

  test('it is not the horizontal curve: no R, and 3.0 not 2.5', () {
    final v = SeismicActions.verticalElastic(
      t: 0.10,
      avg: avg,
      gammaI: gammaI,
      etaV: 1.0,
    );
    // 3.0 x 0.15 x 1.2 = 0.54, where the horizontal elastic at the same point
    // would be S x 2.5 x a_g x gamma_I = 1.5 x 2.5 x 0.15 x 1.2 = 0.675.
    expect(v, closeTo(0.54, 1e-12));
  });
}
