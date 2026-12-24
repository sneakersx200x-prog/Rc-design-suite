// The drawing's geometry: the snaps, and nothing else.
//
// A plan is drawn in metres with Y up, the way a drawing is read, and the
// screen flips it. Everything here is in model space, so a snap is a fact about
// the drawing and not about the phone that shows it. The only screen-space
// number is the tolerance: a finger is worth about fourteen pixels, so the
// tolerance is given in pixels and converted here at the current zoom.
//
// Nothing in this file invents a structural value. It answers one question:
// given where the finger is, where does the drawing want the point to be.

import 'dart:math' as math;
import 'dart:ui';

import '../drawing_units.dart';

/// What the point landed on. The order of this list is the priority: an
/// endpoint beats a midpoint beats a perpendicular foot beats a grid node, so a
/// corner is never lost to the grid it sits on.
enum SnapKind { free, grid, endpoint, midpoint, perpendicular, onWall }

/// Which snaps are armed. Grid and ortho are the two that make a plan look like
/// a plan; the others are the ones a CAD user expects to be on by default.
class SnapSettings {
  const SnapSettings({
    this.grid = true,
    this.endpoint = true,
    this.midpoint = true,
    this.perpendicular = true,
    this.ortho = true,
    this.gridStepM = 0.25,
    this.tolerancePx = 14,
  });

  /// Snaps a point to the drawing grid.
  final bool grid;

  /// Snaps to the end of a wall, or the centre of a column.
  final bool endpoint;

  /// Snaps to the middle of a wall.
  final bool midpoint;

  /// Snaps to the foot of a perpendicular dropped from the point being drawn,
  /// and to the nearest point on a wall. Both are "get onto that wall exactly",
  /// which is one job and one switch.
  final bool perpendicular;

  /// Keeps a new wall square to the one it starts from: horizontal or vertical,
  /// whichever the finger is closer to. A plan drawn with this on closes.
  final bool ortho;

  /// The grid, in metres. 0.25 m is a quarter of a metre: every dimension a
  /// drawing carries can be typed on it.
  final double gridStepM;

  /// How close, in screen pixels, counts as close enough.
  final double tolerancePx;

  SnapSettings copyWith({
    bool? grid,
    bool? endpoint,
    bool? midpoint,
    bool? perpendicular,
    bool? ortho,
    double? gridStepM,
    double? tolerancePx,
  }) =>
      SnapSettings(
        grid: grid ?? this.grid,
        endpoint: endpoint ?? this.endpoint,
        midpoint: midpoint ?? this.midpoint,
        perpendicular: perpendicular ?? this.perpendicular,
        ortho: ortho ?? this.ortho,
        gridStepM: gridStepM ?? this.gridStepM,
        tolerancePx: tolerancePx ?? this.tolerancePx,
      );
}

/// Where the drawing put the point, and what it landed on.
class SnapHit {
  const SnapHit(this.point, this.kind);
  final Offset point;
  final SnapKind kind;

  bool get isSnap => kind != SnapKind.free;

  /// The word the status bar shows. English on purpose: it is the name of a
  /// CAD snap, not a sentence, and it is the same word in every language a
  /// draughtsman reads.
  String get label => switch (kind) {
        SnapKind.endpoint => 'ENDPOINT',
        SnapKind.midpoint => 'MIDPOINT',
        SnapKind.perpendicular => 'PERPENDICULAR',
        SnapKind.onWall => 'ON WALL',
        SnapKind.grid => 'GRID',
        SnapKind.free => 'FREE',
      };
}

double segmentLength(Offset a, Offset b) => (b - a).distance;

/// The angle of a→b in degrees, measured anticlockwise from east, the way a
/// drawing states it.
double segmentAngleDeg(Offset a, Offset b) {
  final d = b - a;
  var deg = math.atan2(d.dy, d.dx) * 180 / math.pi;
  if (deg < 0) deg += 360;
  // A wall drawn leftwards reads as 180.00, not 179.99999; one drawn downwards
  // reads as 270, not 269.99998, because the pointer never lands exactly.
  final rounded = double.parse(deg.toStringAsFixed(4));
  return rounded >= 360 ? 0 : rounded;
}

/// The foot of the perpendicular from [p] onto the segment a→b, or null when
/// that foot falls outside the segment. Outside is not "close enough": a
/// perpendicular to a wall that is not there is a wrong point.
Offset? footOfPerpendicular(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.distanceSquared;
  if (len2 < 1e-12) return null;
  final ap = p - a;
  final t = (ap.dx * ab.dx + ap.dy * ab.dy) / len2;
  if (t < 0 || t > 1) return null;
  return a + ab * t;
}

/// The nearest point on the segment a→b, clamped to its ends.
Offset nearestOnSegment(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.distanceSquared;
  if (len2 < 1e-12) return a;
  final ap = p - a;
  var t = (ap.dx * ab.dx + ap.dy * ab.dy) / len2;
  t = t.clamp(0.0, 1.0);
  return a + ab * t;
}

double snapToStep(double v, double step) => step <= 0 ? v : (v / step).roundToDouble() * step;

/// Round a model point onto the grid.
Offset snapToGrid(Offset p, double step) => Offset(snapToStep(p.dx, step), snapToStep(p.dy, step));

/// Resolve where a finger at [raw] wants the drawing to put the point.
///
/// [anchor] is the point a wall is being drawn from, when there is one: ortho
/// and the perpendicular snap both need it. [segments] are the walls already
/// drawn, [points] their ends and the column centres.
SnapHit resolveSnap({
  required Offset raw,
  Offset? anchor,
  required List<(Offset, Offset)> segments,
  required List<Offset> points,
  required SnapSettings settings,
  required double pxPerM,
}) {
  final tolM = settings.tolerancePx / (pxPerM <= 0 ? 1 : pxPerM);

  Offset? nearestOf(Iterable<Offset> candidates, double tol) {
    Offset? best;
    var bestD = tol;
    for (final c in candidates) {
      final d = (c - raw).distance;
      if (d <= bestD) {
        bestD = d;
        best = c;
      }
    }
    return best;
  }

  if (settings.endpoint) {
    final p = nearestOf(points, tolM);
    if (p != null) return SnapHit(p, SnapKind.endpoint);
  }

  if (settings.midpoint) {
    final p = nearestOf([for (final s in segments) (s.$1 + s.$2) / 2], tolM);
    if (p != null) return SnapHit(p, SnapKind.midpoint);
  }

  if (settings.perpendicular) {
    if (anchor != null) {
      final feet = <Offset>[];
      for (final s in segments) {
        final f = footOfPerpendicular(anchor, s.$1, s.$2);
        if (f != null) feet.add(f);
      }
      final p = nearestOf(feet, tolM);
      if (p != null) return SnapHit(p, SnapKind.perpendicular);
    }
    // Standing on a wall without asking for a right angle: still exact, and it
    // is how a wall is split at a point the drawing already has.
    Offset? onWall;
    var bestD = tolM;
    for (final s in segments) {
      final q = nearestOnSegment(raw, s.$1, s.$2);
      final d = (q - raw).distance;
      if (d <= bestD) {
        bestD = d;
        onWall = q;
      }
    }
    if (onWall != null) return SnapHit(onWall, SnapKind.onWall);
  }

  var p = raw;
  if (settings.ortho && anchor != null) {
    final d = p - anchor;
    p = d.dx.abs() >= d.dy.abs() ? Offset(raw.dx, anchor.dy) : Offset(anchor.dx, raw.dy);
  }
  if (settings.grid) {
    p = snapToGrid(p, settings.gridStepM);
    return SnapHit(p, SnapKind.grid);
  }
  return SnapHit(p, SnapKind.free);
}

/// A length as a drawing writes it: two decimals, and no trailing zeroes when
/// the wall is a round number. 5.00 m stays 5.00 in a dimension, because a
/// dimension states its precision; this is for prose.
String lengthText(double metres) => dimTextOfMetres(metres);

/// The angle as a drawing writes it, without a trailing ".0".
String angleText(double degrees) {
  final d = degrees.roundToDouble();
  return (degrees - d).abs() < 0.05 ? d.toStringAsFixed(0) : degrees.toStringAsFixed(1);
}
