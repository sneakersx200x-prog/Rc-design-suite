// The engine against arithmetic done by hand, once, on two shapes simple enough
// that there is nothing to argue about: a simply supported span with two point
// loads, and the same span with a point moment.
//
// This exists because the screen printed numbers that were plausible and wrong:
// a 130 kN.m applied moment showed as an 82.9 rise in the bending diagram,
// because the diagram took one sample at the load's position and drew a slope
// across the jump the moment makes. A test that only asked "is there a diagram"
// would have passed. This one asks what the diagram is.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/analysis/line_solver.dart';

/// A simply supported span: pin at 0, roller at L, one member between them.
LineModel _span(double l) => LineModel(
  nodes: [
    const LineNode(x: 0, y: 0, support: SupportKind.pin),
    LineNode(x: l, y: 0, support: SupportKind.roller),
  ],
  members: const [LineMember(i: 0, j: 1)],
);

/// The diagram value at [x], read as the drawn polyline reads it: the last
/// point at or before x, so a position that carries two values answers with
/// the one drawn after the jump.
double _drawnAt(MemberDiagram d, double x) {
  var v = 0.0;
  for (final p in d.points) {
    if (p.atM <= x + 1e-12) v = p.value;
  }
  return v;
}

void main() {
  test('two point loads: reactions, shear and moment against the hand', () {
    // L = 6, P1 = 10 kN at 2 m, P2 = 20 kN at 4 m.
    //   R_A = (10 x 4 + 20 x 2) / 6 = 13.3333
    //   R_B = 30 - 13.3333 = 16.6667
    //   Q   = 13.3333 / 3.3333 / -16.6667
    //   M   = 0 / 26.6667 at 2 / 33.3333 at 4 / 0
    final model = _span(6).withLoads(const [
      PointLoad(member: 0, atM: 2, kN: 10),
      PointLoad(member: 0, atM: 4, kN: 20),
    ]);
    final s = solveLineModel(model);

    expect(s.reactions[0][1], closeTo(13.333333, 1e-6), reason: 'R_A');
    expect(s.reactions[1][1], closeTo(16.666667, 1e-6), reason: 'R_B');

    final q = s.shear[0], m = s.moment[0];
    expect(_drawnAt(q, 1), closeTo(13.333333, 1e-6), reason: 'Q at 1 m');
    expect(_drawnAt(q, 3), closeTo(3.333333, 1e-6), reason: 'Q at 3 m');
    expect(_drawnAt(q, 5), closeTo(-16.666667, 1e-6), reason: 'Q at 5 m');
    expect(_drawnAt(m, 2), closeTo(26.666667, 1e-6), reason: 'M at 2 m');
    expect(_drawnAt(m, 4), closeTo(33.333333, 1e-6), reason: 'M at 4 m');
    expect(_drawnAt(m, 6).abs(), lessThan(1e-6), reason: 'M at the roller');

    // Nothing axial is applied, so N is zero everywhere - and the engine says
    // zero, which is the answer the screen has to explain rather than draw as
    // five zeroes on an empty chart.
    for (final p in s.axial[0].points) {
      expect(p.value.abs(), lessThan(1e-9));
    }
  });

  test('a point moment jumps the diagram by its own value', () {
    // L = 6, M0 = 130 kN.m at 2.58 m.
    //   R_A = -M0 / L = -21.6667,  R_B = +21.6667
    //   M(2.58-) = -21.6667 x 2.58 = -55.9
    //   M(2.58+) = -55.9 + 130      = +74.1
    //   jump     = 130, exactly the applied moment
    const m0 = 130.0, a = 2.58, l = 6.0;
    final model = _span(l).withLoads(const [
      PointMoment(member: 0, atM: a, kNm: m0),
    ]);
    final s = solveLineModel(model);

    expect(s.reactions[0][1], closeTo(-m0 / l, 1e-6), reason: 'R_A');
    expect(s.reactions[1][1], closeTo(m0 / l, 1e-6), reason: 'R_B');

    final m = s.moment[0];
    // The two values at the load's own position, in the order drawn.
    final atLoad = m.points.where((p) => (p.atM - a).abs() < 1e-9).toList();
    expect(atLoad.length, 2, reason: 'the jump needs both limits at 2.58 m');
    expect(atLoad[0].value, closeTo(-m0 * a / l, 1e-6), reason: 'M left');
    expect(atLoad[1].value, closeTo(m0 * (1 - a / l), 1e-6), reason: 'M right');
    expect(
      atLoad[1].value - atLoad[0].value,
      closeTo(m0, 1e-6),
      reason: 'the step at an applied moment is the moment itself',
    );

    // Shear is the two reactions and nothing between them: a point moment does
    // not change the shear across its own position.
    final q = s.shear[0];
    expect(_drawnAt(q, 1), closeTo(-m0 / l, 1e-6));
    expect(_drawnAt(q, 5), closeTo(-m0 / l, 1e-6), reason: 'no step in Q');
    expect(q.maxValue.abs() - q.minValue.abs(), closeTo(0, 1e-6));
  });
}
