import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../building_model.dart';

// The building as a picture, built from boxes.
//
// Geometry first: every box here is a real element with real dimensions taken
// from the model, and the painter only projects them. A wrong plan is wrong at
// every quality level, so the shading stays plain: flat faces, one tone per face
// direction, no lighting that could hide a missing wall.
//
// The plan is not a rectangle. A back arm the full width of the grid, a front
// arm two bays wide, and a stair tower that steps out past the back arm's end:
// three rectangles, one outline, and the outline steps in and out. The balcony
// is its own slab projecting from the front edge with a rail standing on that
// slab's edge, and the stair sits inside the tower's walls, in a void through
// every slab, so it is contained by something and can be seen.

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
    this.cutAway = false,
  });
  final String
  kind; // column, beam, slab, wall, balcony, railing, stair, landing
  final double x0, x1, y0, y1, z0, z1;

  /// True when this box was shortened by the section plane, so its front face is
  /// the cut face and gets the poché a section is read by.
  final bool cut;

  /// True when the section plane cuts across X instead of across Y, so the cut
  /// face is the box's side and not its front.
  final bool cutOnX;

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

/// The plan: three rectangles on the grid, so every step lands on a column line.
class BuildingPlan {
  BuildingPlan(this.model)
    : back = PlanRect(
        0,
        model.yLines[model.yLines.length - 2],
        model.widthM,
        model.depthM,
      ),
      front = PlanRect(
        0,
        0,
        model.xLines[model.xLines.length - 2],
        model.yLines[model.yLines.length - 2],
      ),
      tower = PlanRect(
        model.widthM,
        model.yLines[model.yLines.length - 2],
        model.widthM + 3.0,
        model.depthM,
      );

  final BuildingModel model;

  /// The long arm across the back, at full depth, which the stair tower
  /// continues past the grid's last line.
  final PlanRect back;

  /// The front arm, two bays wide: it stops at the second to last grid line,
  /// and that stop is the step in the outline.
  final PlanRect front;

  /// The stair tower, stepped out past the back arm's end and as deep as it.
  final PlanRect tower;

  List<PlanRect> get rects => [back, front, tower];

  /// The balcony: its own slab leaving one long facade, one bay wide. It leaves
  /// the facade the view looks at, so a balcony is seen as a balcony and not as
  /// a box behind a roof.
  PlanRect get balcony {
    final xs = model.xLines;
    return PlanRect(
      xs[1],
      model.depthM,
      math.min(xs[2], model.widthM),
      model.depthM + 1.4,
    );
  }

  /// The stair shaft inside the tower, clear of its walls.
  PlanRect get stairShaft =>
      PlanRect(tower.x0 + 0.2, tower.y0 + 0.4, tower.x1 - 0.2, tower.y1 - 0.4);

  /// The stairwell void: the shaft, open through every slab so the stair is seen
  /// and not roofed over.
  PlanRect get stairVoid => stairShaft;

  bool inPlan(double x, double y) => rects.any((r) => r.contains(x, y));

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
/// a stair void is drawn as slab and not as slab with a transparent square.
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
  double? cutY,
  double? cutX,
  double yaw = 0,
}) {
  final plan = BuildingPlan(model);
  final out = <B3Box>[];
  final levels = [
    for (var f = 1; f <= model.floors; f++) f * model.storeyHeightM,
  ];
  final half = model.columnSideM / 2;
  final slabZ = model.slabThicknessM;
  final bw = model.beamWidthM / 2;
  final depths = model.beamDepthPerLine;
  double depthOf(String line) =>
      (depths[line] ?? model.beamDepthM * 1000) / 1000;

  for (var f = 0; f < levels.length; f++) {
    if (onlyFloor != null && onlyFloor >= 0 && onlyFloor != f) continue;
    final top = levels[f];
    final soffit = top - slabZ;
    final below = f == 0 ? 0.0 : levels[f - 1];

    // Slabs, one per rectangle, at the real thickness. The tower's slab is open
    // over the stair: a stairwell void, so the stair inside is a stair and not a
    // roof.
    for (final r in plan.rects) {
      final pieces = identical(r, plan.tower)
          ? _withHole(r, plan.stairVoid)
          : [r];
      for (final p in pieces) {
        out.add(B3Box('slab', p.x0, p.x1, p.y0, p.y1, soffit, top));
      }
    }

    // Columns at every grid intersection that falls inside the plan.
    for (final x in model.xLines) {
      for (final y in model.yLines) {
        if (!plan.inPlan(x, y)) continue;
        if (soffit > below) {
          out.add(
            B3Box(
              'column',
              x - half,
              x + half,
              y - half,
              y + half,
              below,
              soffit,
            ),
          );
        }
      }
    }

    // Beams along each grid line, inside the plan and stopped at column faces.
    for (var j = 0; j < model.yLines.length; j++) {
      final y = model.yLines[j];
      final dep = depthOf('X${j + 1}');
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
      for (var j = 0; j < model.yLines.length - 1; j++) {
        final ya = model.yLines[j] + (j == 0 ? 0 : half);
        final yb =
            model.yLines[j + 1] - (j + 2 == model.yLines.length ? 0 : half);
        if (!plan.inPlan(x, (ya + yb) / 2)) continue;
        out.add(B3Box('beam', x - bw, x + bw, ya, yb, soffit - dep, soffit));
      }
    }

    // The balcony: one slab of its own, leaving the front edge and cantilevered,
    // so its underside is seen; then a rail standing on that slab's own edge, a
    // solid upstand with a continuous cap over it. A rail outside the slab is
    // debris, and a row of blocks is not a rail.
    final b = plan.balcony;
    const balZ = 0.20, railH = 1.05, railT = 0.10, capH = 0.05, capT = 0.03;
    out.add(B3Box('balcony', b.x0, b.x1, b.y0, b.y1, top - balZ, top));
    // The edge beam along the three open sides and the two corbels under it at
    // the column faces, both taken from the model: a 1.4 m cantilever without an
    // edge beam is not what a fixer builds, and a cantilever that reads as a
    // floating plate is a drawing that hides the structure.
    const edgeW = 0.20;
    final edgeTop = top - balZ;
    final edgeBot = edgeTop - balZ;
    out.add(B3Box('beam', b.x0, b.x1, b.y1 - edgeW, b.y1, edgeBot, edgeTop));
    out.add(
      B3Box('beam', b.x0, b.x0 + edgeW, b.y0, b.y1 - edgeW, edgeBot, edgeTop),
    );
    out.add(
      B3Box('beam', b.x1 - edgeW, b.x1, b.y0, b.y1 - edgeW, edgeBot, edgeTop),
    );
    final corbW = model.columnSideM;
    const corbH = 0.25, corbD = 0.45;
    for (final cx in [b.x0, b.x1]) {
      out.add(
        B3Box(
          'column',
          cx - corbW / 2,
          cx + corbW / 2,
          b.y0 + model.columnSideM / 2,
          b.y0 + model.columnSideM / 2 + corbD,
          edgeBot - corbH,
          edgeBot,
        ),
      );
    }
    // The rail runs the three open sides and stops at the facade, so it stands
    // on the slab's own edge and its ends meet the building it hangs from.
    final yf = b.y1 - railT;
    out.add(B3Box('railing', b.x0, b.x1, yf, b.y1, top, top + railH));
    out.add(B3Box('railing', b.x0, b.x0 + railT, b.y0, yf, top, top + railH));
    out.add(B3Box('railing', b.x1 - railT, b.x1, b.y0, yf, top, top + railH));
    out.add(
      B3Box(
        'railing',
        b.x0 - capT,
        b.x1 + capT,
        yf,
        b.y1 + capT,
        top + railH,
        top + railH + capH,
      ),
    );
    out.add(
      B3Box(
        'railing',
        b.x0 - capT,
        b.x0 + railT,
        b.y0,
        yf,
        top + railH,
        top + railH + capH,
      ),
    );
    out.add(
      B3Box(
        'railing',
        b.x1 - railT,
        b.x1 + capT,
        b.y0,
        yf,
        top + railH,
        top + railH + capH,
      ),
    );

    // The stair tower's walls: three of them, full storey height, and the fourth
    // side left open to the building, which is where the stair is entered. They
    // are what makes the tower a tower and the stair a stair inside it.
    final t = plan.tower;
    const wallT = 0.20;
    // The wall drawn open is the one the line of sight actually crosses, not
    // always the front one: a fixed opening left the flights behind a solid wall
    // at most angles, and choosing by which face the camera faces picked the
    // wrong wall wherever two faces tied. The camera looks along
    // (cos y + sin y, cos y - sin y) in the model's own axes, so the wall to open
    // is whichever of the tower's three that ray from the stair meets first.
    final camX = math.cos(yaw) + math.sin(yaw);
    final camY = math.cos(yaw) - math.sin(yaw);
    final shaftCx = (plan.stairShaft.x0 + plan.stairShaft.x1) / 2;
    final shaftCy = (plan.stairShaft.y0 + plan.stairShaft.y1) / 2;
    final candidates = <String, double>{
      if (camX > 1e-6) 'end': (t.x1 - shaftCx) / camX,
      if (camY > 1e-6) 'front': (t.y1 - shaftCy) / camY,
      if (camY < -1e-6) 'back': (t.y0 - shaftCy) / camY,
    };
    final open = candidates.isEmpty
        ? 'front'
        : candidates.entries.reduce((a, b) => a.value <= b.value ? a : b).key;
    out.add(
      B3Box(
        'wall',
        t.x1 - wallT,
        t.x1,
        t.y0,
        t.y1,
        below,
        top,
        cutAway: open == 'end',
      ),
    );
    out.add(
      B3Box(
        'wall',
        t.x0,
        t.x1,
        t.y0,
        t.y0 + wallT,
        below,
        top,
        cutAway: open == 'back',
      ),
    );
    out.add(
      B3Box(
        'wall',
        t.x0,
        t.x1,
        t.y1 - wallT,
        t.y1,
        below,
        top,
        cutAway: open == 'front',
      ),
    );

    // The stair: two flights and a landing per storey, inside the shaft and
    // inside the tower's footprint by construction, running up the tower's
    // length with the flights side by side and a landing at half height.
    final s = plan.stairShaft;
    final rise = model.storeyHeightM;
    const treads = 9;
    final midX = (s.x0 + s.x1) / 2;
    // A going and a rise a stair actually has, rather than the shaft divided
    // into nine. Dividing the shaft gave a tread 0.67 m deep against a 0.17 m
    // rise, a ramp with sawteeth: the flights read as shelves rather than as a
    // stair, and the landing had nowhere to be. At 0.28 m going and half a
    // storey of rise per flight the run is 2.52 m, which leaves the rest of the
    // shaft for the half landing, where a stair's landing belongs.
    const going = 0.28;
    final stepRise = rise / (treads * 2);
    final flightRun = going * treads;
    for (var k = 0; k < treads; k++) {
      final z = below + stepRise * (k + 1);
      out.add(
        B3Box(
          'stair',
          s.x0,
          midX,
          s.y0 + going * k,
          s.y0 + going * (k + 1),
          math.max(below, z - stepRise),
          z,
        ),
      );
    }
    out.add(
      B3Box(
        'landing',
        s.x0,
        s.x1,
        s.y0 + flightRun,
        s.y1,
        below + rise / 2 - 0.15,
        below + rise / 2,
      ),
    );
    for (var k = 0; k < treads; k++) {
      final z = below + rise / 2 + stepRise * (k + 1);
      out.add(
        B3Box(
          'stair',
          midX,
          s.x1,
          s.y0 + going * (treads - 1 - k),
          s.y0 + going * (treads - k),
          z - stepRise,
          z,
        ),
      );
    }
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
  if (cutY == null) return out;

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
  return cut;
}

/// The order the painter draws the boxes in, back to front.
///
/// One exception, which the cut-away needs: when a wall is drawn open, the
/// stair is painted last, over whatever stands between it and the camera. At
/// some angles a beam or the slab band of the floor above sits exactly on the
/// line of sight, and no single opening in the tower's walls can clear it. The
/// stair is the thing this view exists to show, so it is drawn as a section
/// draws it, through the structure, and the screen says so.
List<B3Box> painterOrder(List<B3Box> boxes, double yaw) {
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
  // floors interleave and an upper slab is painted over by a lower one.
  double key(B3Box b) {
    final (rx, ry) = rot(b.cx, b.cy);
    return rx + ry + b.cz;
  }

  final cutAwayOn = boxes.any((b) => b.cutAway);
  int kindOrder(B3Box b) {
    if (!cutAwayOn) return 0;
    return (b.kind == 'stair' || b.kind == 'landing') ? 1 : 0;
  }

  return [...boxes]..sort((a, b) {
    final byKind = kindOrder(a).compareTo(kindOrder(b));
    return byKind != 0 ? byKind : key(a).compareTo(key(b));
  });
}

/// Isometric projection of the boxes, flat shaded, painted back to front.
class Building3DPainter extends CustomPainter {
  Building3DPainter({
    required this.boxes,
    required this.ink,
    required this.soft,
    required this.ground,
    this.yaw = 0.0,
    this.zoom = 1.0,
    this.markers = const [],
    this.labelStyle,
  });

  final List<B3Box> boxes;
  final Color ink, soft, ground;

  /// Turned about the plan's centre, so a man can walk round the building
  /// instead of only looking at one face of it.
  final double yaw;
  final double zoom;
  final List<B3Marker> markers;
  final TextStyle? labelStyle;

  static const double _cos = 0.866;
  static const double _sin = 0.5;

  /// Cast concrete, not a neutral grey: a warm grey body, a darker face in
  /// shade, and a per element shift small enough to read as one material and
  /// large enough that a whole plate is not one flat colour.
  static const _concreteTop = Color(0xFFC5C4BF);

  Color _body(String kind, int seed, {double shade = 0}) {
    final base = switch (kind) {
      'column' => 0.06,
      'beam' => 0.02,
      'slab' => 0.0,
      'wall' => 0.02,
      'balcony' => 0.01,
      'railing' => 0.08,
      'stair' => 0.04,
      'landing' => 0.03,
      _ => 0.02,
    };
    final jitter = ((seed * 37) % 7 - 3) * 0.012;
    final k = (base + jitter + shade).clamp(0.0, 1.0);
    return Color.lerp(_concreteTop, ink, k)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (boxes.isEmpty) return;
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

    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final b in boxes) {
      for (final x in [b.x0, b.x1]) {
        for (final y in [b.y0, b.y1]) {
          final (rx, ry) = rot(x, y);
          final px = (rx - ry) * _cos;
          final py = (rx + ry) * _sin - b.z1;
          if (px < minX) minX = px;
          if (px > maxX) maxX = px;
          if (py < minY) minY = py;
          if (py > maxY) maxY = py;
        }
      }
    }
    final w = math.max(0.001, maxX - minX);
    final h = math.max(0.001, maxY - minY);
    final scale =
        math.min(size.width * 0.88 / w, size.height * 0.88 / h) * zoom;
    final ox = size.width / 2 - (minX + maxX) / 2 * scale;
    final oy = size.height / 2 - (minY + maxY) / 2 * scale;

    Offset p(double x, double y, double z) {
      final (rx, ry) = rot(x, y);
      return Offset(
        ox + (rx - ry) * _cos * scale,
        oy + ((rx + ry) * _sin - z) * scale,
      );
    }

    final sorted = painterOrder(boxes, yaw);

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
    final groundQuad = quad(
      p(bx0 - 1.2, by0 - 1.2, 0),
      p(bx1 + 1.2, by0 - 1.2, 0),
      p(bx1 + 1.2, by1 + 1.2, 0),
      p(bx0 - 1.2, by1 + 1.2, 0),
    );
    canvas.drawPath(
      groundQuad,
      Paint()..color = ground.withValues(alpha: 0.38),
    );
    final shadowQuad = quad(
      p(bx0 - 0.1, by0 - 0.1, 0),
      p(bx1 + 0.1, by0 - 0.1, 0),
      p(bx1 + 0.1, by1 + 0.1, 0),
      p(bx0 - 0.1, by1 + 0.1, 0),
    );
    canvas.drawPath(shadowQuad, Paint()..color = ink.withValues(alpha: 0.09));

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
      final top = quad(
        p(b.x0, b.y0, b.z1),
        p(b.x1, b.y0, b.z1),
        p(b.x1, b.y1, b.z1),
        p(b.x0, b.y1, b.z1),
      );
      final frontFace = quad(
        p(b.x0, b.y1, b.z1),
        p(b.x1, b.y1, b.z1),
        p(b.x1, b.y1, b.z0),
        p(b.x0, b.y1, b.z0),
      );
      final side = quad(
        p(b.x1, b.y0, b.z1),
        p(b.x1, b.y1, b.z1),
        p(b.x1, b.y1, b.z0),
        p(b.x1, b.y0, b.z0),
      );

      final poche = Color.lerp(frontTone, ink, 0.80)!;
      canvas.drawPath(top, Paint()..color = topTone);
      canvas.drawPath(
        frontFace,
        Paint()..color = b.cut && !b.cutOnX ? poche : frontTone,
      );
      canvas.drawPath(
        side,
        Paint()..color = b.cut && b.cutOnX ? poche : sideTone,
      );

      // Formwork: board marks every 150 mm on a vertical face, and panel joints
      // every 1.2 m on a soffit or a top, drawn inside the face so they stop at
      // its edges. This is what makes it read as concrete and not as a fill.
      const board = 0.15, panel = 1.2;
      final markPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = ink.withValues(alpha: 0.05);
      for (final face in [frontFace, side]) {
        if (b.cut && (b.cutOnX ? face == side : face == frontFace)) continue;
        canvas.save();
        canvas.clipPath(face);
        for (var z = b.z0 + board; z < b.z1 - 1e-9; z += board) {
          final a = p(b.x0, b.y1, z), c = p(b.x1, b.y1, z);
          final a2 = p(b.x1, b.y0, z), c2 = p(b.x1, b.y1, z);
          canvas.drawLine(
            face == frontFace ? a : a2,
            face == frontFace ? c : c2,
            markPaint,
          );
        }
        canvas.restore();
      }
      canvas.save();
      canvas.clipPath(top);
      final topMark = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = ink.withValues(alpha: 0.035);
      for (var x = b.x0 + panel; x < b.x1 - 1e-9; x += panel) {
        canvas.drawLine(p(x, b.y0, b.z1), p(x, b.y1, b.z1), topMark);
      }
      for (var y = b.y0 + panel; y < b.y1 - 1e-9; y += panel) {
        canvas.drawLine(p(b.x0, y, b.z1), p(b.x1, y, b.z1), topMark);
      }
      canvas.restore();

      if (b.cut) {
        final thin = math.max(0.0, 6.0 - (b.z1 - b.z0) * scale);
        if (thin > 0) {
          canvas.drawPath(
            b.cutOnX ? side : frontFace,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = thin
              ..strokeJoin = StrokeJoin.miter
              ..color = poche,
          );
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
        ..color = ink.withValues(alpha: 0.30);
      canvas.drawPath(top, edge);
      canvas.drawPath(frontFace, edge);
      canvas.drawPath(side, edge);
      if (b.kind == 'slab' || b.kind == 'balcony') {
        canvas.drawPath(
          top,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3
            ..color = ink.withValues(alpha: 0.55),
        );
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
  }

  @override
  bool shouldRepaint(covariant Building3DPainter old) => old.boxes != boxes;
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
    final b = plan.balcony;

    var minX = 0.0, maxX = math.max(model.widthM, plan.tower.x1);
    var minY = 0.0, maxY = math.max(model.depthM, b.y1);

    final scale = math.min(
      size.width * 0.82 / (maxX - minX),
      size.height * 0.82 / (maxY - minY),
    );
    final ox = size.width / 2 - (minX + maxX) / 2 * scale;
    final oy = size.height / 2 - (minY + maxY) / 2 * scale;
    Offset p(double x, double y) =>
        Offset(ox + x * scale, oy + (maxY + minY - y) * scale);

    Rect r(PlanRect q) => Rect.fromPoints(p(q.x0, q.y1), p(q.x1, q.y0));

    // The floor plate, then the balcony, so the balcony reads as leaving the
    // outline and not as part of it.
    for (final q in plan.rects) {
      canvas.drawRect(r(q), Paint()..color = Color.lerp(ground, soft, 0.12)!);
    }
    canvas.drawRect(r(b), Paint()..color = Color.lerp(ground, soft, 0.30)!);

    // Beams as bars, the tower's walls, the stair's treads, columns as solids.
    for (final box in boxes) {
      final q = PlanRect(box.x0, box.y0, box.x1, box.y1);
      switch (box.kind) {
        case 'beam':
          canvas.drawRect(
            r(q),
            Paint()..color = Color.lerp(ground, soft, 0.42)!,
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

    // The balcony's rail: a line standing on the slab's own edge.
    final rp = Path()
      ..moveTo(p(b.x0, b.y1).dx, p(b.x0, b.y1).dy)
      ..lineTo(p(b.x1, b.y1).dx, p(b.x1, b.y1).dy)
      ..lineTo(p(b.x1, b.y0).dx, p(b.x1, b.y0).dy)
      ..lineTo(p(b.x0, b.y0).dx, p(b.x0, b.y0).dy);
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
    this.cutY,
    this.cutX,
    this.yaw = 0.0,
    this.zoom = 1.0,
    this.markers = const [],
    this.labelStyle,
    this.view = BuildingView.isometric,
    required this.ground,
    required this.soft,
    required this.ink,
  });
  final BuildingModel model;
  final int? onlyFloor;
  final double? cutY;
  final double? cutX;
  final double yaw;
  final double zoom;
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
              boxes: buildBuildingBoxes(
                model,
                onlyFloor: onlyFloor,
                cutY: cutY,
                cutX: cutX,
                yaw: yaw,
              ),
              yaw: yaw,
              zoom: zoom,
              markers: markers,
              labelStyle: labelStyle,
              ink: ink,
              soft: soft,
              ground: ground,
            ),
    ),
  );
}

enum BuildingView { isometric, plan }
