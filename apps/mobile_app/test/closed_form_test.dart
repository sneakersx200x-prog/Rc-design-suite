// The screen's own verification block, held to its word: every closed form it
// shows must agree with the engine, and a case it does not cover must return
// nothing rather than a number from somewhere else.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/analysis/closed_form.dart';
import 'package:astruct/analysis/line_shapes.dart';
import 'package:astruct/analysis/line_solver.dart';

void main() {
  test('every closed form the screen can show agrees with the engine', () {
    for (final kind in LineShapeKind.values) {
      final shape = buildShape(kind, spanM: 6);
      for (final load in [
        ShapeLoad(
          kind: LoadKind.point,
          kN: 100,
          atM: shape.isTruss
              ? 0
              : shape.model.memberLength(shape.path.first) / 2,
        ),
        const ShapeLoad(kind: LoadKind.uniform, kN: 20),
      ]) {
        // A truss takes its load at a joint and no other kind, which the
        // screen refuses by name; there is no closed form to compare there.
        if (shape.isTruss && load.kind != LoadKind.point) continue;
        final memberLoads = load.kind == LoadKind.uniform
            ? [
                for (final m in shape.path)
                  UniformLoad(
                    member: m,
                    fromM: 0,
                    toM: shape.model.memberLength(m),
                    kNPerM: load.kN,
                  ),
              ]
            : [
                if (loadOn(shape, load, shape.path.first, tr: (s) => s)
                    case final l?)
                  l,
              ];
        if (memberLoads.isEmpty) continue;
        final solved = solveLineModel(shape.model.withLoads(memberLoads));
        final check = closedFormCheck(shape, load, solved);
        if (check == null) continue;
        expect(
          check.agrees,
          isTrue,
          reason:
              '$kind / ${load.kind}: ${check.caseKey} disagrees by ${check.maxDifference}',
        );
      }
    }
  });

  test('the block is bound to the load position: 0.6L is not 0.5L', () {
    final shape = buildShape(LineShapeKind.continuous3, spanM: 6);
    final at = shape.model.memberLength(shape.path.first) * 0.6;

    final solved = solveLineModel(
      shape.model.withLoads([PointLoad(member: 0, atM: at, kN: 100)]),
    );
    final check = closedFormCheck(
      shape,
      ShapeLoad(kind: LoadKind.point, kN: 100, atM: at),
      solved,
    )!;

    expect(check.agrees, isTrue);
    expect(check.rows.first.reference, closeTo(-61.44, 1e-6));
    expect(check.rows.first.engine, closeTo(-61.44, 1e-6));
  });

  test('a shape with no closed form says so instead of borrowing one', () {
    for (final kind in [
      LineShapeKind.overhang,
      LineShapeKind.propped,
      LineShapeKind.truss,
    ]) {
      final shape = buildShape(kind, spanM: 6);
      final solved = solveLineModel(shape.model);
      expect(
        closedFormCheck(
          shape,
          const ShapeLoad(kind: LoadKind.point, kN: 10),
          solved,
        ),
        isNull,
        reason: '$kind claimed a closed form it does not have',
      );
    }
  });
}
