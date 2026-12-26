// The model in plan when the plot is not a rectangle.
//
// An L, a triangle, any boundary the site layout was given: the plot drawn as it
// is, the columns where the layout put them - each with its own coordinate, not
// a grid intersection - and any opening in the slab drawn as the hole it is.

import 'dart:math' as math;
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../building_model.dart';
import '../layout_engine.dart';
import 'site_geometry.dart';

class PolygonPlan extends StatelessWidget {
  const PolygonPlan({
    super.key,
    required this.model,
    this.selected,
    this.onSelect,
  });

  final BuildingModel model;
  final String? selected;
  final ValueChanged<String?>? onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        return GestureDetector(
          onTapUp: (d) => onSelect?.call(
            _PolygonPlanPainter(
              model,
              selected,
            ).columnAt(size, d.localPosition),
          ),
          child: CustomPaint(
            painter: _PolygonPlanPainter(model, selected),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _PolygonPlanPainter extends CustomPainter {
  _PolygonPlanPainter(this.model, this.selected);

  final BuildingModel model;
  final String? selected;

  static const _ink = Color(0xFFE8EFF8);
  static const _grid = Color(0xFF2B4560);
  static const _dim = Color(0xFF7E93AA);
  static const _plot = Color(0xFF0E2338);
  static const _corner = Color(0xFF2F82FF);
  static const _edge = Color(0xFF9FB2C7);
  static const _interior = Color(0xFFE8EFF8);
  static const _sel = Color(0xFFFFB020);

  static const _pad = 18.0;

  double _scale = 1;
  double _ox = 0, _oy = 0;
  double _xMin = 0, _yMax = 0;

  Offset _p(SitePoint p) =>
      Offset(_ox + (p.x - _xMin) * _scale, _oy + (_yMax - p.y) * _scale);

  void _fit(Size size) {
    final b = model.site?.outline ?? const <SitePoint>[];
    if (b.isEmpty) return;
    var xMin = double.infinity,
        xMax = -double.infinity,
        yMin = double.infinity,
        yMax = -double.infinity;
    for (final p in b) {
      if (p.x < xMin) xMin = p.x;
      if (p.x > xMax) xMax = p.x;
      if (p.y < yMin) yMin = p.y;
      if (p.y > yMax) yMax = p.y;
    }
    const padM = 1.0;
    xMin -= padM;
    xMax += padM;
    yMin -= padM;
    yMax += padM;
    final w = math.max(0.1, xMax - xMin), h = math.max(0.1, yMax - yMin);
    _scale = math.min(
      (size.width - 2 * _pad) / w,
      (size.height - 2 * _pad) / h,
    );
    if (_scale <= 0) _scale = 1;
    _xMin = xMin;
    _yMax = yMax;
    _ox = _pad + (size.width - 2 * _pad - w * _scale) / 2;
    _oy = _pad + (size.height - 2 * _pad - h * _scale) / 2;
  }

  Path _path(List<SitePoint> pts) {
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final p = _p(pts[i]);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    _fit(size);
    final outline = model.site?.outline;
    if (outline == null) return;

    // The polygon the plan is drawn on is the one the columns were placed in:
    // the buildable area of the site, which is the plot less its setbacks. When
    // he has set none, it is the plot itself. The plot is still drawn when the
    // two differ, so the band the setback took is visible and a column that is
    // not there has a reason on the drawing.
    final g = model.siteGeometry;
    final b = (g != null && g.buildable.length >= 3) ? g.buildable : outline;
    final trimmed = !_samePolygon(outline, b);

    canvas.drawPath(_path(b), Paint()..color = _plot);
    canvas.drawPath(
      _path(b),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = _ink.withValues(alpha: 0.85),
    );
    if (trimmed) {
      canvas.drawPath(
        _path(outline),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = _dim,
      );
    }

    // The grid lines the model carries, drawn only where the plot covers them.
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = _grid;
    for (final x in model.xLines) {
      for (var j = 0; j + 1 < model.yLines.length; j++) {
        _clipLine(
          canvas,
          SitePoint(x, model.yLines[j]),
          SitePoint(x, model.yLines[j + 1]),
          b,
          grid,
        );
      }
    }
    for (final y in model.yLines) {
      for (var i = 0; i + 1 < model.xLines.length; i++) {
        _clipLine(
          canvas,
          SitePoint(model.xLines[i], y),
          SitePoint(model.xLines[i + 1], y),
          b,
          grid,
        );
      }
    }

    // Which edge the setback was taken from, and how much: a band the plan is
    // not drawn on with no number on it reads as a drawing mistake.
    _setbackLabels(canvas);

    // A plan carries its dimensions. The bays are written against the grid
    // lines they span, across the top and down the left, so a number sits beside
    // the bay it belongs to and not in a line of text under the drawing.
    _bayChains(canvas);

    for (final o in model.openings) {
      canvas.drawPath(_path(o), Paint()..color = const Color(0xFF06121F));
      canvas.drawPath(
        _path(o),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = _dim,
      );
    }

    final side = (model.columnSideM * _scale).clamp(6.0, 18.0);
    for (final c in model.columns) {
      final at = _p(SitePoint(c.xM, c.yM));
      final rect = Rect.fromCenter(center: at, width: side, height: side);
      final color = switch (c.kind) {
        'corner' => _corner,
        'edge' => _edge,
        _ => _interior,
      };
      canvas.drawRect(rect, Paint()..color = color);
      if (c.id == selected) {
        canvas.drawRect(
          rect.inflate(4),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = _sel,
        );
      }
    }

    // The columns the plan placed by hand, outlined so a column that is not on
    // the grid is not mistaken for one that is.
    for (final c in model.drawnColumns ?? const <DrawnColumn>[]) {
      final at = _p(SitePoint(c.xM, c.yM));
      final rect = Rect.fromCenter(center: at, width: side, height: side);
      canvas.drawRect(rect, Paint()..color = _interior);
      canvas.drawRect(
        rect.inflate(2.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = _sel,
      );
    }
  }

  /// The setback on each edge, written on the band it took.
  void _setbackLabels(Canvas canvas) {
    final site = model.site;
    final outline = site?.outline ?? const <SitePoint>[];
    final setbacks = site?.setbacks ?? const <SiteSetback>[];
    if (outline.length < 3 || setbacks.isEmpty) return;
    var cx = 0.0, cy = 0.0;
    for (final p in outline) {
      cx += p.x;
      cy += p.y;
    }
    cx /= outline.length;
    cy /= outline.length;
    for (final sb in setbacks) {
      if (sb.d <= 0 || sb.edge < 0 || sb.edge >= outline.length) continue;
      final a = outline[sb.edge], b = outline[(sb.edge + 1) % outline.length];
      final mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2;
      var dx = cx - mx, dy = cy - my;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-6) continue;
      dx /= len;
      dy /= len;
      final at = _p(SitePoint(mx + dx * (sb.d / 2), my + dy * (sb.d / 2)));
      _label(canvas, 'setback ${sb.d.toStringAsFixed(2)} m', at);
    }
  }

  /// The bay dimensions, chained along the top edge and down the left edge of
  /// the grid, in metres to two places.
  void _bayChains(Canvas canvas) {
    final xs = model.xLines, ys = model.yLines;
    if (xs.length < 2 || ys.length < 2) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = _dim.withValues(alpha: 0.8);
    final top = ys.last, left = xs.first;
    for (var i = 0; i + 1 < xs.length; i++) {
      final a = _p(SitePoint(xs[i], top)), b = _p(SitePoint(xs[i + 1], top));
      final y = a.dy - 16;
      canvas.drawLine(Offset(a.dx, y), Offset(b.dx, y), paint);
      canvas.drawLine(Offset(a.dx, y - 3), Offset(a.dx, y + 3), paint);
      canvas.drawLine(Offset(b.dx, y - 3), Offset(b.dx, y + 3), paint);
      _label(
        canvas,
        (xs[i + 1] - xs[i]).toStringAsFixed(2),
        Offset((a.dx + b.dx) / 2, y - 9),
      );
    }
    for (var j = 0; j + 1 < ys.length; j++) {
      final a = _p(SitePoint(left, ys[j])), b = _p(SitePoint(left, ys[j + 1]));
      final x = a.dx - 16;
      canvas.drawLine(Offset(x, a.dy), Offset(x, b.dy), paint);
      canvas.drawLine(Offset(x - 3, a.dy), Offset(x + 3, a.dy), paint);
      canvas.drawLine(Offset(x - 3, b.dy), Offset(x + 3, b.dy), paint);
      _label(
        canvas,
        (ys[j + 1] - ys[j]).toStringAsFixed(2),
        Offset(x - 9, (a.dy + b.dy) / 2),
        angle: -math.pi / 2,
      );
    }
  }

  void _label(Canvas canvas, String value, Offset at, {double angle = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9,
          height: lineHeight(1.0),
          fontWeight: FontWeight.w500,
          color: _dim,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (angle != 0) canvas.rotate(angle);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  /// True when two polygons are the same ring, to the millimetre: the same
  /// count of corners at the same places. A site with no setback draws the same
  /// picture it drew before the setbacks existed.
  static bool _samePolygon(List<SitePoint> a, List<SitePoint> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i].x - b[i].x).abs() > 0.001 || (a[i].y - b[i].y).abs() > 0.001) {
        return false;
      }
    }
    return true;
  }

  /// Draws the part of a segment that lies inside the plot, by walking it in
  /// small steps: the grid is a picture, not a measurement, so a step test is
  /// enough and it cannot get a clipping case wrong.
  void _clipLine(
    Canvas canvas,
    SitePoint a,
    SitePoint b,
    List<SitePoint> boundary,
    Paint paint,
  ) {
    const steps = 40;
    Offset? runStart;
    Offset? prev;
    for (var k = 0; k <= steps; k++) {
      final p = SitePoint(
        a.x + (b.x - a.x) * k / steps,
        a.y + (b.y - a.y) * k / steps,
      );
      final inside = pointInPolygon(boundary, p);
      final at = _p(p);
      if (inside) {
        runStart ??= at;
        prev = at;
      } else if (runStart != null) {
        canvas.drawLine(runStart, prev ?? at, paint);
        runStart = null;
        prev = null;
      }
    }
    if (runStart != null && prev != null) {
      canvas.drawLine(runStart, prev, paint);
    }
  }

  String? columnAt(Size size, Offset at) {
    _fit(size);
    String? best;
    var bestD = 18.0;
    for (final c in model.columns) {
      final d = (_p(SitePoint(c.xM, c.yM)) - at).distance;
      if (d < bestD) {
        bestD = d;
        best = c.id;
      }
    }
    return best;
  }

  @override
  bool shouldRepaint(covariant _PolygonPlanPainter old) =>
      old.model != model || old.selected != selected;
}
