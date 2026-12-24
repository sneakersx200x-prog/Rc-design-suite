// Two moments, two faces.
//
// A beam's sagging moment is carried by the bottom steel, so the concrete limit
// it is read against is the one at dB; the hogging moment at a support is
// carried by the top steel, so its limit is the one at dT. The design compared
// only the sagging moment, and it compared it at dT - the top face. On a 350 mm
// web that accepted a moment the bottom face could not carry (muLimTop 451.9
// against muLimBottom 423.6 for mu 450), and the hogging moment was never
// compared at all.
//
// These four tests pin the rule at each face and each section shape. A section
// that passes the wrong limit has to fail here.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_design.dart';
import 'package:astruct/continuous_beam.dart';

BeamDesign _design({
  double mu = 450,
  double hog = 0,
  double flangeWidthMm = 0,
  double flangeThicknessMm = 0,
}) {
  final result = ContinuousBeam([BeamSpan(lengthM: 6.0, wKnm: 100)]).solve();
  return designBeamLine(
    result,
    BeamDesignInputs(
      fcu: 30,
      fy: 400,
      widthMm: 250,
      maxDepthMm: 900,
      momentOverrideKNm: mu,
      hoggingOverrideKNm: hog,
      flangeWidthMm: flangeWidthMm,
      flangeThicknessMm: flangeThicknessMm,
      flangeLimitMm: flangeWidthMm > 0 ? flangeWidthMm : 0,
    ),
  );
}

void main() {
  test('a rectangular section, sagging: the limit is read at the bottom face', () {
    final d = _design(mu: 450);
    expect(d.muLimKNm, greaterThanOrEqualTo(d.muKNm));
    // The two faces are not the same number, and the bottom one is the smaller:
    // that is why reading the wrong one accepted a section.
    expect(d.muLimHogKNm, greaterThan(d.muLimKNm));
  });

  test('a rectangular section, hogging: the limit is read at the top face', () {
    // A support moment of the same size as the span moment: the top face has to
    // carry it, and the design has to satisfy that face too.
    final d = _design(mu: 300, hog: 450);
    expect(d.hoggingKNm, 450);
    expect(d.muLimHogKNm, greaterThanOrEqualTo(450));
    expect(d.muLimKNm, greaterThanOrEqualTo(d.muKNm));
  });

  test('a section that only passes at the top face is not accepted', () {
    // The moment is the sagging one, so the bottom limit is the one that has to
    // clear it. A design that came back with muLimKNm short of mu is the defect
    // this file exists for.
    final d = _design(mu: 450);
    expect(
      d.muLimKNm >= d.muKNm,
      isTrue,
      reason:
          'the section carries ${d.muLimKNm.toStringAsFixed(1)} kN.m at the '
          'bottom face against a sagging moment of ${d.muKNm}',
    );
  });

  test(
    'a T section: the flange does not move the face the moment is read at',
    () {
      final d = _design(mu: 450, flangeWidthMm: 650, flangeThicknessMm: 120);
      expect(d.muLimKNm, greaterThanOrEqualTo(d.muKNm));
      expect(d.muLimHogKNm, greaterThanOrEqualTo(d.muLimKNm));
    },
  );
}
