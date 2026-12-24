// The line solver against the app's own three-moment continuous-beam solution:
// two independent methods on the same beam. The three-moment equation is not a
// special case of the stiffness method and does not share its code, so a beam
// that agrees in both is right twice.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/analysis/line_shapes.dart';
import 'package:astruct/analysis/line_solver.dart';
import 'package:astruct/continuous_beam.dart' as cb;

void main() {
  test('three spans, point load in the first: support moments and reactions '
      'agree with the three-moment equation', () {
    const span = 6.0, p = 100.0;

    final mine = solveLineModel(LineModel(
      nodes: [
        const LineNode(x: 0, y: 0, support: SupportKind.pin),
        LineNode(x: span, y: 0, support: SupportKind.roller),
        LineNode(x: 2 * span, y: 0, support: SupportKind.roller),
        LineNode(x: 3 * span, y: 0, support: SupportKind.roller),
      ],
      members: const [
        LineMember(i: 0, j: 1),
        LineMember(i: 1, j: 2),
        LineMember(i: 2, j: 3),
      ],
      loads: const [PointLoad(member: 0, atM: 3, kN: p)],
    ));

    final theirs = cb.ContinuousBeam([
      const cb.BeamSpan(lengthM: span, wKnm: 0, pointLoads: [cb.PointLoad(atM: 3, kn: p)]),
      const cb.BeamSpan(lengthM: span, wKnm: 0),
      const cb.BeamSpan(lengthM: span, wKnm: 0),
    ]).solve();

    for (var s = 0; s <= 3; s++) {
      expect(mine.at(s == 0 ? 0 : s - 1, s == 0 ? 0 : span).momentKNm,
          closeTo(theirs.supportMoments[s], 1e-6),
          reason: 'support ${s + 1} moment');
      expect(mine.reactions[s][1], closeTo(theirs.reactions[s], 1e-6),
          reason: 'support ${s + 1} reaction');
    }
  });

  test('three spans, uniform load: the two methods agree at every support', () {
    const span = 5.0, w = 14.0;

    final mine = solveLineModel(LineModel(
      nodes: [
        const LineNode(x: 0, y: 0, support: SupportKind.pin),
        LineNode(x: span, y: 0, support: SupportKind.roller),
        LineNode(x: 2 * span, y: 0, support: SupportKind.roller),
        LineNode(x: 3 * span, y: 0, support: SupportKind.roller),
      ],
      members: const [
        LineMember(i: 0, j: 1),
        LineMember(i: 1, j: 2),
        LineMember(i: 2, j: 3),
      ],
      loads: const [
        UniformLoad(member: 0, fromM: 0, toM: span, kNPerM: w),
        UniformLoad(member: 1, fromM: 0, toM: span, kNPerM: w),
        UniformLoad(member: 2, fromM: 0, toM: span, kNPerM: w),
      ],
    ));

    final theirs = cb.ContinuousBeam([
      const cb.BeamSpan(lengthM: span, wKnm: w),
      const cb.BeamSpan(lengthM: span, wKnm: w),
      const cb.BeamSpan(lengthM: span, wKnm: w),
    ]).solve();

    for (var s = 0; s <= 3; s++) {
      final m = s == 0 ? mine.at(0, 0).momentKNm : mine.at(s - 1, span).momentKNm;
      expect(m, closeTo(theirs.supportMoments[s], 1e-6), reason: 'support ${s + 1}');
    }
  });

  test('the shear in an unloaded span of a continuous beam is constant, which '
      'is what the diagram has to draw', () {
    final shape = buildShape(LineShapeKind.continuous3, spanM: 6);
    final s = solveLineModel(shape.model.withLoads(const [PointLoad(member: 0, atM: 3, kN: 100)]));
    final v1 = s.at(1, 1.0).shearKN, v2 = s.at(1, 5.0).shearKN;
    expect(v2, closeTo(v1, 1e-9), reason: 'an unloaded span changed its shear along its length');
  });
}
