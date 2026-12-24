// The stair's own weight: the inclined waist plus half a rise, never the
// reference's flat t + 70.
//
// The reference (م. ياسر اللعيلي, p.12) takes a mean thickness t_av = t_s + 70
// for the flight's weight. That is R/2 at a 140 mm riser with the 1/cos θ on the
// waist left out, and it under-reads: at 175/300 the flight weighs 6.27 kN/m²,
// not the 5.28 the approximation gives. The heavier of the two is the safe one,
// so this test fails if anyone ever "fixes" the app towards the reference.
import 'dart:math' as math;

import 'package:astruct/stair_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the flight weighs t/cos + R/2, and that is heavier than t + 70', () {
    for (final step in const [(300.0, 175.0), (292.0, 169.0), (270.0, 170.0)]) {
      final r = StairEngine.run(
        StairInput(
          fy: 400,
          fcu: 25,
          coverMm: 20,
          goingMm: step.$1,
          riserMm: step.$2,
        ),
      );
      final theta = math.atan2(step.$2, step.$1);
      final exact = 24 * (150 / 1000 / math.cos(theta) + step.$2 / 2000);
      expect(r.selfWeightKnm2, closeTo(exact, 0.01));

      // The reference's t_av, at its own 140 mm riser.
      final reference = 24 * (150 + 70) / 1000;
      expect(
        r.selfWeightKnm2,
        greaterThan(reference),
        reason: 'the reference approximation must never be the lighter one',
      );
    }
  });
}
