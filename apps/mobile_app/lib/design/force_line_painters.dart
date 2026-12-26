// The drawings of the internal-forces screen: the line itself with its
// supports, its load and its reactions, and the four diagrams that come out of
// the solver. Every value the solver returned is written on the diagram, at the
// point it belongs to, so nothing is read off a table below the drawing.

import 'dart:math' as math;
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../analysis/line_shapes.dart';
import '../analysis/line_solver.dart';
import 'tokens.dart';

class _Style {
  const _Style(
    this.ink,
    this.soft,
    this.grid,
    this.brand,
    this.fail,
    this.ground,
  );
  final Color ink, soft, grid, brand, fail, ground;
}

_Style _style(SheetPalette p) =>
    _Style(p.ink, p.muted, p.hairline, p.brand, p.fail, p.ground);

TextPainter _text(
  String s,
  Color c,
  double size, {
  FontWeight w = FontWeight.w500,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontSize: size,
        color: c,
        fontWeight: w,
        height: lineHeight(1),
        // The same face the screen draws with, so a value on a diagram is
        // not a row of boxes in a headless render.
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  return tp;
}

/// The line with its supports, its load and its reactions.
class LineStructurePainter extends CustomPainter {
  LineStructurePainter({
    required this.shape,
    required this.load,
    required this.solved,
    required this.refusal,
    required this.onLoadMoved,
    required this.palette,
  });

  final SheetPalette palette;

  final LineShape shape;
  final ShapeLoad? load;
  final LineSolution? solved;
  final String? refusal;

  /// Where the load is, in the path's own chainage, so the drag maps to the
  /// model and not to pixels.
  final ValueChanged<double> onLoadMoved;

  @override
  void paint(Canvas canvas, Size size) {
    final st = _style(palette);
    final nodes = shape.model.nodes;
    if (nodes.isEmpty) return;

    final minX = nodes.map((n) => n.x).reduce(math.min);
    final maxX = nodes.map((n) => n.x).reduce(math.max);
    final maxY = nodes.map((n) => n.y).reduce(math.max);
    const padL = 26.0, padR = 26.0, padT = 26.0, padB = 30.0;
    final w = math.max(1.0, maxX - minX);
    final h = math.max(1.0, maxY);
    final sx = (size.width - padL - padR) / w;
    final sy = (size.height - padT - padB) / math.max(h, 1e-6);
    final s = h > 1e-9 ? math.min(sx, sy) : sx;

    Offset at(double x, double y) =>
        Offset(padL + (x - minX) * s, size.height - padB - y * s);

    final line = Paint()
      ..color = st.ink
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    for (var m = 0; m < shape.model.members.length; m++) {
      final mem = shape.model.members[m];
      canvas.drawLine(
        at(nodes[mem.i].x, nodes[mem.i].y),
        at(nodes[mem.j].x, nodes[mem.j].y),
        line,
      );
      if (mem.isTrussMember) {
        // A hinge at each end, drawn as a small circle: the drawing says what
        // the model says.
        for (final n in [mem.i, mem.j]) {
          canvas.drawCircle(
            at(nodes[n].x, nodes[n].y),
            2.6,
            Paint()..color = palette.ground,
          );
          canvas.drawCircle(
            at(nodes[n].x, nodes[n].y),
            2.6,
            Paint()
              ..color = st.ink
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
        }
      }
    }

    // Supports.
    for (var n = 0; n < nodes.length; n++) {
      final node = nodes[n];
      final p = at(node.x, node.y);
      final supportPaint = Paint()
        ..color = st.soft
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      switch (node.support) {
        case SupportKind.pin:
          final path = Path()
            ..moveTo(p.dx, p.dy)
            ..lineTo(p.dx - 7, p.dy + 12)
            ..lineTo(p.dx + 7, p.dy + 12)
            ..close();
          canvas.drawPath(path, supportPaint);
          canvas.drawLine(
            Offset(p.dx - 9, p.dy + 12),
            Offset(p.dx + 9, p.dy + 12),
            supportPaint,
          );
        case SupportKind.roller:
          canvas.drawCircle(Offset(p.dx, p.dy + 7), 4, supportPaint);
          canvas.drawLine(
            Offset(p.dx - 8, p.dy + 12),
            Offset(p.dx + 8, p.dy + 12),
            supportPaint,
          );
        case SupportKind.fixed:
          canvas.drawLine(
            Offset(p.dx, p.dy),
            Offset(p.dx, p.dy + 14),
            supportPaint,
          );
          for (var k = -3; k <= 3; k++) {
            canvas.drawLine(
              Offset(p.dx + k * 4.0, p.dy + 14),
              Offset(p.dx + k * 4.0 - 3, p.dy + 19),
              supportPaint,
            );
          }
        case SupportKind.free:
          canvas.drawCircle(p, 2.2, Paint()..color = st.soft);
      }
      if (solved != null && node.support != SupportKind.free) {
        final r = solved!.reactions[n][1];
        final label = _text('${r.toStringAsFixed(1)} kN', st.soft, 8);
        label.paint(canvas, Offset(p.dx - label.width / 2, p.dy + 20));
      }
    }

    if (refusal != null) return;

    // The load.
    final l = load;
    if (l == null) return;
    final member = shape.model.members[shape.path.first];
    final a = nodes[member.i], b = nodes[member.j];
    final len = shape.model.memberLength(shape.path.first);
    Offset onLine(double x) => at(
      a.x + (b.x - a.x) * (len == 0 ? 0 : x / len),
      a.y + (b.y - a.y) * (len == 0 ? 0 : x / len),
    );

    final arrow = Paint()
      ..color = st.brand
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    switch (l.kind) {
      case LoadKind.point:
        final p = onLine(l.atM);
        _arrow(canvas, arrow, p, 26);
        final t = _text(
          '${l.kN.toStringAsFixed(0)} kN',
          st.brand,
          9,
          w: FontWeight.w700,
        );
        t.paint(canvas, Offset(p.dx - t.width / 2, p.dy - 40));
        canvas.drawCircle(
          p,
          6,
          Paint()..color = st.brand.withValues(alpha: 0.25),
        );
        canvas.drawCircle(p, 3, Paint()..color = st.brand);
      case LoadKind.uniform:
      case LoadKind.partial:
        final from = l.kind == LoadKind.uniform ? 0.0 : l.atM;
        final to = l.kind == LoadKind.uniform
            ? len
            : math.min(len, l.atM + l.lengthM);
        final steps = math.max(2, ((to - from) / len * 14).round());
        for (var i = 0; i <= steps; i++) {
          final x = from + (to - from) * i / steps;
          _arrow(canvas, arrow, onLine(x), 22);
        }
        final mid = onLine((from + to) / 2);
        final t = _text(
          '${l.kN.toStringAsFixed(1)} kN/m',
          st.brand,
          9,
          w: FontWeight.w700,
        );
        t.paint(canvas, Offset(mid.dx - t.width / 2, mid.dy - 38));
      case LoadKind.moment:
        final p = onLine(l.atM);
        canvas.drawArc(
          Rect.fromCircle(center: p, radius: 11),
          -2.2,
          3.6,
          false,
          arrow,
        );
        final t = _text(
          '${l.kN.toStringAsFixed(0)} kN·m',
          st.brand,
          9,
          w: FontWeight.w700,
        );
        t.paint(canvas, Offset(p.dx - t.width / 2, p.dy - 34));
    }
  }

  void _arrow(Canvas canvas, Paint paint, Offset tip, double height) {
    canvas.drawLine(Offset(tip.dx, tip.dy - height), tip, paint);
    final head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - 3.4, tip.dy - 6)
      ..lineTo(tip.dx + 3.4, tip.dy - 6)
      ..close();
    canvas.drawPath(head, Paint()..color = paint.color);
  }

  @override
  bool shouldRepaint(LineStructurePainter old) => true;
}

/// How a diagram's line is drawn. The three actions differ by hue and by stroke,
/// so a reader who cannot tell the hues apart still reads which curve is which.
enum DiagramStroke { solid, dashed, dotted }

/// One diagram: a value at every point the solver returned, drawn against the
/// line's own chainage, with the value written at the point, and a vertical axis
/// carrying the scale and the unit.
class LineDiagramPainter extends CustomPainter {
  LineDiagramPainter({
    required this.points,
    required this.unit,
    required this.fill,
    this.markerAtM,
    this.markerValue,
    this.labelEveryPoint = true,
    this.band,
    this.stroke = DiagramStroke.solid,
    required this.palette,
  });

  final DiagramStroke stroke;

  final SheetPalette palette;

  /// (chainage along the path, value).
  final List<DiagramPoint> points;
  final String unit;
  final Color fill;

  /// The live load's position, and the influence ordinate under it.
  final double? markerAtM;
  final double? markerValue;

  /// A diagram of a handful of points labels every one of them. An influence
  /// line has a sample every few centimetres, and labelling all of them would
  /// bury the drawing, so it labels its extremes and its sign changes only.
  final bool labelEveryPoint;

  /// The envelope for this quantity: (position, largest, smallest) over every
  /// load case. Drawn as a band behind the single case's line, so the reader
  /// sees the design range and the case in one picture.
  final List<(double, double, double)>? band;

  @override
  void paint(Canvas canvas, Size size) {
    final st = _style(palette);
    if (points.isEmpty) return;
    // The left gutter is the axis: its numbers and its unit sit there, so the
    // drawing says what its height means without a caption underneath.
    const padL = 44.0, padR = 12.0, padT = 26.0, padB = 20.0;
    final total = points.last.atM;
    final width = size.width - padL - padR;
    final height = size.height - padT - padB;
    if (width <= 1 || height <= 1) return;

    var mag = 0.0;
    for (final p in points) {
      mag = math.max(mag, p.value.abs());
    }
    if (mag < 1e-9) mag = 1;

    double xOf(double m) => padL + width * (total == 0 ? 0 : m / total);
    final mid = padT + height / 2;
    double yOf(double v) => mid - height / 2 * (v / mag) * 0.86;

    final axis = Paint()
      ..color = st.grid
      ..strokeWidth = 1;
    canvas.drawLine(Offset(padL, mid), Offset(padL + width, mid), axis);
    canvas.drawLine(
      Offset(padL, padT - 8),
      Offset(padL, mid + height / 2),
      axis,
    );

    // The scale: the largest magnitude above the axis, the zero, and the
    // smallest below it, each with the unit on the top one.
    final top = _text('+${_num(mag)}', st.soft, 7.5);
    final zero = _text('0', st.soft, 7.5);
    final bottom = _text('-${_num(mag)}', st.soft, 7.5);
    final unitText = _text(unit, st.soft, 7.5);
    top.paint(canvas, Offset(padL - top.width - 4, padT - 12));
    zero.paint(canvas, Offset(padL - zero.width - 4, mid - zero.height / 2));
    bottom.paint(
      canvas,
      Offset(padL - bottom.width - 4, mid + height / 2 - bottom.height),
    );
    if (unit.isNotEmpty)
      unitText.paint(canvas, Offset(padL - unitText.width - 4, padT - 22));

    final path = Path()..moveTo(xOf(points.first.atM), yOf(points.first.value));
    for (final p in points.skip(1)) {
      path.lineTo(xOf(p.atM), yOf(p.value));
    }
    final area = Path.from(path)
      ..lineTo(xOf(points.last.atM), mid)
      ..lineTo(xOf(points.first.atM), mid)
      ..close();
    canvas.drawPath(area, Paint()..color = fill.withValues(alpha: 0.16));

    final b = band;
    if (b != null && b.length > 1) {
      final hi = Path()..moveTo(xOf(b.first.$1), yOf(b.first.$2));
      for (final e in b.skip(1)) {
        hi.lineTo(xOf(e.$1), yOf(e.$2));
      }
      for (final e in b.reversed) {
        hi.lineTo(xOf(e.$1), yOf(e.$3));
      }
      hi.close();
      canvas.drawPath(hi, Paint()..color = fill.withValues(alpha: 0.10));
      final edge = Paint()
        ..color = fill.withValues(alpha: 0.45)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      canvas.drawPath(hi, edge);
    }
    final linePaint = Paint()
      ..color = fill
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    switch (stroke) {
      case DiagramStroke.solid:
        canvas.drawPath(path, linePaint);
      case DiagramStroke.dashed:
        _dash(canvas, path, linePaint, 7, 4);
      case DiagramStroke.dotted:
        _dash(canvas, path, linePaint, 2.2, 4.5);
    }

    // One label per position on the drawing.
    //
    // The solver returns a point wherever the diagram changes and wherever it
    // jumps, and two of those can sit within a pixel of each other: the end of
    // a span and the start of the next, a breakpoint and a zero crossing. Each
    // used to get its own label, so the reader saw -15.44 twice, 3.86 twice and
    // a zero at each end, and had no way to tell a repeated number from two
    // different ones.
    //
    // So the labels are grouped by the pixel they land on. A group whose values
    // are all the same prints once. A group with two different values is a
    // jump, and it prints both, one above the line and one below, with a short
    // tick between them so the pair reads as one place with two values.
    for (final p in points) {
      canvas.drawCircle(
        Offset(xOf(p.atM), yOf(p.value)),
        2,
        Paint()..color = fill,
      );
    }
    final placed = <Rect>[];
    final groups = <int, List<double>>{};
    for (final p in points) {
      (groups[xOf(p.atM).round()] ??= <double>[]).add(p.value);
    }
    void drawLabel(double value, double x, {required bool above}) {
      final label = _text(_num(value), st.ink, 8, w: FontWeight.w700);
      final y = yOf(value);
      final lx = (x - label.width / 2)
          .clamp(0.0, math.max(0.0, size.width - label.width))
          .toDouble();
      final candidates = above
          ? [y - label.height - 5, y - label.height - 14, y + 4]
          : [y + 4, y + 13, y - label.height - 5];
      for (final ly0 in candidates) {
        final ly = ly0
            .clamp(0.0, math.max(0.0, size.height - label.height))
            .toDouble();
        final r = Rect.fromLTWH(lx, ly, label.width, label.height).inflate(1.5);
        if (placed.any((o) => o.overlaps(r))) continue;
        placed.add(r);
        label.paint(canvas, Offset(lx, ly));
        return;
      }
    }

    for (final entry in groups.entries) {
      final x = entry.key.toDouble();
      final values = entry.value;
      final hi = values.reduce(math.max), lo = values.reduce(math.min);
      final jumped = (hi - lo).abs() > 1e-6;
      if (!jumped) {
        drawLabel(values.first, x, above: values.first >= 0);
        continue;
      }
      drawLabel(hi, x, above: true);
      drawLabel(lo, x, above: false);
      // The tick that says these two belong to one place.
      final yTop = yOf(hi), yBottom = yOf(lo);
      canvas.drawLine(
        Offset(x, yTop + 3),
        Offset(x, yBottom - 3),
        Paint()
          ..color = fill.withValues(alpha: 0.55)
          ..strokeWidth = 1,
      );
    }

    if (markerAtM != null) {
      final x = xOf(markerAtM!);
      final dash = Paint()
        ..color = st.brand
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(x, padT - 6), Offset(x, mid + height / 2), dash);
      if (markerValue != null) {
        final t = _text(_num(markerValue!), st.brand, 8, w: FontWeight.w700);
        t.paint(
          canvas,
          Offset((x - t.width / 2).clamp(0.0, size.width - t.width), 2),
        );
      }
    }
  }

  /// A path drawn in dashes or dots: the same geometry, walked in steps.
  void _dash(Canvas canvas, Path path, Paint paint, double on, double off) {
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = math.min(d + on, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d = end + off;
      }
    }
  }

  String _num(double v) {
    if (v.abs() < 5e-3) return '0';
    if (v.abs() >= 1000) return v.toStringAsFixed(0);
    if (v.abs() >= 100) return v.toStringAsFixed(1);
    return v.toStringAsFixed(2);
  }

  @override
  bool shouldRepaint(LineDiagramPainter old) => true;
}
