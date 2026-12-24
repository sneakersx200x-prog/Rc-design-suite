// What a set of drawn lines makes: closed loops, and the places it does not
// close.
//
// The drawing is a set of segments, and a plan is a closed outline. Between the
// two there is one question the app must answer honestly: which ends meet, and
// which do not. A drawing that is guessed into a building is worse than a
// drawing that says "not closed here", because the guess looks finished.
//
// Pure Dart: no Flutter, no file.

import 'dart:math' as math;

/// A point on the plan, in metres.
class PlanPoint {
  const PlanPoint(this.x, this.y);
  final double x, y;

  double distanceTo(PlanPoint o) =>
      math.sqrt((x - o.x) * (x - o.x) + (y - o.y) * (y - o.y));

  @override
  String toString() => '(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)})';

  @override
  bool operator ==(Object other) =>
      other is PlanPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// A segment the engineer drew, in metres.
class PlanSegment {
  const PlanSegment(this.a, this.b);
  final PlanPoint a, b;

  double get lengthM => a.distanceTo(b);
}

/// A closed outline: the points in order, the first not repeated at the end.
class PlanLoop {
  const PlanLoop(this.points);

  final List<PlanPoint> points;

  /// The area the loop encloses, in square metres, by the shoelace rule. It is
  /// the same number the plan's area is, so the drawing and the model can be
  /// compared instead of trusted.
  double get areaM2 {
    if (points.length < 3) return 0;
    var sum = 0.0;
    for (var i = 0; i < points.length; i++) {
      final p = points[i], q = points[(i + 1) % points.length];
      sum += p.x * q.y - q.x * p.y;
    }
    return sum.abs() / 2;
  }

  double get perimeterM {
    var sum = 0.0;
    for (var i = 0; i < points.length; i++) {
      sum += points[i].distanceTo(points[(i + 1) % points.length]);
    }
    return sum;
  }
}

/// An end that meets nothing: where it is, and how far the nearest other loose
/// end is. A gap of 0.30 m is a slip of the thumb; a gap of 3 m is a side he
/// has not drawn yet. The number is what tells the two apart.
class PlanGap {
  const PlanGap(this.at, this.nearestM, {this.nearest});
  final PlanPoint at;
  final double nearestM;
  final PlanPoint? nearest;

  /// The middle of the gap, which is where a marker belongs.
  PlanPoint get middle => nearest == null
      ? at
      : PlanPoint((at.x + nearest!.x) / 2, (at.y + nearest!.y) / 2);
}

/// What the drawing is: the loops it closes, the ends that meet nothing, and
/// the points where three or more segments meet.
///
/// A junction is reported, not resolved. At a point where three walls meet,
/// which two are the outline and which is a wall running into it is a question
/// about his building, and the app that answers it by preferring the straight
/// line draws a building he did not draw. An outline is only read through
/// points where exactly two segments meet; a drawing with a junction says so.
class PlanTopology {
  const PlanTopology({
    required this.loops,
    required this.gaps,
    required this.junctions,
  });

  final List<PlanLoop> loops;
  final List<PlanGap> gaps;

  /// Points where three or more segments meet. A plan's outline is a chain of
  /// two-ended points; a three-ended one is a wall that runs into another and
  /// is not part of one outline, so it is reported rather than guessed at.
  final List<PlanPoint> junctions;

  bool get isClosed => loops.isNotEmpty && gaps.isEmpty;
}

/// Reads a set of segments into loops and gaps.
///
/// [toleranceM] is how far apart two ends may be and still be the same point:
/// 0.05 m is a finger's slip at a plan scale, and anything under it is the same
/// corner drawn twice.
PlanTopology analysePlan(
  List<PlanSegment> segments, {
  double toleranceM = 0.05,
}) {
  final points = <PlanPoint>[];
  final edges = <List<int>>[];

  int indexOf(PlanPoint p) {
    for (var i = 0; i < points.length; i++) {
      if (points[i].distanceTo(p) <= toleranceM) return i;
    }
    points.add(p);
    return points.length - 1;
  }

  for (final s in segments) {
    if (s.lengthM <= toleranceM) continue; // a tap is not a side
    final i = indexOf(s.a), j = indexOf(s.b);
    if (i == j) continue;
    edges.add([i, j]);
  }

  final neighbours = <int, List<int>>{};
  for (final e in edges) {
    neighbours.putIfAbsent(e[0], () => []).add(e[1]);
    neighbours.putIfAbsent(e[1], () => []).add(e[0]);
  }

  final junctions = [
    for (final entry in neighbours.entries)
      if (entry.value.length > 2) points[entry.key],
  ];

  // A loop is a walk that comes back to where it started without reusing an
  // edge. Every point on it has exactly two neighbours; a point with one is a
  // loose end and cannot be part of a closed outline.
  final used = List<bool>.filled(edges.length, false);
  final loops = <PlanLoop>[];
  for (var start = 0; start < edges.length; start++) {
    if (used[start]) continue;
    final e = edges[start];
    if (neighbours[e[0]]!.length != 2 || neighbours[e[1]]!.length != 2) {
      continue;
    }
    final walk = <int>[e[0]];
    var previous = e[0], current = e[1];
    used[start] = true;
    var closed = false;
    while (true) {
      walk.add(current);
      final nexts = neighbours[current] ?? const <int>[];
      if (nexts.length != 2) break;
      final next = nexts[0] == previous ? nexts[1] : nexts[0];
      if (next == e[0]) {
        closed = true;
        break;
      }
      final edgeIndex = edges.indexWhere(
        (x) =>
            !used[edges.indexOf(x)] &&
            ((x[0] == current && x[1] == next) ||
                (x[1] == current && x[0] == next)),
      );
      if (edgeIndex < 0) break;
      used[edgeIndex] = true;
      previous = current;
      current = next;
    }
    if (closed && walk.length >= 3) {
      loops.add(PlanLoop([for (final i in walk) points[i]]));
    }
  }

  // The loose ends, each with the nearest other loose end.
  final loose = [
    for (final entry in neighbours.entries)
      if (entry.value.length == 1) entry.key,
  ];
  final gaps = <PlanGap>[];
  for (final i in loose) {
    var nearest = double.infinity;
    PlanPoint? to;
    for (final j in loose) {
      if (i == j) continue;
      final d = points[i].distanceTo(points[j]);
      if (d < nearest) {
        nearest = d;
        to = points[j];
      }
    }
    gaps.add(PlanGap(points[i], nearest.isFinite ? nearest : 0, nearest: to));
  }

  return PlanTopology(loops: loops, gaps: gaps, junctions: junctions);
}
