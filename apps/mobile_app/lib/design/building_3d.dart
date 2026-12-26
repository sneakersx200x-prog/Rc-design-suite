import 'dart:math' as math;

import 'site_geometry.dart';

import 'package:material_ui/material_ui.dart';

import '../building_model.dart';
import '../model_footings.dart';

// The building as a picture, built from boxes.
//
// Geometry first: every box here is a real element with real dimensions taken
// from the model, and the painter only projects them. A wrong plan is wrong at
// every quality level, so the shading stays plain: flat faces, one tone per face
// direction, no lighting that could hide a missing wall.
//
// The plan is his footprint: the rectangle his spans and depths make. It used to
// be a back arm, a front arm stopped a bay short and a stair tower stepped out
// past the width, with a balcony on the facade and a rail above it - a shape he
// never entered, drawn as if he had. Nothing is added to his geometry and
// nothing of his is left out: what he types is what is drawn.

/// One element of the model, axis aligned, in metres.
class B3Box {
  const B3Box(
    this.kind,
    this.x0,
    this.x1,
    this.y0,
    this.y1,
    this.z0,
    this.z1, {
    this.cut = false,
    this.cutOnX = false,
    this.cutOnZ = false,
    this.cutAway = false,
  });
  final String kind; // column, beam, slab, wall, footing
  final double x0, x1, y0, y1, z0, z1;

  /// True when this box was shortened by the section plane, so its front face is
  /// the cut face and gets the poché a section is read by.
  final bool cut;

  /// True when the section plane cuts across X instead of across Y, so the cut
  /// face is the box's side and not its front.
  final bool cutOnX;

  /// True when it was the height plane that cut this box, so the face left on
  /// top of it is filled the way a section fills the face it cuts.
  final bool cutOnZ;

  /// True when the box is in the model but its outward face is drawn open, so
  /// what stands behind it can be seen. It is a drawing decision only: the box
  /// keeps its place in the model, the plan still draws it, and nothing that is
  /// designed reads it. The stair tower's front wall is the one case: the stair
  /// is built at every storey and the only opening in the shaft faces the
  /// building, so with the wall closed the flights are invisible from outside.
  final bool cutAway;

  double get cx => (x0 + x1) / 2;
  double get cy => (y0 + y1) / 2;
  double get cz => (z0 + z1) / 2;
}

/// Something the model has to say in the model: a column that failed, with the
/// number it carries on the schedule. A failing column that only exists on a
/// table is a failing column nobody sees.
class B3Marker {
  const B3Marker(
    this.x,
    this.y,
    this.z,
    this.label,
    this.color, {
    this.failed = false,
  });
  final double x, y, z;
  final String label;
  final Color color;
  final bool failed;
}

/// A rectangle in plan.
class PlanRect {
  const PlanRect(this.x0, this.y0, this.x1, this.y1);
  final double x0, y0, x1, y1;
  double get w => x1 - x0;
  double get d => y1 - y0;

  /// Inclusive: a grid line ON the edge of the plan is inside it, and a column
  /// sits on that line. An exclusive test drops every edge column and leaves a
  /// building standing on its interior columns only.
  bool contains(double x, double y) =>
      x >= x0 - 1e-6 && x <= x1 + 1e-6 && y >= y0 - 1e-6 && y <= y1 + 1e-6;

  bool containsRect(PlanRect r) =>
      r.x0 >= x0 - 1e-6 &&
      r.x1 <= x1 + 1e-6 &&
      r.y0 >= y0 - 1e-6 &&
      r.y1 <= y1 + 1e-6;
}

/// The plan: his footprint, and nothing else.
///
/// The rectangle his spans and depths make. It used to be three rectangles - a
/// back arm, a front arm stopped a bay short, and a stair tower stepped out past
/// the width - so the drawing showed a building with a tower he never entered
/// and a floor area he did enter missing from it. A shape he did not draw is not
/// drawn: the plan is what he typed.
class BuildingPlan {
  BuildingPlan(this.model);

  final BuildingModel model;

  /// The whole footprint: 0 to his width across, 0 to his depth back.
  PlanRect get footprint => PlanRect(0, 0, model.widthM, model.depthM);

  /// The polygon the building stands on: his site's buildable polygon when he
  /// drew one, the rectangle his spans make when he did not. Everything that
  /// asks "is this inside the building" asks this, so a column in the setback is
  /// a column in the street and is not drawn.
  List<PlanRect> get rects => [footprint];

  /// The polygon, when the model has one, in metres.
  List<SitePoint>? get polygon => model.siteGeometry?.buildable;

  /// The bay he marked for the stair, as a rectangle, or null when he marked
  /// none. This is the only opening in the slabs, and it is his.
  PlanRect? get stairVoid {
    final b = model.stairBayM;
    if (b == null) return null;
    return PlanRect(b.$1, b.$2, b.$3, b.$4);
  }

  bool inPlan(double x, double y) {
    final poly = model.siteGeometry;
    if (model.site != null && poly != null) return poly.contains(x, y);
    return rects.any((r) => r.contains(x, y));
  }

  /// The union's outline, as segments in plan. Each rectangle edge is broken at
  /// every coordinate another rectangle can meet it at, and a piece survives
  /// only if the plan does not lie just outside it. This is what proves the
  /// outline is not a rectangle, so it is drawn and not assumed.
  List<(double, double, double, double)> get outline {
    final segs = <(double, double, double, double)>[];
    const e = 0.02;
    for (final r in rects) {
      final xs = <double>{
        r.x0,
        r.x1,
        for (final o in rects) ...[o.x0, o.x1],
      }.where((v) => v > r.x0 + 1e-9 && v < r.x1 - 1e-9).toList()..sort();
      final ys = <double>{
        r.y0,
        r.y1,
        for (final o in rects) ...[o.y0, o.y1],
      }.where((v) => v > r.y0 + 1e-9 && v < r.y1 - 1e-9).toList()..sort();
      final xb = [r.x0, ...xs, r.x1];
      final yb = [r.y0, ...ys, r.y1];
      for (var k = 0; k < xb.length - 1; k++) {
        final mx = (xb[k] + xb[k + 1]) / 2;
        if (!inPlan(mx, r.y0 - e)) segs.add((xb[k], r.y0, xb[k + 1], r.y0));
        if (!inPlan(mx, r.y1 + e)) segs.add((xb[k], r.y1, xb[k + 1], r.y1));
      }
      for (var k = 0; k < yb.length - 1; k++) {
        final my = (yb[k] + yb[k + 1]) / 2;
        if (!inPlan(r.x0 - e, my)) segs.add((r.x0, yb[k], r.x0, yb[k + 1]));
        if (!inPlan(r.x1 + e, my)) segs.add((r.x1, yb[k], r.x1, yb[k + 1]));
      }
    }
    return segs;
  }
}

/// The building's silhouette in the painter's own projection, in metres, with
/// no page scale applied.
///
/// This is what makes the picture answerable to the numbers: the same function
/// the painter draws with, exposed so a test can hold two buildings side by side
/// and say that a 5 m bay is not drawn as an 8 m bay and three storeys are not
/// drawn as six. A picture that does not change when the numbers change is a
/// lie in the same class as a status that vouches for a check it never read.
List<Offset> projectedOutline(BuildingModel model, {double yaw = 0.0}) {
  final boxes = buildBuildingBoxes(model, yaw: yaw);
  if (boxes.isEmpty) return const [];
  var bx0 = double.infinity, bx1 = -double.infinity;
  var by0 = double.infinity, by1 = -double.infinity;
  for (final b in boxes) {
    bx0 = math.min(bx0, b.x0);
    bx1 = math.max(bx1, b.x1);
    by0 = math.min(by0, b.y0);
    by1 = math.max(by1, b.y1);
  }
  final ccx = (bx0 + bx1) / 2, ccy = (by0 + by1) / 2;
  final cs = math.cos(yaw), sn = math.sin(yaw);
  const cosIso = 0.866;
  const sinIso = 0.5;
  final pts = <Offset>[];
  for (final b in boxes) {
    for (final x in [b.x0, b.x1]) {
      for (final y in [b.y0, b.y1]) {
        for (final z in [b.z0, b.z1]) {
          final dx = x - ccx, dy = y - ccy;
          final rx = ccx + dx * cs - dy * sn;
          final ry = ccy + dx * sn + dy * cs;
          pts.add(Offset((rx - ry) * cosIso, (rx + ry) * sinIso - z));
        }
      }
    }
  }
  return pts;
}

/// The outline's extent, in metres: how wide and how tall the picture is. Two
/// buildings whose numbers differ cannot share it.
({double width, double height}) outlineExtent(List<Offset> outline) {
  if (outline.isEmpty) return (width: 0, height: 0);
  var minX = double.infinity, maxX = -double.infinity;
  var minY = double.infinity, maxY = -double.infinity;
  for (final p in outline) {
    if (p.dx < minX) minX = p.dx;
    if (p.dx > maxX) maxX = p.dx;
    if (p.dy < minY) minY = p.dy;
    if (p.dy > maxY) maxY = p.dy;
  }
  return (width: maxX - minX, height: maxY - minY);
}

/// Split a rectangle around a hole into the pieces that remain, so a slab with
/// an opening is drawn as slab and not as slab with a transparent square.
List<PlanRect> _withHole(PlanRect r, PlanRect hole) {
  if (!r.containsRect(hole)) return [r];
  return [
    PlanRect(r.x0, r.y0, r.x1, hole.y0),
    PlanRect(r.x0, hole.y1, r.x1, r.y1),
    PlanRect(r.x0, hole.y0, hole.x0, hole.y1),
    PlanRect(hole.x1, hole.y0, r.x1, hole.y1),
  ].where((p) => p.w > 1e-6 && p.d > 1e-6).toList();
}

/// Every box the picture is made of.
///
/// [cutY] is the section plane: everything in front of it is taken away and the
/// faces left on it are marked, so a five storey building opens to the eye
/// instead of showing its roof. Without a cut a stack of slabs seen from above
/// hides every floor below it, which is correct and useless.
List<B3Box> buildBuildingBoxes(
  BuildingModel model, {
  int? onlyFloor,
  Set<int>? floors,
  double? cutY,
  double? cutX,
  double? cutZ,
  bool hideTopSlab = false,
  double yaw = 0,
  bool cutWalls = false,
}) {
  final plan = BuildingPlan(model);
  final out = <B3Box>[];
  final levels = [for (var f = 1; f <= model.floors; f++) model.levelOf(f)];
  final half = model.columnSideM / 2;
  final slabZ = model.slabThicknessM;
  final depths = model.beamDepthPerLine;
  double depthOf(String line) =>
      (depths[line] ?? model.beamDepthM * 1000) / 1000;

  // The width of a line's beams, when a design has run. The model's single
  // width is what the screen opens on; a picture drawn on it shows a section
  // nobody designed, and the schedule beside it shows the designed one.
  double widthOf(String line) =>
      (model.beamWidthMmPerLine[line] ?? model.beamWidthM * 1000) / 1000;

  // The column at a grid point, so its designed section can be read by name.
  final columnAt = <String, String>{
    for (final c in model.columns) '${c.xM},${c.yM}': c.id,
  };

  /// The half-section a column is drawn at on one storey: its own designed
  /// section when the design has run, and the model's single side when it has
  /// not.
  (double, double) columnHalf(double x, double y, int storey) {
    final id = columnAt['$x,$y'];
    final designed = id == null ? null : model.columnSectionsMm['$id#$storey'];
    if (designed == null) return (half, half);
    return (designed.$1 / 2000, designed.$2 / 2000);
  }

  // The floors on the screen: the set when there is one, the single floor
  // otherwise, and every floor when neither. A set of two is what a man asks
  // for when he wants to see whether a column reaches from one to the next.
  final shownFloors = floors ?? (onlyFloor == null ? null : {onlyFloor});
  final topShown = shownFloors == null || shownFloors.isEmpty
      ? levels.length - 1
      : shownFloors.reduce(math.max);

  for (var f = 0; f < levels.length; f++) {
    if (shownFloors != null &&
        shownFloors.isNotEmpty &&
        !shownFloors.contains(f)) {
      continue;
    }
    final top = levels[f];
    final soffit = top - slabZ;
    final below = f == 0 ? 0.0 : levels[f - 1];

    // One slab per storey, over the footprint he entered: every square metre of
    // his floor is drawn, and no square metre he did not enter is. The bay he
    // marked for the stair is the one opening in it - the stairwell, where the
    // flight he designs will run, and the edge of the landing that surrounds it.
    // The roof comes off in one press: a stack of slabs seen from above hides
    // every floor below it, and the top one hides the floor he just built. The
    // switch takes the top slab only - the beams it hangs on stay, so the frame
    // is still read as the frame it is.
    // The top of what is on the screen, not the top of the building: with one
    // floor selected, the ceiling over that floor is the one to take off, and
    // that is the slab the man is looking through.
    if (!(hideTopSlab && f == topShown)) {
      final void_ = plan.stairVoid;
      final pieces = <PlanRect>[];
      if (model.site != null) {
        // His own outline: a bay is drawn when its middle is inside what he can
        // build on, so the slab stops at the notch and the setback instead of
        // covering ground he does not own.
        // A bay is in when its middle is inside what he can build on. Bays
        // that sit side by side on the same row are joined into one plate
        // before they are drawn: a plate per bay left a white seam at every
        // 4 m, and a floor read as a grid of holes instead of one slab.
        for (var j = 0; j < model.ySpans.length; j++) {
          final y0 = model.yLines[j], y1 = model.yLines[j + 1];
          double? runStart;
          for (var i = 0; i <= model.xSpans.length; i++) {
            var inside = false;
            if (i < model.xSpans.length) {
              final x0 = model.xLines[i], x1 = model.xLines[i + 1];
              inside = plan.inPlan((x0 + x1) / 2, (y0 + y1) / 2);
              if (inside &&
                  void_ != null &&
                  x1 > void_.x0 + 1e-9 &&
                  x0 < void_.x1 - 1e-9 &&
                  y1 > void_.y0 + 1e-9 &&
                  y0 < void_.y1 - 1e-9) {
                inside = false;
              }
            }
            if (inside && runStart == null) runStart = model.xLines[i];
            if (!inside && runStart != null) {
              pieces.add(PlanRect(runStart, y0, model.xLines[i], y1));
              runStart = null;
            }
          }
        }
      } else {
        final r = plan.footprint;
        pieces.addAll(void_ == null ? [r] : _withHole(r, void_));
      }
      for (final piece in pieces) {
        out.add(
          B3Box('slab', piece.x0, piece.x1, piece.y0, piece.y1, soffit, top),
        );
      }
    }

    // Columns at every grid intersection that falls inside the plan.
    for (final x in model.xLines) {
      for (final y in model.yLines) {
        if (!plan.inPlan(x, y)) continue;
        if (soffit > below) {
          final (hb, hh) = columnHalf(x, y, f + 1);
          out.add(
            B3Box('column', x - hb, x + hb, y - hh, y + hh, below, soffit),
          );
        }
      }
    }

    // The members the plan drew, at the project's beam width and the depth the
    // design gives the heaviest line: a drawn member has no line of its own, so
    // there is no designed depth to read, and the model's depth is what is
    // drawn. It is drawn where he drew it, or not at all.
    for (final b in model.drawnBeams ?? const <DrawnBeam>[]) {
      final dx = b.x1 - b.x0, dy = b.y1 - b.y0;
      final run = math.sqrt(dx * dx + dy * dy);
      if (run < 1e-9) continue;
      if (soffit <= below) continue;
      final bw = model.beamWidthM / 2;
      final dep = model.beamDepthM;
      final mx = (b.x0 + b.x1) / 2, my = (b.y0 + b.y1) / 2;
      if (!plan.inPlan(mx, my)) continue;
      // A box is axis aligned, so a member along the grid is one box and a
      // member off it is a chain of short ones along the run: a member drawn
      // across the plan is drawn across the plan, not boxed around.
      final offAxis = dx.abs() > 1e-9 && dy.abs() > 1e-9;
      final steps = offAxis ? (run / 0.25).ceil().clamp(1, 400) : 1;
      for (var k = 0; k < steps; k++) {
        final t0 = k / steps, t1 = (k + 1) / steps;
        final xa = b.x0 + dx * t0, ya = b.y0 + dy * t0;
        final xb = b.x0 + dx * t1, yb = b.y0 + dy * t1;
        // The width goes across the run, not around it: a member along the grid
        // is 2.25 m long and 0.25 m wide, not 2.50 by 0.50.
        final alongX = (xb - xa).abs() >= (yb - ya).abs();
        out.add(
          B3Box(
            'beam',
            math.min(xa, xb) - (alongX ? 0 : bw),
            math.max(xa, xb) + (alongX ? 0 : bw),
            math.min(ya, yb) - (alongX ? bw : 0),
            math.max(ya, yb) + (alongX ? bw : 0),
            soffit - dep,
            soffit,
          ),
        );
      }
    }

    // The columns the plan placed by hand, at the project's column size: no
    // design covers them, so there is no designed section to draw, and drawing
    // one would be a section the app made up. They stand where he put them, or
    // they are not drawn at all.
    for (final c in model.drawnColumns ?? const <DrawnColumn>[]) {
      if (!plan.inPlan(c.xM, c.yM)) continue;
      if (soffit <= below) continue;
      out.add(
        B3Box(
          'column',
          c.xM - half,
          c.xM + half,
          c.yM - half,
          c.yM + half,
          below,
          soffit,
        ),
      );
    }

    // Beams along each grid line, inside the plan and stopped at column faces.
    for (var j = 0; j < model.yLines.length; j++) {
      final y = model.yLines[j];
      final dep = depthOf('X${j + 1}');
      final bw = widthOf('X${j + 1}') / 2;
      for (var i = 0; i < model.xLines.length - 1; i++) {
        final xa = model.xLines[i] + (i == 0 ? 0 : half);
        final xb =
            model.xLines[i + 1] - (i + 2 == model.xLines.length ? 0 : half);
        if (!plan.inPlan((xa + xb) / 2, y)) continue;
        out.add(B3Box('beam', xa, xb, y - bw, y + bw, soffit - dep, soffit));
      }
    }
    for (var i = 0; i < model.xLines.length; i++) {
      final x = model.xLines[i];
      final dep = depthOf('Y${i + 1}');
      final bw = widthOf('Y${i + 1}') / 2;
      for (var j = 0; j < model.yLines.length - 1; j++) {
        final ya = model.yLines[j] + (j == 0 ? 0 : half);
        final yb =
            model.yLines[j + 1] - (j + 2 == model.yLines.length ? 0 : half);
        if (!plan.inPlan(x, (ya + yb) / 2)) continue;
        out.add(B3Box('beam', x - bw, x + bw, ya, yb, soffit - dep, soffit));
      }
    }
  }

  // The walls and the footings the project holds, when it holds any. Nothing
  // is invented for a model that has none: no wall appears, no footing appears,
  // and the view says which of the two it is drawing.
  // The wall the camera meets most squarely, when the view is asked to open
  // one. It is his wall, opened for the look, not a wall drawn where he drew
  // none: with the shaft closed the room behind it is a black band, and this
  // is the same opening the stair's tower needed. One wall at a time, chosen
  // from the camera, so a man turning the model always looks through one.
  final camX = math.cos(yaw) + math.sin(yaw);
  final camY = math.cos(yaw) - math.sin(yaw);
  String? openWall;
  if (cutWalls) {
    var best = -1.0;
    for (final w in model.walls ?? const <WallNode>[]) {
      final horizontal = (w.y1 - w.y0).abs() < 1e-9;
      final facing = horizontal ? camY.abs() : camX.abs();
      if (facing > best) {
        best = facing;
        openWall = w.id;
      }
    }
  }
  // A wall stands on every storey, from that storey's own level to its top:
  // the same wall, once per floor. It used to stand from the ground to one
  // storey's height and stop, so a five-storey building showed walls on the
  // ground floor alone.
  for (final w in model.walls ?? const <WallNode>[]) {
    final half = w.thicknessM / 2;
    final horizontal = (w.y1 - w.y0).abs() < 1e-9;
    for (var f = 0; f < levels.length; f++) {
      if (shownFloors != null &&
          shownFloors.isNotEmpty &&
          !shownFloors.contains(f)) {
        continue;
      }
      // The storey the wall was drawn on, when the model says: a wall on the
      // second storey is not a wall on the first. A model that does not say
      // keeps the old picture, where the wall stands on every storey.
      if (w.floor != null && w.floor != f) continue;
      final bottom = f == 0 ? 0.0 : levels[f - 1];
      final top = math.min(bottom + w.heightM, levels[f]);
      if (top <= bottom + 1e-9) continue;
      out.add(
        B3Box(
          'wall',
          horizontal ? math.min(w.x0, w.x1) : math.min(w.x0, w.x1) - half,
          horizontal ? math.max(w.x0, w.x1) : math.max(w.x0, w.x1) + half,
          horizontal ? math.min(w.y0, w.y1) - half : math.min(w.y0, w.y1),
          horizontal ? math.max(w.y0, w.y1) + half : math.max(w.y0, w.y1),
          bottom,
          top,
          cutAway: cutWalls && w.id == openWall,
        ),
      );
    }
  }
  final columnsById = {for (final c in model.columns) c.id: c};
  for (final f in model.footings ?? const <FootingNode>[]) {
    // A footing that resolves to no column has no place to be drawn: it stays
    // in the model, and the screen names it instead of putting it somewhere
    // plausible. The resolution is read from the footing's own code, so a pad
    // built by hand - as the placement judge builds them - resolves too.
    final column = f.columnId != null
        ? columnsById[f.columnId]
        : columnsById['C${columnNumberIn(f.id)}'];
    if (column == null) continue;
    // Its top flush with the ground and its depth below it, so the view from
    // above shows its footprint and the view from below shows the mass.
    out.add(B3Box('footing', f.x0, f.x1, f.y0, f.y1, -f.depthM, 0));
  }

  // The section. A plane across X is the one a real section is taken on: it
  // passes through a line of columns, so the beams and the columns are cut with
  // the plates and their faces stack into one dark band. A plane across Y cuts
  // the plates and the beams that run the other way, and no column at all,
  // unless it happens to fall on a column line.
  if (cutX != null) {
    final kept = <B3Box>[];
    for (final b in out) {
      if (b.x0 >= cutX - 1e-9) continue;
      if (b.x1 <= cutX + 1e-9) {
        kept.add(b);
      } else {
        kept.add(
          B3Box(
            b.kind,
            b.x0,
            cutX,
            b.y0,
            b.y1,
            b.z0,
            b.z1,
            cut: true,
            cutOnX: true,
          ),
        );
      }
    }
    return kept;
  }
  if (cutY != null) {
    // Keep what is behind the plane, shorten what it crosses, and mark the
    // shortened boxes so their cut faces are filled.
    final cut = <B3Box>[];
    for (final b in out) {
      if (b.y0 >= cutY - 1e-9) continue;
      if (b.y1 <= cutY + 1e-9) {
        cut.add(b);
      } else {
        cut.add(B3Box(b.kind, b.x0, b.x1, b.y0, cutY, b.z0, b.z1, cut: true));
      }
    }
    out
      ..clear()
      ..addAll(cut);
  }

  // The height plane: a horizontal cut the engineer slides up and down, so the
  // building opens floor by floor instead of showing its roof. Everything above
  // it is gone, what crosses it is shortened and marked, and what is below it is
  // untouched.
  if (cutZ == null) return out;
  final above = <B3Box>[];
  for (final b in out) {
    if (b.z0 >= cutZ - 1e-9) continue;
    if (b.z1 <= cutZ + 1e-9) {
      above.add(b);
    } else {
      above.add(
        B3Box(
          b.kind,
          b.x0,
          b.x1,
          b.y0,
          b.y1,
          b.z0,
          cutZ,
          cut: true,
          cutOnZ: true,
        ),
      );
    }
  }
  return above;
}

/// The order the painter draws the boxes in, back to front.
///
/// One exception, which the cut-away needs: when a wall is drawn open, the
/// stair is painted last, over whatever stands between it and the camera. At
/// some angles a beam or the slab band of the floor above sits exactly on the
/// line of sight, and no single opening in the tower's walls can clear it. The
/// stair is the thing this view exists to show, so it is drawn as a section
/// draws it, through the structure, and the screen says so.
List<B3Box> painterOrder(
  List<B3Box> boxes,
  double yaw, {
  double pitch = Building3DPainter.defaultPitch,
}) {
  var bx0 = double.infinity, bx1 = -double.infinity;
  var by0 = double.infinity, by1 = -double.infinity;
  for (final b in boxes) {
    bx0 = math.min(bx0, b.x0);
    bx1 = math.max(bx1, b.x1);
    by0 = math.min(by0, b.y0);
    by1 = math.max(by1, b.y1);
  }
  final ccx = (bx0 + bx1) / 2, ccy = (by0 + by1) / 2;
  final cs = math.cos(yaw), sn = math.sin(yaw);
  (double, double) rot(double x, double y) {
    final dx = x - ccx, dy = y - ccy;
    return (ccx + dx * cs - dy * sn, ccy + dx * sn + dy * cs);
  }

  // The camera sits above and in front, so a box is nearer the larger
  // x + y + z is, in the turned frame. Height carries its full weight, or the
  // floors interleave and an upper slab is painted over by a lower one. With a
  // pitch the depth is measured along the eye direction itself, which is the
  // same measure at the default pitch and the right one under the building.
  final phi = pitch.clamp(-89.0, 89.0) * math.pi / 180;
  final theta = math.pi / 4 - yaw;
  final ex = math.cos(theta) * math.cos(phi);
  final ey = math.sin(theta) * math.cos(phi);
  final ez = math.sin(phi);
  // At the default pitch the key is the sum it always was, not the same sum
  // multiplied out: a grid is full of boxes at equal depth, and a key that
  // rounds differently breaks those ties the other way and reshuffles the
  // per-element tones.
  final legacy = (pitch - Building3DPainter.defaultPitch).abs() < 1e-9;
  // The key is the box's farthest point, not its middle: the corner of the
  // box that is furthest from the eye. A plate and the member it carries
  // touch, so their middles are far apart while their far corners are not: a
  // beam under a roof sits a depth below the plate's own far corner, so the
  // beam is painted first and the plate covers it. Sorted by the middle, a
  // beam at the near edge of a cell came out after the plate it is under and
  // drew its top over the roof, which is the pale strip he saw on the roof.
  // The nearest corner would go the other way and let a plate swallow the
  // members of its own storey, so the far corner is the one that holds.
  double key(B3Box b) {
    var far = double.infinity;
    for (final x in [b.x0, b.x1]) {
      for (final y in [b.y0, b.y1]) {
        final (rx, ry) = rot(x, y);
        for (final z in [b.z0, b.z1]) {
          final k = legacy ? rx + ry + z : rx * ex + ry * ey + z * ez;
          if (k < far) far = k;
        }
      }
    }
    return far;
  }

  final cutAwayOn = boxes.any((b) => b.cutAway);
  // The storey a box belongs to: the plate it hangs under, or the plate it is.
  // A plate has to be painted after the members of its own storey, or a member
  // at the near edge of a bay is nearer the eye than the plate's far corner and
  // its top is drawn across the roof - the pale strip he saw. It must not be
  // painted after the storey above it either: a plate under the floor that
  // stands on it leaves the building open to the sky.
  final tops = [
    for (final b in boxes)
      if (b.kind == 'slab') b.z1,
  ]..sort();
  int storeyOf(B3Box b) {
    for (var i = 0; i < tops.length; i++) {
      if (b.z1 <= tops[i] + 1e-6) return i;
    }
    return tops.length;
  }

  int kindOrder(B3Box b) {
    var tier = b.kind == 'slab' ? 1 : 0;
    if (cutAwayOn && (b.kind == 'stair' || b.kind == 'landing')) tier += 2;
    return tier;
  }

  return [...boxes]..sort((a, b) {
    final byStorey = storeyOf(a).compareTo(storeyOf(b));
    if (byStorey != 0) return byStorey;
    final byKind = kindOrder(a).compareTo(kindOrder(b));
    return byKind != 0 ? byKind : key(a).compareTo(key(b));
  });
}

/// Isometric projection of the boxes, flat shaded, painted back to front.
class Building3DPainter extends CustomPainter {
  Building3DPainter({
    required this.boxes,
    this.wireframe = false,
    required this.ink,
    required this.soft,
    required this.ground,
    this.sitePolygon,
    this.siteTriangles,
    this.yaw = 0.0,
    this.pitch = defaultPitch,
    this.zoom = 1.0,
    this.pan = Offset.zero,
    this.showGround = true,
    this.markers = const [],
    this.labelStyle,
    this.selected,
    this.selectionColor = const Color(0xFFB26A00),
    this.stairBay,
    this.stairEdges = const [],
    this.stairCutX,
    this.stairCutY,
  });

  final List<B3Box> boxes;
  final Color ink, soft, ground;

  /// Edges only: no face is filled, no formwork mark is drawn, and every edge
  /// of every box is drawn, hidden ones included. A wireframe is a reading of
  /// the geometry, not a picture of the concrete, and it is the only view in
  /// which a box behind another box can still be counted.
  final bool wireframe;

  /// The part the man tapped, drawn over the picture so the sentence under it
  /// has something to point at, and the colour it is drawn in: an outline in
  /// the ink of the page disappears into the box it is meant to mark.
  final B3Box? selected;
  final Color selectionColor;

  /// His site in plan, when the project has one: the ground is drawn on the
  /// shape he surveyed instead of a rectangle around it.
  final List<SitePoint>? sitePolygon;

  /// The same site as triangles, so the surface is filled piece by piece.
  final List<List<SitePoint>>? siteTriangles;

  /// The bay he marked for the stair, so the opening's edge can be drawn. Null
  /// when he marked none, and then no edge is drawn. Each entry is one floor's
  /// slab: the level it is poured to, and the soffit underneath it.
  final PlanRect? stairBay;
  final List<(double, double)> stairEdges;

  /// The section planes, so the opening's edge is taken away with the rest of
  /// the structure in front of them instead of being drawn across the cut.
  final double? stairCutX;
  final double? stairCutY;

  /// Turned about the plan's centre, so a man can walk round the building
  /// instead of only looking at one face of it.
  final double yaw;

  /// The camera's height above the horizon, in degrees. [defaultPitch] is the
  /// height this picture has always been taken from: below zero the camera is
  /// under the ground and looks up at the soffits, and it stops just short of
  /// each pole, where "up" would have no direction left.
  final double pitch;

  final double zoom;

  /// The picture slid across the frame, in pixels, after the fit: the whole
  /// building stays in frame at zero, and a man who has slid it can put it back
  /// with the reset.
  final Offset pan;

  /// Whether the ground is a surface or only a line. On, it is the surface the
  /// floors are measured against and it hides what is buried under it; off, it
  /// is a grade line and the footings and their depth can be seen. It is on by
  /// default, so the picture he knows does not change.
  final bool showGround;

  final List<B3Marker> markers;
  final TextStyle? labelStyle;

  /// asin(1/sqrt(3)), the elevation at which the coefficients this painter used
  /// before it had a pitch (0.866 across, 0.5 in plan, 1 up) are exactly what a
  /// camera at that height projects. Holding it as the default is what keeps the
  /// default picture the same picture to the pixel.
  static const double defaultPitch = 35.264389682754654;

  /// The two coefficients the default picture was drawn with: 0.866 across and
  /// 0.5 in plan, with the height unscaled.
  static const double _legacyCos = 0.866;
  static const double _legacySin = 0.5;

  /// The page the picture is drawn on. A light page needs a darker body and
  /// stronger edges, or a white building on white ground is barely there: the
  /// light theme drew the model as faint grey shapes with no edge, which is the
  /// screen's whole content gone rather than a label.
  bool get _lightPage => ground.computeLuminance() > 0.5;

  /// The body tone, mixed from the page and the ink rather than typed as a
  /// colour.
  ///
  /// It used to be a fixed warm grey. On the black palette that drew a white
  /// building on a black page: the body was the only thing in the frame not
  /// taken from the theme, so it read as a box pasted onto the screen. Mixed
  /// from the page and the ink it is a dark concrete on a dark page and a light
  /// concrete on a light one, and it always separates from its ground by the
  /// same step in both themes.
  Color get _bodyTone => Color.lerp(ground, ink, _lightPage ? 0.24 : 0.30)!;

  /// Edge and hairline alphas, stronger on a light page for the same reason.
  /// On a dark page the body is the lightest thing in the frame, and a beam seen
  /// against the soffit behind it is two whites a shade apart: the edges are one
  /// step stronger there, because on that page they are what draws the parts.
  double _edge(double dark) => _lightPage
      ? (dark * 1.8).clamp(0.0, 0.95)
      : (dark * 1.35).clamp(0.0, 0.95);

  Color _body(String kind, int seed, {double shade = 0}) {
    // The kind decides how far the body is pulled toward the ink. On a light
    // page that is a small pull - the concrete is already darker than its
    // ground - and on a dark page it is a large one: there the body is the
    // lightest thing in the frame, a beam seen against the soffit behind it is
    // two whites a shade apart, and the parts have to be pulled apart by kind
    // before the picture reads. The slab stays the darkest of them, so a beam
    // always reads against the plate it sits under.
    final base = _lightPage
        ? switch (kind) {
            'column' => 0.06,
            'beam' => 0.02,
            'slab' => 0.0,
            'wall' => 0.05,
            'footing' => 0.30,
            _ => 0.02,
          }
        : switch (kind) {
            'column' => 0.42,
            'beam' => 0.30,
            'slab' => 0.0,
            'wall' => 0.36,
            'footing' => 0.22,
            _ => 0.10,
          };
    final jitter = ((seed * 37) % 7 - 3) * 0.012;
    final k = (base + jitter + shade).clamp(0.0, 1.0);
    return Color.lerp(_bodyTone, ink, k)!;
  }

  /// Where a point of the model lands on the canvas, and the box the drawing is
  /// fitted into. The same arithmetic answers "what is under this finger": a
  /// hit test that measured the frame a second way would drift from the
  /// drawing the first time either of them changed.
  B3Fit _fit(Size size) {
    var bx0 = double.infinity, bx1 = -double.infinity;
    var by0 = double.infinity, by1 = -double.infinity;
    for (final b in boxes) {
      bx0 = math.min(bx0, b.x0);
      bx1 = math.max(bx1, b.x1);
      by0 = math.min(by0, b.y0);
      by1 = math.max(by1, b.y1);
    }
    final ccx = (bx0 + bx1) / 2, ccy = (by0 + by1) / 2;

    // The camera. Azimuth and elevation give one eye direction; the screen's
    // right and up are built from it, so every box is projected by the same
    // two vectors and the picture turns as one piece.
    final theta = math.pi / 4 - yaw;
    final phi = pitch.clamp(-89.0, 89.0) * math.pi / 180;
    final cosPhi = math.cos(phi), sinPhi = math.sin(phi);
    final cosT = math.cos(theta), sinT = math.sin(theta);
    final ex = cosT * cosPhi, ey = sinT * cosPhi, ez = sinPhi;
    final rx = sinT, ry = -cosT, rz = 0.0;
    final ux = ey * rz - ez * ry,
        uy = ez * rx - ex * rz,
        uz = ex * ry - ey * rx;

    // The default pitch keeps the coefficients this painter used before it had
    // a pitch, evaluated the same way and in the same order, so the default
    // picture is not merely the same to the eye but the same to the pixel: the
    // owner's goldens of the cut-away are compared against it.
    final legacy = (pitch - defaultPitch).abs() < 1e-9;
    final cs = math.cos(yaw), sn = math.sin(yaw);
    (double, double) proj(double x, double y, double z) {
      final dx = x - ccx, dy = y - ccy;
      if (legacy) {
        final rx = ccx + dx * cs - dy * sn;
        final ry = ccy + dx * sn + dy * cs;
        return ((rx - ry) * _legacyCos, (rx + ry) * _legacySin - z);
      }
      return (dx * rx + dy * ry + z * rz, dx * ux + dy * uy + z * uz);
    }

    // The inverse at z = 0, from the same coefficients: two linear equations in
    // dx and dy, solved rather than approximated, so the point under the finger
    // is the point the finger is on.
    (double, double)? unproj(double px, double py) {
      if (legacy) {
        final a = px / _legacyCos;
        final b = py / _legacySin;
        final rxp = (a + b) / 2, ryp = (b - a) / 2;
        final ax = rxp - ccx, by = ryp - ccy;
        return (ax * cs + by * sn + ccx, -ax * sn + by * cs + ccy);
      }
      final det = rx * uy - ry * ux;
      if (det.abs() < 1e-9) return null;
      final dx = (px * uy - py * ry) / det;
      final dy = (py * rx - px * ux) / det;
      return (dx + ccx, dy + ccy);
    }

    // The frame. At the default pitch it is measured from the top corners, as
    // it always was, so the default picture is unchanged; off that pitch the
    // soffits and the foot of the building are in the frame too, or a view from
    // below would be cropped.
    // A box below the ground is a footing, and the frame has to hold it: the
    // default fit is measured from the top corners only, which is what keeps the
    // default picture identical, and it is widened to the bottom the moment
    // something is actually below zero.
    final belowGround = boxes.any((b) => b.z0 < -1e-9);
    final legacyFit = legacy && !belowGround;
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final b in boxes) {
      for (final x in [b.x0, b.x1]) {
        for (final y in [b.y0, b.y1]) {
          for (final z in legacyFit ? [b.z1] : [b.z0, b.z1]) {
            final (px, py) = proj(x, y, z);
            if (px < minX) minX = px;
            if (px > maxX) maxX = px;
            if (py < minY) minY = py;
            if (py > maxY) maxY = py;
          }
        }
      }
    }
    final w = math.max(0.001, maxX - minX);
    final h = math.max(0.001, maxY - minY);
    final scale =
        math.min(size.width * 0.88 / w, size.height * 0.88 / h) * zoom;
    final ox = size.width / 2 - (minX + maxX) / 2 * scale + pan.dx;
    final oy = size.height / 2 - (minY + maxY) / 2 * scale + pan.dy;

    return B3Fit._(
      proj,
      unproj,
      scale,
      ox,
      oy,
      bx0,
      bx1,
      by0,
      by1,
      ex,
      ey,
      ez,
    );
  }

  /// Where a plan point is drawn. The forward half of [planAt], public so a
  /// test can project a point and invert it back.
  Offset? projectAt(double x, double y, double z, Size size) {
    if (boxes.isEmpty) return null;
    return _fit(size).at(x, y, z);
  }

  /// The plan point under a screen point, on the ground plane.
  ///
  /// Used by a drag: the picture is a projection, and moving a member by the
  /// finger's pixels instead of by the plan they cover would move it by a
  /// different distance at every zoom and every pitch.
  Offset? planAt(Offset local, Size size) {
    if (boxes.isEmpty) return null;
    return _fit(size).atGround(local);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (boxes.isEmpty) return;
    final fit = _fit(size);
    final p = fit.at;
    final bx0 = fit.bx0, bx1 = fit.bx1, by0 = fit.by0, by1 = fit.by1;
    final scale = fit.scale;
    final ex = fit.ex, ey = fit.ey, ez = fit.ez;

    final sorted = painterOrder(boxes, yaw, pitch: pitch);

    Path quad(Offset a, Offset b, Offset c, Offset d) => Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(d.dx, d.dy)
      ..close();

    // The ground the building stands on. Without it the model reads as a set
    // of plates hovering in space: the eye has nothing to measure the floors
    // against. A pale quad under the plan and a soft shadow just inside it, both
    // flat, so neither invents light that would hide a missing wall.
    // His site when the project has one: the ground is filled triangle by
    // triangle from the outline, because a polygon filled as one path takes the
    // winding of its vertices and a site drawn clockwise comes out inside out.
    final siteTris = sitePolygon;
    final groundQuad = siteTris != null && siteTris.length >= 3
        ? (Path()
            ..addPolygon([for (final q in siteTris) p(q.x, q.y, q.z)], true))
        : quad(
            p(bx0 - 1.2, by0 - 1.2, 0),
            p(bx1 + 1.2, by0 - 1.2, 0),
            p(bx1 + 1.2, by1 + 1.2, 0),
            p(bx0 - 1.2, by1 + 1.2, 0),
          );
    // The ground is a surface to measure the floors against, and it is drawn
    // solid enough to read as one. When the project holds footings there is
    // something under it, and a solid ground would hide exactly the thing the
    // view is supposed to show, so it is drawn as a pale wash with its outline
    // instead.
    final hasFootings = boxes.any((b) => b.kind == 'footing');
    if (showGround) {
      final wash = Paint()
        ..color = ground.withValues(alpha: hasFootings ? 0.10 : 0.38);
      final tris = siteTriangles;
      if (tris != null && tris.isNotEmpty) {
        for (final t in tris) {
          canvas.drawPath(
            Path()
              ..moveTo(
                p(t[0].x, t[0].y, t[0].z).dx,
                p(t[0].x, t[0].y, t[0].z).dy,
              )
              ..lineTo(
                p(t[1].x, t[1].y, t[1].z).dx,
                p(t[1].x, t[1].y, t[1].z).dy,
              )
              ..lineTo(
                p(t[2].x, t[2].y, t[2].z).dx,
                p(t[2].x, t[2].y, t[2].z).dy,
              )
              ..close(),
            wash,
          );
        }
      } else {
        canvas.drawPath(groundQuad, wash);
      }
      final shadowQuad = quad(
        p(bx0 - 0.1, by0 - 0.1, 0),
        p(bx1 + 0.1, by0 - 0.1, 0),
        p(bx1 + 0.1, by1 + 0.1, 0),
        p(bx0 - 0.1, by1 + 0.1, 0),
      );
      canvas.drawPath(shadowQuad, Paint()..color = ink.withValues(alpha: 0.09));
      if (hasFootings) {
        canvas.drawPath(
          groundQuad,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = ink.withValues(alpha: _edge(0.18)),
        );
      }
    }
    // The ground is either a surface or a grade: a solid ground hides the
    // footings and their depth, and no ground at all leaves them floating with
    // nothing to say where the ground level is. So when it is off, the line it
    // stood on stays, heavier than the wash it replaces, and its corners are
    // ticked so the plane is still read as a plane in a perspective view.
    final gradePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = ink.withValues(alpha: _edge(0.55));
    if (!showGround) {
      canvas.drawPath(groundQuad, gradePaint);
      const tick = 0.9;
      for (final (x, y) in [
        (bx0 - 1.2, by0 - 1.2),
        (bx1 + 1.2, by0 - 1.2),
        (bx1 + 1.2, by1 + 1.2),
        (bx0 - 1.2, by1 + 1.2),
      ]) {
        canvas.drawLine(p(x, y, 0), p(x, y, -tick), gradePaint);
      }
    }

    var seed = 0;
    for (final b in sorted) {
      // A box whose outward face is drawn open is skipped here and nowhere else:
      // it stays in the model, the plan draws it, and the section plane still
      // cuts it. Only the 3D view looks past it.
      if (b.cutAway) continue;
      seed++;
      final topTone = _body(b.kind, seed);
      final frontTone = _body(b.kind, seed, shade: 0.16);
      final sideTone = _body(b.kind, seed, shade: 0.30);
      final poche = Color.lerp(frontTone, ink, 0.80)!;

      final x0 = b.x0, x1 = b.x1, y0 = b.y0, y1 = b.y1, z0 = b.z0, z1 = b.z1;
      // The six faces, in the order this picture has always drawn them: the top,
      // then the two sides the old fixed camera could see. A face turned away
      // from the eye is dropped here, which is what lets the camera go behind
      // the building and under it without the picture turning inside out.
      final faces = <_Face>[
        _Face('z', 1, [
          p(x0, y0, z1),
          p(x1, y0, z1),
          p(x1, y1, z1),
          p(x0, y1, z1),
        ], topTone),
        _Face('z', -1, [
          p(x0, y0, z0),
          p(x1, y0, z0),
          p(x1, y1, z0),
          p(x0, y1, z0),
        ], topTone),
        _Face('y', 1, [
          p(x0, y1, z1),
          p(x1, y1, z1),
          p(x1, y1, z0),
          p(x0, y1, z0),
        ], frontTone),
        _Face('y', -1, [
          p(x0, y0, z1),
          p(x1, y0, z1),
          p(x1, y0, z0),
          p(x0, y0, z0),
        ], frontTone),
        _Face('x', 1, [
          p(x1, y0, z1),
          p(x1, y1, z1),
          p(x1, y1, z0),
          p(x1, y0, z0),
        ], sideTone),
        _Face('x', -1, [
          p(x0, y0, z1),
          p(x0, y1, z1),
          p(x0, y1, z0),
          p(x0, y0, z0),
        ], sideTone),
      ];

      if (wireframe) {
        final edge = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = ink.withValues(alpha: 0.42);
        for (final f in faces) {
          canvas.drawPath(
            quad(f.points[0], f.points[1], f.points[2], f.points[3]),
            edge,
          );
        }
        continue;
      }

      bool visible(_Face f) => switch (f.axis) {
        'z' => f.sign * ez > 0,
        'y' => f.sign * ey > 0,
        _ => f.sign * ex > 0,
      };

      bool isCutFace(_Face f) =>
          b.cut &&
          (b.cutOnZ
              // A box the height plane cut shows the plane itself: the top face
              // it now has is the cut, and it is filled the way a section fills
              // the face it cut.
              ? (f.axis == 'z' && f.sign > 0)
              : (b.cutOnX && f.axis == 'x' && f.sign > 0) ||
                    (!b.cutOnX && f.axis == 'y' && f.sign > 0));

      final shown = faces.where(visible).toList();

      // Fills first, then the marks on them, then the edges: an edge drawn
      // before a neighbouring face would be half covered by that face's fill.
      final paths = <_Face, Path>{};
      for (final f in shown) {
        final path = quad(f.points[0], f.points[1], f.points[2], f.points[3]);
        paths[f] = path;
        canvas.drawPath(path, Paint()..color = isCutFace(f) ? poche : f.tone);
      }

      // Formwork: board marks every 150 mm on a vertical face, and panel joints
      // every 1.2 m on a soffit or a top, drawn inside the face so they stop at
      // its edges. This is what makes it read as concrete and not as a fill.
      const board = 0.15, panel = 1.2;
      final markPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = ink.withValues(alpha: 0.05);
      final topMark = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = ink.withValues(alpha: 0.035);
      for (final f in shown) {
        if (isCutFace(f)) continue;
        final path = paths[f]!;
        canvas.save();
        canvas.clipPath(path);
        if (f.axis == 'z') {
          for (var x = b.x0 + panel; x < b.x1 - 1e-9; x += panel) {
            canvas.drawLine(p(x, b.y0, z1), p(x, b.y1, z1), topMark);
          }
          for (var y = b.y0 + panel; y < b.y1 - 1e-9; y += panel) {
            canvas.drawLine(p(b.x0, y, z1), p(b.x1, y, z1), topMark);
          }
        } else {
          final atY = f.axis == 'y' ? (f.sign > 0 ? y1 : y0) : null;
          final atX = f.axis == 'x' ? (f.sign > 0 ? x1 : x0) : null;
          for (var z = b.z0 + board; z < b.z1 - 1e-9; z += board) {
            final a = atY != null ? p(x0, atY, z) : p(atX!, y0, z);
            final c = atY != null ? p(x1, atY, z) : p(atX!, y1, z);
            canvas.drawLine(a, c, markPaint);
          }
        }
        canvas.restore();
      }

      for (final f in shown) {
        final path = paths[f]!;
        if (isCutFace(f)) {
          final thin = math.max(0.0, 6.0 - (b.z1 - b.z0) * scale);
          if (thin > 0) {
            canvas.drawPath(
              path,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = thin
                ..strokeJoin = StrokeJoin.miter
                ..color = poche,
            );
          }
        }
      }

      // Every face keeps its own edge, and a plate keeps a heavier one. One
      // flat tone per face left a slab edge, a beam and a column face reading as
      // the same grey where they met, so the geometry could not be followed; the
      // line is a boundary, not a highlight, and it is thick enough to survive
      // at 360 dp where a hairline looks like a rendering fault.
      final edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeJoin = StrokeJoin.round
        ..color = ink.withValues(alpha: _edge(0.30));
      for (final f in shown) {
        canvas.drawPath(paths[f]!, edge);
      }
      if (b.kind == 'slab') {
        _Face? top;
        for (final f in shown) {
          if (f.axis == 'z' && f.sign > 0) {
            top = f;
            break;
          }
        }
        if (top != null) {
          canvas.drawPath(
            paths[top]!,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.3
              ..color = ink.withValues(alpha: _edge(0.55)),
          );
        }
      }
    }

    // What the model has to say, drawn in the model and on top of it: a column
    // that failed carries its own number where it stands, so the number is found
    // by looking at the building and not by reading a table beside it.
    for (final m in markers) {
      final at = p(m.x, m.y, m.z);
      if (m.failed) {
        canvas.drawCircle(at, 9, Paint()..color = m.color);
        canvas.drawCircle(
          at,
          9,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = ink.withValues(alpha: 0.75),
        );
      } else {
        canvas.drawCircle(at, 3.2, Paint()..color = m.color);
        continue;
      }
      // A number only where it is needed: a failing column carries its code in
      // the model. Every column labelled turns the model into a table.
      if (!m.failed) continue;
      final style = (labelStyle ?? const TextStyle()).copyWith(
        color: ground,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      );
      final tp = TextPainter(
        text: TextSpan(text: m.label, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final origin = Offset(at.dx - tp.width / 2, at.dy - tp.height / 2);
      tp.paint(canvas, origin);
    }

    // The part he tapped, drawn as the twelve edges of its box: the sentence
    // under the picture names it, and the picture has to say which part it
    // names. An outline and not a fill, so the part is still read as itself.
    final sel = selected;
    if (sel != null) {
      final corners = [
        for (final x in [sel.x0, sel.x1])
          for (final y in [sel.y0, sel.y1])
            for (final z in [sel.z0, sel.z1]) p(x, y, z),
      ];
      // The hull of the eight corners, so the part is washed as well as
      // outlined: a hairline on a pale box is not a mark anybody finds.
      final hull = <Offset>[];
      for (final c in corners) {
        hull.removeWhere((q) => q == c);
        hull.add(c);
      }
      final washed = Path()..addPolygon(_hull(hull), true);
      canvas.drawPath(
        washed,
        Paint()..color = selectionColor.withValues(alpha: 0.18),
      );
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..color = selectionColor;
      void edge(
        double ax,
        double ay,
        double az,
        double bx,
        double by,
        double bz,
      ) => canvas.drawLine(p(ax, ay, az), p(bx, by, bz), stroke);
      for (final y in [sel.y0, sel.y1]) {
        for (final z in [sel.z0, sel.z1]) {
          edge(sel.x0, y, z, sel.x1, y, z);
        }
      }
      for (final x in [sel.x0, sel.x1]) {
        for (final z in [sel.z0, sel.z1]) {
          edge(x, sel.y0, z, x, sel.y1, z);
        }
      }
      for (final x in [sel.x0, sel.x1]) {
        for (final y in [sel.y0, sel.y1]) {
          edge(x, y, sel.z0, x, y, sel.z1);
        }
      }
    }

    // The stair opening's edge, at every floor. The slabs are cut around the bay
    // he marked, and seen from below a cut slab and a slab that ends read the
    // same; the rim is what makes it an opening. It is the edge of the void he
    // marked - no element is added, and its four corners are the bay's own.
    final marked = stairBay;
    if (marked == null) return;
    // The section planes take the opening's edge away the way they take the
    // boxes away: what is in front of the plane is gone, and the edge that lay
    // on the plane goes with it, because the cut face is already drawn.
    var x0 = marked.x0, x1 = marked.x1, y0 = marked.y0, y1 = marked.y1;
    var cutXEdge = false, cutYEdge = false;
    if (stairCutX != null) {
      if (x0 >= stairCutX! - 1e-9) return;
      if (x1 > stairCutX! - 1e-9) {
        x1 = stairCutX!;
        cutXEdge = true;
      }
    }
    if (stairCutY != null) {
      if (y0 >= stairCutY! - 1e-9) return;
      if (y1 > stairCutY! - 1e-9) {
        y1 = stairCutY!;
        cutYEdge = true;
      }
    }
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round
      ..color = ink.withValues(alpha: _edge(0.55));
    for (final (top, soffit) in stairEdges) {
      // Both edges of the cut: the rim of the opening in the floor's top, and
      // the rim of its soffit under it. Between them the throat, so the hole
      // reads as a hole and not as a rectangle laid on a plate.
      for (final z in [top, soffit]) {
        final c = [p(x0, y0, z), p(x1, y0, z), p(x1, y1, z), p(x0, y1, z)];
        for (final (i, j, gone) in [
          (0, 1, false),
          (1, 2, cutXEdge),
          (2, 3, cutYEdge),
          (3, 0, false),
        ]) {
          if (gone) continue;
          canvas.drawLine(c[i], c[j], rim);
        }
      }
      for (final (cx, cy, gone) in [
        (x0, y0, false),
        (x1, y0, cutXEdge),
        (x1, y1, cutXEdge || cutYEdge),
        (x0, y1, cutYEdge),
      ]) {
        if (gone) continue;
        canvas.drawLine(p(cx, cy, top), p(cx, cy, soffit), rim);
      }
    }
  }

  /// What is under a point on the canvas, or null where there is nothing. The
  /// boxes are tested front first - the order they are painted in, reversed -
  /// and the first whose outline holds the point wins, so he picks the part he
  /// can see and not the one buried behind it.
  B3Box? pick(Offset at, Size size) {
    if (boxes.isEmpty) return null;
    final fit = _fit(size);
    for (final b in painterOrder(boxes, yaw, pitch: pitch).reversed) {
      var minX = double.infinity, maxX = -double.infinity;
      var minY = double.infinity, maxY = -double.infinity;
      for (final x in [b.x0, b.x1]) {
        for (final y in [b.y0, b.y1]) {
          for (final z in [b.z0, b.z1]) {
            final q = fit.at(x, y, z);
            if (q.dx < minX) minX = q.dx;
            if (q.dx > maxX) maxX = q.dx;
            if (q.dy < minY) minY = q.dy;
            if (q.dy > maxY) maxY = q.dy;
          }
        }
      }
      if (at.dx >= minX - 0.5 &&
          at.dx <= maxX + 0.5 &&
          at.dy >= minY - 0.5 &&
          at.dy <= maxY + 0.5) {
        return b;
      }
    }
    return null;
  }

  bool shouldRepaint(covariant Building3DPainter old) =>
      old.boxes != boxes ||
      old.yaw != yaw ||
      old.pitch != pitch ||
      old.zoom != zoom ||
      old.pan != pan ||
      old.showGround != showGround ||
      old.selected != selected ||
      old.markers != markers;
}

/// One face of a box: which axis it faces, which way, its four projected
/// corners, and the tone it is filled with.
class _Face {
  const _Face(this.axis, this.sign, this.points, this.tone);
  final String axis;
  final int sign;
  final List<Offset> points;
  final Color tone;
}

/// The plan, orthographic and from straight above, so the outline is read as an
/// outline. No perspective: in an isometric a rectangle and an L can be made to
/// look alike, and the first thing the plan has to show is that it is not a
/// rectangle.
class BuildingPlanPainter extends CustomPainter {
  BuildingPlanPainter({
    required this.model,
    required this.ink,
    required this.soft,
    required this.ground,
  });

  final BuildingModel model;
  final Color ink, soft, ground;

  @override
  void paint(Canvas canvas, Size size) {
    final plan = BuildingPlan(model);
    final boxes = buildBuildingBoxes(model, onlyFloor: 0);

    var minX = 0.0, maxX = model.widthM;
    var minY = 0.0, maxY = model.depthM;

    final scale = math.min(
      size.width * 0.82 / (maxX - minX),
      size.height * 0.82 / (maxY - minY),
    );
    final ox = size.width / 2 - (minX + maxX) / 2 * scale;
    final oy = size.height / 2 - (minY + maxY) / 2 * scale;
    Offset p(double x, double y) =>
        Offset(ox + x * scale, oy + (maxY + minY - y) * scale);

    Rect r(PlanRect q) => Rect.fromPoints(p(q.x0, q.y1), p(q.x1, q.y0));

    // The floor plate he entered.
    for (final q in plan.rects) {
      canvas.drawRect(r(q), Paint()..color = Color.lerp(ground, soft, 0.12)!);
    }

    // Beams as bars, the tower's walls, the stair's treads, columns as solids.
    for (final box in boxes) {
      final q = PlanRect(box.x0, box.y0, box.x1, box.y1);
      switch (box.kind) {
        case 'beam':
          canvas.drawRect(
            r(q),
            Paint()..color = Color.lerp(ground, soft, 0.42)!,
          );
        case 'footing':
          canvas.drawRect(
            r(q),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..color = ink.withValues(alpha: 0.45),
          );
        case 'wall':
          canvas.drawRect(
            r(q),
            Paint()..color = Color.lerp(ground, soft, 0.55)!,
          );
        case 'stair':
        case 'landing':
          canvas.drawRect(
            r(q),
            Paint()..color = Color.lerp(ground, soft, 0.34)!,
          );
        case 'column':
          canvas.drawRect(r(q), Paint()..color = ink.withValues(alpha: 0.72));
      }
    }

    // The outline he entered, drawn as the plan's own edge.
    final fp = plan.footprint;
    final rp = Path()
      ..moveTo(p(fp.x0, fp.y1).dx, p(fp.x0, fp.y1).dy)
      ..lineTo(p(fp.x1, fp.y1).dx, p(fp.x1, fp.y1).dy)
      ..lineTo(p(fp.x1, fp.y0).dx, p(fp.x1, fp.y0).dy)
      ..lineTo(p(fp.x0, fp.y0).dx, p(fp.x0, fp.y0).dy)
      ..close();
    canvas.drawPath(
      rp,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.4, 0.10 * scale)
        ..color = ink.withValues(alpha: 0.75),
    );

    // The outline itself: heavy, and computed from the rectangles rather than
    // assumed, so a step that is not there cannot be drawn.
    final o = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.square
      ..color = ink;
    for (final (x0, y0, x1, y1) in plan.outline) {
      canvas.drawLine(p(x0, y0), p(x1, y1), o);
    }
  }

  @override
  bool shouldRepaint(covariant BuildingPlanPainter old) => old.model != model;
}

/// The building in a box, for a screen or a render harness.
class Building3D extends StatelessWidget {
  const Building3D({
    super.key,
    required this.model,
    this.onlyFloor,
    this.floors,
    this.cutY,
    this.cutX,
    this.cutZ,
    this.hideTopSlab = false,
    this.selected,
    this.selectionColor = const Color(0xFFB26A00),
    this.cutWalls = false,
    this.yaw = 0.0,
    this.pitch = Building3DPainter.defaultPitch,
    this.zoom = 1.0,
    this.pan = Offset.zero,
    this.showGround = true,
    this.wireframe = false,
    this.markers = const [],
    this.labelStyle,
    this.view = BuildingView.isometric,
    required this.ground,
    required this.soft,
    required this.ink,
  });
  final BuildingModel model;
  final int? onlyFloor;

  /// The floors on the screen when there is more than one of them: one, two, or
  /// any set, empty or null for the whole building.
  final Set<int>? floors;

  /// The part the man tapped, drawn over the picture, and the colour it is
  /// marked in.
  final B3Box? selected;
  final Color selectionColor;

  final double? cutY;
  final double? cutX;

  /// The height the building is cut at: everything above it is gone.
  final double? cutZ;

  /// The roof taken off, so the floor under it is seen from above.
  final bool hideTopSlab;

  /// One of his walls drawn open, the one the camera meets most squarely, so
  /// the room behind it is seen instead of a closed box. A look, not geometry:
  /// the wall stays in the model, the plan draws it, and the section cuts it.
  final bool cutWalls;
  final double yaw;

  /// The camera's height above the horizon, in degrees: see
  /// [Building3DPainter.defaultPitch].
  final double pitch;
  final double zoom;

  /// The picture slid across the frame, in pixels: see [Building3DPainter.pan].
  final Offset pan;

  /// Whether the ground is a surface or a grade line: see
  /// [Building3DPainter.showGround].
  final bool showGround;

  /// Edges only: see [Building3DPainter.wireframe].
  final bool wireframe;

  final List<B3Marker> markers;
  final TextStyle? labelStyle;
  final BuildingView view;
  final Color ground, soft, ink;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: view == BuildingView.plan ? 1.0 : 1.15,
    child: CustomPaint(
      painter: view == BuildingView.plan
          ? BuildingPlanPainter(
              model: model,
              ink: ink,
              soft: soft,
              ground: ground,
            )
          : Building3DPainter(
              wireframe: wireframe,
              boxes: buildBuildingBoxes(
                model,
                onlyFloor: onlyFloor,
                floors: floors,
                cutY: cutY,
                cutX: cutX,
                cutZ: cutZ,
                hideTopSlab: hideTopSlab,
                cutWalls: cutWalls,
                yaw: yaw,
              ),
              sitePolygon: model.siteGeometry?.outline,
              siteTriangles: model.siteGeometry?.triangles,
              yaw: yaw,
              pitch: pitch,
              zoom: zoom,
              pan: pan,
              showGround: showGround,
              selected: selected,
              selectionColor: selectionColor,
              markers: markers,
              labelStyle: labelStyle,
              stairBay: BuildingPlan(model).stairVoid,
              // Only the floors that are on the screen: a single floor drawn on
              // its own has one opening, not a stack of frames over nothing.
              // The floors are the same ones buildBuildingBoxes draws: the
              // floor chip is 0-based, and floor f is poured at levelOf(f + 1).
              stairEdges: BuildingPlan(model).stairVoid == null
                  ? const []
                  : [
                      for (final f in [
                        if (onlyFloor != null)
                          onlyFloor!.clamp(0, model.floors - 1)
                        else
                          for (var f = 0; f < model.floors; f++) f,
                      ])
                        (
                          model.levelOf(f + 1),
                          model.levelOf(f + 1) - model.slabThicknessM,
                        ),
                    ],
              stairCutX: cutX,
              stairCutY: cutY,
              ink: ink,
              soft: soft,
              ground: ground,
            ),
    ),
  );
}

enum BuildingView { isometric, plan }

/// The frame the picture is drawn in: the projection, the fit, and the box the
/// drawing is measured against. One place, so the drawing and the hit test can
/// never disagree about where a part is.
class B3Fit {
  const B3Fit._(
    this._proj,
    this._unproj,
    this.scale,
    this.ox,
    this.oy,
    this.bx0,
    this.bx1,
    this.by0,
    this.by1,
    this.ex,
    this.ey,
    this.ez,
  );

  final (double, double) Function(double x, double y, double z) _proj;

  /// The inverse of [_proj] on the ground plane: what a screen point covers.
  final (double, double)? Function(double px, double py) _unproj;
  final double scale, ox, oy;
  final double bx0, bx1, by0, by1;

  /// The eye direction: which face of a box is the one turned toward the camera.
  final double ex, ey, ez;

  Offset at(double x, double y, double z) {
    final (px, py) = _proj(x, y, z);
    return Offset(ox + px * scale, oy + py * scale);
  }

  /// The plan point under a screen point, on the ground plane.
  ///
  /// A finger that moves 40 px on the ground has to move a member by the plan
  /// distance those 40 px cover, not by 40 px of finger: the picture is a
  /// projection, so a drag needs its inverse. Null when the camera looks along
  /// the plane, where the inverse does not exist.
  Offset? atGround(Offset screen) {
    final inv = _unproj;
    if (inv == null) return null;
    final q = inv((screen.dx - ox) / scale, (screen.dy - oy) / scale);
    return q == null ? null : Offset(q.$1, q.$2);
  }
}

/// The convex hull of a handful of points, clockwise. The eight corners of a box
/// arrive in no useful order, and a polygon drawn in the order they come out
/// crosses itself and fills the wrong part of the picture.
List<Offset> _hull(List<Offset> points) {
  if (points.length < 3) return points;
  final sorted = [...points]
    ..sort((a, b) {
      final byX = a.dx.compareTo(b.dx);
      return byX != 0 ? byX : a.dy.compareTo(b.dy);
    });
  double cross(Offset o, Offset a, Offset b) =>
      (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  final lower = <Offset>[];
  for (final q in sorted) {
    while (lower.length >= 2 &&
        cross(lower[lower.length - 2], lower.last, q) <= 0) {
      lower.removeLast();
    }
    lower.add(q);
  }
  final upper = <Offset>[];
  for (final q in sorted.reversed) {
    while (upper.length >= 2 &&
        cross(upper[upper.length - 2], upper.last, q) <= 0) {
      upper.removeLast();
    }
    upper.add(q);
  }
  lower.removeLast();
  upper.removeLast();
  return [...lower, ...upper];
}
