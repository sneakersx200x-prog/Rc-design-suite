// The shear influence line jumps at the section, and the reported minimum has
// to be the left limit of that jump, not the nearest grid sample.
//
// At midspan of a 6 m simple span: a unit load just left of the section gives
// Q = R_A - 1 = 0.5 - 1 = -0.500; a unit load on the section gives Q = R_A =
// +0.500. Sampling only the grid printed min = -0.489.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/beam_model.dart';
import 'package:astruct/influence/influence_line.dart';

BeamModel _simple(double L) => BeamModel(
  spans: [L],
  supports: const [SupportKind.pin, SupportKind.roller],
);

void main() {
  test('shear at midspan jumps from -0.500 to +0.500', () {
    const L = 6.0, c = 3.0;
    final set = influenceLines(_simple(L), sections: const [c]);
    final q = set.shears.single;
    expect(q.minValue, closeTo(-c / L, 1e-6));
    expect(q.maxValue, closeTo((L - c) / L, 1e-6));
    expect(q.xAtMinValue, closeTo(c, 1e-9));
    expect(q.xAtMaxValue, closeTo(c, 1e-9));

    final hits = <int>[
      for (var i = 0; i < q.positions.length; i++)
        if ((q.positions[i] - c).abs() < 1e-9) i,
    ];
    expect(hits.length, 2);
    expect(q.values[hits[0]], closeTo(-0.5, 1e-6));
    expect(q.values[hits[1]], closeTo(0.5, 1e-6));

    expect(q.at(0.0), closeTo(0.0, 1e-9));
    expect(q.at(1.5), closeTo(-1.5 / 6, 1e-3));
    expect(q.at(4.5), closeTo((6 - 4.5) / 6, 1e-3));
    expect(q.at(6.0), closeTo(0.0, 1e-9));
  });

  test('shear at a quarter point: min = -0.25, max = +0.75', () {
    const L = 6.0, c = 1.5;
    final set = influenceLines(_simple(L), sections: const [c]);
    final q = set.shears.single;
    expect(q.minValue, closeTo(-c / L, 1e-6));
    expect(q.maxValue, closeTo((L - c) / L, 1e-6));
  });

  test('reaction lines: R_A falls 1 to 0, R_B rises 0 to 1', () {
    const L = 6.0;
    final set = influenceLines(_simple(L), sections: const [3.0]);
    final ra = set.reactions[0], rb = set.reactions[1];
    expect(ra.at(0.0), closeTo(1.0, 1e-9));
    expect(ra.at(L), closeTo(0.0, 1e-9));
    expect(rb.at(0.0), closeTo(0.0, 1e-9));
    expect(rb.at(L), closeTo(1.0, 1e-9));
    expect(ra.at(L / 2), closeTo(0.5, 1e-9));
    expect(rb.at(L / 2), closeTo(0.5, 1e-9));
    for (final x in <double>[0.5, 1.0, 2.0, 4.0, 5.5]) {
      expect(ra.at(x) + rb.at(x), closeTo(1.0, 1e-9));
    }
  });

  test('moment influence at midspan peaks at L/4', () {
    const L = 6.0, c = 3.0;
    final set = influenceLines(_simple(L), sections: const [c]);
    final m = set.moments.single;
    expect(m.maxValue, closeTo(c * (L - c) / L, 1e-6));
    expect(m.minValue, closeTo(0.0, 1e-9));
    expect(m.xAtMaxValue, closeTo(c, 1e-9));
  });
}
