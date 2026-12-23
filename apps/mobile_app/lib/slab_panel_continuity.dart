// Which of a panel's edges another panel shares, and what that gives each
// direction.
//
// It used to be the literals 1 and 1, which is the sheet's own panel and
// nothing else: every panel in a project was designed as if both of its
// directions continued, whether it sat in the middle of a floor or on the edge
// of the building. It lives here rather than inside the screen because the
// screen's design and the screen's verdict both read it, and a number with two
// readers needs one home and a test of its own.
//
// Pure Dart: no Flutter, no file.
library;

import 'building_model.dart';

/// The continuity of a panel's two directions, read from the panels beside it.
///
/// A panel's short span runs between the two edges at the ends of the short
/// axis. On a 5 m by 6 m panel the short span is the 5 m one, so the edges that
/// bound it run the 6 m way: the west and east edges. [shortSide] counts the
/// continuous edges the short span runs between, [longSide] the ones the long
/// span runs between, and each is 0, 1 or 2, which is the continuity the design
/// takes.
///
/// Only a shared edge counts. Two panels that meet at a corner share a point,
/// not an edge, and a point carries no moment.
({int shortSide, int longSide}) panelContinuity(
  PanelNode p,
  List<PanelNode> all,
) {
  const eps = 1e-6;
  bool shares(bool Function(PanelNode q) test) => all.any(test);
  // The edges at y0 and y1 run along x: they are the ends of the y span.
  final south = shares(
    (q) =>
        q.id != p.id &&
        (q.y1 - p.y0).abs() < eps &&
        q.x0 < p.x1 - eps &&
        q.x1 > p.x0 + eps,
  );
  final north = shares(
    (q) =>
        q.id != p.id &&
        (q.y0 - p.y1).abs() < eps &&
        q.x0 < p.x1 - eps &&
        q.x1 > p.x0 + eps,
  );
  // The edges at x0 and x1 run along y: they are the ends of the x span.
  final west = shares(
    (q) =>
        q.id != p.id &&
        (q.x1 - p.x0).abs() < eps &&
        q.y0 < p.y1 - eps &&
        q.y1 > p.y0 + eps,
  );
  final east = shares(
    (q) =>
        q.id != p.id &&
        (q.x0 - p.x1).abs() < eps &&
        q.y0 < p.y1 - eps &&
        q.y1 > p.y0 + eps,
  );
  final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
  final shortIsX = lx <= ly;
  return shortIsX
      ? (
          shortSide: (west ? 1 : 0) + (east ? 1 : 0),
          longSide: (south ? 1 : 0) + (north ? 1 : 0),
        )
      : (
          shortSide: (south ? 1 : 0) + (north ? 1 : 0),
          longSide: (west ? 1 : 0) + (east ? 1 : 0),
        );
}
