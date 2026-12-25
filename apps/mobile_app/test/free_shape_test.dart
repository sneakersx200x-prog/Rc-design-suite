// A drawn line, held to the same arithmetic as the ready shapes.
//
// The point of the draft is that the engine already solves an arbitrary model:
// what has to be proved is that the drawing produces that model, that a
// drawing with nothing to solve says so before the solver is asked, and that
// the numbers a drawn beam gives are the numbers a ready beam gives.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/analysis/free_shape.dart';
import 'package:astruct/analysis/line_shapes.dart';
import 'package:astruct/analysis/line_solver.dart';

void main() {
  test('a drawn simple span gives the ready shape\'s numbers', () {
    // The same 6 m span the ready shape builds, drawn by hand: a pin at 0, a
    // roller at 6, one member between them, 100 kN at midspan.
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1)
        .addLoad(const PointLoad(member: 0, atM: 3, kN: 100));

    expect(draft.refusal, isNull);
    final drawn = draft.toShape()!;
    final ready = buildShape(LineShapeKind.simple, spanM: 6);

    final a = solveLineModel(drawn.model);
    final b = solveLineModel(
      ready.model.withLoads(const [PointLoad(member: 0, atM: 3, kN: 100)]),
    );

    expect(a.at(0, 3).momentKNm, closeTo(150, 1e-6), reason: 'PL/4');
    expect(b.at(0, 3).momentKNm, closeTo(a.at(0, 3).momentKNm, 1e-9));
    expect(a.reactions[0][1], closeTo(50, 1e-6));
    expect(a.reactions[1][1], closeTo(50, 1e-6));
  });

  test('a drawn cantilever gives -PL at the root', () {
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.fixed)
        .addNode(4, 0)
        .connect(0, 1)
        .addLoad(const PointLoad(member: 0, atM: 4, kN: 10));
    final s = solveLineModel(draft.toShape()!.model);
    // A 10 kN load at the free end of a 4 m cantilever: -40 kN.m at the root.
    expect(s.at(0, 0).momentKNm, closeTo(-40, 1e-6));
  });

  test('a node that no member reaches is named, and nothing is solved', () {
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1)
        .addNode(3, 3);
    expect(draft.refusal, contains('node 3'));
    expect(draft.toShape(), isNull);
  });

  test('an empty drawing says what is missing instead of failing in the solver',
      () {
    expect(const LineDraft().refusal, contains('no nodes'));
    expect(const LineDraft().addNode(0, 0).refusal, contains('no members'));
  });

  test('a drawn frame with a free joint is refused by the engine, by name', () {
    // Two members meeting at a joint with nothing holding it: the stiffness
    // matrix has no answer, and the engine says which joint and which
    // direction rather than returning numbers.
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(0, 3)
        .addNode(3, 3)
        .connect(0, 1)
        .connect(1, 2)
        .addLoad(const PointLoad(member: 1, atM: 1.5, kN: 10));
    expect(draft.refusal, isNull);
    expect(
      () => solveLineModel(draft.toShape()!.model),
      throwsA(isA<UnstableStructure>()),
    );
  });

  test('a member drawn twice is one member', () {
    final draft = const LineDraft()
        .addNode(0, 0)
        .addNode(6, 0)
        .connect(0, 1)
        .connect(1, 0);
    expect(draft.members.length, 1);
  });

  test('moving a node changes the span the model reports', () {
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1);
    expect(draft.model.memberLength(0), closeTo(6, 1e-9));
    final moved = draft.moveNode(1, 4, 0);
    expect(moved.model.memberLength(0), closeTo(4, 1e-9));
    // And the support it carried stays with it.
    expect(moved.nodes[1].support, SupportKind.roller);
  });

  test('a drawing survives being written to the project and read back', () {
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.fixed)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1)
        .addLoad(
          const UniformLoad(member: 0, fromM: 0, toM: 6, kNPerM: 10),
        )
        .addLoad(
          const TriangularLoad(
            member: 0,
            fromM: 0,
            toM: 3,
            kNPerMStart: 0,
            kNPerMEnd: 6,
          ),
        );
    final back = LineDraft.fromJson(draft.toJson());
    expect(back.nodes.length, 2);
    expect(back.nodes[0].support, SupportKind.fixed);
    expect(back.nodes[1].support, SupportKind.roller);
    expect(back.members.length, 1);
    expect(back.loads.length, 2);
    expect(back.loads[0], isA<UniformLoad>());
    expect((back.loads[0] as UniformLoad).kNPerM, closeTo(10, 1e-9));
    expect(back.loads[1], isA<TriangularLoad>());
    expect((back.loads[1] as TriangularLoad).kNPerMEnd, closeTo(6, 1e-9));
    // And the same model comes out of it.
    expect(
      back.model.memberLength(0),
      closeTo(draft.model.memberLength(0), 1e-9),
    );
  });

  test('a stored value that is not a drawing reads as an empty one', () {
    expect(LineDraft.fromJson(null).isEmpty, isTrue);
    expect(LineDraft.fromJson({'nodes': 'nope'}).isEmpty, isTrue);
  });
}
