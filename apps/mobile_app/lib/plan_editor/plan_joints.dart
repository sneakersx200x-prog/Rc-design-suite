// Where two walls meet: the joint, drawn as one body.
//
// A wall is drawn as a box the thickness of the wall, along the line the user
// drew. Two of those boxes meeting at a corner overlap in a square, and the
// outline of the corner is then four lines crossing inside concrete that is
// poured as one piece. On the screen it reads as two sticks; on a DXF a fixer
// reads a line through the corner and has to decide which of the two walls it
// belongs to.
//
// The drawing's answer is a trim: each wall stops at the face of the one it
// runs into. At a corner, where both walls end at the same point, each reaches
// the far face of the other, so the corner closes. At a T, where a wall ends on
// the body of another, it stops at the near face and the through wall runs on.
//
// The centre line never moves. The length a wall is given, the dimension it
// carries, the storey it stands on and the axis it sits on are all the line the
// user drew; only the drawn outline is trimmed.

import 'dart:ui' show Offset;

import 'plan_doc.dart';

/// The two ends of a wall's drawn outline, after the joints at each end.
typedef WallExtent = ({Offset a, Offset b});

/// How close to one the cosine of two directions has to be before the walls
/// are treated as meeting straight: a hair under one, so a wall drawn a
/// fraction of a degree off still mitres instead of leaving a wedge.
const double kParallelCosine = 0.999;

class PlanJoints {
  const PlanJoints._();

  /// How close two points have to be to be the same point, in metres. A wall
  /// drawn to the grid lands on the same point exactly, so this is the width of
  /// a rounding error and not a tolerance a user can see.
  static const double _samePointM = 1e-3;

  /// The outline of [w] with its ends trimmed at the walls it meets.
  ///
  /// Returns the wall's own ends when it meets nothing, so a wall drawn on its
  /// own is drawn exactly as it was drawn.
  static WallExtent of(PlanDoc doc, PlanRun w) {
    final a = _end(doc, w, atStart: true) ?? w.a;
    final b = _end(doc, w, atStart: false) ?? w.b;
    return (a: a, b: b);
  }

  /// One end of [w] after its joints, or null when it meets nothing.
  static Offset? _end(PlanDoc doc, PlanRun w, {required bool atStart}) {
    final p = atStart ? w.a : w.b;
    final d = w.b - w.a;
    final len = d.distance;
    if (len < 1e-9) return null;
    final dir = d / len;
    var out = p;

    for (final n in doc.runs) {
      if (n.id == w.id || n.layer != w.layer) continue;
      if ((n.a - n.b).distance < 1e-9) continue;
      if (!_touches(n, p)) continue;
      // The wall it meets runs the other way, so the joint is measured along
      // this wall's own direction.
      final nd = n.b - n.a;
      final nlen = nd.distance;
      if (nlen < 1e-9) continue;
      final ndir = nd / nlen;
      final parallel =
          (dir.dx * ndir.dx + dir.dy * ndir.dy).abs() > kParallelCosine;
      if (parallel) continue;

      final endsHere =
          (n.a - p).distance <= _samePointM ||
          (n.b - p).distance <= _samePointM;
      // A corner: both walls end at the same point, so this one reaches the far
      // face of the other. A T: the other wall runs on past the joint, and this
      // one stops at its near face.
      final shift = endsHere ? n.thicknessM / 2 : -n.thicknessM / 2;
      // Extending a start end moves it back along its own direction, and
      // extending an end end moves it on: the shift is along the wall's body
      // and away from it, never into the middle of the wall.
      final sign = atStart ? -1.0 : 1.0;
      final candidate = p + dir * (shift * sign);
      // Two neighbours at one end pull the same way; the furthest wins, which
      // is the face of the thickest wall met there.
      final moved = (candidate - p).distance;
      final already = (out - p).distance;
      if (moved > already) out = candidate;
    }
    return out == p ? null : out;
  }

  /// Whether [p] is on [n] at all: on its line and within its length, give or
  /// take a face. A wall that ends a quarter of a metre short of another is not
  /// joined to it, and drawing it as if it were would be a lie about the
  /// drawing.
  static bool _touches(PlanRun n, Offset p) {
    final d = n.b - n.a;
    final len = d.distance;
    if (len < 1e-9) return false;
    final dir = d / len;
    final rel = p - n.a;
    final along = rel.dx * dir.dx + rel.dy * dir.dy;
    final across = (rel.dx * -dir.dy + rel.dy * dir.dx).abs();
    final slack = n.thicknessM / 2 + _samePointM;
    return along >= -slack && along <= len + slack && across <= _samePointM;
  }
}
