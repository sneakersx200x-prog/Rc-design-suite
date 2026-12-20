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
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Text('drag to turn', style: TextStyle(fontFamily: 'Manrope', fontSize: 9, color: Colors.white.withValues(alpha: 0.4))),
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
  });

  final BuildingModel model;
  final double azimuthDeg;
  final double elevationDeg;
  final int? onlyFloor;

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

    final columnPaint = Paint()
      ..color = const Color(0xFF2F82FF).withValues(alpha: 0.85)
      ..strokeWidth = 1.6;
    final beamPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    final slabPaint = Paint()
      ..color = const Color(0xFF2F82FF).withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final xs = model.xLines, ys = model.yLines;
    final levels = [for (var f = 1; f <= model.floors; f++) f * model.storeyHeightM];

    // Columns: every intersection, from the ground to the top.
    for (final x in xs) {
      for (final y in ys) {
        canvas.drawLine(toScreen(x, y, 0), toScreen(x, y, model.heightM), columnPaint);
      }
    }

    // Beams and the slab outline at every floor level, unless one is isolated.
    for (var f = 0; f < levels.length; f++) {
      if (onlyFloor != null && onlyFloor != f) continue;
      final z = levels[f];
      final tint = Colors.white.withValues(alpha: 0.10 + 0.06 * f);
      final bp = Paint()
        ..color = tint
        ..strokeWidth = 1;
      for (final x in xs) {
        canvas.drawLine(toScreen(x, 0, z), toScreen(x, d, z), bp);
      }
      for (final y in ys) {
        canvas.drawLine(toScreen(0, y, z), toScreen(w, y, z), bp);
      }
      // The floor plate, as a translucent quad.
      final path = Path()
        ..moveTo(toScreen(0, 0, z).dx, toScreen(0, 0, z).dy)
        ..lineTo(toScreen(w, 0, z).dx, toScreen(w, 0, z).dy)
        ..lineTo(toScreen(w, d, z).dx, toScreen(w, d, z).dy)
        ..lineTo(toScreen(0, d, z).dx, toScreen(0, d, z).dy)
        ..close();
      canvas.drawPath(path, slabPaint);
      canvas.drawPath(path, beamPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Model3DPainter old) =>
      old.azimuthDeg != azimuthDeg || old.elevationDeg != elevationDeg || old.onlyFloor != onlyFloor;
}
