// The train sweep reports the extremes of the line it actually computed. A
// reaction line that is negative everywhere used to report max 0.000, a value
// the line never takes, because the extremes started at zero.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/influence/influence_line.dart';
import 'package:astruct/influence/load_train.dart';

void main() {
  test('a line that is negative everywhere reports its real maximum', () {
    final il = InfluenceLine('R_X', const [0, 1, 2, 3, 4], const [-1, -2, -3, -2, -1]);
    final s = trainSweep(
      il: il,
      spanM: 4,
      axles: 2,
      spacingM: 1,
      axleKN: 1,
    );
    // Two axles 1 m apart: the worst sum is -2 + -3 = -5, the best is -1 + -2 = -3.
    expect(s.maxValue, closeTo(-3, 1e-9));
    expect(s.minValue, closeTo(-5, 1e-9));
    expect(s.maxValue, greaterThan(double.negativeInfinity));
  });

  test('a line that is positive everywhere reports its real minimum', () {
    final il = InfluenceLine('R_Y', const [0, 1, 2], const [1, 3, 2]);
    final s = trainSweep(il: il, spanM: 2, axles: 2, spacingM: 1, axleKN: 1);
    expect(s.minValue, closeTo(4, 1e-9));
    expect(s.maxValue, closeTo(5, 1e-9));
  });
}
