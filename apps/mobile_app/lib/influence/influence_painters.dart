/// The drawing side of the influence screen: the beam as the user drew it, the
/// Q and M diagrams with their values written on them, and the influence
/// lines. Values are drawn, not listed somewhere else, so what the engineer
/// reads is the same drawing he is looking at.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/system/tokens.dart';
import '../l10n.dart';

import 'beam_model.dart';
import 'truss_model.dart';
import 'label_layout.dart';
import 'beam_solver.dart';
import 'influence_line.dart';

/// Where a beam sits inside its panel, in pixels.
class BeamBox {
  BeamBox(this.width, this.height, this.left, this.right, this.y)
    : span = right - left;
  final double width, height, left, right, y;
  final double span;

  double xOf(double metres, double length) => left + metres / length * span;
  double metresOf(double dx, double length) =>
      ((dx - left) / span * length).clamp(0.0, length);
}

BeamBox beamBox(Size size) {
  final left = 26.0;
  final right = size.width - 26.0;
  return BeamBox(size.width, size.height, left, right, size.height * 0.58);
}

void drawLabel(
  Canvas canvas,
  String text,
  Offset at, {
  Color color = const Color(0xFFF1F5F9),
  double size = 11,
  bool bold = false,
  TextAlign align = TextAlign.left,
  Size? bounds,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontFamily: 'Manrope',
        // the canvas does not fall back on its own: without this an Arabic
        // word inside a label comes out as boxes
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
    textDirection: TextDirection.ltr,
    textAlign: align,
  )..layout();
  var dx = at.dx;
  if (align == TextAlign.center) dx -= tp.width / 2;
  if (align == TextAlign.right) dx -= tp.width;
  var dy = at.dy;
  if (bounds != null) {
    // a label is never allowed to run off the panel: the value is the point of
    // the drawing, so it is moved inside instead of being cut
    const guard = 3.0;
    final maxX = math.max(guard, bounds.width - tp.width - guard);
    final maxY = math.max(guard, bounds.height - tp.height - guard);
    dx = dx.clamp(guard, maxX).toDouble();
    dy = dy.clamp(guard, maxY).toDouble();
  }
  tp.paint(canvas, Offset(dx, dy));
}

/// A number as the screen prints it.
///
/// A value that lands on a rounding tie, such as the 24.375 that comes out of
/// R_A x - P (x - a) - W (x - mid), arrives with a few bits of float noise on
/// either side of the tie. Two paths that compute the same quantity can then
/// print 24.37 and 24.38 for it, which reads as a disagreement between the
/// closed form and the engine. The value is snapped before the tie is decided,
/// so the same number always prints the same way.
String fmt(double v, {int digits = 2}) {
  final q = math.pow(10, digits).toDouble();
  final scaled = v * q;
  final snapped = (scaled + (scaled >= 0 ? 1e-7 : -1e-7)).roundToDouble() / q;
  final s = snapped.abs() < 5e-4 ? 0.0 : snapped;
  // a real minus sign on the drawing and the sheet, not a hyphen
  return s.toStringAsFixed(digits).replaceAll('-', '\u2212');
}

/// The beam: supports, loads, dimensions, and the section the influence lines
/// are read at.
class BeamSketchPainter extends CustomPainter {
  BeamSketchPainter({
    required this.model,
    required this.section,
    required this.dragging,
    required this.colors,
    required this.background,
    this.selectedLoad,
  });

  final BeamModel model;
  final double section;
  final bool dragging;
  final InfluenceColors colors;
  final Color background;

  /// The load the sliders are editing, drawn with a handle around it.
  ///
  /// Without it a load on the beam has no handle: it is a number in a list and
  /// an arrow on a picture, and nothing says which of the two the sliders will
  /// move. The ring is the answer, and it is also the thing he can grab.
  final int? selectedLoad;

  @override
  void paint(Canvas canvas, Size size) {
    final box = beamBox(size);
    final length = model.length;
    final labels = <LabelRequest>[];
    final obstacles = <Rect>[];
    final line = Paint()
      ..color = colors.line
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(box.left, box.y), Offset(box.right, box.y), line);

    // the section the influence lines are read at
    final sx = box.xOf(section, length);
    final dash = Paint()
      ..color = colors.accent
      ..strokeWidth = 1.2;
    for (var y = box.y - 40.0; y < box.y + 34.0; y += 7) {
      canvas.drawLine(Offset(sx, y), Offset(sx, y + 4), dash);
    }
    // the section is named in the corner, clear of the load and the beam, and
    // its position is the dashed line
    drawLabel(
      canvas,
      '${fmt(section)} m',
      Offset(box.left, 4),
      color: colors.accent,
      size: 10.5,
      bold: true,
      bounds: Size(size.width, 18),
    );
    drawLabel(
      canvas,
      tr('Section cut'),
      Offset(box.left + 46, 4),
      color: colors.accent,
      size: 10.5,
      bold: true,
      bounds: Size(size.width, 18),
    );

    // supports
    for (var i = 0; i < model.supports.length; i++) {
      final kind = model.supports[i];
      if (kind == null) continue;
      final x = box.xOf(model.spanEnds[i], length);
      _support(canvas, x, box.y, kind);
    }

    // loads
    //
    // Every load is drawn from the same object the solver was handed, and its
    // size on the paper is its size against the largest load of its kind on the
    // beam. A fixed arrow height for every point load drew a 2 kN load and a
    // 50 kN load as the same arrow, which is a picture that looks right and
    // says the wrong thing.
    var peakP = 0.0, peakW = 0.0, peakM = 0.0;
    for (final l in model.loads) {
      peakP = math.max(peakP, l.p.abs());
      peakW = math.max(peakW, math.max(l.w1.abs(), l.w2.abs()));
      peakM = math.max(peakM, l.m.abs());
    }
    for (var i = 0; i < model.loads.length; i++) {
      final l = model.loads[i];
      switch (l.kind) {
        case LoadKind.point:
          _pointLoad(canvas, box, l, length, labels, peakP);
        case LoadKind.distributed:
          _distributedLoad(canvas, box, l, length, labels, obstacles, peakW);
        case LoadKind.moment:
          _couple(canvas, box, l, length, labels, peakM);
      }
      if (selectedLoad == i) _selected(canvas, box, l, length);
    }

    // ليبلات الأحمال: تخطيط على مستطيلات النص — حمل فوق حمل بيغطي الرقم
    if (labels.isNotEmpty) {
      final placed = layoutLabels(
        labels: labels,
        obstacles: [
          Rect.fromLTRB(box.left - 4, box.y - 6, box.right + 4, box.y + 6),
          Rect.fromLTRB(box.left, box.y + 50, box.right, box.y + 74),
          ...obstacles,
        ],
        bounds: size,
        minGap: defaultMinGapPx,
      );
      for (final pl in placed) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            pl.rect.inflate(1.5),
            const Radius.circular(2.5),
          ),
          Paint()..color = background.withValues(alpha: 0.9),
        );
        _drawAt(canvas, pl.text, pl.rect.topLeft, colors.load, 10.5);
      }
    }

    // dimension line with the span lengths
    final dimY = box.y + 62;
    final dimPaint = Paint()
      ..color = colors.dim
      ..strokeWidth = 1;
    canvas.drawLine(Offset(box.left, dimY), Offset(box.right, dimY), dimPaint);
    final ends = model.spanEnds;
    for (var i = 0; i < ends.length - 1; i++) {
      final a = box.xOf(ends[i], length);
      final b = box.xOf(ends[i + 1], length);
      canvas.drawLine(Offset(a, dimY - 5), Offset(a, dimY + 5), dimPaint);
      canvas.drawLine(Offset(b, dimY - 5), Offset(b, dimY + 5), dimPaint);
      drawLabel(
        canvas,
        '${fmt(model.spans[i])} m',
        Offset((a + b) / 2, dimY + 6),
        color: colors.dim,
        size: 10,
        align: TextAlign.center,
      );
    }

    // support letters under the beam
    var letter = 0;
    for (var i = 0; i < model.supports.length; i++) {
      if (model.supports[i] == null) continue;
      final x = box.xOf(model.spanEnds[i], length);
      drawLabel(
        canvas,
        String.fromCharCode(65 + letter),
        Offset(x, box.y + 40),
        color: colors.dim,
        size: 11,
        align: TextAlign.center,
        bold: true,
      );
      letter++;
    }

    if (dragging) {
      drawLabel(
        canvas,
        tr('Drag the load'),
        Offset(box.left, box.y - 74),
        color: colors.accent,
        size: 10,
      );
    }
  }

  /// The handle of a load: the point on the drawing the reader grabs.
  static Offset handleOf(BeamBox box, BeamLoad l, double length) {
    switch (l.kind) {
      case LoadKind.point:
        return Offset(box.xOf(l.x1, length), box.y - 52);
      case LoadKind.distributed:
        return Offset(
          (box.xOf(l.x1, length) + box.xOf(l.x2, length)) / 2,
          box.y - 48,
        );
      case LoadKind.moment:
        return Offset(box.xOf(l.x1, length), box.y - 45);
    }
  }

  void _selected(Canvas canvas, BeamBox box, BeamLoad l, double length) {
    final at = handleOf(box, l, length);
    canvas.drawCircle(
      at,
      11,
      Paint()
        ..color = colors.accent.withValues(alpha: 0.16)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      at,
      11,
      Paint()
        ..color = colors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(at, 2.6, Paint()..color = colors.accent);
    drawLabel(
      canvas,
      tr('Selected'),
      Offset(at.dx + 14, at.dy - 6),
      color: colors.accent,
      size: 9,
      bold: true,
    );
  }

  void _support(Canvas canvas, double x, double y, SupportKind kind) {
    final p = Paint()..color = colors.line;
    if (kind == SupportKind.fixed) {
      // a hatched wall
      canvas.drawRect(Rect.fromLTWH(x - 4, y - 26, 6, 52), p);
      final h = Paint()
        ..color = colors.dim
        ..strokeWidth = 1;
      for (var i = -24; i < 26; i += 7) {
        canvas.drawLine(
          Offset(x - 10, y + i.toDouble()),
          Offset(x - 4, y + i + 7.0),
          h,
        );
      }
      return;
    }
    final path = Path()
      ..moveTo(x, y + 2)
      ..lineTo(x - 11, y + 22)
      ..lineTo(x + 11, y + 22)
      ..close();
    canvas.drawPath(path, p);
    if (kind == SupportKind.roller) {
      canvas.drawCircle(Offset(x - 5, y + 25), 3.2, p);
      canvas.drawCircle(Offset(x + 5, y + 25), 3.2, p);
    }
  }

  /// How long a point load's arrow is drawn, px: 18 at the smallest and 52 at
  /// the largest load on the beam.
  static double pointArrowLength(double p, double peakP) {
    if (peakP <= 1e-9) return 52;
    final t = (p.abs() / peakP).clamp(0.0, 1.0);
    return 18 + 34 * t;
  }

  /// The four corners of a distributed load's outline: where it starts and ends
  /// on the beam, and how tall it is at each end. A pure function of the load,
  /// the box and the largest intensity on the beam, so a test can hold the
  /// drawing to the load instead of to a screenshot.
  static ({double x1, double x2, double y1, double y2, double baseY})
  distributedOutline(BeamBox box, BeamLoad l, double length, double peakW) {
    const height = 34.0;
    final x1 = box.xOf(l.x1, length);
    final x2 = box.xOf(l.x2, length);
    final baseY = box.y - 14;
    final peak = peakW <= 1e-9 ? 1.0 : peakW;
    return (
      x1: x1,
      x2: x2,
      y1: baseY - height * (l.w1.abs() / peak),
      y2: baseY - height * (l.w2.abs() / peak),
      baseY: baseY,
    );
  }

  void _pointLoad(
    Canvas canvas,
    BeamBox box,
    BeamLoad l,
    double length,
    List<LabelRequest> labels,
    double peakP,
  ) {
    final x = box.xOf(l.x1, length);
    final arrow = Paint()
      ..color = colors.load
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final top = box.y - 3 - pointArrowLength(l.p, peakP);
    canvas.drawLine(Offset(x, top), Offset(x, box.y - 3), arrow);
    final head = Path()
      ..moveTo(x, box.y - 1)
      ..lineTo(x - 6, box.y - 12)
      ..lineTo(x + 6, box.y - 12)
      ..close();
    canvas.drawPath(head, Paint()..color = colors.load);
    labels.add(
      LabelRequest(
        text: 'P = ${fmt(l.p)} kN',
        anchor: Offset(x, top - 4),
        direction: const Offset(1, 0),
        size: _measure('P = ${fmt(l.p)} kN', 10.5).size,
      ),
    );
    drawLabel(
      canvas,
      'x = ${fmt(l.x1)}',
      Offset(x, box.y + 24),
      color: colors.load,
      size: 9,
      align: TextAlign.center,
    );
  }

  void _distributedLoad(
    Canvas canvas,
    BeamBox box,
    BeamLoad l,
    double length,
    List<LabelRequest> labels,
    List<Rect> obstacles,
    double peakW,
  ) {
    final wMax = math.max(l.w1.abs(), l.w2.abs());
    if (wMax < 1e-9) return;
    final outline = distributedOutline(box, l, length, peakW);
    final a = outline.x1, b = outline.x2;
    final y1 = outline.y1, y2 = outline.y2;
    final topY = math.min(y1, y2);
    final fill = Path()
      ..moveTo(a, box.y - 14)
      ..lineTo(a, y1)
      ..lineTo(b, y2)
      ..lineTo(b, box.y - 14)
      ..close();
    canvas.drawPath(fill, Paint()..color = colors.load.withValues(alpha: 0.16));
    final edge = Paint()
      ..color = colors.load
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(a, y1), Offset(b, y2), edge);
    for (var x = a; x <= b + 0.1; x += 9) {
      final t = (x - a) / math.max(b - a, 1e-6);
      final yTop = y1 + (y2 - y1) * t;
      canvas.drawLine(
        Offset(x, yTop),
        Offset(x, box.y - 15),
        edge..strokeWidth = 1,
      );
    }
    final text = l.w1 == l.w2
        ? 'w = ${fmt(l.w1)} kN/m'
        : 'w = ${fmt(l.w1)} → ${fmt(l.w2)} kN/m';
    obstacles.add(Rect.fromLTRB(a, topY, b, box.y - 14));
    labels.add(
      LabelRequest(
        text: text,
        anchor: Offset((a + b) / 2, topY - 4),
        direction: const Offset(1, 0),
        size: _measure(text, 10.5).size,
      ),
    );
  }

  void _couple(
    Canvas canvas,
    BeamBox box,
    BeamLoad l,
    double length,
    List<LabelRequest> labels,
    double peakM,
  ) {
    final x = box.xOf(l.x1, length);
    final c = Offset(x, box.y - 30);
    final radius = peakM <= 1e-9
        ? 15.0
        : 9.0 + 12.0 * (l.m.abs() / peakM).clamp(0.0, 1.0);
    final p = Paint()
      ..color = colors.load
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: radius),
      0.5,
      4.2,
      false,
      p,
    );
    labels.add(
      LabelRequest(
        text: 'M = ${fmt(l.m)} kNm',
        anchor: Offset(x, box.y - 50),
        direction: const Offset(1, 0),
        size: _measure('M = ${fmt(l.m)} kNm', 10.5).size,
      ),
    );
  }

  TextPainter _measure(String text, double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: size,
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontWeight: FontWeight.w700,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  void _drawAt(
    Canvas canvas,
    String text,
    Offset at,
    Color color,
    double size,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant BeamSketchPainter old) =>
      old.model != model ||
      old.section != section ||
      old.dragging != dragging ||
      old.selectedLoad != selectedLoad;
}

/// A Q or M diagram, drawn on a zero axis, with the extreme values written at
/// their place and the values at the supports.
class DiagramPainter extends CustomPainter {
  DiagramPainter({
    required this.stations,
    required this.kind,
    required this.colors,
    required this.spanEnds,
    required this.maxValue,
    required this.minValue,
    required this.xAtMax,
    required this.xAtMin,
  });

  final List<BeamStation> stations;
  final String kind; // 'Q' or 'M'
  final InfluenceColors colors;
  final List<double> spanEnds;
  final double maxValue, minValue, xAtMax, xAtMin;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 26.0, right = 26.0;
    final top = 26.0, bottom = size.height - 26.0;
    final width = size.width - left - right;
    final span = spanEnds.last <= 0 ? 1.0 : spanEnds.last;
    final peak = math.max(maxValue.abs(), minValue.abs());
    final scale = peak < 1e-9 ? 0.0 : (bottom - top) / 2 / peak;
    final zeroY = (top + bottom) / 2;

    final axis = Paint()
      ..color = colors.dim
      ..strokeWidth = 1;
    canvas.drawLine(Offset(left, zeroY), Offset(left + width, zeroY), axis);

    double xPix(double x) => left + x / span * width;
    double yPix(double v) => zeroY - v * scale;

    if (stations.isNotEmpty) {
      final fill = Path()
        ..moveTo(
          xPix(stations.first.x),
          yPix(kind == 'Q' ? stations.first.q : stations.first.m),
        );
      for (final s in stations) {
        fill.lineTo(xPix(s.x), yPix(kind == 'Q' ? s.q : s.m));
      }
      fill.lineTo(xPix(stations.last.x), zeroY);
      fill.lineTo(xPix(stations.first.x), zeroY);
      fill.close();
      canvas.drawPath(
        fill,
        Paint()..color = colors.accent.withValues(alpha: 0.18),
      );
      final stroke = Paint()
        ..color = colors.accent
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke;
      canvas.drawPath(fill, stroke);
    }

    // supports as small ticks on the axis
    for (final e in spanEnds) {
      canvas.drawLine(
        Offset(xPix(e), zeroY - 4),
        Offset(xPix(e), zeroY + 4),
        Paint()..color = colors.line,
      );
    }

    // the values that matter, written where they happen, in one format
    final unit = kind == 'Q' ? 'kN' : 'kNm';
    String line(double v, double x) => '$kind = ${fmt(v)} $unit @ ${fmt(x)} m';
    final biggest = maxValue.abs() >= minValue.abs();
    if (peak > 1e-9) {
      final big = biggest ? maxValue : minValue;
      final bx = biggest ? xAtMax : xAtMin;
      drawLabel(
        canvas,
        line(big, bx),
        Offset(xPix(bx), yPix(big) + (big >= 0 ? -17 : 5)),
        color: colors.accent,
        size: 10.5,
        align: TextAlign.center,
        bold: true,
        bounds: size,
      );
    }
    // when both extremes sit at the same place, one label says it: two on top of
    // each other is noise, not information
    final samePlace =
        (xAtMax - xAtMin).abs() <
        0.05 * (spanEnds.last <= 0 ? 1 : spanEnds.last);
    if (maxValue.abs() > 1e-9 && minValue.abs() > 1e-9 && !samePlace) {
      final small = biggest ? minValue : maxValue;
      final sx = biggest ? xAtMin : xAtMax;
      drawLabel(
        canvas,
        line(small, sx),
        Offset(xPix(sx), yPix(small) + (small >= 0 ? -17 : 5)),
        color: colors.dim,
        size: 10.5,
        align: TextAlign.center,
        bounds: size,
      );
    }
  }

  @override
  bool shouldRepaint(covariant DiagramPainter old) => true;
}

/// Influence lines: one line per quantity, each labelled with its peak.
class InfluencePainter extends CustomPainter {
  InfluencePainter({
    required this.lines,
    required this.span,
    required this.colors,
    required this.background,
    this.markerAt,
    this.markerText,
  });

  final List<InfluenceLine> lines;
  final double span;
  final InfluenceColors colors;

  /// Where the travelling load stands now, in metres from the left end, and
  /// what to write over it. A position set by a slider, by a number box or by
  /// a finger reads the same on the picture, so the three controls cannot
  /// disagree about where the load is.
  final double? markerAt;
  final String? markerText;

  /// The panel colour, so a label box hides the line behind it.
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 26.0, right = 26.0;
    final top = 22.0, bottom = size.height - 22.0;
    final width = size.width - left - right;
    var peak = 0.0;
    for (final l in lines) {
      peak = math.max(peak, math.max(l.maxValue.abs(), l.minValue.abs()));
    }
    final zeroY = (top + bottom) / 2;
    final scale = peak < 1e-9 ? 0.0 : (bottom - top) / 2 / peak;
    canvas.drawLine(
      Offset(left, zeroY),
      Offset(left + width, zeroY),
      Paint()
        ..color = colors.dim
        ..strokeWidth = 1,
    );
    double xPix(double x) => left + x / span * width;
    double yPix(double v) => zeroY - v * scale;

    // the horizontal axis in metres, so each chart can be read on its own
    for (final f in [0.0, 0.5, 1.0]) {
      final x = left + width * f;
      canvas.drawLine(
        Offset(x, size.height - 12),
        Offset(x, size.height - 8),
        Paint()..color = colors.dim,
      );
      drawLabel(
        canvas,
        fmt(span * f),
        Offset(x, size.height - 10),
        color: colors.dim,
        size: 8.5,
        align: TextAlign.center,
        bounds: size,
      );
    }

    final marker = markerAt;
    if (marker != null && lines.isNotEmpty) {
      final x = xPix(marker.clamp(0.0, span));
      final v = lines.first.at(marker);
      final ink = colors.palette.warning;
      canvas.drawLine(
        Offset(x, top),
        Offset(x, bottom),
        Paint()
          ..color = ink.withValues(alpha: 0.65)
          ..strokeWidth = 1.2,
      );
      canvas.drawCircle(Offset(x, yPix(v)), 4, Paint()..color = ink);
      if (markerText != null) {
        drawLabel(
          canvas,
          markerText!,
          Offset(x, top - 10),
          color: ink,
          size: 9,
          align: TextAlign.center,
          bounds: size,
        );
      }
    }

    // The four series colours are the app's element colours, not hex written
    // here: a hand-picked blue and teal stayed on the sheet after the palette
    // moved, and two blues that came from two places drift apart.
    final palette = [
      colors.palette.accent,
      colors.palette.success,
      colors.palette.warning,
      colors.palette.info,
    ];
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      final color = palette[i % palette.length];
      final path = Path();
      for (var k = 0; k < l.positions.length; k++) {
        final p = Offset(xPix(l.positions[k]), yPix(l.values[k]));
        if (k == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 1.8
          ..style = PaintingStyle.stroke,
      );
      // peak marker + label
      final top2 = l.maxValue.abs() >= l.minValue.abs()
          ? Offset(xPix(l.xAtMaxValue), yPix(l.maxValue))
          : Offset(xPix(l.xAtMinValue), yPix(l.minValue));
      canvas.drawCircle(top2, 3, Paint()..color = color);
      final v = l.maxValue.abs() >= l.minValue.abs() ? l.maxValue : l.minValue;
      // sit above the peak (or below a negative one) and stagger, so two
      // labels never share a line
      final labelY = (v >= 0 ? top2.dy - 26 : top2.dy + 8) - 11.0 * (i % 2);
      final tp = TextPainter(
        text: TextSpan(
          text: '${l.label}: ${fmt(v, digits: 3)}',
          style: TextStyle(
            color: color,
            fontSize: 9.5,
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      const guard = 3.0;
      final dx = (top2.dx - tp.width / 2)
          .clamp(guard, math.max(guard, size.width - tp.width - guard))
          .toDouble();
      final dy = labelY
          .clamp(guard, math.max(guard, size.height - tp.height - guard))
          .toDouble();
      final box3 = Rect.fromLTWH(dx - 3, dy - 1, tp.width + 6, tp.height + 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box3, const Radius.circular(3)),
        Paint()..color = background,
      );
      tp.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(covariant InfluencePainter old) => true;
}

/// The colours the painters use, read once from the app palette.
class InfluenceColors {
  InfluenceColors(
    this.line,
    this.dim,
    this.accent,
    this.load, {
    Palette? palette,
  }) : palette = palette ?? Palette.of(Brightness.dark);

  final Color line, dim, accent, load;

  /// The theme the four series colours come from. A painter that writes its own
  /// hex picks a blue the palette has never seen, and the two blues then drift
  /// apart the next time the palette moves.
  final Palette palette;

  factory InfluenceColors.of(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return InfluenceColors(
      p.textPrimary,
      p.textSecondary,
      p.accent,
      p.warning,
      palette: p,
    );
  }
}

/// The truss: members coloured by tension or compression, the force written on
/// each one, the travelling load, and the reactions.
/// Where a truss sits inside its panel, in pixels.
///
/// The painter draws with this and the screen reads a tap back through it, so a
/// node placed with a finger lands where the finger was: two mappings would put
/// the node somewhere else the moment one of them changed.
class TrussBox {
  TrussBox._(this.scale, this.originX, this.originY, this.minX, this.minY);

  factory TrussBox.of(List<TrussJoint> joints, Size size) {
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final j in joints) {
      minX = math.min(minX, j.x);
      maxX = math.max(maxX, j.x);
      minY = math.min(minY, j.y);
      maxY = math.max(maxY, j.y);
    }
    if (!minX.isFinite) {
      minX = 0;
      maxX = 1;
      minY = 0;
      maxY = 1;
    }
    const pad = 46.0;
    final w = math.max(maxX - minX, 1e-6), h = math.max(maxY - minY, 1e-6);
    final sx = (size.width - 2 * pad) / w;
    final sy = (size.height - 2 * pad - 40) / h;
    final scale = math.min(sx, sy);
    final originX = pad + (size.width - 2 * pad - w * scale) / 2;
    final originY = size.height - pad;
    return TrussBox._(scale, originX, originY, minX, minY);
  }

  final double scale, originX, originY, minX, minY;

  Offset at(TrussJoint j) =>
      Offset(originX + (j.x - minX) * scale, originY - (j.y - minY) * scale);

  Offset atXY(double x, double y) =>
      Offset(originX + (x - minX) * scale, originY - (y - minY) * scale);

  /// The position in metres of a point in the panel.
  ({double x, double y}) metresOf(Offset p) =>
      (x: minX + (p.dx - originX) / scale, y: minY + (originY - p.dy) / scale);
}

class TrussPainter extends CustomPainter {
  TrussPainter({
    required this.model,
    required this.forces,
    required this.loadJoint,
    this.pathJoints = const [],
    required this.selected,
    required this.colors,
    required this.background,
    this.selectedJoint,
  });

  final TrussModel model;
  final List<double> forces;
  final int loadJoint;

  /// عقد مسار حمل الوحدة — بيترسم بلون مختلف عشان يبان مسار إيه.
  final List<int> pathJoints;
  final String selected;
  final InfluenceColors colors;
  final Color background;

  /// The node the editor is on, ringed on the drawing.
  final int? selectedJoint;

  @override
  void paint(Canvas canvas, Size size) {
    if (model.joints.isEmpty) return;
    final box = TrussBox.of(model.joints, size);
    Offset px(TrussJoint j) => box.at(j);

    var peak = 1e-9;
    for (final f in forces) {
      peak = math.max(peak, f.abs());
    }

    final labelRequests = <LabelRequest>[];
    final labelColors = <Color>[];
    final obstacles = <Rect>[];

    // الأعضاء: خطوط بس. الليبلات بتتخطط بعدين على مستطيلات نص.
    for (var i = 0; i < model.members.length; i++) {
      final m = model.members[i];
      final f = i < forces.length ? forces[i] : 0.0;
      final tension = f >= 0;
      final color = m.label == selected
          ? colors.accent
          : (tension ? colors.palette.accent : colors.palette.warning);
      final thick = 2.0 + 2.0 * (f.abs() / peak);
      final a = px(model.joints[m.i]), b = px(model.joints[m.j]);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = color
          ..strokeWidth = thick
          ..strokeCap = StrokeCap.round,
      );
      // علامة ناقص حقيقية: "-8.33" بتتقري "0.33" لو السهم غطى الشرطة
      final text = memberLabelText(m.label, f);
      final tp = _measure(text, 9.5);
      labelRequests.add(
        LabelRequest(
          text: text,
          anchor: Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2),
          direction: b - a,
          size: Size(tp.width, tp.height),
        ),
      );
      labelColors.add(color);
    }

    // مسار حمل الوحدة: خط متقطع بلون الحمل
    if (pathJoints.length >= 2) {
      final paint = Paint()
        ..color = colors.load.withValues(alpha: 0.85)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < pathJoints.length - 1; i++) {
        final a = px(model.joints[pathJoints[i]]),
            b = px(model.joints[pathJoints[i + 1]]);
        final total = (b - a).distance;
        if (total < 1e-6) continue;
        final dir = (b - a) / total;
        var t = 0.0;
        while (t < total) {
          final t2 = math.min(t + 6.0, total);
          canvas.drawLine(a + dir * t, a + dir * t2, paint);
          t = t2 + 4.0;
        }
      }
    }

    for (var i = 0; i < model.joints.length; i++) {
      final p = px(model.joints[i]);
      canvas.drawCircle(p, 3.4, Paint()..color = colors.line);
      obstacles.add(Rect.fromCircle(center: p, radius: 5));
      if (selectedJoint == i) {
        canvas.drawCircle(
          p,
          9,
          Paint()
            ..color = colors.accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        drawLabel(
          canvas,
          'N${i + 1}',
          Offset(p.dx + 10, p.dy - 14),
          color: colors.accent,
          size: 9.5,
          bold: true,
        );
      }
    }

    // supports
    model.supports.forEach((joint, kind) {
      final p = px(model.joints[joint]);
      final path = Path()
        ..moveTo(p.dx, p.dy + 3)
        ..lineTo(p.dx - 8, p.dy + 17)
        ..lineTo(p.dx + 8, p.dy + 17)
        ..close();
      canvas.drawPath(path, Paint()..color = colors.line);
      if (kind == TrussSupport.roller) {
        canvas.drawCircle(
          Offset(p.dx - 3.5, p.dy + 20),
          2.6,
          Paint()..color = colors.line,
        );
        canvas.drawCircle(
          Offset(p.dx + 3.5, p.dy + 20),
          2.6,
          Paint()..color = colors.line,
        );
      }
      obstacles.add(Rect.fromLTRB(p.dx - 10, p.dy, p.dx + 10, p.dy + 24));
    });

    // the travelling load
    if (loadJoint >= 0 && loadJoint < model.joints.length) {
      final p = px(model.joints[loadJoint]);
      final top = p.dy - 40;
      canvas.drawLine(
        Offset(p.dx, top),
        Offset(p.dx, p.dy - 5),
        Paint()
          ..color = colors.load
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
      final head = Path()
        ..moveTo(p.dx, p.dy - 3)
        ..lineTo(p.dx - 5.5, p.dy - 13)
        ..lineTo(p.dx + 5.5, p.dy - 13)
        ..close();
      canvas.drawPath(head, Paint()..color = colors.load);
      // سهم الحمل منطقة ممنوعة لأي ليبل
      obstacles.add(Rect.fromLTRB(p.dx - 8, top - 2, p.dx + 8, p.dy - 2));
    }

    // مفتاح الألوان كمان ممنوع يتغطى
    final legendRect = Rect.fromLTRB(
      size.width - 232,
      size.height - 24,
      size.width,
      size.height - 2,
    );
    obstacles.add(legendRect);

    final placed = layoutLabels(
      labels: labelRequests,
      obstacles: obstacles,
      bounds: size,
      minGap: defaultMinGapPx,
    );
    for (var i = 0; i < placed.length; i++) {
      final r = placed[i].rect;
      // خلفية خلف النص عشان خط العضو ما يقطعش الرقم
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.inflate(1.5), const Radius.circular(2.5)),
        Paint()..color = background.withValues(alpha: 0.9),
      );
      _drawAt(canvas, placed[i].text, r.topLeft, labelColors[i], 9.5);
    }

    drawLabel(
      canvas,
      tr('blue = tension (+) · orange = compression (−)'),
      Offset(size.width - 6, size.height - 14),
      color: colors.dim,
      size: 9.5,
      align: TextAlign.right,
      bounds: size,
    );
  }

  TextPainter _measure(String text, double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: size,
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontWeight: FontWeight.w700,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  void _drawAt(
    Canvas canvas,
    String text,
    Offset at,
    Color color,
    double size,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant TrussPainter old) => true;
}

/// The moment envelope: the largest and the smallest moment at every section,
/// with the case that produced each extreme written at its place.
class EnvelopePainter extends CustomPainter {
  EnvelopePainter({
    required this.xs,
    required this.maxM,
    required this.minM,
    required this.maxCase,
    required this.minCase,
    required this.colors,
    required this.background,
  });

  final List<double> xs;
  final List<double> maxM, minM;
  final String maxCase, minCase;
  final InfluenceColors colors;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    if (xs.isEmpty) return;
    const left = 26.0, right = 26.0;
    final top = 26.0, bottom = size.height - 24.0;
    final width = size.width - left - right;
    final span = xs.last <= 0 ? 1.0 : xs.last;
    var peak = 0.0;
    for (var i = 0; i < xs.length; i++) {
      peak = math.max(peak, math.max(maxM[i].abs(), minM[i].abs()));
    }
    final zeroY = (top + bottom) / 2;
    final scale = peak < 1e-9 ? 0.0 : (bottom - top) / 2 / peak;
    double xPix(double x) => left + x / span * width;
    double yPix(double v) => zeroY - v * scale;

    canvas.drawLine(
      Offset(left, zeroY),
      Offset(left + width, zeroY),
      Paint()
        ..color = colors.dim
        ..strokeWidth = 1,
    );

    final band = Path();
    for (var i = 0; i < xs.length; i++) {
      final p = Offset(xPix(xs[i]), yPix(maxM[i]));
      if (i == 0) {
        band.moveTo(p.dx, p.dy);
      } else {
        band.lineTo(p.dx, p.dy);
      }
    }
    for (var i = xs.length - 1; i >= 0; i--) {
      band.lineTo(xPix(xs[i]), yPix(minM[i]));
    }
    band.close();
    canvas.drawPath(
      band,
      Paint()..color = colors.accent.withValues(alpha: 0.16),
    );

    for (final (values, color) in [
      (maxM, colors.accent),
      (minM, colors.load),
    ]) {
      final path = Path();
      for (var i = 0; i < xs.length; i++) {
        final p = Offset(xPix(xs[i]), yPix(values[i]));
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
    }

    var iMax = 0, iMin = 0;
    for (var i = 0; i < xs.length; i++) {
      if (maxM[i] > maxM[iMax]) iMax = i;
      if (minM[i] < minM[iMin]) iMin = i;
    }
    if (peak > 1e-9) {
      drawLabel(
        canvas,
        'M+ ${fmt(maxM[iMax])} @ ${fmt(xs[iMax])} m — $maxCase',
        Offset(xPix(xs[iMax]), yPix(maxM[iMax]) - 16),
        color: colors.accent,
        size: 9.5,
        align: TextAlign.center,
        bold: true,
        bounds: size,
      );
      if (minM[iMin] < -0.005) {
        drawLabel(
          canvas,
          'M- ${fmt(minM[iMin])} @ ${fmt(xs[iMin])} m — $minCase',
          Offset(xPix(xs[iMin]), yPix(minM[iMin]) + 5),
          color: colors.load,
          size: 9.5,
          align: TextAlign.center,
          bold: true,
          bounds: size,
        );
      }
    }
    drawLabel(
      canvas,
      fmt(span),
      Offset(left + width, size.height - 10),
      color: colors.dim,
      size: 8.5,
      align: TextAlign.right,
      bounds: size,
    );
  }

  @override
  bool shouldRepaint(covariant EnvelopePainter old) => true;
}
