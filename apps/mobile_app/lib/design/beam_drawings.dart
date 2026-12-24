// A beam's section, its cage in three dimensions and its moment diagram, drawn
// from the design's own numbers.
//
// The section takes the bars the schedule chose: the count and the diameter of
// the bottom row and the top row are the design's, not a count the painter
// works out from an area. The stirrup spacing is the design's too, so the
// call-out on the drawing is the number the schedule prints.
//
// The ink comes from the theme (drawing_ink.dart), and the widths carry the
// order: the concrete face is the heaviest line, a main bar heavier than a
// stirrup, a stirrup heavier than a dimension.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../bar_schedule.dart';
import 'drawing_ink.dart';

class BeamSectionDrawing extends StatelessWidget {
  const BeamSectionDrawing({
    super.key,
    required this.widthMm,
    required this.depthMm,
    required this.coverMm,
    required this.stirrupDiaMm,
    required this.stirrupSpacingMm,
    required this.bottom,
    required this.top,
  });

  final double widthMm, depthMm, coverMm, stirrupDiaMm, stirrupSpacingMm;

  /// The bottom row the schedule chose. Null when the design holds no row: the
  /// drawing then prints a dash instead of a bar count.
  final BarChoice? bottom;

  /// The top row, the same way.
  final BarChoice? top;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SectionPainter(
        ink: DrawingInk.of(context),
        b: widthMm,
        h: depthMm,
        cover: coverMm,
        stirrupDia: stirrupDiaMm,
        stirrupSpacing: stirrupSpacingMm,
        bottom: bottom,
        top: top,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _SectionPainter extends CustomPainter {
  _SectionPainter({
    required this.ink,
    required this.b,
    required this.h,
    required this.cover,
    required this.stirrupDia,
    required this.stirrupSpacing,
    required this.bottom,
    required this.top,
  });

  final DrawingInk ink;
  final double b, h, cover, stirrupDia, stirrupSpacing;
  final BarChoice? bottom, top;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 46.0, right = 64.0, top0 = 40.0, bottom0 = 62.0;
    final s = math.min(
      (size.width - left - right) / b,
      (size.height - top0 - bottom0) / h,
    );
    if (!s.isFinite || s <= 0) return;
    final r = Rect.fromLTWH(
      left + (size.width - left - right - b * s) / 2,
      top0 + (size.height - top0 - bottom0 - h * s) / 2,
      b * s,
      h * s,
    );

    final face = _stroke(ink.face, DrawingInk.wFace);
    final hatch = _stroke(ink.hatch, DrawingInk.wHatch);
    final dim = _stroke(ink.dim, DrawingInk.wDim);
    final link = _stroke(ink.link, DrawingInk.wLink);
    final barP = Paint()..color = ink.mainBar;

    canvas.drawRect(r, Paint()..color = ink.hatch);
    canvas.save();
    canvas.clipRect(r);
    for (var x = r.left - r.height; x < r.right + r.height; x += 7) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), hatch);
    }
    canvas.restore();
    canvas.drawRect(r, face);

    // The stirrup, on the cover.
    final st = r.deflate(cover * s);
    canvas.drawRect(st, link);

    // The rows the schedule chose, at their own diameter on the stirrup.
    double rowY(BarChoice? row, bool isBottom) {
      final d = row?.diameterMm ?? 0;
      final off = (cover + stirrupDia + d / 2) * s;
      return isBottom ? r.bottom - off : r.top + off;
    }

    double rowRadius(BarChoice? row) =>
        math.max(2.2, (row?.diameterMm ?? 0) / 2 * s);

    void row(BarChoice? bars, bool isBottom) {
      if (bars == null || bars.count <= 0) return;
      final n = bars.count;
      final d = bars.diameterMm;
      final inset = (cover + stirrupDia + d / 2) * s;
      final y = rowY(bars, isBottom);
      final span = r.width - 2 * inset;
      final step = n > 1 ? span / (n - 1) : 0.0;
      for (var i = 0; i < n; i++) {
        canvas.drawCircle(
          Offset(r.left + inset + step * i, y),
          rowRadius(bars),
          barP,
        );
      }
    }

    row(top, false);
    row(bottom, true);

    // b under, h at the left, the cover from the face to the stirrup.
    final by = r.bottom + 16;
    canvas.drawLine(Offset(r.left, by), Offset(r.right, by), dim);
    for (final x in [r.left, r.right]) {
      canvas.drawLine(Offset(x - 3, by + 3), Offset(x + 3, by - 3), dim);
      canvas.drawLine(Offset(x, r.bottom + 2), Offset(x, by + 3), dim);
    }
    _text(canvas, 'b = ${_n(b)}', Offset(r.center.dx, by + 10));

    final hx = r.left - 18;
    canvas.drawLine(Offset(hx, r.top), Offset(hx, r.bottom), dim);
    for (final y in [r.top, r.bottom]) {
      canvas.drawLine(Offset(hx - 3, y + 3), Offset(hx + 3, y - 3), dim);
      canvas.drawLine(Offset(r.left - 2, y), Offset(hx - 3, y), dim);
    }
    _text(
      canvas,
      'h = ${_n(h)}',
      Offset(hx - 8, r.center.dy),
      rotate: -math.pi / 2,
    );

    final cy = r.bottom + 40;
    final cx0 = r.right - cover * s, cx1 = r.right;
    canvas.drawLine(Offset(cx0, by + 6), Offset(cx0, cy + 3), dim);
    canvas.drawLine(Offset(cx1, by + 6), Offset(cx1, cy + 3), dim);
    canvas.drawLine(Offset(cx0, cy), Offset(cx1, cy), dim);
    _text(canvas, 'c = ${_n(cover)}', Offset(cx1 + 8, cy - 10), left: true);

    // The three call-outs. A row the design does not hold prints a dash.
    _callout(
      canvas,
      _barLabel(top),
      Offset(4, 8),
      Offset(4 + _w(_barLabel(top)) + 4, 13),
      Offset(r.left + (cover + stirrupDia) * s, rowY(top, false) - 2),
    );
    final bottomY = rowY(bottom, true);
    _callout(
      canvas,
      _barLabel(bottom),
      Offset(4, bottomY - 5),
      Offset(4 + _w(_barLabel(bottom)) + 4, bottomY),
      Offset(r.left + (cover + stirrupDia) * s, bottomY),
    );
    final linkText = stirrupSpacing > 0
        ? 'T${_n(stirrupDia)}@${_n(stirrupSpacing)}'
        : 'T${_n(stirrupDia)}';
    _callout(
      canvas,
      linkText,
      Offset(r.right + 10, 10),
      Offset(r.right + 6, 15),
      Offset(st.right, st.top + 2),
    );
  }

  String _barLabel(BarChoice? row) {
    if (row == null || row.count <= 0) return '—';
    return '${row.count}T${row.diameterMm.toStringAsFixed(0)}';
  }

  static String _n(double v) => v.toStringAsFixed(0);

  Paint _stroke(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..color = c;

  TextPainter _tp(String text, double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['NotoSansArabic'],
        fontSize: size,
        letterSpacing: 0.4,
        fontWeight: FontWeight.w600,
        color: ink.text,
      ),
    ),
    textDirection: TextDirection.ltr,
  );

  double _w(String text) {
    final tp = _tp(text, DrawingInk.tCallout)..layout();
    return tp.width;
  }

  void _callout(Canvas canvas, String text, Offset at, Offset from, Offset to) {
    final tp = _tp(text, DrawingInk.tCallout)..layout();
    tp.paint(canvas, at);
    canvas.drawLine(from, to, _stroke(ink.dim, DrawingInk.wDim));
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    double rotate = 0,
    bool left = false,
  }) {
    final tp = _tp(text, DrawingInk.tDim)..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(left ? 0 : -tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SectionPainter old) =>
      old.b != b ||
      old.h != h ||
      old.cover != cover ||
      old.stirrupSpacing != stirrupSpacing ||
      old.bottom?.count != bottom?.count ||
      old.top?.count != top?.count ||
      old.ink.face != ink.face;
}

/// The cage over the span: the four corner bars the section shows, the stirrups
/// at the design's spacing, and the span itself.
///
/// It is a wireframe and says so: no concrete, no deflection, no cover in three
/// dimensions beyond the stirrup it draws. What it does carry is the count that
/// matters to a fixer - how many stirrups over this span at this spacing.
class BeamCage3D extends StatelessWidget {
  const BeamCage3D({
    super.key,
    required this.spanMm,
    required this.widthMm,
    required this.depthMm,
    required this.coverMm,
    required this.stirrupDiaMm,
    required this.stirrupSpacingMm,
    required this.bottom,
    required this.top,
  });

  final double spanMm, widthMm, depthMm, coverMm, stirrupDiaMm;
  final double stirrupSpacingMm;
  final BarChoice? bottom, top;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CagePainter(
        ink: DrawingInk.of(context),
        span: spanMm,
        b: widthMm,
        h: depthMm,
        cover: coverMm,
        stirrupDia: stirrupDiaMm,
        spacing: stirrupSpacingMm,
        bottom: bottom,
        top: top,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _CagePainter extends CustomPainter {
  _CagePainter({
    required this.ink,
    required this.span,
    required this.b,
    required this.h,
    required this.cover,
    required this.stirrupDia,
    required this.spacing,
    required this.bottom,
    required this.top,
  });

  final DrawingInk ink;
  final double span, b, h, cover, stirrupDia, spacing;
  final BarChoice? bottom, top;

  @override
  void paint(Canvas canvas, Size size) {
    if (span <= 0 || b <= 0 || h <= 0) return;
    const pad = 30.0;
    // An isometric that keeps the span the long axis: x along the beam, y into
    // the page, z up.
    const cosA = 0.86, sinA = 0.5;
    double sx(double x, double y) => x + y * cosA * 0.55;
    double sy(double y, double z) => -z - y * sinA * 0.55;

    // A 5 m beam drawn whole is a line with a section too small to read. The
    // cage shows a segment with a break at each end, and says how much of the
    // span it is showing.
    final shown = math.min(span, 1500.0);
    final xs = [0.0, shown];
    final ys = [0.0, b];
    final zs = [0.0, h];
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final x in xs) {
      for (final y in ys) {
        for (final z in zs) {
          final px = sx(x, y), py = sy(y, z);
          minX = math.min(minX, px);
          maxX = math.max(maxX, px);
          minY = math.min(minY, py);
          maxY = math.max(maxY, py);
        }
      }
    }
    final s = math.min(
      (size.width - 2 * pad) / (maxX - minX),
      (size.height - 2 * pad) / (maxY - minY),
    );
    Offset p(double x, double y, double z) => Offset(
      pad + (sx(x, y) - minX) * s,
      pad + (sy(y, z) - minY) * s,
    );

    final thin = _stroke(ink.hatch, DrawingInk.wHatch);
    final bar = _stroke(ink.mainBar, DrawingInk.wBar);
    final link = _stroke(ink.link, DrawingInk.wLink);

    // The concrete, as a light wireframe box.
    for (final y in ys) {
      canvas.drawLine(p(0, y, 0), p(shown, y, 0), thin);
      canvas.drawLine(p(0, y, h), p(shown, y, h), thin);
    }
    for (final x in xs) {
      canvas.drawLine(p(x, 0, 0), p(x, b, 0), thin);
      canvas.drawLine(p(x, 0, h), p(x, b, h), thin);
      canvas.drawLine(p(x, 0, 0), p(x, 0, h), thin);
      canvas.drawLine(p(x, b, 0), p(x, b, h), thin);
    }

    // The four corner bars, at the stirrup's inside face.
    final c = cover + stirrupDia;
    if (c * 2 < b && c * 2 < h) {
      for (final y in [c, b - c]) {
        for (final z in [c, h - c]) {
          canvas.drawLine(p(0, y, z), p(shown, y, z), bar);
        }
      }
    }

    // The stirrups at the design's spacing.
    if (spacing > 0) {
      for (var x = 0.0; x <= shown; x += spacing) {
        if (c * 2 < b && c * 2 < h) {
          final a = p(x, c, c), bb = p(x, b - c, c);
          final cc = p(x, b - c, h - c), dd = p(x, c, h - c);
          canvas.drawLine(a, bb, link);
          canvas.drawLine(bb, cc, link);
          canvas.drawLine(cc, dd, link);
          canvas.drawLine(dd, a, link);
        }
      }
    }

    // The span and the two rows, in the drawing's own words.
    // The break marks, so the segment is not read as the whole span.
    if (shown < span) {
      for (final x in [0.0, shown]) {
        final a = p(x, b / 2, 0), topMark = p(x, b / 2, h);
        canvas.drawLine(
          Offset(a.dx - 4, a.dy + 3),
          Offset(a.dx + 4, a.dy - 3),
          thin,
        );
        canvas.drawLine(
          Offset(topMark.dx - 4, topMark.dy + 3),
          Offset(topMark.dx + 4, topMark.dy - 3),
          thin,
        );
      }
    }
    _text(
      canvas,
      shown < span
          ? 'L = ${(span / 1000).toStringAsFixed(2)} m, '
                '${(shown / 1000).toStringAsFixed(2)} m shown'
          : 'L = ${(span / 1000).toStringAsFixed(2)} m',
      Offset(size.width / 2, size.height - 12),
      DrawingInk.tDim,
    );
    _text(
      canvas,
      _bars(top, 'top'),
      Offset(size.width - 6, 14),
      DrawingInk.tCallout,
      right: true,
    );
    _text(
      canvas,
      _bars(bottom, 'bottom'),
      Offset(size.width - 6, 28),
      DrawingInk.tCallout,
      right: true,
    );
    if (spacing > 0) {
      final count = (span / spacing).floor() + 1;
      _text(
        canvas,
        '$count stirrups at ${spacing.toStringAsFixed(0)}',
        Offset(6, size.height - 12),
        DrawingInk.tDim,
      );
    }
  }

  String _bars(BarChoice? row, String where) {
    if (row == null || row.count <= 0) return '$where —';
    return '$where ${row.count}T${row.diameterMm.toStringAsFixed(0)}';
  }

  Paint _stroke(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..color = c;

  void _text(
    Canvas canvas,
    String text,
    Offset at,
    double size, {
    bool right = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: size,
          letterSpacing: 0.4,
          fontWeight: FontWeight.w600,
          color: ink.text,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(right ? at.dx - tp.width : at.dx, at.dy - tp.height));
  }

  @override
  bool shouldRepaint(covariant _CagePainter old) =>
      old.span != span ||
      old.b != b ||
      old.h != h ||
      old.spacing != spacing ||
      old.bottom?.count != bottom?.count;
}

/// The beam's moment diagram: the span drawn as a baseline with the sagging
/// and hogging moments to scale, the values labelled at their points.
class MomentDiagram extends StatelessWidget {
  const MomentDiagram({
    super.key,
    required this.spanM,
    required this.muPos,
    required this.muNegLeft,
    required this.muNegRight,
  });

  final double spanM, muPos, muNegLeft, muNegRight;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MomentPainter(
        DrawingInk.of(context),
        spanM,
        muPos,
        muNegLeft,
        muNegRight,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _MomentPainter extends CustomPainter {
  _MomentPainter(
    this.ink,
    this.spanM,
    this.muPos,
    this.muNegLeft,
    this.muNegRight,
  );

  final DrawingInk ink;
  final double spanM, muPos, muNegLeft, muNegRight;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 26.0, right = 26.0, top = 22.0, bottom = 30.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    final maxM = [muPos.abs(), muNegLeft.abs(), muNegRight.abs()].reduce(
      math.max,
    );
    if (maxM <= 0) return;

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wLink
      ..color = ink.face;
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wDim
      ..color = ink.dim;
    final accent = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = ink.mainBar;

    final baseY = top + h * 0.55;
    final scale = h * 0.45 / maxM;
    final x0 = left, x1 = left + w;

    canvas.drawLine(Offset(x0, baseY), Offset(x1, baseY), soft);
    for (final x in [x0, x1]) {
      final path = Path()
        ..moveTo(x - 5, baseY + 8)
        ..lineTo(x + 5, baseY + 8)
        ..lineTo(x, baseY)
        ..close();
      canvas.drawPath(path, line);
    }

    final mL = baseY - muNegLeft.abs() * scale;
    final mR = baseY - muNegRight.abs() * scale;
    final mP = baseY + muPos.abs() * scale;
    final path = Path()
      ..moveTo(x0, mL)
      ..quadraticBezierTo((x0 + x1) / 2, baseY + (mP - baseY) * 1.7, x1, mR);
    canvas.drawPath(path, accent);

    _label(canvas, 'M- ${muNegLeft.toStringAsFixed(2)}', Offset(x0 + 2, mL - 10));
    _label(
      canvas,
      'M- ${muNegRight.toStringAsFixed(2)}',
      Offset(x1 - 2, mR - 10),
      right: true,
    );
    _label(
      canvas,
      'M+ ${muPos.toStringAsFixed(2)}',
      Offset((x0 + x1) / 2, baseY + (mP - baseY) * 1.7 + 6),
      center: true,
    );
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    bool right = false,
    bool center = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: DrawingInk.tDim,
          letterSpacing: 0.4,
          fontWeight: FontWeight.w600,
          color: ink.text,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(center ? at.dx - tp.width / 2 : (right ? at.dx - tp.width : at.dx),
          at.dy),
    );
  }

  @override
  bool shouldRepaint(covariant _MomentPainter old) =>
      old.muPos != muPos ||
      old.muNegLeft != muNegLeft ||
      old.muNegRight != muNegRight ||
      old.ink.face != ink.face;
}
