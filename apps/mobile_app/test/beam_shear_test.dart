import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_design.dart';
import 'package:astruct/continuous_beam.dart';

import 'fixtures/beam_inputs.dart';

// The design shear is what arrives at the section from one side, not the
// support reaction, which is both spans pushing into the column together.
void main() {
  test(
    'three spans: the design shear at the face is 0.6 w L less half a column',
    () {
      const w = 38.6, l = 5.0, col = 0.5;
      final r = ContinuousBeam([
        const BeamSpan(lengthM: l, wKnm: w),
        const BeamSpan(lengthM: l, wKnm: w),
        const BeamSpan(lengthM: l, wKnm: w),
      ]).solve();
      expect(r.designShear, closeTo(1.1 * w * l, 0.5));
      expect(r.designShearAtFace(col), closeTo(0.6 * w * l - w * col / 2, 0.5));
    },
  );

  test('two spans: 5 w L / 8 at the centre line, less the half column', () {
    const w = 64.3, l = 6.0, col = 0.5;
    final r = ContinuousBeam([
      const BeamSpan(lengthM: l, wKnm: w),
      const BeamSpan(lengthM: l, wKnm: w),
    ]).solve();
    expect(r.designShear, closeTo(1.25 * w * l, 0.5));
    expect(r.designShearAtFace(col), closeTo(5 * w * l / 8 - w * col / 2, 0.5));
  });

  test('the stirrups provided are never less than the stirrups required at the printed shear', () {
    for (final w in [12.0, 25.0, 38.6, 64.3, 90.0]) {
      for (final spans in [2, 3, 4]) {
        final r = ContinuousBeam([
          for (var i = 0; i < spans; i++) BeamSpan(lengthM: 5.5, wKnm: w),
        ]).solve();
        final d = designBeamLine(
          r,
          beamInputs(exposureClass: 1, mildSteel: false),
        );
        if (d.depthMm == 0) continue;
        final provided =
            d.stirrupLegs *
            3.141592653589793 *
            d.stirrupBarMm *
            d.stirrupBarMm /
            4 /
            d.stirrupSpacingMm;
        final required = (d.qMPa - d.qcuMPa) * d.widthMm / (240 / 1.15);
        if (required <= 0) continue;
        expect(
          provided,
          greaterThanOrEqualTo(required - 1e-6),
          reason: 'w=$w spans=$spans section ${d.widthMm}x${d.depthMm}',
        );
      }
    }
  });

  test('the section chosen reaches its own moment with its own Mu,lim', () {
    for (final w in [12.0, 25.0, 38.6, 64.3, 90.0]) {
      final r = ContinuousBeam([
        BeamSpan(lengthM: 5.0, wKnm: w),
        BeamSpan(lengthM: 5.0, wKnm: w),
        BeamSpan(lengthM: 5.0, wKnm: w),
      ]).solve();
      final d = designBeamLine(
        r,
        beamInputs(exposureClass: 1, mildSteel: false),
      );
      expect(d.muLimKNm, greaterThanOrEqualTo(d.muKNm - 1e-6), reason: 'w=$w');
    }
  });
}
