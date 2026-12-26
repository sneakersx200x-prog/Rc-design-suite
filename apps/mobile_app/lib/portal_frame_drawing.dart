// The drawings of the rigid-frame screen: the frame as it is built, with its
// loads and its dimensions, and the influence line of one moving load.
//
// The screen used to draw three rectangles and two numbers. He asked for a
// drawing - "حط رسمه" - and what a drawing has to do here is answer, without a
// table: which member is which size, where the load sits, which part of the
// column is the joint, and where the numbers he is reading come from. So:
//
//   - the members are drawn at their real proportion to the bay, not as
//     symbols, because a 600 mm beam in a 6 m bay is the reason the joint is
//     the size it is;
//   - the joint is shaded where 6-6 defines it, the part of the column inside
//     the beam's depth;
//   - the base is drawn as it is held, hatched when fixed and on rollers when
//     pinned, because that choice moves every moment on the screen;
//   - the dead and the live load are drawn as two arrows of their own colour,
//     with the intensities beside them, so the two inputs are visible as the
//     two loads they are;
//   - the dimensions are dimension lines, not labels floating in space.
//
// The influence line is drawn on its own panel: one axis along the bay, the
// ordinate at every position, the peak named with its value and the position
// that produces it, and the sign of the ordinate shown by which side of the
// axis the curve is filled on.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'portal_frame_engine.dart';
import 'portal_frame_influence.dart';

/// Colours the two drawings need, passed in so the screen keeps its palette.
class PortalDrawColors {
  const PortalDrawColors({
    required this.ink,
    required this.faint,
    required this.accent,
    required this.dead,
    required this.live,
    required this.background,
  });

  final Color ink, faint, accent, dead, live, background;
}

TextPainter _tp(String text, Color colour, double size, {bool bold = false}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: colour,
        fontSize: size,
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  return tp;
}

/// The frame's own geometry: the two dimensions and the two member sizes.
///
/// It is not a design and it needs no design: a bay, a height and the two
/// sections are enough to draw the frame. The drawing used to be built only
/// from a full `PortalFrameDesign`, which needs the grades and the loads, so a
/// project that had not entered them showed no frame at all - the screen he
/// asked for, empty on first use. The geometry is drawn on its own and the
/// design's numbers sit on top of it when they exist.
class PortalFrameGeometry {
  const PortalFrameGeometry(this.input);

  factory PortalFrameGeometry.of(PortalFrameDesign d) =>
      PortalFrameGeometry(d.input);

  /// The bay, the height, the two member sizes and the two loads: everything
  /// the elevation is drawn from, and nothing that has to be designed.
  final PortalFrameInput input;
}

/// The frame in elevation: members to scale, the joint shaded, the base as it
/// is held, the two loads, and the dimensions.
///
/// [design] is null when the inputs are not complete: the frame is still drawn
/// from [geometry] and the two numbers it would carry print an em dash, because
/// a number nobody entered is not zero.
class PortalFramePainter extends CustomPainter {
  PortalFramePainter({
    required this.geometry,
    this.design,
    required this.colors,
  });

  final PortalFrameGeometry geometry;
  final PortalFrameDesign? design;
  final PortalDrawColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final i = geometry.input;
    const margin = 34.0;
    final span = i.spanM;
    final height = i.heightM;
    final beamDepth = i.beamDepthMm / 1000;
    final columnWidth = i.columnWidthMm / 1000;

    final w = size.width - margin * 2;
    final h = size.height - margin * 2;
    // One scale for both axes: the frame is drawn as it is, so a wide bay looks
    // wide. The beam's depth is inside the height, so it is added before the
    // fit.
    final s = math.min(w / (span + columnWidth), h / (height + beamDepth * 2));
    final originX = margin + (w - span * s) / 2;
    final groundY = size.height - margin - 6;

    double x(double m) => originX + m * s;
    double y(double m) => groundY - m * s;

    final memberFill = Paint()..color = colors.ink.withValues(alpha: 0.14);
    final memberEdge = Paint()
      ..color = colors.ink.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final colHalf = columnWidth / 2;
    final leftColumn = Rect.fromLTRB(
      x(-colHalf),
      y(height - beamDepth),
      x(colHalf),
      y(0),
    );
    final rightColumn = Rect.fromLTRB(
      x(span - colHalf),
      y(height - beamDepth),
      x(span + colHalf),
      y(0),
    );
    final beam = Rect.fromLTRB(
      x(-colHalf),
      y(height),
      x(span + colHalf),
      y(height - beamDepth),
    );
    for (final r in [leftColumn, rightColumn, beam]) {
      canvas.drawRect(r, memberFill);
      canvas.drawRect(r, memberEdge);
    }

    // The joint: the part of the column inside the beam's depth, 6-6.
    final jointPaint = Paint()..color = colors.accent.withValues(alpha: 0.28);
    for (final cx in [0.0, span]) {
      canvas.drawRect(
        Rect.fromLTRB(
          x(cx - colHalf),
          y(height),
          x(cx + colHalf),
          y(height - beamDepth),
        ),
        jointPaint,
      );
    }

    // The ground, and the base as it is held.
    final ground = Paint()
      ..color = colors.faint.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(margin - 6, groundY),
      Offset(size.width - margin + 6, groundY),
      ground,
    );
    for (final cx in [0.0, span]) {
      final px = x(cx);
      if (i.base == PortalBase.fixed) {
        // A fixed base: a line with hatching under it.
        canvas.drawLine(
          Offset(px - 12, groundY),
          Offset(px + 12, groundY),
          ground,
        );
        for (var k = -12.0; k <= 12.0; k += 6) {
          canvas.drawLine(
            Offset(px + k, groundY),
            Offset(px + k - 4, groundY + 6),
            ground,
          );
        }
      } else {
        // Pinned: a triangle on two rollers.
        final path = Path()
          ..moveTo(px, groundY - 1)
          ..lineTo(px - 8, groundY + 11)
          ..lineTo(px + 8, groundY + 11)
          ..close();
        canvas.drawPath(
          path,
          Paint()..color = colors.faint.withValues(alpha: 0.7),
        );
        for (final dx in [-4.0, 4.0]) {
          canvas.drawCircle(
            Offset(px + dx, groundY + 14),
            2.4,
            Paint()..color = colors.faint.withValues(alpha: 0.7),
          );
        }
      }
    }

    // The loads: two arrows per metre of bay, the dead and the live, with their
    // intensities beside them.
    final dead = i.deadKNm, live = i.liveKNm;
    final total = dead + live;
    if (total > 0) {
      final arrows = math.max(3, math.min(11, (span * 1.6).round()));
      for (var k = 0; k < arrows; k++) {
        final t = (k + 0.5) / arrows;
        final px = x(span * t);
        final top = y(height + beamDepth) - 4;
        final bottom = y(height) - 1;
        final len = (bottom - top);
        if (dead > 0) {
          _arrow(canvas, Offset(px, top), len * (dead / total), colors.dead);
        }
        if (live > 0) {
          _arrow(canvas, Offset(px, top), len * (live / total), colors.live);
        }
      }
      // The intensities, above the arrows, right of the bay's middle.
      final label =
          'w  ${dead.toStringAsFixed(0)} + ${live.toStringAsFixed(0)}  kN/m';
      final tp = _tp(label, colors.ink, 9.5, bold: true);
      tp.paint(canvas, Offset(x(span / 2) - tp.width / 2, 2));
    }

    // Dimensions: the bay under the ground line, the height at the left.
    _dimension(
      canvas,
      Offset(x(0), groundY + 26),
      Offset(x(span), groundY + 26),
      '${span.toStringAsFixed(2)} m',
      colors.faint,
    );
    _dimension(
      canvas,
      Offset(margin - 8, y(0)),
      Offset(margin - 8, y(height)),
      '${height.toStringAsFixed(2)} m',
      colors.faint,
      vertical: true,
    );

    // The member sizes, where a reader looks for them.
    //
    // The column's size used to be written at the column's own left edge, which
    // is a line: the edge struck the number out, and the height dimension on
    // the same side crossed it again. A size written on a line is a number the
    // reader has to reconstruct. It sits inside the empty bay now, on a leader
    // that ends on the column's inner face, so nothing is drawn over it.
    _label(
      canvas,
      '${i.beamWidthMm.toStringAsFixed(0)}×${i.beamDepthMm.toStringAsFixed(0)}',
      Offset(x(span / 2) + 18, y(height - beamDepth / 2) - 5),
      colors.faint,
      8.5,
    );
    final columnLabelX = x(colHalf) + 7;
    final columnLabelY = y(height / 2);
    final leader = Paint()
      ..color = colors.faint.withValues(alpha: 0.7)
      ..strokeWidth = 0.9;
    canvas.drawLine(
      Offset(x(colHalf) + 1, columnLabelY),
      Offset(columnLabelX - 2, columnLabelY),
      leader,
    );
    _label(
      canvas,
      '${i.columnWidthMm.toStringAsFixed(0)}×${i.columnDepthMm.toStringAsFixed(0)}',
      Offset(columnLabelX, columnLabelY - 5),
      colors.faint,
      8.5,
    );

    // The numbers the screen is about, on the members they belong to.
    _label(
      canvas,
      design == null
          ? 'M —'
          : 'M ${design!.analysis.beamEndMomentAtFaceKNm.toStringAsFixed(1)}',
      Offset(x(colHalf) + 3, y(height) + 3),
      colors.ink,
      9,
      bold: true,
    );
    _label(
      canvas,
      design == null
          ? 'N —'
          : 'N ${design!.analysis.columnAxialKN.toStringAsFixed(0)}',
      Offset(x(span - colHalf) + 4, y(height / 2)),
      colors.ink,
      9,
      bold: true,
    );
  }

  void _arrow(Canvas canvas, Offset from, double length, Color colour) {
    if (length <= 1) return;
    final to = Offset(from.dx, from.dy + length);
    final paint = Paint()
      ..color = colour
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(from, to, paint);
    final head = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(to.dx - 3.2, to.dy - 6)
      ..lineTo(to.dx + 3.2, to.dy - 6)
      ..close();
    canvas.drawPath(head, Paint()..color = colour);
  }

  void _dimension(
    Canvas canvas,
    Offset a,
    Offset b,
    String text,
    Color colour, {
    bool vertical = false,
  }) {
    final paint = Paint()
      ..color = colour
      ..strokeWidth = 1;
    canvas.drawLine(a, b, paint);
    if (vertical) {
      canvas.drawLine(Offset(a.dx - 4, a.dy), Offset(a.dx + 4, a.dy), paint);
      canvas.drawLine(Offset(b.dx - 4, b.dy), Offset(b.dx + 4, b.dy), paint);
    } else {
      canvas.drawLine(Offset(a.dx, a.dy - 4), Offset(a.dx, a.dy + 4), paint);
      canvas.drawLine(Offset(b.dx, b.dy - 4), Offset(b.dx, b.dy + 4), paint);
    }
    final tp = _tp(text, colour, 8.5);
    if (vertical) {
      tp.paint(
        canvas,
        Offset(a.dx - tp.width - 4, (a.dy + b.dy) / 2 - tp.height / 2),
      );
    } else {
      tp.paint(canvas, Offset((a.dx + b.dx) / 2 - tp.width / 2, a.dy + 3));
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at,
    Color colour,
    double size, {
    bool bold = false,
  }) {
    _tp(text, colour, size, bold: bold).paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant PortalFramePainter old) =>
      old.design != design || old.colors != colors;
}

/// One influence line as a chart: the bay along the bottom, the ordinate at
/// every position, the peak named, and the zero line where the response
/// changes sign.
class PortalInfluencePainter extends CustomPainter {
  PortalInfluencePainter({
    required this.line,
    required this.spanM,
    required this.colors,
    this.loadPositionM,
  });

  /// The line itself, or null when the frame has not been solved: the axes and
  /// the bay's positions are geometry and are drawn either way, and the line
  /// prints an em dash rather than a curve nobody computed.
  final PortalInfluenceLine? line;
  final double spanM;
  final PortalDrawColors colors;

  /// Where the live load actually sits now, marked on the line so the ordinate
  /// he is reading has a place on the bay.
  final double? loadPositionM;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0, right = 30.0, top = 16.0, bottom = 22.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    if (w <= 0 || h <= 0) return;
    final drawn = line;
    if (drawn == null || drawn.values.isEmpty) {
      _emptyAxes(canvas, size, left, right, top, bottom, w, h);
      return;
    }

    final maxV = math.max(0.0, drawn.maxValue);
    final minV = math.min(0.0, drawn.minValue);
    final range = math.max(maxV - minV, 1e-9);
    double px(double x) => left + (spanM <= 0 ? 0 : x / spanM) * w;
    double py(double v) => top + (maxV - v) / range * h;

    // The zero line.
    final axis = Paint()
      ..color = colors.faint.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(left, py(0)), Offset(left + w, py(0)), axis);
    for (var k = 0; k <= 4; k++) {
      final gx = left + w * k / 4;
      canvas.drawLine(
        Offset(gx, top),
        Offset(gx, top + h),
        Paint()..color = colors.faint.withValues(alpha: 0.10),
      );
    }

    // The curve, filled to the axis: the side of the axis it is filled on is
    // the sign.
    final path = Path();
    final fill = Path();
    for (var k = 0; k < drawn.positions.length; k++) {
      final a = Offset(px(drawn.positions[k]), py(drawn.values[k]));
      if (k == 0) {
        path.moveTo(a.dx, a.dy);
        fill.moveTo(a.dx, py(0));
        fill.lineTo(a.dx, a.dy);
      } else {
        path.lineTo(a.dx, a.dy);
        fill.lineTo(a.dx, a.dy);
      }
    }
    fill.lineTo(px(drawn.positions.last), py(0));
    fill.close();
    canvas.drawPath(
      fill,
      Paint()..color = colors.accent.withValues(alpha: 0.14),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = colors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // The peak: a dot, its value, and the position that produces it.
    final peak = drawn.peakValue;
    final peakX = drawn.xAtPeak;
    final peakAt = Offset(px(peakX), py(peak));
    canvas.drawCircle(peakAt, 3, Paint()..color = colors.accent);
    final label = _tp(
      '${peak.toStringAsFixed(2)} ${drawn.unit}',
      colors.ink,
      9,
      bold: true,
    );
    final labelX = (peakAt.dx - label.width / 2)
        .clamp(left, math.max(left, left + w - label.width))
        .toDouble();
    final above = peak >= 0;
    label.paint(
      canvas,
      Offset(labelX, (above ? peakAt.dy - label.height - 3 : peakAt.dy + 3)),
    );
    final xLabel = _tp('x = ${peakX.toStringAsFixed(2)} m', colors.faint, 8.5);
    xLabel.paint(
      canvas,
      Offset(
        (peakAt.dx - xLabel.width / 2)
            .clamp(left, math.max(left, left + w - xLabel.width))
            .toDouble(),
        top + h + 4,
      ),
    );

    // Where the live load is now.
    final at = loadPositionM;
    if (at != null && at >= 0 && at <= spanM) {
      final lx = px(at);
      final dash = Paint()
        ..color = colors.live.withValues(alpha: 0.9)
        ..strokeWidth = 1.2;
      for (var yy = top; yy < top + h; yy += 6) {
        canvas.drawLine(Offset(lx, yy), Offset(lx, yy + 3), dash);
      }
      final v = drawn.at(at);
      canvas.drawCircle(Offset(lx, py(v)), 2.4, Paint()..color = colors.live);
    }

    // The bay's ends.
    for (final t in [0.0, spanM]) {
      final tp = _tp('${t.toStringAsFixed(2)} m', colors.faint, 8);
      tp.paint(
        canvas,
        Offset(
          (px(t) - tp.width / 2)
              .clamp(0.0, math.max(0.0, size.width - tp.width))
              .toDouble(),
          top + h + 4,
        ),
      );
    }
  }

  /// The axes alone: the bay from 0 to the span, the zero line, and an em dash
  /// where the ordinates would be. A plot frame is geometry; the curve is not.
  void _emptyAxes(
    Canvas canvas,
    Size size,
    double left,
    double right,
    double top,
    double bottom,
    double w,
    double h,
  ) {
    final axis = Paint()
      ..color = colors.faint.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    final midY = top + h / 2;
    canvas.drawLine(Offset(left, midY), Offset(left + w, midY), axis);
    canvas.drawLine(Offset(left, top), Offset(left, top + h), axis);
    canvas.drawLine(Offset(left + w, top), Offset(left + w, top + h), axis);
    for (var m = 0.0; m <= spanM + 1e-9; m += spanM <= 2 ? 0.5 : 1.0) {
      final x = left + (spanM <= 0 ? 0 : m / spanM) * w;
      canvas.drawLine(Offset(x, midY - 3), Offset(x, midY + 3), axis);
    }
    final dash = _tp('—', colors.ink, 11, bold: true);
    dash.paint(canvas, Offset(left + w / 2 - dash.width / 2, top + 4));
  }

  @override
  bool shouldRepaint(covariant PortalInfluencePainter old) =>
      old.line != line ||
      old.spanM != spanM ||
      old.colors != colors ||
      old.loadPositionM != loadPositionM;
}
