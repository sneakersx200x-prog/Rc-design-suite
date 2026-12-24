// The columns the plan places, beside the columns the grid places.
//
// Two sources, one list of columns in the drawing, and no third rule: a column's
// tributary area is the ground closer to that column than to any other, which is
// the plot cut by the bisector to every neighbour. On a grid that is exactly the
// rectangle the spans already give - the test proves it to the last digit - so a
// column placed by hand is not a second kind of number standing beside the
// designed ones.
//
// A column placed by hand is not put into the grid's own list, and that is a
// decision, not an omission. The design reads a column's frame from its grid
// indices (`X{j+1}`, `Y{i+1}` in the column engine), and a column off the grid
// has no frame: giving it the nearest one would be the app deciding which frame
// carries it. So it is drawn, counted and said, and the column screen is where
// it gets a frame.

import 'dart:math' as math;

import 'building_model.dart';
import 'columns_store.dart';
import 'design/site_geometry.dart';

/// What the drawing's columns make: the ones that are new, and the ones that
/// landed on a column the grid already places.
class PlanColumns {
  const PlanColumns({
    required this.columns,
    required this.onGrid,
    required this.added,
    this.outside = const [],
  });

  final List<DrawnColumn> columns;

  /// Names of drawn columns that stand outside the plot: they are kept, and the
  /// 3D does not draw them, because a column in the street is not his building.
  final List<String> outside;

  /// Names of drawn columns that sit on a grid column: not added twice.
  final List<String> onGrid;

  /// Names of drawn columns that are positions of their own.
  final List<String> added;
}

/// The columns the plan placed, with their cells, or null when it placed none.
///
/// [grid] is the model's own columns, so the cells are cut against the columns
/// that are really there and not only against each other.
PlanColumns? planColumns(
  List<ColumnInput>? drawn, {
  required List<ColumnNode> grid,
  required List<SitePoint> plot,
}) {
  if (drawn == null || drawn.isEmpty || plot.length < 3) return null;

  // A column drawn on a column the grid already places is the same column.
  // Half a centimetre is below what a finger means and above what a double
  // holds, so a snapped point on a grid line is caught and a point 0.05 m away
  // is a column he placed.
  const sameM = 0.05;
  final onGrid = <String>[];
  final outside = <String>[];
  final fresh = <ColumnInput>[];
  for (final c in drawn) {
    final twin = grid.any(
      (g) => (g.xM - c.x).abs() <= sameM && (g.yM - c.y).abs() <= sameM,
    );
    if (twin) {
      onGrid.add(c.id);
      continue;
    }
    if (!insidePlot(SitePoint(c.x, c.y), plot)) {
      outside.add(c.id);
      continue;
    }
    fresh.add(c);
  }
  if (fresh.isEmpty) {
    return PlanColumns(
      columns: const [],
      onGrid: onGrid,
      added: const [],
      outside: outside,
    );
  }

  final all = <SitePoint>[
    for (final g in grid) SitePoint(g.xM, g.yM),
    for (final c in fresh) SitePoint(c.x, c.y),
  ];
  return PlanColumns(
    columns: [
      for (final c in fresh)
        DrawnColumn(
          id: c.id,
          xM: c.x,
          yM: c.y,
          cellM2: cellArea(SitePoint(c.x, c.y), all, plot),
          kind: whereOnPlot(SitePoint(c.x, c.y), plot),
        ),
    ],
    onGrid: onGrid,
    added: [for (final c in fresh) c.id],
    outside: outside,
  );
}

/// Whether a point stands inside the plot. A column outside it is kept in the
/// project and not drawn: the 3D draws a building, and the street is not it.
bool insidePlot(SitePoint p, List<SitePoint> plot) {
  // On the edge is inside. The grid puts its columns on the plot's edge, and a
  // ray cast through a point that lies on the boundary answers whatever the
  // arithmetic happens to do - a column on the line is not in the street.
  if (whereOnPlot(p, plot) != 'interior') return true;
  var inside = false;
  for (var i = 0, j = plot.length - 1; i < plot.length; j = i++) {
    final a = plot[i], b = plot[j];
    if ((a.y > p.y) != (b.y > p.y) &&
        p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
      inside = !inside;
    }
  }
  return inside;
}

/// The ground closer to [at] than to any other column in [all], inside [plot].
///
/// The plot is convex and so is every half plane, so the cell is the plot cut
/// by one line per neighbour. Two columns at the same point are the same
/// column: the bisector between them does not exist, and cutting by it would
/// take the whole cell away.
double cellArea(SitePoint at, List<SitePoint> all, List<SitePoint> plot) {
  var cell = plot;
  for (final other in all) {
    if ((other.x - at.x).abs() < 1e-9 && (other.y - at.y).abs() < 1e-9) {
      continue;
    }
    cell = _cutCloser(cell, at, other);
    if (cell.isEmpty) return 0;
  }
  return _area(cell);
}

/// [poly] cut by the line halfway between [at] and [other], keeping the side
/// that is nearer [at].
List<SitePoint> _cutCloser(
  List<SitePoint> poly,
  SitePoint at,
  SitePoint other,
) {
  final nx = other.x - at.x, ny = other.y - at.y;
  final mx = (at.x + other.x) / 2, my = (at.y + other.y) / 2;
  // Positive on the far side of the bisector: the side this column does not
  // carry.
  double side(SitePoint p) => (p.x - mx) * nx + (p.y - my) * ny;

  const eps = 1e-12;
  final out = <SitePoint>[];
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    final sa = side(a), sb = side(b);
    if (sa <= eps) out.add(a);
    final crosses = (sa < -eps && sb > eps) || (sa > eps && sb < -eps);
    if (crosses) {
      final t = sa / (sa - sb);
      out.add(SitePoint(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t));
    }
  }
  return out;
}

/// The area of a polygon, unsigned: the cells are walked in whatever order the
/// cutting left them, and a cell is a piece of floor, not a direction.
double _area(List<SitePoint> p) {
  var twice = 0.0;
  for (var i = 0; i < p.length; i++) {
    final a = p[i], b = p[(i + 1) % p.length];
    twice += a.x * b.y - b.x * a.y;
  }
  return twice.abs() / 2;
}

/// Where a point stands on the plot: on two edges is a corner, on one an edge,
/// on none the interior. Read by distance, so a point a millimetre inside the
/// edge is inside it and not called a corner it is not.
String whereOnPlot(SitePoint at, List<SitePoint> plot) {
  const onM = 0.05;
  var edges = 0;
  for (var i = 0; i < plot.length; i++) {
    final a = plot[i], b = plot[(i + 1) % plot.length];
    if (_distanceToSegment(at, a, b) <= onM) edges++;
  }
  if (edges >= 2) return 'corner';
  if (edges == 1) return 'edge';
  return 'interior';
}

double _distanceToSegment(SitePoint p, SitePoint a, SitePoint b) {
  final dx = b.x - a.x, dy = b.y - a.y;
  final len2 = dx * dx + dy * dy;
  if (len2 < 1e-18)
    return math.sqrt(math.pow(p.x - a.x, 2) + math.pow(p.y - a.y, 2));
  var t = ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2;
  t = t < 0 ? 0 : (t > 1 ? 1 : t);
  final qx = a.x + dx * t, qy = a.y + dy * t;
  return math.sqrt(math.pow(p.x - qx, 2) + math.pow(p.y - qy, 2));
}
