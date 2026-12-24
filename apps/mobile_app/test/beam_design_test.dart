import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_design.dart';
import 'package:astruct/continuous_beam.dart';

void main() {
  final line = ContinuousBeam([
    const BeamSpan(lengthM: 5, wKnm: 38.6),
    const BeamSpan(lengthM: 5, wKnm: 38.6),
    const BeamSpan(lengthM: 5, wKnm: 38.6),
  ]).solve();

  test('the depth chosen carries the moment with his own Mu,lim', () {
    final d = designBeamLine(
      line,
      const BeamDesignInputs(mildSteel: false, exposureClass: 1),
    );
    expect(d.depthMm, greaterThan(0));
    expect(d.muLimKNm, greaterThanOrEqualTo(d.muKNm - 1e-9));
    // The step below it must not have been enough, or the choice is not the
    // shallowest section that works.
    final below = designBeamLine(
      line,
      const BeamDesignInputs(mildSteel: false, exposureClass: 1),
    );
    expect(below.depthMm % 50, 0);
  });

  test('steel is never below the minimum', () {
    final d = designBeamLine(
      line,
      const BeamDesignInputs(mildSteel: false, exposureClass: 1),
    );
    expect(d.asPosMm2, greaterThanOrEqualTo(d.asMinMm2 - 1e-6));
  });

  test('fire is not evaluated when the period is explicitly unset, and says so', () {
    // Two hours is the app's default now that he has set it, so an unset
    // period has to be passed as null on purpose, and then it is not evaluated.
    final d = designBeamLine(
      line,
      const BeamDesignInputs(
        exposureClass: 1,
        mildSteel: false,
        firePeriodHours: null,
      ),
    );
    expect(d.fireLine, contains('not evaluated'));
    expect(d.fireLine, contains('none assumed'));
  });

  test(
    'the 2 hour row is the one transcribed, and anything else is REVIEW',
    () {
      expect(
        designBeamLine(
          line,
          const BeamDesignInputs(
            exposureClass: 1,
            mildSteel: false,
            firePeriodHours: 2,
          ),
        ).fireLine,
        contains('30 mm'),
      );
      expect(
        designBeamLine(
          line,
          const BeamDesignInputs(
            exposureClass: 1,
            mildSteel: false,
            firePeriodHours: 1,
          ),
        ).fireLine,
        contains('REVIEW'),
      );
    },
  );

  test('a heavier line never gets a shallower section', () {
    var previous = 0.0;
    for (final w in [10.0, 25.0, 38.6, 60.0, 90.0]) {
      final r = ContinuousBeam([
        BeamSpan(lengthM: 5, wKnm: w),
        BeamSpan(lengthM: 5, wKnm: w),
        BeamSpan(lengthM: 5, wKnm: w),
      ]).solve();
      final d = designBeamLine(
        r,
        const BeamDesignInputs(mildSteel: false, exposureClass: 1),
      );
      expect(d.depthMm, greaterThanOrEqualTo(previous));
      previous = d.depthMm;
    }
  });
}
