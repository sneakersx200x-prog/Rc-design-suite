// The shape the walls enclose, as a polygon.
//
// The 3D of the drawing is of what he drew, and what he drew is a plan, not a
// rectangle: an L, a balcony that steps out, a wing that stops short. The model
// behind the 3D clips every slab bay, column and beam to the site it is given,
// so the drawing has to hand it the shape its walls enclose. Until it did, the
// floor in the 3D was the project's rectangle and the walls stood on it - the
// shape he drew was in the picture as lines and not as a building.
//
// The outline is read from the walls themselves and from nothing else: no span
// he typed, no column grid. The candidate coordinates are the walls' own ends,
// so every cell boundary lies on a wall line and the outline comes out exact
// for a drawing whose walls meet at right angles. A diagonal wall makes the
// cells it crosses stepped, which is the price of reading a rectilinear
// polygon out of a drawing, and it is reported as what it is rather than
// rounded onto a grid it does not have.

import 'dart:math' as math;
import 'dart:ui';

import 'plan_doc.dart';

/// How parallel two walls have to be before their cross product counts as
/// zero. Unitless: it guards a float, not a length.
const double _kParallelEpsilon = 1e-9;

/// The shortest bay worth having. A line drawn closer than 50 mm to the edge
/// of the plan would cut off a sliver a person cannot build or see, so it is
/// left out of the cut.
const double _kSliverM = 0.05;

/// The polygon the drawn walls enclose, counter-clockwise, or null when they
/// enclose nothing (fewer than three walls, or a run that never closes).
///
/// The largest loop is the plan: a wall drawn inside a room makes a second,
/// smaller loop, and the room is still the building.
List<Offset>? drawnOutline(PlanDoc doc) {
  final walls = doc.walls;
  if (walls.length < 3) return null;

  // The lines the walls stand on. Two ends within a millimetre are one line.
  List<double> lines(Iterable<double> values) {
    final out = <double>[];
    for (final v in values) {
      if (out.every((e) => (e - v).abs() > 1e-3)) out.add(v);
    }
    out.sort();
    return out;
  }

  final xs = lines([
    for (final w in walls) ...[w.a.dx, w.b.dx],
  ]);
  final ys = lines([
    for (final w in walls) ...[w.a.dy, w.b.dy],
  ]);
  if (xs.length < 2 || ys.length < 2) return null;

  /// Is the point inside the walls? A ray to the right, counted: a closed run
  /// of walls is crossed an odd number of times from inside and an even number
  /// from outside.
  bool inside(double x, double y) {
    var crossings = 0;
    for (final w in walls) {
      final a = w.a, b = w.b;
      if ((a.dy > y) == (b.dy > y)) continue;
      final at = a.dx + (y - a.dy) * (b.dx - a.dx) / (b.dy - a.dy);
      if (x < at) crossings++;
    }
    return crossings.isOdd;
  }

  final nx = xs.length - 1, ny = ys.length - 1;
  final cells = List<bool>.filled(nx * ny, false);
  for (var j = 0; j < ny; j++) {
    for (var i = 0; i < nx; i++) {
      final cx = (xs[i] + xs[i + 1]) / 2;
      final cy = (ys[j] + ys[j + 1]) / 2;
      cells[j * nx + i] = inside(cx, cy);
    }
  }
  if (!cells.contains(true)) return null;

  // Every inside cell contributes its four sides, all the way round in the same
  // direction. Two cells side by side contribute the edge between them twice,
  // once each way, and the two cancel: what is left is the outline of the shape
  // and not of every bay in it, and every edge left runs the same way round, so
  // the outline can be walked from end to end.
  final all = <(Offset, Offset)>[];
  for (var j = 0; j < ny; j++) {
    for (var i = 0; i < nx; i++) {
      if (!cells[j * nx + i]) continue;
      final x0 = xs[i], x1 = xs[i + 1], y0 = ys[j], y1 = ys[j + 1];
      all
        ..add((Offset(x0, y0), Offset(x1, y0)))
        ..add((Offset(x1, y0), Offset(x1, y1)))
        ..add((Offset(x1, y1), Offset(x0, y1)))
        ..add((Offset(x0, y1), Offset(x0, y0)));
    }
  }
  final edges = <(Offset, Offset)>[];
  final cancelled = <(Offset, Offset)>{};
  for (final e in all) {
    final back = (e.$2, e.$1);
    if (cancelled.contains(back)) continue;
    if (all.contains(back) && !identical(e, back)) {
      cancelled.add(e);
      continue;
    }
    edges.add(e);
  }

  // Chain the edges into loops. At a corner where four cells touch there are
  // two ways on: carry straight on when it is free, so the loop is one plan and
  // not two that pinch at a point.
  String k(Offset p) => '${p.dx.toStringAsFixed(3)},${p.dy.toStringAsFixed(3)}';
  final from = <String, List<(Offset, Offset)>>{};
  for (final e in edges) {
    (from[k(e.$1)] ??= []).add(e);
  }
  final used = <(Offset, Offset)>{};
  List<Offset>? best;
  double bestArea = 0;

  for (final first in edges) {
    if (used.contains(first)) continue;
    final loop = <Offset>[];
    var edge = first;
    var guard = 0;
    while (guard++ < edges.length + 4) {
      if (used.contains(edge)) break;
      used.add(edge);
      loop.add(edge.$1);
      final end = edge.$2;
      final next = (from[k(end)] ?? const <(Offset, Offset)>[])
          .where((e) => !used.contains(e))
          .toList();
      if (next.isEmpty) break;
      final dx = end.dx - edge.$1.dx, dy = end.dy - edge.$1.dy;
      next.sort((a, b) {
        double turn((Offset, Offset) e) {
          final ex = e.$2.dx - e.$1.dx, ey = e.$2.dy - e.$1.dy;
          // Straight first, then a right turn, then a left one.
          final cross = dx * ey - dy * ex;
          final dot = dx * ex + dy * ey;
          if (cross.abs() < _kParallelEpsilon && dot > 0) return 0;
          if (cross < 0) return 1;
          return 2;
        }

        return turn(a).compareTo(turn(b));
      });
      edge = next.first;
      if (k(edge.$1) == k(first.$1)) {
        // Closed.
        break;
      }
    }
    if (loop.length < 4) continue;
    var area = 0.0;
    for (var i = 0; i < loop.length; i++) {
      final a = loop[i], b = loop[(i + 1) % loop.length];
      area += a.dx * b.dy - b.dx * a.dy;
    }
    area = area.abs() / 2;
    if (area > bestArea) {
      bestArea = area;
      best = loop;
    }
  }
  if (best == null) return null;

  // Drop the points that only repeat a direction: a rectangle is four corners,
  // not one per bay it was read from.
  final out = <Offset>[];
  for (var i = 0; i < best.length; i++) {
    final prev = best[(i - 1 + best.length) % best.length];
    final cur = best[i];
    final next = best[(i + 1) % best.length];
    final sameX =
        (prev.dx - cur.dx).abs() < _kParallelEpsilon &&
        (cur.dx - next.dx).abs() < _kParallelEpsilon;
    final sameY =
        (prev.dy - cur.dy).abs() < _kParallelEpsilon &&
        (cur.dy - next.dy).abs() < _kParallelEpsilon;
    if (sameX || sameY) continue;
    out.add(cur);
  }
  if (out.length < 4) return null;
  return out;
}

/// The bays the drawing's own box is cut into, for the 3D to draw a slab over.
///
/// The grid the engines compute from is the drawn columns when they make one.
/// The floor is his drawing's box, so a plan drawn wider than the project's
/// spans is still drawn whole; with no column lines to cut it, it is cut into
/// bays no longer than [longestBayM] so a floor is a floor and not one span.
({List<double> xs, List<double> ys}) drawnSpans(
  PlanDoc doc,
  List<Offset> outline, {
  double longestBayM = 6.0,
}) {
  final x0 = outline.map((p) => p.dx).reduce(math.min);
  final x1 = outline.map((p) => p.dx).reduce(math.max);
  final y0 = outline.map((p) => p.dy).reduce(math.min);
  final y1 = outline.map((p) => p.dy).reduce(math.max);

  List<double> cut(double lo, double hi, Iterable<double> drawn) {
    final at = <double>[lo];
    for (final v in drawn.toList()..sort()) {
      if (v > lo + _kSliverM && v < hi - _kSliverM) at.add(v);
    }
    at.add(hi);
    if (at.length > 2) return at;
    // Nothing drawn to cut it: bays of a length a building has.
    final n = math.max(1, ((hi - lo) / longestBayM).ceil());
    return [for (var i = 0; i <= n; i++) lo + (hi - lo) * i / n];
  }

  final cx = doc.columns.map((c) => c.at.dx);
  final cy = doc.columns.map((c) => c.at.dy);
  return (xs: cut(x0, x1, cx), ys: cut(y0, y1, cy));
}
