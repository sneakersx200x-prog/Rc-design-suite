// The envelope against mechanics, not against the engine's own output.
//
// A simply supported span under a uniform load w over L has its largest sagging
// moment at midspan, wL^2/8, and nothing anywhere else in the envelope exceeds
// it. That number is in every textbook; if the envelope does not produce it,
// the envelope is wrong whatever it does produce.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/analysis/line_envelope.dart';
import 'package:astruct/analysis/line_shapes.dart';
import 'package:astruct/analysis/line_solver.dart';

void main() {
  test('a simply supported span under w has wL^2/8 at midspan', () {
    const l = 6.0, w = 10.0;
    final shape = buildShape(LineShapeKind.simple, spanM: l);
    final env = envelopeOf(
      shape,
      const ShapeLoad(kind: LoadKind.uniform, kN: w, atM: 3),
    );

    final member = env.of(shape.path.first)!;
    // wL^2/8 = 10 x 36 / 8 = 45 kN.m
    expect(member.maxM, closeTo(w * l * l / 8, 1e-6));
    // The simple span carries no hogging under any pattern of one load.
    expect(member.minM, closeTo(0, 1e-6));
    // Reactions wL/2 = 30 kN, so the shear envelope is +-30.
    expect(member.maxQ, closeTo(w * l / 2, 1e-6));
    expect(member.minQ, closeTo(-w * l / 2, 1e-6));
    // And the envelope reaches its peak at midspan, not beside it.
    final peak = member.points.reduce((a, b) => a.maxM >= b.maxM ? a : b);
    expect(peak.atM, closeTo(l / 2, 1e-6));
  });

  test('a moving point load P: the moment envelope is PL/4 at midspan', () {
    const l = 6.0, p = 100.0;
    final shape = buildShape(LineShapeKind.simple, spanM: l);
    final env = envelopeOf(
      shape,
      const ShapeLoad(kind: LoadKind.point, kN: p, atM: 3),
    );
    final member = env.of(shape.path.first)!;
    // A sample lands exactly at midspan, so PL/4 is reached, not approached.
    expect(member.maxM, closeTo(p * l / 4, 1e-3));
    // The shear extreme is P at the support, which is a limit: the load is
    // walked in 24 steps, so the envelope comes within one step of it and the
    // test says so rather than pretending the limit was sampled.
    expect(member.maxQ, greaterThan(0.95 * p));
    expect(member.maxQ, lessThanOrEqualTo(p + 1e-9));
  });

  test('a two span beam: the alternating pattern gives more hogging than one '
      'case', () {
    final shape = buildShape(LineShapeKind.continuous2, spanM: 6);
    final env = envelopeOf(
      shape,
      const ShapeLoad(kind: LoadKind.uniform, kN: 10, atM: 3),
    );
    // Both spans loaded: the middle support sees wL^2/8 = 45.
    final both = solveLineModel(
      shape.model.withLoads([
        for (final m in shape.path)
          UniformLoad(
            member: m,
            fromM: 0,
            toM: shape.model.memberLength(m),
            kNPerM: 10,
          ),
      ]),
    );
    final atSupport = both
        .at(shape.path.first, shape.model.memberLength(shape.path.first))
        .momentKNm;
    expect(atSupport, closeTo(-45, 0.5));
    // The envelope cannot be smaller than the case it contains.
    final envM = env.of(shape.path.first)!.minM;
    expect(envM, lessThanOrEqualTo(atSupport + 1e-6));
  });
}
