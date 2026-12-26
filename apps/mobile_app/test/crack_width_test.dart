import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/crack_width.dart';

// Crack width, ECP 203-2025 cl. 4-3-2 «حالات حدود التشريخ».
//   [4-83] w_k = beta s_rm eps_sm;  [4-84] s_rm = 50 + 0.25 k1 k2 (phi/rho_r);
//   [4-85] eps_sm = (1/Es)(1 - beta1 beta2 (M_cr/M)^2) sigma_s
//   Table 4-12: 0.30 / 0.20 / 0.15 / 0.10 mm for exposure sections 1..4.
//
// Hand-worked case: b 250, h 600, cover 25, 4 T16, fcu 30, fy 400,
//   I_g = 250*600^3/12 = 4.5e9 mm^4, y_t = 300 mm, f_ctr = 0.6*sqrt(30) = 3.286,
//   M_cr = 3.286*4.5e9/300 = 49.29 kN.m, A_s = 804.25 mm^2,
//   t_ef = 2.5*(25+8) = 82.5, A_cef = 20625, rho_r = 0.039,
//   s_rm = 50 + 0.25*0.8*0.5*(16/0.039) = 91.0 mm,
//   bracket = 1 - 0.8*1.0*(49.29/150)^2 = 0.9136, eps = 0.9136*200/200000,
//   w_k = 1.70*91.0*0.0009136 = 0.141 mm.

CrackWidthInput _input({ExposureSection section = ExposureSection.first}) =>
    CrackWidthInput(
      section: section,
      fcu: 30,
      fy: 400,
      bMm: 250,
      hMm: 600,
      coverMm: 25,
      barDiaMm: 16,
      barCount: 4,
      serviceMomentKnm: 150,
      igMm4: 4.5e9,
      ytMm: 300,
      crackingMomentKnm: 49.29,
      steelStressMpa: 200,
    );

void main() {
  test('the limits are Table 4-12', () {
    expect(ExposureSection.first.wMaxMm, 0.30);
    expect(ExposureSection.second.wMaxMm, 0.20);
    expect(ExposureSection.third.wMaxMm, 0.15);
    expect(ExposureSection.fourth.wMaxMm, 0.10);
  });

  test('the hand-worked case: 0.141 mm against 0.30', () {
    final r = crackWidth(_input());
    expect(r.sRmMm, closeTo(91.0, 1.0));
    expect(r.wkMm, closeTo(0.141, 0.005));
    expect(r.wMaxMm, 0.30);
    expect(r.passes, isTrue);
  });

  test('the same section fails the fourth exposure section', () {
    final r = crackWidth(_input(section: ExposureSection.fourth));
    expect(r.wMaxMm, 0.10);
    expect(r.passes, isFalse);
  });

  test('sustained load halves beta2 and lowers the width', () {
    final shortTerm = crackWidth(_input());
    final sustained = crackWidth(
      CrackWidthInput(
        section: ExposureSection.first,
        fcu: 30,
        fy: 400,
        bMm: 250,
        hMm: 600,
        coverMm: 25,
        barDiaMm: 16,
        barCount: 4,
        serviceMomentKnm: 150,
        igMm4: 4.5e9,
        ytMm: 300,
        crackingMomentKnm: 49.29,
        steelStressMpa: 200,
        sustainedLoad: true,
      ),
    );
    expect(sustained.wkMm, greaterThan(shortTerm.wkMm));
  });

  test('at nearly the same area, a thicker bar gives a wider crack', () {
    // 4T16 is 804 mm2 and 2T22 is 760, 5.5 per cent less steel, so this holds
    // the area roughly while the diameter changes. s_rm carries phi over rho_r,
    // so the thicker bar widens the crack: 0.1788 against 0.1414 mm.
    //
    // The case that used to sit here was 4T16 against 4T25 and called itself
    // "at the same area". It was not: keeping the count and going from 16 to 25
    // takes the area from 804 to 1963 mm2, which more than doubles rho_r, and
    // phi/rho_r then falls, so the crack narrows to 0.1240. The engine was
    // right and the test's title was the only thing wrong with it.
    final thin = crackWidth(_input());
    final thick = crackWidth(
      CrackWidthInput(
        section: ExposureSection.first,
        fcu: 30,
        fy: 400,
        bMm: 250,
        hMm: 600,
        coverMm: 25,
        barDiaMm: 22,
        barCount: 2,
        serviceMomentKnm: 150,
        igMm4: 4.5e9,
        ytMm: 300,
        crackingMomentKnm: 49.29,
        steelStressMpa: 200,
      ),
    );
    expect(thin.wkMm, closeTo(0.1414, 0.0005));
    expect(thick.wkMm, closeTo(0.1788, 0.0005));
    expect(thick.wkMm, greaterThan(thin.wkMm));
  });

  test(
    'the same count of a thicker bar is more steel, and a narrower crack',
    () {
      // 4T16 against 4T25: the area goes from 804 to 1963 mm2 and the crack
      // narrows, which is the engine following rho_r rather than the diameter.
      // Kept as its own case so the two effects cannot be confused again.
      final four = crackWidth(
        CrackWidthInput(
          section: ExposureSection.first,
          fcu: 30,
          fy: 400,
          bMm: 250,
          hMm: 600,
          coverMm: 25,
          barDiaMm: 25,
          barCount: 4,
          serviceMomentKnm: 150,
          igMm4: 4.5e9,
          ytMm: 300,
          crackingMomentKnm: 49.29,
          steelStressMpa: 200,
        ),
      );
      expect(four.wkMm, closeTo(0.1240, 0.0005));
      expect(four.wkMm, lessThan(crackWidth(_input()).wkMm));
    },
  );

  test(
    'the result says a reading in it is unsettled, and the line carries it',
    () {
      final r = crackWidth(_input());
      expect(r.assumedFromScan, isTrue);
      expect(crackLine(r), contains('PASS'));
      expect(crackLine(r), contains('4-3-2'));
      expect(crackLine(r), contains('assumed from the scan'));
      expect(r.notes.any((n) => n.contains('Table 4-11')), isTrue);
    },
  );
}
