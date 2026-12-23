import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_patterns.dart';

void main() {
  test('with no live load the envelope is the dead result itself', () {
    final e = envelopeBeam(
      lengthsM: const [5, 5, 5],
      wDeadKnm: const [40, 40, 40],
      wLiveKnm: const [0, 0, 0],
      columnWidthM: 0.5,
    );
    // Three equal spans, every span loaded: wL^2/10 over the interior
    // supports, 0.08 wL^2 sagging in the end spans.
    expect(e.maxHoggingKNm, closeTo(-40 * 25 / 10, 0.1));
    expect(e.maxSaggingKNm, closeTo(0.08 * 40 * 25, 0.1));
    expect(e.maxAbsMomentKNm, closeTo(100, 0.1));
  });

  test(
    'alternate live loading deepens the sagging past the all-loaded case',
    () {
      const dead = [24.0, 24.0, 24.0];
      const live = [16.0, 16.0, 16.0];
      final all = envelopeBeam(
        lengthsM: const [5, 5, 5],
        wDeadKnm: dead,
        wLiveKnm: const [0, 0, 0],
        columnWidthM: 0.5,
      );
      final env = envelopeBeam(
        lengthsM: const [5, 5, 5],
        wDeadKnm: dead,
        wLiveKnm: live,
        columnWidthM: 0.5,
      );
      expect(env.maxSaggingKNm, greaterThan(all.maxSaggingKNm));
      // Every span loaded with the live load too is the case the engine used to
      // design to; the envelope must be at least that.
      final fullyLoaded = envelopeBeam(
        lengthsM: const [5, 5, 5],
        wDeadKnm: [40, 40, 40],
        wLiveKnm: const [0, 0, 0],
        columnWidthM: 0.5,
      );
      expect(
        env.maxSaggingKNm,
        greaterThanOrEqualTo(fullyLoaded.maxSaggingKNm),
      );
    },
  );

  test('the support hogging stays the all-loaded value on equal spans', () {
    final env = envelopeBeam(
      lengthsM: const [5, 5, 5],
      wDeadKnm: const [24, 24, 24],
      wLiveKnm: const [16, 16, 16],
      columnWidthM: 0.5,
    );
    // Loading every span is the worst case for hogging over an interior
    // support: 40 x 25 / 10 = 100.
    expect(env.maxHoggingKNm, closeTo(-100, 0.1));
  });

  test('the number of patterns solved is reported', () {
    final env = envelopeBeam(
      lengthsM: const [6, 6],
      wDeadKnm: const [30, 30],
      wLiveKnm: const [10, 10],
      columnWidthM: 0.5,
    );
    // all + odd + even + one per span, plus the dead case.
    expect(env.patternsSolved, 2 + 3 + 1);
  });
}
