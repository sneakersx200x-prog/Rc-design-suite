// The closed torsion stirrup as geometry, not as a sentence.
//
// A torsion stirrup is not the shear stirrup with a longer note: it has to be
// one closed loop around the longitudinal bars, with both ends turned into the
// core at 135 degrees. The painter draws what this file returns, and the test
// checks the shape itself: the loop closes, the hooks are 135 degrees, the
// tails go into the core, and every longitudinal bar sits inside the loop.
//
// Section coordinates: x across the width, y down the depth, origin at the
// top-left corner of the concrete, millimetres. No Flutter types here, so the
// shape can be checked without a screen.

import 'dart:math' as math;

class Pt {
  const Pt(this.x, this.y);
  final double x, y;
  Pt operator +(Pt o) => Pt(x + o.x, y + o.y);
  Pt operator *(double k) => Pt(x * k, y * k);
  Pt operator -(Pt o) => Pt(x - o.x, y - o.y);
  double distanceTo(Pt o) =>
      math.sqrt((x - o.x) * (x - o.x) + (y - o.y) * (y - o.y));
  @override
  String toString() => '(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)})';
}

/// One straight piece of the drawn bar.
class StirrupSegment {
  const StirrupSegment(this.from, this.to, {this.isHook = false});
  final Pt from, to;
  final bool isHook;
  double get length => from.distanceTo(to);
  double get angleDeg =>
      math.atan2(to.y - from.y, to.x - from.x) * 180 / math.pi;
}

/// A closed stirrup: the loop, and the two hook tails that close it.
class ClosedStirrup {
  const ClosedStirrup({
    required this.loop,
    required this.tails,
    required this.hookCorners,
    required this.hookAngleDeg,
    required this.hookLengthMm,
    required this.barMm,
    required this.stirrupMm,
  });

  /// The four corners of the loop, in order, going clockwise on screen. The
  /// loop is closed by the edge from the last corner back to the first.
  final List<Pt> loop;

  /// The two hook tails: the end of the bar and the start of it. Each is the
  /// far end of one tail, and each turns at its own corner: the start at the
  /// top-left corner, the end at the bottom-right one, so the two ends close
  /// the loop on different corner bars instead of on top of each other.
  final List<Pt> tails;

  /// The loop corner each tail turns at, in the same order as [tails].
  final List<int> hookCorners;

  final double hookAngleDeg;
  final double hookLengthMm;

  /// The diameter of the longitudinal bar the stirrup has to surround.
  final double barMm;

  /// The stirrup's own diameter.
  final double stirrupMm;

  List<StirrupSegment> get segments {
    final out = <StirrupSegment>[];
    for (var i = 0; i < loop.length; i++) {
      out.add(StirrupSegment(loop[i], loop[(i + 1) % loop.length]));
    }
    return out;
  }

  /// The two hook tails, each drawn from the corner it turns at.
  List<StirrupSegment> get hookSegments => [
    for (var i = 0; i < tails.length; i++)
      StirrupSegment(loop[hookCorners[i]], tails[i], isHook: true),
  ];

  /// The leg each tail turns away from: the leg the bar arrives on.
  StirrupSegment arrivalLeg(int i) {
    final corner = hookCorners[i];
    return StirrupSegment(loop[(corner + 3) % loop.length], loop[corner]);
  }

  /// The loop is closed when it has four distinct corners, every edge is
  /// axis-aligned, and the ring returns to where it started: the edge from the
  /// last corner back to the first is a real edge of the section.
  bool get isClosedLoop {
    if (loop.length != 4) return false;
    for (var i = 0; i < loop.length; i++) {
      final a = loop[i], b = loop[(i + 1) % loop.length];
      final horizontal = (a.y - b.y).abs() < 1e-9;
      final vertical = (a.x - b.x).abs() < 1e-9;
      if (!horizontal && !vertical) return false;
      if (a.distanceTo(b) < 1e-9) return false;
    }
    // Opposite corners share the ring's centre: that is what "closed" means
    // for a rectangle, and it fails for three sides drawn as a path.
    final cx = (loop[0].x + loop[2].x) / 2, cy = (loop[1].y + loop[3].y) / 2;
    return (loop[0].x - loop[2].x).abs() > 1e-9 &&
        (loop[1].y - loop[3].y).abs() > 1e-9 &&
        (cx - (loop[1].x + loop[3].x) / 2).abs() < 1e-9 &&
        (cy - (loop[0].y + loop[2].y) / 2).abs() < 1e-9;
  }

  bool contains(Pt p) {
    var inside = false;
    for (var i = 0, j = loop.length - 1; i < loop.length; j = i++) {
      final xi = loop[i].x, yi = loop[i].y, xj = loop[j].x, yj = loop[j].y;
      final intersects =
          ((yi > p.y) != (yj > p.y)) &&
          (p.x < (xj - xi) * (p.y - yi) / (yj - yi) + xi);
      if (intersects) inside = !inside;
    }
    return inside;
  }

  /// The shortest distance from a point to any edge of the loop.
  double distanceToLoop(Pt p) {
    var best = double.infinity;
    for (final s in segments) {
      best = math.min(best, _distanceToSegment(p, s.from, s.to));
    }
    return best;
  }

  static double _distanceToSegment(Pt p, Pt a, Pt b) {
    final dx = b.x - a.x, dy = b.y - a.y;
    final len2 = dx * dx + dy * dy;
    if (len2 < 1e-12) return p.distanceTo(a);
    var t = ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2;
    t = t.clamp(0.0, 1.0);
    return p.distanceTo(Pt(a.x + t * dx, a.y + t * dy));
  }
}

/// Builds the closed torsion stirrup for a section.
///
/// The hook is 135 degrees: the tail leaves the corner at 135 degrees to the
/// leg it came from, turning into the core, so the two ends cross the corner
/// bar and hold it. The tail length is the workbook's own stirrup tail:
/// 10 diameters, and never less than 75 mm (Beams BV8).
ClosedStirrup closedTorsionStirrup({
  required double widthMm,
  required double depthMm,
  required double coverMm,
  required double stirrupMm,
  double barMm = 16,
}) {
  final inset = coverMm + stirrupMm / 2;
  final left = inset,
      top = inset,
      right = widthMm - inset,
      bottom = depthMm - inset;
  final loop = <Pt>[
    Pt(left, top),
    Pt(right, top),
    Pt(right, bottom),
    Pt(left, bottom),
  ];

  final tailLength = math.max(10 * stirrupMm, 75.0);
  const deg135 = 135 * math.pi / 180;
  // Start of the bar: turns at the top-left corner, arriving up the left side.
  final startTail = loop[0] + _rotate(const Pt(0, -1), deg135) * tailLength;
  // End of the bar: turns at the bottom-right corner, arriving along the bottom.
  final endTail = loop[2] + _rotate(const Pt(0, 1), deg135) * tailLength;

  return ClosedStirrup(
    loop: loop,
    tails: <Pt>[startTail, endTail],
    hookCorners: const [0, 2],
    hookAngleDeg: 135,
    hookLengthMm: tailLength,
    barMm: barMm,
    stirrupMm: stirrupMm,
  );
}

Pt _rotate(Pt v, double radians) => Pt(
  v.x * math.cos(radians) - v.y * math.sin(radians),
  v.x * math.sin(radians) + v.y * math.cos(radians),
);

/// Where the longitudinal bars sit in the section, as the drawing places them:
/// one in each corner inside the stirrup, and the rest spread along the faces.
List<Pt> torsionBarPositions({
  required ClosedStirrup stirrup,
  required int count,
}) {
  final loop = stirrup.loop;
  final left = loop[0].x,
      top = loop[0].y,
      right = loop[1].x,
      bottom = loop[2].y;
  final d = stirrup.stirrupMm / 2 + stirrup.barMm / 2;
  final corners = <Pt>[
    Pt(left + d, top + d),
    Pt(right - d, top + d),
    Pt(right - d, bottom - d),
    Pt(left + d, bottom - d),
  ];
  if (count <= 4) return corners.take(count).toList();
  final perFace = ((count - 4) / 4).ceil();
  final out = <Pt>[...corners];
  for (var i = 1; i <= perFace; i++) {
    final t = i / (perFace + 1);
    out.add(Pt(left + d + (right - left - 2 * d) * t, top + d));
    out.add(Pt(left + d + (right - left - 2 * d) * t, bottom - d));
    out.add(Pt(left + d, top + d + (bottom - top - 2 * d) * t));
    out.add(Pt(right - d, top + d + (bottom - top - 2 * d) * t));
  }
  return out.take(count).toList();
}
