import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../building_model.dart';

// The building as a picture, built from boxes.
//
// Geometry first: every box here is a real element with real dimensions taken
// from the model, and the painter only projects them. A wrong plan is wrong at
// every quality level, so the shading is deliberately plain: flat faces, one
// tone per face direction, no lighting tricks that could hide a missing wall.
//
// The plan is not a rectangle. It is a set of wings, which is how a building
// stops being a box: the main rectangle plus an inset wing that shares one
// edge, so the outline steps in and out. A balcony projects from one edge on
// one floor, and the stair sits in its own shaft with its flights and landings
// drawn as the steps they are.

/// One element of the model, axis aligned, in metres.
class B3Box {
  const B3Box(this.kind, this.x0, this.x1, this.y0, this.y1, this.z0, this.z1);
  final String kind; // column, beam, slab, wing, balcony, railing, stair, landing
  final double x0, x1, y0, y1, z0, z1;

  double get cx => (x0 + x1) / 2;
  double get cy => (y0 + y1) / 2;
  double get cz => (z0 + z1) / 2;
}

/// A rectangle in plan.
class PlanRect {
  const PlanRect(this.x0, this.y0, this.x1, this.y1);
  final double x0, y0, x1, y1;
  /// Inclusive: a grid line ON the edge of the plan is inside it, and a column
  /// sits on that line. An exclusive test drops every edge column and leaves a
  /// building standing on its interior columns only.
  bool contains(double x, double y) =>
      x >= x0 - 1e-6 && x <= x1 + 1e-6 && y >= y0 - 1e-6 && y <= y1 + 1e-6;
}

/// The building's plan: a main rectangle and a wing that shares an edge with
/// it, which is what makes the outline step.
class BuildingPlan {
  BuildingPlan(this.model)
      : main = PlanRect(0, 0, model.widthM * 0.66, model.depthM),
        notch = PlanRect(model.widthM * 0.66, 0, model.widthM, model.depthM * 0.55),
        wing = PlanRect(model.widthM, model.depthM * 0.55 - 4.0, model.widthM + 4.0, model.depthM * 0.55);

  final BuildingModel model;

  /// The plan is an L, not a rectangle: the long arm, then a shorter arm that
  /// steps in, then a wing that steps out again. Three rectangles, one outline,
  /// and the outline is what a man sees first.
  final PlanRect main;
  final PlanRect notch;
  final PlanRect wing;

  List<PlanRect> get rects => [main, notch, wing];

  /// The balcony hangs off the front edge of the long arm, where it is seen.
  PlanRect get balcony {
    final xs = model.xLines;
    final x0 = xs.length > 1 ? xs[1] : model.widthM * 0.3;
    final w = math.min(3.0, model.widthM - x0);
    return PlanRect(x0, model.depthM, x0 + w, model.depthM + 1.4);
  }

  /// The stair shaft, cut into the wing so it is visible from outside.
  PlanRect get stairShaft =>
      PlanRect(wing.x0 + 0.6, wing.y0 + 0.6, wing.x0 + 3.4, wing.y0 + 4.4);

  bool inPlan(double x, double y) =>
      rects.any((r) => r.contains(x, y));
}

/// Every box the picture is made of.
/// [cutY] truncates every slab at that plan coordinate, so the floors behind
/// the cut are open to the eye. A stack of slabs seen from above shows only its
/// top slab: the floor below is hidden by the floor above, and a picture that
/// hides four of five floors is not a picture of the building. The cut is a
/// section, which is also what he asked to be able to look through.
List<B3Box> buildBuildingBoxes(BuildingModel model, {int? onlyFloor, double? cutY}) {
  final plan = BuildingPlan(model);
  final out = <B3Box>[];
  final levels = [for (var f = 1; f <= model.floors; f++) f * model.storeyHeightM];
  final half = model.columnSideM / 2;
  final slabZ = model.slabThicknessM;
  final bw = model.beamWidthM / 2;
  final depths = model.beamDepthPerLine;
  double depthOf(String line) => (depths[line] ?? model.beamDepthM * 1000) / 1000;

  for (var f = 0; f < levels.length; f++) {
    if (onlyFloor != null && onlyFloor >= 0 && onlyFloor != f) continue;
    final top = levels[f];
    final soffit = top - slabZ;
    final below = f == 0 ? 0.0 : levels[f - 1];

    // Slabs, one per wing, at the real thickness.
    for (final r in plan.rects) {
      final y1 = cutY == null ? r.y1 : math.min(r.y1, cutY);
      if (y1 > r.y0) out.add(B3Box('slab', r.x0, r.x1, r.y0, y1, soffit, top));
    }

    // Columns at every grid intersection that falls inside the plan.
    for (final x in model.xLines) {
      for (final y in model.yLines) {
        if (!plan.inPlan(x, y)) continue;
        if (soffit > below) {
          out.add(B3Box('column', x - half, x + half, y - half, y + half, below, soffit));
        }
      }
    }

    // Beams along each grid line, inside the plan and stopped at column faces.
    for (var j = 0; j < model.yLines.length; j++) {
      final y = model.yLines[j];
      final dep = depthOf('X${j + 1}');
      for (var i = 0; i < model.xLines.length - 1; i++) {
        final xa = model.xLines[i] + (i == 0 ? 0 : half);
        final xb = model.xLines[i + 1] - (i + 2 == model.xLines.length ? 0 : half);
        final mid = (xa + xb) / 2;
        if (!plan.inPlan(mid, y)) continue;
        out.add(B3Box('beam', xa, xb, y - bw, y + bw, soffit - dep, soffit));
      }
    }
    for (var i = 0; i < model.xLines.length; i++) {
      final x = model.xLines[i];
      final dep = depthOf('Y${i + 1}');
      for (var j = 0; j < model.yLines.length - 1; j++) {
        final ya = model.yLines[j] + (j == 0 ? 0 : half);
        final yb = model.yLines[j + 1] - (j + 2 == model.yLines.length ? 0 : half);
        final mid = (ya + yb) / 2;
        if (!plan.inPlan(x, mid)) continue;
        out.add(B3Box('beam', x - bw, x + bw, ya, yb, soffit - dep, soffit));
      }
    }

    // The balcony: a slab hanging off the front edge, at the first floor and
    // every floor above, with a solid railing on its three open sides.
    if (f >= 0) {
      final b = plan.balcony;
      out.add(B3Box('balcony', b.x0, b.x1, b.y0, b.y1, top - 0.15, top));
      out.add(B3Box('railing', b.x0, b.x1, b.y1 - 0.08, b.y1, top, top + 1.0));
      out.add(B3Box('railing', b.x0, b.x0 + 0.08, b.y0, b.y1, top, top + 1.0));
      out.add(B3Box('railing', b.x1 - 0.08, b.x1, b.y0, b.y1, top, top + 1.0));
    }

    // The stair: two flights and a landing per storey, inside the shaft.
    final s = plan.stairShaft;
    final rise = model.storeyHeightM;
    const treads = 9;
    final run = (s.y1 - s.y0) / 2;
    final stepRise = rise / (treads * 2);
    for (var t = 0; t < treads; t++) {
      final z = below + stepRise * (t + 1);
      out.add(B3Box('stair', s.x0, s.x0 + (s.x1 - s.x0) / 2, s.y0 + run * t / treads,
          s.y0 + run * (t + 1) / treads, z - stepRise, z));
    }
    out.add(B3Box('landing', s.x0, s.x1, s.y0 + run, s.y1, below + rise / 2 - 0.15, below + rise / 2));
    for (var t = 0; t < treads; t++) {
      final z = below + rise / 2 + stepRise * (t + 1);
      out.add(B3Box('stair', s.x0 + (s.x1 - s.x0) / 2, s.x1, s.y1 - run * (t + 1) / treads,
          s.y1 - run * t / treads, z - stepRise, z));
    }
  }
  return out;
}

/// Isometric projection of the boxes, flat shaded, painted back to front.
class Building3DPainter extends CustomPainter {
  Building3DPainter({required this.boxes, required this.ink, required this.soft, required this.ground});

  final List<B3Box> boxes;
  final Color ink, soft, ground;

  static const double _cos = 0.866;
  static const double _sin = 0.5;

  @override
  void paint(Canvas canvas, Size size) {
    if (boxes.isEmpty) return;
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    var maxZ = 0.0;
    for (final b in boxes) {
      for (final x in [b.x0, b.x1]) {
        for (final y in [b.y0, b.y1]) {
          final px = (x - y) * _cos;
          final py = (x + y) * _sin - b.z1;
          if (px < minX) minX = px;
          if (px > maxX) maxX = px;
          if (py < minY) minY = py;
          if (py > maxY) maxY = py;
        }
      }
      if (b.z1 > maxZ) maxZ = b.z1;
    }
    final w = math.max(0.001, maxX - minX);
    final h = math.max(0.001, maxY - minY);
    final scale = math.min(size.width * 0.86 / w, size.height * 0.86 / h);
    final ox = size.width / 2 - (minX + maxX) / 2 * scale;
    final oy = size.height / 2 - (minY + maxY) / 2 * scale;

    Offset p(double x, double y, double z) =>
        Offset(ox + (x - y) * _cos * scale, oy + ((x + y) * _sin - z) * scale);

    // Back to front: the painter's order for an isometric view is by x + y,
    // then by height, so nothing in front is covered by something behind it.
    final sorted = [...boxes]..sort((a, b) {
        // Far to near along the view direction: the camera sits above and in
        // front, so a box is nearer the camera the larger x + y + z is. Height
        // carries its full weight, or the floors interleave and an upper slab
        // is painted over by a lower one.
        final ka = a.cx + a.cy + a.cz;
        final kb = b.cx + b.cy + b.cz;
        return ka.compareTo(kb);
      });

    for (final b in sorted) {
      final tone = switch (b.kind) {
        'column' => Color.lerp(ground, soft, 0.30)!,
        'beam' => Color.lerp(ground, soft, 0.42)!,
        'slab' => Color.lerp(ground, soft, 0.22)!,
        'balcony' => Color.lerp(ground, soft, 0.26)!,
        'railing' => Color.lerp(ground, soft, 0.55)!,
        'stair' => Color.lerp(ground, soft, 0.36)!,
        'landing' => Color.lerp(ground, soft, 0.34)!,
        _ => Color.lerp(ground, soft, 0.3)!,
      };
      // Top, then the two faces that turn towards the viewer.
      final top = Path()
        ..moveTo(p(b.x0, b.y0, b.z1).dx, p(b.x0, b.y0, b.z1).dy)
        ..lineTo(p(b.x1, b.y0, b.z1).dx, p(b.x1, b.y0, b.z1).dy)
        ..lineTo(p(b.x1, b.y1, b.z1).dx, p(b.x1, b.y1, b.z1).dy)
        ..lineTo(p(b.x0, b.y1, b.z1).dx, p(b.x0, b.y1, b.z1).dy)
        ..close();
      final front = Path()
        ..moveTo(p(b.x0, b.y1, b.z1).dx, p(b.x0, b.y1, b.z1).dy)
        ..lineTo(p(b.x1, b.y1, b.z1).dx, p(b.x1, b.y1, b.z1).dy)
        ..lineTo(p(b.x1, b.y1, b.z0).dx, p(b.x1, b.y1, b.z0).dy)
        ..lineTo(p(b.x0, b.y1, b.z0).dx, p(b.x0, b.y1, b.z0).dy)
        ..close();
      final side = Path()
        ..moveTo(p(b.x1, b.y0, b.z1).dx, p(b.x1, b.y0, b.z1).dy)
        ..lineTo(p(b.x1, b.y1, b.z1).dx, p(b.x1, b.y1, b.z1).dy)
        ..lineTo(p(b.x1, b.y1, b.z0).dx, p(b.x1, b.y1, b.z0).dy)
        ..lineTo(p(b.x1, b.y0, b.z0).dx, p(b.x1, b.y0, b.z0).dy)
        ..close();
      canvas.drawPath(top, Paint()..color = tone);
      if (b.kind == 'slab' || b.kind == 'balcony') {
        canvas.drawPath(
            top,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.9
              ..color = ink.withValues(alpha: 0.45));
      }
      canvas.drawPath(front, Paint()..color = Color.lerp(tone, ink, 0.10)!);
      canvas.drawPath(side, Paint()..color = Color.lerp(tone, ink, 0.20)!);
      final edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = ink.withValues(alpha: 0.35);
      canvas.drawPath(front, edge);
      canvas.drawPath(side, edge);
    }
  }

  @override
  bool shouldRepaint(covariant Building3DPainter old) => old.boxes != boxes;
}

/// The building in a box, for a screen or a render harness.
class Building3D extends StatelessWidget {
  const Building3D({super.key, required this.model, this.onlyFloor, this.cutY, required this.ground, required this.soft, required this.ink});
  final BuildingModel model;
  final int? onlyFloor;
  final double? cutY;
  final Color ground, soft, ink;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1.15,
        child: CustomPaint(
          painter: Building3DPainter(
            boxes: buildBuildingBoxes(model, onlyFloor: onlyFloor, cutY: cutY),
            ink: ink,
            soft: soft,
            ground: ground,
          ),
        ),
      );
}
