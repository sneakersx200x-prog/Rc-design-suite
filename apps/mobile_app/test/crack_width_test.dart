import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/crack_width.dart';

// Crack width, ECP 203-2025 cl. 4-3-3.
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
    final sustained = crackWidth(CrackWidthInput(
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
    ));
    expect(sustained.wkMm, greaterThan(shortTerm.wkMm));
  });

  test('a wider bar at the same area gives a wider crack', () {
    final thin = crackWidth(_input());
    final thick = crackWidth(CrackWidthInput(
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
    ));
    expect(thick.wkMm, greaterThan(thin.wkMm));
  });

  test('the result says a reading in it is unsettled, and the line carries it', () {
    final r = crackWidth(_input());
    expect(r.assumedFromScan, isTrue);
    expect(crackLine(r), contains('PASS'));
    expect(crackLine(r), contains('4-3-3'));
    expect(crackLine(r), contains('assumed from the scan'));
    expect(r.notes.any((n) => n.contains('Table 4-11')), isTrue);
  });
}
