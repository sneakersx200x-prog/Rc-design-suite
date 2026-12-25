// The closed-form answers the screen checks itself against, computed from the
// inputs that are on the screen and not written beside them.
//
// Every case here is a standard result: the simple beam's P a b / L, the
// cantilever's P a, the fixed-ended beam's w L^2 / 12 and P L / 8, the classic
// coefficients of two and three equal spans under a full uniform load, and the
// three-moment equation for one point load in the first span of an equal-span
// continuous beam. The screen compares the engine with the case that matches
// what the user is looking at, and says by name when no closed form covers it.

import 'dart:math' as math;

import 'line_shapes.dart';
import 'line_solver.dart';

/// One line of the check: what the closed form gives, what the engine gave.
class CheckRow {
  const CheckRow(this.label, this.reference, this.engine);
  final String label;
  final double reference, engine;

  double get difference => (reference - engine).abs();
}

class ClosedFormCheck {
  const ClosedFormCheck({
    required this.caseKey,
    required this.rows,
    required this.expression,
  });
  final String caseKey;
  final List<CheckRow> rows;

  /// The formula in the app's own symbols, so the reader can see the shape of
  /// the answer and not only its numbers.
  final String expression;

  double get maxDifference =>
      rows.fold<double>(0, (a, r) => math.max(a, r.difference));
  bool get agrees => maxDifference < 1e-6;
}

/// The check for what is on the screen, or null when no closed form covers this
/// shape and this load: a null is said out loud on the screen, never filled with
/// a number from a different case.
ClosedFormCheck? closedFormCheck(
  LineShape shape,
  ShapeLoad load,
  LineSolution solved,
) {
  // A formula is written for one support arrangement. With the supports moved,
  // the engine's answer is for a different structure, and comparing it to the
  // formula would report a failure that belongs to the comparison, not to the
  // engine. No closed form is claimed here.
  if (shape.supportsChanged) return null;
  final l = shape.model.memberLength(shape.path.first);
  final isPoint = load.kind == LoadKind.point;
  final isUniform = load.kind == LoadKind.uniform;
  final p = load.kN;
  final a = load.atM.clamp(0.0, l);
  final b = l - a;
  // The continuous-beam coefficients below are for every span loaded, so the
  // check is only offered when the model actually has every span loaded.
  final allSpansLoaded = shape.path.every(
    (m) => solved.model.loads.any(
      (x) =>
          x is UniformLoad &&
          x.member == m &&
          x.fromM < 1e-9 &&
          (x.toM - shape.model.memberLength(m)).abs() < 1e-9,
    ),
  );

  switch (shape.kind) {
    case LineShapeKind.simple:
      if (isPoint) {
        return ClosedFormCheck(
          caseKey: 'Simple beam, point load',
          expression: 'M = P a b / L,  R = P b / L and P a / L',
          rows: [
            CheckRow(
              'M under the load',
              p * a * b / l,
              solved.at(0, a).momentKNm,
            ),
            CheckRow('Reaction A', p * b / l, solved.reactions[0][1]),
            CheckRow('Reaction B', p * a / l, solved.reactions[1][1]),
          ],
        );
      }
      if (isUniform) {
        return ClosedFormCheck(
          caseKey: 'Simple beam, uniform load',
          expression: 'M = w L² / 8,  R = w L / 2',
          rows: [
            CheckRow(
              'M at midspan',
              p * l * l / 8,
              solved.at(0, l / 2).momentKNm,
            ),
            CheckRow('Reaction A', p * l / 2, solved.reactions[0][1]),
            CheckRow('Reaction B', p * l / 2, solved.reactions[1][1]),
          ],
        );
      }
      return null;

    case LineShapeKind.cantilever:
      if (isPoint) {
        return ClosedFormCheck(
          caseKey: 'Cantilever, point load',
          expression: 'M = -P a at the root,  R = P',
          rows: [
            CheckRow('M at the root', -p * a, solved.at(0, 0).momentKNm),
            CheckRow('Reaction', p, solved.reactions[0][1]),
          ],
        );
      }
      if (isUniform) {
        return ClosedFormCheck(
          caseKey: 'Cantilever, uniform load',
          expression: 'M = -w L² / 2 at the root,  R = w L',
          rows: [
            CheckRow(
              'M at the root',
              -p * l * l / 2,
              solved.at(0, 0).momentKNm,
            ),
            CheckRow('Reaction', p * l, solved.reactions[0][1]),
          ],
        );
      }
      return null;

    case LineShapeKind.fixedFixed:
      if (isPoint && (a - l / 2).abs() < 1e-9) {
        return ClosedFormCheck(
          caseKey: 'Fixed-ended beam, point load at midspan',
          expression: 'M = -P L / 8 at each end,  P L / 8 at midspan',
          rows: [
            CheckRow(
              'M at the left end',
              -p * l / 8,
              solved.at(0, 0).momentKNm,
            ),
            CheckRow(
              'M at the right end',
              -p * l / 8,
              solved.at(0, l).momentKNm,
            ),
            CheckRow('M at midspan', p * l / 8, solved.at(0, l / 2).momentKNm),
          ],
        );
      }
      if (isUniform) {
        return ClosedFormCheck(
          caseKey: 'Fixed-ended beam, uniform load',
          expression: 'M = -w L² / 12 at each end,  w L² / 24 at midspan',
          rows: [
            CheckRow(
              'M at the left end',
              -p * l * l / 12,
              solved.at(0, 0).momentKNm,
            ),
            CheckRow(
              'M at the right end',
              -p * l * l / 12,
              solved.at(0, l).momentKNm,
            ),
            CheckRow(
              'M at midspan',
              p * l * l / 24,
              solved.at(0, l / 2).momentKNm,
            ),
          ],
        );
      }
      return null;

    case LineShapeKind.continuous2:
      if (isPoint) {
        // Three-moment on two equal spans with the load in the first:
        // 4 L M_B = -6 I / L, with I = INT M0(x) x dx over the loaded span.
        final i = _integral(l, a, p);
        final mb = -6 * i / (4 * l * l);
        return ClosedFormCheck(
          caseKey: 'Two equal spans, point load in the first',
          expression: 'three-moment: 4 L M_B = -6 I / L',
          rows: [
            CheckRow('M at the middle support', mb, solved.at(0, l).momentKNm),
            CheckRow('Reaction A', p * b / l + mb / l, solved.reactions[0][1]),
            CheckRow(
              'Reaction B',
              p * a / l - 2 * mb / l,
              solved.reactions[1][1],
            ),
            CheckRow('Reaction C', mb / l, solved.reactions[2][1]),
          ],
        );
      }
      if (isUniform && allSpansLoaded) {
        return ClosedFormCheck(
          caseKey: 'Two equal spans, uniform load on both',
          expression: 'M_B = -w L² / 8,  R = 3wL/8, 10wL/8, 3wL/8',
          rows: [
            CheckRow(
              'M at the middle support',
              -p * l * l / 8,
              solved.at(0, l).momentKNm,
            ),
            CheckRow('Reaction A', 3 * p * l / 8, solved.reactions[0][1]),
            CheckRow('Reaction B', 10 * p * l / 8, solved.reactions[1][1]),
            CheckRow('Reaction C', 3 * p * l / 8, solved.reactions[2][1]),
          ],
        );
      }
      return null;

    case LineShapeKind.continuous3:
      if (isPoint) {
        // The same three-moment equation, with the second span unloaded, so
        // L M_B + 4 L M_C = 0 and M_C = -M_B / 4.
        final i = _integral(l, a, p);
        final mb = -6 * i / (3.75 * l * l);
        final mc = -mb / 4;
        return ClosedFormCheck(
          caseKey: 'Three equal spans, point load in the first',
          expression:
              'three-moment: 4L M_B + L M_C = -6 I / L,  L M_B + 4L M_C = 0',
          rows: [
            CheckRow('M at the second support', mb, solved.at(0, l).momentKNm),
            CheckRow('M at the third support', mc, solved.at(1, l).momentKNm),
            CheckRow('Reaction A', p * b / l + mb / l, solved.reactions[0][1]),
            CheckRow(
              'Reaction B',
              (mc - mb) / l + p * a / l - mb / l,
              solved.reactions[1][1],
            ),
            CheckRow(
              'Reaction C',
              (0 - mc) / l - (mc - mb) / l,
              solved.reactions[2][1],
            ),
            CheckRow('Reaction D', -(0 - mc) / l, solved.reactions[3][1]),
          ],
        );
      }
      if (isUniform && allSpansLoaded) {
        return ClosedFormCheck(
          caseKey: 'Three equal spans, uniform load on all',
          expression: 'M_B = M_C = -w L² / 10,  R = 0.4, 1.1, 1.1, 0.4 wL',
          rows: [
            CheckRow(
              'M at the second support',
              -p * l * l / 10,
              solved.at(0, l).momentKNm,
            ),
            CheckRow(
              'M at the third support',
              -p * l * l / 10,
              solved.at(1, l).momentKNm,
            ),
            CheckRow('Reaction A', 0.4 * p * l, solved.reactions[0][1]),
            CheckRow('Reaction B', 1.1 * p * l, solved.reactions[1][1]),
            CheckRow('Reaction C', 1.1 * p * l, solved.reactions[2][1]),
            CheckRow('Reaction D', 0.4 * p * l, solved.reactions[3][1]),
          ],
        );
      }
      return null;

    case LineShapeKind.overhang:
    case LineShapeKind.propped:
    case LineShapeKind.truss:
      return null;
  }
}

/// INT M0(x) x dx over one span of length L with a point load P at a from its
/// left end, in closed form: the term the three-moment equation needs.
double _integral(double l, double a, double p) {
  final b = l - a;
  final left = p * b * a * a * a / (3 * l);
  final right =
      p * a / l * (l * (l * l - a * a) / 2 - (l * l * l - a * a * a) / 3);
  return left + right;
}
