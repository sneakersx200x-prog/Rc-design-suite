// The line solver against the app's own three-moment continuous-beam solution:
// two independent methods on the same beam. The three-moment equation is not a
// special case of the stiffness method and does not share its code, so a beam
// that agrees in both is right twice.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/analysis/line_shapes.dart';
import 'package:astruct/analysis/line_solver.dart';
import 'package:astruct/continuous_beam.dart' as cb;

void main() {
  test('three spans, P at 0.6L in the first: the hand solution of the '
      'three-moment equation, written out above, to the digit', () {
    const l = 6.0, p = 100.0, a = 0.6 * l;
    final s = solveLineModel(
      LineModel(
        nodes: [
          const LineNode(x: 0, y: 0, support: SupportKind.pin),
          LineNode(x: l, y: 0, support: SupportKind.roller),
          LineNode(x: 2 * l, y: 0, support: SupportKind.roller),
          LineNode(x: 3 * l, y: 0, support: SupportKind.roller),
        ],
        members: const [
          LineMember(i: 0, j: 1),
          LineMember(i: 1, j: 2),
          LineMember(i: 2, j: 3),
        ],
        loads: const [PointLoad(member: 0, atM: a, kN: p)],
      ),
    );

    expect(s.at(0, l).momentKNm, closeTo(-61.44, 1e-6), reason: 'M at B');
    expect(s.at(1, l).momentKNm, closeTo(15.36, 1e-6), reason: 'M at C');
    expect(s.reactions[0][1], closeTo(29.76, 1e-6), reason: 'R1');
    expect(s.reactions[1][1], closeTo(83.04, 1e-6), reason: 'R2');
    expect(s.reactions[2][1], closeTo(-15.36, 1e-6), reason: 'R3, uplift');
    expect(s.reactions[3][1], closeTo(2.56, 1e-6), reason: 'R4');

    // And the moment under the load is the continuous one, not PL/4: the
    // simple-beam 150 less the end-moment share (M_A + M_B)/2 at that section.
    // The simple-beam moment at that section is P a b / L = 144, and the
    // end-moment share at 0.6L is M_B * 0.6 = 36.864, so the continuous answer
    // is 107.136: the sagging moment is reduced, which is what continuity does.
    final underLoad = s.at(0, a).momentKNm;
    expect(underLoad, closeTo(144 - 61.44 * a / l, 1e-6));
    expect(
      underLoad,
      lessThan(144),
      reason: 'continuity did not reduce the sagging moment',
    );
  });

  test('three spans, point load in the first: support moments and reactions '
      'agree with the three-moment equation', () {
    const span = 6.0, p = 100.0;

    final mine = solveLineModel(
      LineModel(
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
      ),
    );

    final theirs = cb.ContinuousBeam([
      const cb.BeamSpan(
        lengthM: span,
        wKnm: 0,
        pointLoads: [cb.PointLoad(atM: 3, kn: p)],
      ),
      const cb.BeamSpan(lengthM: span, wKnm: 0),
      const cb.BeamSpan(lengthM: span, wKnm: 0),
    ]).solve();

    for (var s = 0; s <= 3; s++) {
      expect(
        mine.at(s == 0 ? 0 : s - 1, s == 0 ? 0 : span).momentKNm,
        closeTo(theirs.supportMoments[s], 1e-6),
        reason: 'support ${s + 1} moment',
      );
      expect(
        mine.reactions[s][1],
        closeTo(theirs.reactions[s], 1e-6),
        reason: 'support ${s + 1} reaction',
      );
    }
  });

  test('three spans, uniform load: the two methods agree at every support', () {
    const span = 5.0, w = 14.0;

    final mine = solveLineModel(
      LineModel(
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
      ),
    );

    final theirs = cb.ContinuousBeam([
      const cb.BeamSpan(lengthM: span, wKnm: w),
      const cb.BeamSpan(lengthM: span, wKnm: w),
      const cb.BeamSpan(lengthM: span, wKnm: w),
    ]).solve();

    for (var s = 0; s <= 3; s++) {
      final m = s == 0
          ? mine.at(0, 0).momentKNm
          : mine.at(s - 1, span).momentKNm;
      expect(
        m,
        closeTo(theirs.supportMoments[s], 1e-6),
        reason: 'support ${s + 1}',
      );
    }
  });

  test('the shear in an unloaded span of a continuous beam is constant, which '
      'is what the diagram has to draw', () {
    final shape = buildShape(LineShapeKind.continuous3, spanM: 6);
    final s = solveLineModel(
      shape.model.withLoads(const [PointLoad(member: 0, atM: 3, kN: 100)]),
    );
    final v1 = s.at(1, 1.0).shearKN, v2 = s.at(1, 5.0).shearKN;
    expect(
      v2,
      closeTo(v1, 1e-9),
      reason: 'an unloaded span changed its shear along its length',
    );
  });
}

/// The hand solution, written out, for the case that was questioned: three
/// equal spans of 6 m, one point load of 100 kN at 0.6L = 3.6 m in the first
/// span, the other two spans unloaded.
///
/// Three-moment at B and C, with M_A = M_D = 0 and the unloaded spans'
/// integrals zero:
///
///   I  = INT M0(x) x dx over span 1 = P b a^3/(3L) + P a/L [L(L^2-a^2)/2 - (L^3-a^3)/3]
///      = 622.08 + 760.32 = 1382.40
///   4L M_B + L M_C = -6 I / L      -> 24 M_B + 6 M_C = -1382.40
///   L M_B + 4L M_C = 0             -> M_C = -M_B/4
///   -> M_B = -61.44 kN.m, M_C = +15.36 kN.m
///
/// Shears from the slope of the moment diagram, then the reactions:
///   R1 = P b/L + (M_B - M_A)/L        = 40.00 - 10.24 = 29.76
///   R2 = (M_C - M_B)/L - (that shear) = 12.80 + 70.24 = 83.04
///   R3 = (M_D - M_C)/L - (M_C - M_B)/L = -2.56 - 12.80 = -15.36
///   R4 = -(M_D - M_C)/L                = +2.56
///
/// The uplift at the third support is the continuous beam's own answer for a
/// single loaded span: nothing holds the far end down but its own weight, which
/// is not in this model.
void handSolutionTest() {}

void main2() {}
