// The suggested grid, drawn on the plot.
//
// A plan, not a picture: the plot's own boundary, the panels it was cut into,
// every column at its computed position, the bay dimensions chained along both
// axes, and a scale bar. Tapping a column selects it, which is how the rest of
// the app works: the drawing and the table are the same numbers.

import 'dart:math' as math;
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../layout_engine.dart';
import '../theme.dart';
import 'drawing_ink.dart';

class SitePlanDrawing extends StatelessWidget {
  const SitePlanDrawing({
    super.key,
    required this.suggestion,
    this.selected,
    this.onSelect,
    this.columns,
    this.onTapPoint,
  });

  final LayoutSuggestion suggestion;
  final String? selected;
  final ValueChanged<String?>? onSelect;

  /// The columns to draw, when the engineer has added or removed some since the
  /// engine ran. Absent means the engine's own list.
  final List<LayoutColumn>? columns;

  /// A tap on empty plot, in the plot's own coordinates: where a column would
  /// go if he put one there.
  final ValueChanged<SitePoint>? onTapPoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        return GestureDetector(
          onTapUp: (d) {
            final p = _SitePlanPainter(
              suggestion,
              selected,
              DrawingInk.of(context),
              columns,
            );
            final hit = p.columnAt(size, d.localPosition);
            if (hit != null) {
              onSelect?.call(hit);
            } else {
              onTapPoint?.call(p.toPlot(size, d.localPosition));
            }
          },
          child: CustomPaint(
            painter: _SitePlanPainter(
              suggestion,
              selected,
              DrawingInk.of(context),
              columns,
            ),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _SitePlanPainter extends CustomPainter {
  _SitePlanPainter(this.s, this.selected, this.inkSet, [this.columns]);

  final LayoutSuggestion s;
  final String? selected;
  final List<LayoutColumn>? columns;
  final DrawingInk inkSet;

  List<LayoutColumn> get _columns => columns ?? s.columns;

  // The plan is drawn in the drawing's ink, not in nine colours of its own. The
  // nine used to say what a line was by its hue - the plot, the boundary, a
  // corner column, an edge column, the selected one - and on the black palette
  // six of them were a blue the theme does not have. They are the theme's ink at
  // different weights now: the boundary is the heaviest line, the selected
  // column the next, a corner column is filled where an interior one is a dot,
  // and the plot is the lightest wash on the page.
  Color get _ink => inkSet.face;
  Color get _soft => inkSet.hatch;
  Color get _grid => inkSet.hatch;
  Color get _dim => inkSet.dim;
  Color get _plot => inkSet.hatch;
  Color get _corner => inkSet.mainBar;
  Color get _edge => inkSet.link;
  Color get _interior => inkSet.face;
  // The selected column carries the palette's olive, the one colour in the app
  // that means "this is what you are standing on". It was a blue that read as a
  // steel bar, then a thicker outline in the drawing's own ink, which a grid of
  // lines swallowed: a frame alone does not stand out on a plan. So the olive,
  // heavier than any other frame here, over a wash of its own at a tenth - the
  // wash is what the eye finds first, the frame says which square it is.
  Color get _sel => kSelected;

  static const _left = 34.0, _right = 12.0, _top = 14.0, _bottom = 44.0;

  double _scale = 1;
  double _ox = 0, _oy = 0;
  double _xMin = 0, _yMax = 0;

  Offset _p(SitePoint p) =>
      Offset(_ox + (p.x - _xMin) * _scale, _oy + (_yMax - p.y) * _scale);

  void _fit(Size size) {
    var xMin = double.infinity,
        xMax = -double.infinity,
        yMin = double.infinity,
        yMax = -double.infinity;
    for (final p in s.boundary) {
      if (p.x < xMin) xMin = p.x;
      if (p.x > xMax) xMax = p.x;
      if (p.y < yMin) yMin = p.y;
      if (p.y > yMax) yMax = p.y;
    }
    // Room outside the boundary for the two dimension chains and the scale bar,
    // in metres, so a grid turned off the axes still has its dimensions on the
    // paper instead of off the edge of it.
    const padM = 2.4;
    xMin -= padM;
    xMax += padM;
    yMin -= padM;
    yMax += padM;
    final w = math.max(0.1, xMax - xMin), h = math.max(0.1, yMax - yMin);
    _scale = math.min(
      (size.width - _left - _right) / w,
      (size.height - _top - _bottom) / h,
    );
    if (_scale <= 0) _scale = 1;
    _xMin = xMin;
    _yMax = yMax;
    _ox = _left + (size.width - _left - _right - w * _scale) / 2;
    _oy = _top + (size.height - _top - _bottom - h * _scale) / 2;
  }

  /// The screen angle a grid axis is drawn at. Screen y runs down, so a plot
  /// axis pointing up is drawn pointing up the screen.
  double _screenAngle(SitePoint axis) => math.atan2(-axis.y, axis.x);

  @override
  void paint(Canvas canvas, Size size) {
    _fit(size);

    final outline = Path();
    for (var i = 0; i < s.boundary.length; i++) {
      final p = _p(s.boundary[i]);
      i == 0 ? outline.moveTo(p.dx, p.dy) : outline.lineTo(p.dx, p.dy);
    }
    outline.close();

    canvas.drawPath(outline, Paint()..color = _plot);
    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = _ink.withValues(alpha: 0.85),
    );

    // The panels, which is what the grid lines are once they are clipped to the
    // plot.
    // The panels are the area each column carries. They are a fact about the
    // grid, not the subject of the drawing, so they stay at a hairline: at full
    // strength they read as unaccounted rectangles lying between the columns,
    // and a corner where two of them meet reads as a stray mark.
    final panelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = _grid.withValues(alpha: 0.55);
    for (final panel in s.panels) {
      final path = Path();
      for (var i = 0; i < panel.outline.length; i++) {
        final p = _p(panel.outline[i]);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, panelPaint);
    }

    // The columns. A 350 mm square is drawn for legibility and is not a design
    // size; it is the same on every column so the plan reads as one grid.
    final side = (0.35 * _scale).clamp(6.0, 16.0);
    for (final c in _columns) {
      final at = _p(c.at);
      final rect = Rect.fromCenter(center: at, width: side, height: side);
      final color = switch (c.kind) {
        'corner' => _corner,
        'edge' => _edge,
        _ => _interior,
      };
      if (c.id == selected) {
        // The wash first, under the column, so the square itself stays read as
        // a column and the selection sits around it.
        canvas.drawRect(
          rect.inflate(4),
          Paint()..color = _sel.withValues(alpha: 0.10),
        );
      }
      canvas.drawRect(rect, Paint()..color = color);
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = inkSet.hatch,
      );
      if (c.id == selected) {
        canvas.drawRect(
          rect.inflate(4),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = _sel,
        );
      }
    }

    // An opening is a hole in the slab, so it is drawn as a hole: nothing
    // filled, a heavier edge than the panels, and a cross through it. It used to
    // be filled with the plot's own wash, which on the black palette made every
    // opening a grey rectangle lying on the grid with nothing to say what it
    // was - and a three-sided one read as a stray L.
    var openingIndex = 0;
    for (final o in s.input.openings) {
      final path = Path();
      for (var i = 0; i < o.length; i++) {
        final p = _p(o[i]);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      final bounds = path.getBounds();
      canvas.save();
      canvas.clipPath(path);
      final cross = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = _dim.withValues(alpha: 0.55);
      canvas.drawLine(bounds.topLeft, bounds.bottomRight, cross);
      canvas.drawLine(bounds.topRight, bounds.bottomLeft, cross);
      canvas.restore();
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = _dim,
      );
      openingIndex++;
      if (bounds.width > 26 && bounds.height > 14) {
        _text(
          canvas,
          openingIndex == 1 ? 'OPENING' : 'OPENING $openingIndex',
          Offset(bounds.center.dx, bounds.center.dy),
          7.0,
          _dim,
          align: TextAlign.center,
          alongU: true,
        );
      }
    }

    if (_columns.length <= 44) {
      for (final c in _columns) {
        final at = _p(c.at);
        _text(
          canvas,
          c.id,
          Offset(at.dx + side / 2 + 2, at.dy - side / 2 - 2),
          7.2,
          _dim,
          align: TextAlign.left,
          bold: c.id == selected,
        );
      }
    }

    if (s.angleDeg.abs() < 0.5) {
      // A grid on the axes is dimensioned the way a plan is: a chain of bays
      // along each side.
      _bayChain(canvas, alongU: true);
      _bayChain(canvas, alongU: false);
    } else {
      // A grid turned off the axes has no side to chain along without running
      // the dimensions across the plot, so the bays are stated instead.
      _turnedGridNote(canvas, size);
    }
    _scaleBar(canvas, size);
  }

  void _bayChain(Canvas canvas, {required bool alongU}) {
    final axis = alongU ? s.axisU : s.axisV;
    final other = alongU ? s.axisV : s.axisU;
    final bays = alongU ? s.baysU : s.baysV;
    if (bays.isEmpty) return;
    final start = alongU ? s.originU : s.originV;
    final cross = alongU ? s.originV : s.originU;
    // 1.1 m clear of the plot on the near side, in the grid's own frame.
    final offset = -1.1;
    var cursor = start;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = _dim.withValues(alpha: 0.75);

    for (final b in bays) {
      final a0 = axis.scaled(cursor) + other.scaled(cross + offset);
      final a1 = axis.scaled(cursor + b) + other.scaled(cross + offset);
      final p0 = _p(a0), p1 = _p(a1);
      canvas.drawLine(p0, p1, paint);
      final normal = Offset(-(p1.dy - p0.dy), p1.dx - p0.dx);
      final len = normal.distance;
      if (len > 1e-6) {
        final n = normal / len * 3.2;
        canvas.drawLine(p0 - n, p0 + n, paint);
        canvas.drawLine(p1 - n, p1 + n, paint);
      }
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      _text(
        canvas,
        b.toStringAsFixed(2),
        mid.translate(0, alongU ? 8 : 0),
        8.2,
        _soft,
        angle: _screenAngle(axis),
        alongU: alongU,
      );
      cursor += b;
    }
    final last = axis.scaled(cursor) + other.scaled(cross + offset);
    final first = axis.scaled(start) + other.scaled(cross + offset);
    canvas.drawLine(_p(first), _p(last), paint);
  }

  void _turnedGridNote(Canvas canvas, Size size) {
    final lines = <String>[
      'GRID ${s.angleDeg.toStringAsFixed(1)}°',
      '${s.baysU.length} bays x ${s.baysU.isEmpty ? '-' : s.baysU.first.toStringAsFixed(2)} m',
      '${s.baysV.length} bays x ${s.baysV.isEmpty ? '-' : s.baysV.first.toStringAsFixed(2)} m',
    ];
    var y = _top + 2;
    for (final line in lines) {
      _text(
        canvas,
        line,
        Offset(size.width - _right, y),
        8.0,
        _dim,
        align: TextAlign.left,
        alongU: true,
      );
      y += 11;
    }
  }

  void _scaleBar(Canvas canvas, Size size) {
    // A round length close to a fifth of the plot's width.
    final target = (s.areaM2 <= 0 ? 10.0 : math.sqrt(s.areaM2) / 4);
    final steps = [1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0];
    var m = steps.last;
    for (final st in steps) {
      if (st >= target) {
        m = st;
        break;
      }
    }
    final px = m * _scale;
    if (px <= 0 || px > size.width - _left - _right) return;
    final y = size.height - 12;
    final x0 = size.width - _right - px;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = _dim;
    canvas.drawLine(Offset(x0, y), Offset(x0 + px, y), paint);
    canvas.drawLine(Offset(x0, y - 3), Offset(x0, y + 3), paint);
    canvas.drawLine(Offset(x0 + px, y - 3), Offset(x0 + px, y + 3), paint);
    _text(
      canvas,
      '${m.toStringAsFixed(0)} m',
      Offset(x0 + px / 2, y - 9),
      8.0,
      _dim,
    );
  }

  void _text(
    Canvas canvas,
    String value,
    Offset at,
    double size,
    Color color, {
    double angle = 0,
    TextAlign align = TextAlign.center,
    bool alongU = false,
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: size,
          height: lineHeight(1.0),
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: bold ? _sel : color,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (angle != 0) canvas.rotate(angle);
    final dx = align == TextAlign.left ? 0.0 : -tp.width / 2;
    tp.paint(canvas, Offset(dx, alongU ? 0 : -tp.height / 2));
    canvas.restore();
  }

  /// The column nearest to a tap, within 18 px, or null. Named apart from
  /// CustomPainter's own hitTest, which answers a different question.
  String? columnAt(Size size, Offset at) {
    _fit(size);
    String? best;
    var bestD = 18.0;
    for (final c in _columns) {
      final d = (_p(c.at) - at).distance;
      if (d < bestD) {
        bestD = d;
        best = c.id;
      }
    }
    return best;
  }

  /// A screen point back in the plot's coordinates, which is what a hand-placed
  /// column needs.
  SitePoint toPlot(Size size, Offset at) {
    _fit(size);
    return SitePoint(
      _xMin + (at.dx - _ox) / _scale,
      _yMax - (at.dy - _oy) / _scale,
    );
  }

  @override
  bool shouldRepaint(covariant _SitePlanPainter old) =>
      old.s != s || old.selected != selected || old.columns != columns;
}
