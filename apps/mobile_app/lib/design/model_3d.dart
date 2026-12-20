import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../building_model.dart';

// The building as a projection of the model, not a second construction.
// Every line here is a column, a beam or a slab edge the model already holds,
// placed by its own coordinates and its own floor level.
class Model3D extends StatefulWidget {
  const Model3D({super.key, required this.model, this.onFloorChanged});
  final BuildingModel model;
  final ValueChanged<int>? onFloorChanged;

  @override
  State<Model3D> createState() => _Model3DState();
}

class _Model3DState extends State<Model3D> {
  double _azimuth = 35;
  double _elevation = 25;
  int? _isolatedFloor;
  bool _solid = true;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: GestureDetector(
          onPanUpdate: (d) => setState(() {
            _azimuth = (_azimuth + d.delta.dx * 0.6) % 360;
            _elevation = (_elevation - d.delta.dy * 0.4).clamp(5.0, 80.0);
          }),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Colors.white.withValues(alpha: 0.03),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            child: CustomPaint(
              painter: _Model3DPainter(
                model: widget.model,
                azimuthDeg: _azimuth,
                elevationDeg: _elevation,
                onlyFloor: _isolatedFloor,
                solid: _solid,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(children: [
        GestureDetector(
          onTap: () => setState(() => _solid = !_solid),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Text(_solid ? 'SOLID' : 'LINES',
                style: const TextStyle(
                    fontFamily: 'Manrope', fontSize: 8.5, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: Color(0xFF9FB3C8))),
          ),
        ),
        const SizedBox(width: 10),
        const Spacer(),
        Text('${_azimuth.toStringAsFixed(0)}° / ${_elevation.toStringAsFixed(0)}°',
            style: const TextStyle(fontFamily: 'Manrope', fontSize: 9, color: Color(0xFF7E93AA))),
        const SizedBox(width: 12),
        for (var f = 0; f < widget.model.floors && f < 6; f++)
          GestureDetector(
            onTap: () => setState(() => _isolatedFloor = _isolatedFloor == f ? null : f),
            child: Container(
              margin: const EdgeInsets.only(left: 4),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: _isolatedFloor == f ? const Color(0xFF2F82FF).withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.05),
                border: Border.all(
                    color: _isolatedFloor == f ? const Color(0xFF2F82FF) : Colors.white.withValues(alpha: 0.12)),
              ),
              child: Text('F${f + 1}',
                  style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: _isolatedFloor == f ? Colors.white : const Color(0xFF9FB3C8))),
            ),
          ),
      ]),
    ]);
  }
}

class _Model3DPainter extends CustomPainter {
  _Model3DPainter({
    required this.model,
    required this.azimuthDeg,
    required this.elevationDeg,
    this.onlyFloor,
    this.solid = true,
  });

  final BuildingModel model;
  final double azimuthDeg;
  final double elevationDeg;
  final int? onlyFloor;
  final bool solid;

  @override
  void paint(Canvas canvas, Size size) {
    final az = azimuthDeg * math.pi / 180;
    final el = elevationDeg * math.pi / 180;

    // The whole building, centred, scaled to fit.
    final w = model.widthM, d = model.depthM, h = model.heightM;
    final cx = w / 2, cy = d / 2, cz = h / 2;

    Offset project(double x, double y, double z) {
      final dx = x - cx, dy = y - cy, dz = z - cz;
      final u = dx * math.cos(az) - dy * math.sin(az);
      final v = dx * math.sin(az) + dy * math.cos(az);
      return Offset(u, v * math.sin(el) - dz * math.cos(el));
    }

    // Fit the projected corners to the box, so the building fills the view at
    // any rotation instead of shrinking as it turns.
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final x in [0.0, w]) {
      for (final y in [0.0, d]) {
        for (final z in [0.0, h]) {
          final p = project(x, y, z);
          if (p.dx < minX) minX = p.dx;
          if (p.dx > maxX) maxX = p.dx;
          if (p.dy < minY) minY = p.dy;
          if (p.dy > maxY) maxY = p.dy;
        }
      }
    }
    final pad = 26.0;
    final scale = math.min(
      (size.width - pad * 2) / math.max(maxX - minX, 1e-6),
      (size.height - pad * 2) / math.max(maxY - minY, 1e-6),
    );
    final midX = (minX + maxX) / 2, midY = (minY + maxY) / 2;
    Offset toScreen(double x, double y, double z) {
      final p = project(x, y, z);
      return Offset(size.width / 2 + (p.dx - midX) * scale, size.height / 2 + (p.dy - midY) * scale);
    }

    if (solid) {
      _paintSolids(canvas, toScreen, project, scale);
      return;
    }

    final columnPaint = Paint()
      ..color = const Color(0xFF2F82FF).withValues(alpha: 0.85)
      ..strokeWidth = 1.6;

    final xs = model.xLines, ys = model.yLines;
    final levels = [for (var f = 1; f <= model.floors; f++) f * model.storeyHeightM];
    for (final x in xs) {
      for (final y in ys) {
        canvas.drawLine(toScreen(x, y, 0), toScreen(x, y, model.heightM), columnPaint);
      }
    }
    for (var f = 0; f < levels.length; f++) {
      if (onlyFloor != null && onlyFloor != f) continue;
      final z = levels[f];
      final bp = Paint()
        ..color = Colors.white.withValues(alpha: 0.10 + 0.06 * f)
        ..strokeWidth = 1;
      for (final x in xs) {
        canvas.drawLine(toScreen(x, 0, z), toScreen(x, d, z), bp);
      }
      for (final y in ys) {
        canvas.drawLine(toScreen(0, y, z), toScreen(w, y, z), bp);
      }
    }
  }

  /// The building as concrete: a box for every column and every beam, a plate
  /// for every floor. Provisional sections, from his workbook, until the
  /// element engines compute their own; the label on the screen says so.
  void _paintSolids(
    Canvas canvas,
    Offset Function(double, double, double) toScreen,
    Offset Function(double, double, double) project,
    double scale,
  ) {
    final w = model.widthM, d = model.depthM;
    final xs = model.xLines, ys = model.yLines;
    final levels = [for (var f = 1; f <= model.floors; f++) f * model.storeyHeightM];
    final faces = <_Face>[];

    void box(double x0, double x1, double y0, double y1, double z0, double z1, Color colour) {
      final p = [
        [x0, y0, z0], [x1, y0, z0], [x1, y1, z0], [x0, y1, z0],
        [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1],
      ];
      void quad(List<int> idx) {
        final pts = [for (final i in idx) toScreen(p[i][0], p[i][1], p[i][2])];
        final depth = [for (final i in idx) project(p[i][0], p[i][1], p[i][2]).dy].reduce((a, b) => a + b) / 4;
        faces.add(_Face(pts, depth, colour));
      }

      quad([4, 5, 6, 7]); // top
      quad([0, 1, 5, 4]); // front
      quad([1, 2, 6, 5]); // right
      quad([2, 3, 7, 6]); // back
      quad([3, 0, 4, 7]); // left
    }

    final half = model.columnSideM / 2;
    final slabZ = model.slabThicknessM;
    final bw = model.beamWidthM / 2;
    final depths = model.beamDepthPerLine;
    double depthOf(String line) => (depths[line] ?? model.beamDepthM * 1000) / 1000;

    // The assembly, in the order the rules were given:
    // a slab's top is at its floor level and its thickness goes down; a beam's
    // top is at that slab's soffit and its depth goes down from there; a beam
    // stops at the face of every column it meets; a column runs from the slab
    // top below to the slab soffit above, so it never pierces a slab. Nothing
    // here can overlap anything else.
    for (var f = 0; f < levels.length; f++) {
      final soffit = levels[f] - slabZ;
      final below = f == 0 ? 0.0 : levels[f - 1];
      if (onlyFloor != null && onlyFloor != f) continue;

      // Columns for this storey.
      if (soffit > below) {
        for (final x in xs) {
          for (final y in ys) {
            box(x - half, x + half, y - half, y + half, below, soffit, const Color(0xFF8FA6BF));
          }
        }
      }

      // The floor plate, its top at the floor level.
      box(0, w, 0, d, soffit, levels[f], const Color(0xFF6E86A3));

      // Beams: one segment per span, from column face to column face, so a beam
      // never passes through a column. Where two beams meet with no column
      // between them the deeper one is the through member and the other stops
      // at its face; in this grid every crossing has a column, so that case
      // does not arise yet and the rule is stated on screen rather than implied.
      for (var j = 0; j < ys.length; j++) {
        final y = ys[j];
        final h = depthOf('X${j + 1}');
        for (var i = 0; i < xs.length - 1; i++) {
          final xa = xs[i] + half, xb = xs[i + 1] - half;
          if (xb <= xa) continue;
          box(xa, xb, y - bw, y + bw, soffit - h, soffit, const Color(0xFF9FB3C8));
        }
      }
      for (var i = 0; i < xs.length; i++) {
        final x = xs[i];
        final h = depthOf('Y${i + 1}');
        for (var j = 0; j < ys.length - 1; j++) {
          final ya = ys[j] + half, yb = ys[j + 1] - half;
          if (yb <= ya) continue;
          box(x - bw, x + bw, ya, yb, soffit - h, soffit, const Color(0xFF9FB3C8));
        }
      }
    }

    // Back to front, so a near face covers a far one.
    faces.sort((a, b) => a.depth.compareTo(b.depth));
    final edge = Paint()
      ..color = const Color(0xFF04101C).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    for (final f in faces) {
      final path = Path()..moveTo(f.points[0].dx, f.points[0].dy);
      for (var i = 1; i < f.points.length; i++) {
        path.lineTo(f.points[i].dx, f.points[i].dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = f.colour.withValues(alpha: 0.92));
      canvas.drawPath(path, edge);
    }
  }

  @override
  bool shouldRepaint(covariant _Model3DPainter old) =>
      old.azimuthDeg != azimuthDeg ||
      old.elevationDeg != elevationDeg ||
      old.onlyFloor != onlyFloor ||
      old.solid != solid;
}


class _Face {
  _Face(this.points, this.depth, this.colour);
  final List<Offset> points;
  final double depth;
  final Color colour;
}
