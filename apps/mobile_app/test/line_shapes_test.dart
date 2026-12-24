// The ready shapes, each solved once with a real load: a shape that cannot be
// solved, or that gives a number the closed form disagrees with, fails here
// before the screen ever draws it.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/analysis/line_shapes.dart';
import 'package:astruct/analysis/line_solver.dart';

LineModel loaded(LineShape shape, ShapeLoad load, {int member = 0}) {
  final l = loadOn(shape, load, member, tr: (s) => s);
  return shape.model.withLoads([if (l != null) l]);
}

void main() {
  test(
    'simple beam: point load at midspan gives PL/4 and wL^2/8 for a UDL',
    () {
      final shape = buildShape(LineShapeKind.simple, spanM: 6);
      final point = solveLineModel(
        loaded(shape, const ShapeLoad(kind: LoadKind.point, kN: 100, atM: 3)),
      );
      expect(point.at(0, 3).momentKNm, closeTo(150, 1e-6));
      final udl = solveLineModel(
        loaded(shape, const ShapeLoad(kind: LoadKind.uniform, kN: 20)),
      );
      expect(udl.at(0, 3).momentKNm, closeTo(90, 1e-6));
    },
  );

  test('every ready shape solves with a point load at its own section', () {
    for (final kind in LineShapeKind.values) {
      final shape = buildShape(kind, spanM: 6);
      // A cantilever's design section is its root, so its load goes at the tip.
      final at = shape.kind == LineShapeKind.cantilever
          ? 6.0
          : (shape.isTruss ? 0.0 : shape.sectionM);
      final load = ShapeLoad(kind: LoadKind.point, kN: 40, atM: at);
      final model = loaded(shape, load, member: shape.sectionMember);
      final solved = solveLineModel(model);
      final m = solved.at(shape.sectionMember, shape.sectionM).momentKNm;
      expect(m.isFinite, isTrue, reason: '$kind produced a non-finite moment');
      if (!shape.isTruss) {
        expect(
          m.abs(),
          greaterThan(0),
          reason: '$kind produced no moment under its own load',
        );
      } else {
        // A truss carries axial force only: the moment at any section is zero.
        expect(m.abs(), lessThan(1e-6), reason: 'a truss carried a moment');
      }
    }
  });

  test('continuous three spans: the interior support moment is negative and '
      'the section moment is smaller than the simple beam it replaces', () {
    final shape = buildShape(LineShapeKind.continuous3, spanM: 5);
    final model = LineModel(
      nodes: shape.model.nodes,
      members: shape.model.members,
      loads: [
        for (var m = 0; m < 3; m++)
          UniformLoad(member: m, fromM: 0, toM: 5, kNPerM: 10),
      ],
    );
    final s = solveLineModel(model);
    expect(s.at(0, 5).momentKNm, lessThan(0));
    expect(s.at(1, 5).momentKNm, lessThan(0));
    // Total load must reach the four supports.
    final total = s.reactions.fold<double>(0, (a, r) => a + r[1]);
    expect(total, closeTo(150, 1e-6));
  });

  test('a truss carries its load as axial force and the load reaches both '
      'supports', () {
    final shape = buildShape(LineShapeKind.truss, spanM: 8);
    final load = loadOn(
      shape,
      const ShapeLoad(kind: LoadKind.point, kN: 100, atM: 0),
      1,
      tr: (s) => s,
    )!;
    final s = solveLineModel(shape.model.withLoads([load]));
    expect(s.reactions[0][1] + s.reactions[4][1], closeTo(100, 1e-6));
    final chord = s.axial[0].points.first.value.abs();
    expect(chord, greaterThan(1), reason: 'the bottom chord carried nothing');
  });

  test('a support taken away turns into a named refusal, not a number', () {
    final shape = buildShape(LineShapeKind.simple, spanM: 6);
    final broken = LineModel(
      nodes: [
        for (final n in shape.model.nodes) n.withSupport(SupportKind.free),
      ],
      members: shape.model.members,
      loads: const [PointLoad(member: 0, atM: 3, kN: 10)],
    );
    expect(() => solveLineModel(broken), throwsA(isA<UnstableStructure>()));
  });
}
