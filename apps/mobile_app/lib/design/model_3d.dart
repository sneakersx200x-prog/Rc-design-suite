import 'dart:math' as math;
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../building_model.dart';
import 'drawing_ink.dart';

// The building as one solid, drawn from the model.
//
// The renderer is deliberately small and explicit: every element becomes a
// closed prism of six faces, faces whose normal points away from the eye are
// dropped, the rest are sorted far to near and filled opaque, and one fixed
// light shades them by their normal. Nothing is transparent unless the ghost
// switch is on, so a slab hides the floor below it and the building reads as
// concrete rather than as glass.
class Model3D extends StatefulWidget {
  const Model3D({super.key, required this.model, this.onFloorChanged});
  final BuildingModel model;
  final ValueChanged<int>? onFloorChanged;

  @override
  State<Model3D> createState() => _Model3DState();
}

enum _Mode { orbit, walk }

class _Model3DState extends State<Model3D> {
  double _azimuth = 38;
  double _elevation = 22;
  double _zoom = 1.0;
  int? _isolatedFloor;
  bool _ghost = false;
  _Mode _mode = _Mode.orbit;
  double _walkX = 2.5;
  double _walkY = 2.5;

  // Walk mode: standing on a floor, at eye height, looking along a heading.
  int _walkFloor = 0;
  double _heading = 35;

  @override
  Widget build(BuildContext context) {
    final floors = widget.model.floors;
    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onScaleUpdate: (d) => setState(() {
              if (_mode == _Mode.orbit) {
                _azimuth = (_azimuth + d.focalPointDelta.dx * 0.55) % 360;
                _elevation = (_elevation - d.focalPointDelta.dy * 0.35).clamp(
                  4.0,
                  85.0,
                );
                if (d.scale != 1.0) _zoom = (_zoom * d.scale).clamp(0.5, 3.2);
              } else {
                // Drag walks: sideways turns the head, forward moves.
                _heading = (_heading + d.focalPointDelta.dx * 0.35) % 360;
                final step = d.focalPointDelta.dy * 0.02;
                final r = _heading * math.pi / 180;
                _walkX = (_walkX + math.sin(r) * step).clamp(
                  0.6,
                  widget.model.widthM - 0.6,
                );
                _walkY = (_walkY + math.cos(r) * step).clamp(
                  0.6,
                  widget.model.depthM - 0.6,
                );
              }
            }),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: const Color(0xFF081420),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              clipBehavior: Clip.antiAlias,
              child: CustomPaint(
                painter: _ModelPainter(
                  inkSet: DrawingInk.of(context),
                  model: widget.model,
                  azimuthDeg: _azimuth,
                  elevationDeg: _elevation,
                  zoom: _zoom,
                  onlyFloor: _isolatedFloor,
                  ghost: _ghost,
                  walk: _mode == _Mode.walk,
                  walkFloor: _walkFloor,
                  walkX: _walkX,
                  walkY: _walkY,
                  headingDeg: _heading,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _chip(
              _mode == _Mode.orbit ? 'ORBIT' : 'WALK',
              active: _mode == _Mode.walk,
              onTap: () => setState(
                () => _mode = _mode == _Mode.orbit ? _Mode.walk : _Mode.orbit,
              ),
            ),
            const SizedBox(width: 6),
            _chip(
              'GHOST',
              active: _ghost,
              onTap: () => setState(() => _ghost = !_ghost),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _mode == _Mode.walk
                    ? 'walking on F${_walkFloor + 1} at eye height, drag to turn and move'
                    : '${_azimuth.toStringAsFixed(0)}° / ${_elevation.toStringAsFixed(0)}°  ·  drag to orbit, pinch to zoom',
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 8.5,
                  color: Color(0xFF7E93AA),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _chip(
              'ALL',
              active: _isolatedFloor == null,
              onTap: () => setState(() => _isolatedFloor = null),
            ),
            const SizedBox(width: 4),
            _chip(
              'TOP 2',
              active: _isolatedFloor == -2,
              onTap: () => setState(() => _isolatedFloor = -2),
            ),
            const SizedBox(width: 4),
            for (var f = 0; f < floors && f < 8; f++) ...[
              const SizedBox(width: 4),
              _chip(
                'F${f + 1}',
                active: _isolatedFloor == f,
                onTap: () => setState(() {
                  _isolatedFloor = _isolatedFloor == f ? null : f;
                  _walkFloor = f;
                }),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _chip(
    String label, {
    required bool active,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        color: active
            ? const Color(0xFFE0B44A).withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.04),
        border: Border.all(
          color: active
              ? const Color(0xFFE0B44A)
              : Colors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          letterSpacing: track(0.6),
          color: active ? const Color(0xFFF1D48A) : const Color(0xFF9FB3C8),
        ),
      ),
    ),
  );
}

// ---- geometry and camera --------------------------------------------------

class _V3 {
  const _V3(this.x, this.y, this.z);
  final double x, y, z;
  _V3 operator -(_V3 o) => _V3(x - o.x, y - o.y, z - o.z);
  _V3 operator +(_V3 o) => _V3(x + o.x, y + o.y, z + o.z);
  _V3 operator *(double s) => _V3(x * s, y * s, z * s);
  double dot(_V3 o) => x * o.x + y * o.y + z * o.z;
  _V3 cross(_V3 o) =>
      _V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  _V3 get unit {
    final l = math.sqrt(dot(this));
    return l == 0 ? this : _V3(x / l, y / l, z / l);
  }
}

class _Quad {
  _Quad(this.points, this.normal, this.colour);
  final List<_V3> points;
  final _V3 normal;
  final Color colour;
}

class _ModelPainter extends CustomPainter {
  _ModelPainter({
    required this.inkSet,
    required this.model,
    required this.azimuthDeg,
    required this.elevationDeg,
    required this.zoom,
    this.onlyFloor,
    this.ghost = false,
    this.walk = false,
    this.walkFloor = 0,
    this.walkX = 1,
    this.walkY = 1,
    this.headingDeg = 0,
  });

  final DrawingInk inkSet;
  final BuildingModel model;
  final double azimuthDeg, elevationDeg, zoom;
  final int? onlyFloor;
  final bool ghost, walk;
  final int walkFloor;
  final double walkX, walkY, headingDeg;

  // One light, from above and to the left, fixed in the world so a face turned
  // away from it is visibly darker at any camera angle.
  static const _light = _V3(-0.45, -0.55, 0.70);

  // The three element tones come from the drawing ink, one step apart, so the
  // model reads on the palette the app is in instead of on a blue-grey of its
  // own.
  Color get _colColumn => inkSet.face;
  Color get _colBeam => inkSet.link;
  Color get _colSlab => inkSet.dim;

  @override
  void paint(Canvas canvas, Size size) {
    final quads = <_Quad>[];
    _build(quads);
    if (quads.isEmpty) return;

    final w = model.widthM, d = model.depthM, h = model.heightM;
    final centre = _V3(w / 2, d / 2, h / 2);

    // Camera.
    final _V3 eye;
    final _V3 forward;
    if (walk) {
      final zFloor = model.levelOf(walkFloor);
      eye = _V3(walkX, walkY, zFloor + 1.6);
      final r = headingDeg * math.pi / 180;
      forward = _V3(math.sin(r), math.cos(r), -0.10).unit;
    } else {
      final az = azimuthDeg * math.pi / 180, el = elevationDeg * math.pi / 180;
      final dist = math.max(w, math.max(d, h)) * 2.2 / zoom;
      eye =
          centre +
          _V3(
                math.cos(az) * math.cos(el),
                math.sin(az) * math.cos(el),
                math.sin(el),
              ) *
              dist;
      forward = (centre - eye).unit;
    }
    final right = forward.cross(const _V3(0, 0, 1)).unit;
    final up = right.cross(forward).unit;

    final focal = walk ? size.width * 0.8 : size.width * 1.5;
    final cx = size.width / 2, cy = size.height * (walk ? 0.56 : 0.5);

    // Far to near, so a near face covers a far one and nothing shows through.
    final visible = <(_Quad, double)>[];
    for (final q in quads) {
      final toEye = eye - q.points.first;
      if (q.normal.dot(toEye) <= 0) continue;
      var depth = 0.0;
      var behind = false;
      for (final p in q.points) {
        final rel = p - eye;
        final z = rel.dot(forward);
        if (z < 0.08) behind = true;
        depth += z;
      }
      if (behind) continue;
      visible.add((q, depth / q.points.length));
    }
    visible.sort((a, b) => b.$2.compareTo(a.$2));

    for (final (q, _) in visible) {
      final path = Path();
      var first = true;
      for (final p in q.points) {
        final rel = p - eye;
        final z = rel.dot(forward);
        final sx = cx + rel.dot(right) * focal / z;
        final sy = cy - rel.dot(up) * focal / z;
        if (first) {
          path.moveTo(sx, sy);
          first = false;
        } else {
          path.lineTo(sx, sy);
        }
      }
      path.close();
      final lambert = math.max(0.0, q.normal.unit.dot(_light.unit));
      final k = 0.42 + 0.58 * lambert;
      final colour = Color.fromARGB(
        255,
        (q.colour.r * 255 * k).round().clamp(0, 255),
        (q.colour.g * 255 * k).round().clamp(0, 255),
        (q.colour.b * 255 * k).round().clamp(0, 255),
      );
      canvas.drawPath(
        path,
        Paint()..color = ghost ? colour.withValues(alpha: 0.35) : colour,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = inkSet.hatch
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6,
      );
    }
  }

  void _build(List<_Quad> out) {
    final w = model.widthM, d = model.depthM;
    final xs = model.xLines, ys = model.yLines;
    final levels = [for (var f = 1; f <= model.floors; f++) model.levelOf(f)];
    final half = model.columnSideM / 2;
    final slabZ = model.slabThicknessM;
    final bw = model.beamWidthM / 2;
    final depths = model.beamDepthPerLine;
    double depthOf(String line) =>
        (depths[line] ?? model.beamDepthM * 1000) / 1000;

    void box(_V3 a, _V3 b, Color colour) {
      final x0 = math.min(a.x, b.x), x1 = math.max(a.x, b.x);
      final y0 = math.min(a.y, b.y), y1 = math.max(a.y, b.y);
      final z0 = math.min(a.z, b.z), z1 = math.max(a.z, b.z);
      void quad(List<_V3> p, _V3 n) => out.add(_Quad(p, n, colour));
      final p000 = _V3(x0, y0, z0),
          p100 = _V3(x1, y0, z0),
          p110 = _V3(x1, y1, z0),
          p010 = _V3(x0, y1, z0);
      final p001 = _V3(x0, y0, z1),
          p101 = _V3(x1, y0, z1),
          p111 = _V3(x1, y1, z1),
          p011 = _V3(x0, y1, z1);
      quad([p001, p101, p111, p011], const _V3(0, 0, 1)); // top
      quad([p000, p100, p110, p010], const _V3(0, 0, -1)); // bottom
      quad([p000, p100, p101, p001], const _V3(0, -1, 0)); // front
      quad([p110, p010, p011, p111], const _V3(0, 1, 0)); // back
      quad([p100, p110, p111, p101], const _V3(1, 0, 0)); // right
      quad([p010, p000, p001, p011], const _V3(-1, 0, 0)); // left
    }

    for (var f = 0; f < levels.length; f++) {
      if (onlyFloor == -2) {
        if (f < model.floors - 2) continue;
      } else if (onlyFloor != null && onlyFloor != f) {
        continue;
      }
      final top = levels[f];
      final soffit = top - slabZ;
      final below = f == 0 ? 0.0 : levels[f - 1];

      // Columns: soffit of the slab below to the soffit of this slab. Nothing
      // sticks out above a slab or below the ground.
      if (soffit > below) {
        for (final x in xs) {
          for (final y in ys) {
            box(
              _V3(x - half, y - half, below),
              _V3(x + half, y + half, soffit),
              _colColumn,
            );
          }
        }
      }

      // The floor plate: its top at the floor level, its thickness below.
      box(_V3(0, 0, soffit), _V3(w, d, top), _colSlab);

      // Beams: top at the slab soffit, stopping at every column face.
      for (var j = 0; j < ys.length; j++) {
        final y = ys[j];
        final dep = depthOf('X${j + 1}');
        for (var i = 0; i < xs.length - 1; i++) {
          final xa = xs[i] + half, xb = xs[i + 1] - half;
          if (xb <= xa) continue;
          box(_V3(xa, y - bw, soffit - dep), _V3(xb, y + bw, soffit), _colBeam);
        }
      }
      for (var i = 0; i < xs.length; i++) {
        final x = xs[i];
        final dep = depthOf('Y${i + 1}');
        for (var j = 0; j < ys.length - 1; j++) {
          final ya = ys[j] + half, yb = ys[j + 1] - half;
          if (yb <= ya) continue;
          box(_V3(x - bw, ya, soffit - dep), _V3(x + bw, yb, soffit), _colBeam);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ModelPainter old) =>
      old.azimuthDeg != azimuthDeg ||
      old.elevationDeg != elevationDeg ||
      old.zoom != zoom ||
      old.onlyFloor != onlyFloor ||
      old.ghost != ghost ||
      old.walk != walk ||
      old.walkFloor != walkFloor ||
      old.walkX != walkX ||
      old.walkY != walkY ||
      old.headingDeg != headingDeg;
}
