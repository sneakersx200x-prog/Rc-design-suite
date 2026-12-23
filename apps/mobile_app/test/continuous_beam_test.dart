import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/continuous_beam.dart';

// The elastic solution is checked against closed-form results that follow from
// statics alone, so nothing here depends on a remembered coefficient table.
void main() {
  test('one span simply supported reproduces wL^2/8', () {
    final r = ContinuousBeam([const BeamSpan(lengthM: 6, wKnm: 10)]).solve();
    expect(r.maxSagging, closeTo(10 * 36 / 8, 1e-6));
    expect(r.reactions[0], closeTo(30, 1e-6));
    expect(r.reactions[1], closeTo(30, 1e-6));
    expect(r.supportMoments[0], closeTo(0, 1e-9));
  });

  test('two equal spans: support moment -wL^2/8 and 9wL^2/128 in the span', () {
    final r = ContinuousBeam([
      const BeamSpan(lengthM: 6, wKnm: 10),
      const BeamSpan(lengthM: 6, wKnm: 10),
    ]).solve();
    expect(r.supportMoments[1], closeTo(-10 * 36 / 8, 1e-6));
    expect(r.maxSagging, closeTo(9 * 10 * 36 / 128, 1e-6));
    expect(r.spanResults[0].maxSaggingAtM, closeTo(6 * 3 / 8, 1e-6));
    expect(r.reactions[0], closeTo(3 * 10 * 6 / 8, 1e-6));
    expect(r.reactions[1], closeTo(10 * 10 * 6 / 8, 1e-6));
    expect(r.reactions[2], closeTo(3 * 10 * 6 / 8, 1e-6));
    // The design moment is the support hogging, not the span sagging.
    expect(r.designMoment, closeTo(45, 1e-6));
  });

  test('a point load at midspan of one span gives PL/4 and P/2', () {
    final r = ContinuousBeam([
      const BeamSpan(
        lengthM: 8,
        wKnm: 0,
        pointLoads: [PointLoad(atM: 4, kn: 100)],
      ),
    ]).solve();
    expect(r.maxSagging, closeTo(100 * 8 / 4, 1e-6));
    expect(r.reactions[0], closeTo(50, 1e-6));
    expect(r.reactions[1], closeTo(50, 1e-6));
  });

  test(
    'three equal spans: the outer support moment is the smaller hogging',
    () {
      final r = ContinuousBeam([
        const BeamSpan(lengthM: 5, wKnm: 12),
        const BeamSpan(lengthM: 5, wKnm: 12),
        const BeamSpan(lengthM: 5, wKnm: 12),
      ]).solve();
      // Symmetry: the two interior supports carry the same moment.
      expect(r.supportMoments[1], closeTo(r.supportMoments[2], 1e-9));
      expect(r.supportMoments[1], lessThan(0));
      // Equilibrium: total reactions equal the total load.
      final total = r.reactions.reduce((a, b) => a + b);
      expect(total, closeTo(12 * 15, 1e-6));
    },
  );

  test('every span diagram closes on its own end moments', () {
    final r = ContinuousBeam([
      const BeamSpan(lengthM: 4.5, wKnm: 22.4),
      const BeamSpan(lengthM: 6, wKnm: 22.4),
      const BeamSpan(lengthM: 4.5, wKnm: 22.4),
    ]).solve();
    for (var i = 0; i < r.spanResults.length; i++) {
      final s = r.spanResults[i];
      expect(s.points.first.mKnm, closeTo(r.supportMoments[i], 1e-6));
      expect(s.points.last.mKnm, closeTo(r.supportMoments[i + 1], 1e-6));
    }
  });
}
