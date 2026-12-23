// The four load buttons have to produce four real loads.
//
// They indexed LoadKind.values directly, so the third button built a couple
// where it said triangle, and the fourth one threw: an engineer tapping "عزم"
// got a red screen instead of a moment. The buttons now map one for one onto
// four shapes, and a triangle is a distributed load that falls to zero.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/beam_model.dart';
import 'package:astruct/influence/beam_solver.dart';

BeamModel _beam(BeamLoad load) => BeamModel(
  spans: const [6.0],
  supports: const [SupportKind.pin, SupportKind.roller],
  loads: [load],
);

void main() {
  test('a triangle reacts like half the rectangle it sits in', () {
    // 5 kN/m falling to zero over 2 m: W = 5 x 2 / 2 = 5 kN at 1/3 of the
    // length from the tall end.
    const a = 1.5, b = 3.5, w = 5.0;
    final s = solveBeam(_beam(const BeamLoad.distributed(a, b, w, 0)));
    final W = w * (b - a) / 2;
    final cg = a + (b - a) / 3;
    expect(s.reactions[0] + s.reactions[1], closeTo(W, 1e-9));
    expect(s.reactions[0], closeTo(W * (6 - cg) / 6, 1e-9));
    expect(s.reactions[1], closeTo(W * cg / 6, 1e-9));
  });

  test('a couple builds, and its reactions are equal and opposite', () {
    final s = solveBeam(_beam(const BeamLoad.couple(3.0, 9.0)));
    expect(s.ok, isTrue);
    expect(s.reactions[0], closeTo(-s.reactions[1], 1e-9));
    // a clockwise couple on a simple span: R_A up, R_B down, each M / L
    expect(s.reactions[0].abs(), closeTo(9.0 / 6.0, 1e-9));
  });

  test('every shape the buttons offer makes a solvable beam', () {
    final loads = <String, BeamLoad>{
      'point': const BeamLoad.point(2.5, 10),
      'uniform': const BeamLoad.uniform(1.5, 3.5, 5),
      'triangle': const BeamLoad.distributed(1.5, 3.5, 5, 0),
      'couple': const BeamLoad.couple(3.0, 9.0),
    };
    for (final e in loads.entries) {
      final s = solveBeam(_beam(e.value));
      expect(s.ok, isTrue, reason: '${e.key}: ${s.error ?? ''}');
      expect(s.diagram(perSpan: 40).stations, isNotEmpty, reason: e.key);
    }
  });
}
