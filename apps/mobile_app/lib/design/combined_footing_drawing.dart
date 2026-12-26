// The combined footing as a picture: the base in elevation, both columns on it,
// the centroid line, and the resultant marked where it actually falls.
//
// The screen prints the resultant's offset and the eccentricity as numbers, and
// a number does not answer the question the reader has: does it fall inside the
// middle third, or does the pressure go nonlinear? So the middle third is
// shaded, the resultant is drawn where it lands, and it turns to the fail colour
// the moment it leaves that band. No arithmetic on his side.
//
// The pressure under the base is drawn as the trapezoid the engine computed -
// qMax at one edge, qMin at the other - so the drawing and the numbers cannot
// tell different stories: both come from the same design.

import 'dart:math' as math;
import '../l10n.dart';

import 'package:material_ui/material_ui.dart';

import 'bar_layer.dart';
import 'drawing_ink.dart';
import 'tokens.dart';

class CombinedFootingDrawing extends StatelessWidget {
  const CombinedFootingDrawing({
    super.key,
    required this.lengthMm,
    required this.widthMm,
    required this.thicknessMm,
    required this.c1xMm,
    required this.c1yMm,
    required this.c2xMm,
    required this.c2yMm,
    required this.a1Mm,
    required this.a2Mm,
    required this.spacingMm,
    required this.resultantFromC1Mm,
    required this.qMaxKnm2,
    required this.qMinKnm2,
    required this.coverMm,
    required this.bottomBar,
    required this.bottomSpacingMm,
    required this.topBar,
    required this.topSpacingMm,
    required this.transverseAsPerM2,
  });

  final double lengthMm, widthMm, thicknessMm;
  final double c1xMm, c1yMm, c2xMm, c2yMm;
  final double a1Mm, a2Mm, spacingMm;

  /// Where the resultant sits, measured from column 1's centre towards column 2.
  final double resultantFromC1Mm;
  final double qMaxKnm2, qMinKnm2;

  /// The steel the engine designed for this base, layer by layer. Nothing here
  /// is defaulted: a layer the design has not given is a dash on the drawing,
  /// and the transverse direction has no diameter in the engine, so it prints
  /// the area it does have rather than a bar it does not.
  final double coverMm;
  final BarLayer bottomBar, topBar;
  final double bottomSpacingMm, topSpacingMm;
  final double transverseAsPerM2;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      painter: _CombinedPainter(
        lengthMm: lengthMm,
        widthMm: widthMm,
        thicknessMm: thicknessMm,
        c1xMm: c1xMm,
        c2xMm: c2xMm,
        a1Mm: a1Mm,
        a2Mm: a2Mm,
        spacingMm: spacingMm,
        resultantFromC1Mm: resultantFromC1Mm,
        qMaxKnm2: qMaxKnm2,
        qMinKnm2: qMinKnm2,
        ink: p.ink,
        muted: p.muted,
        accent: p.review,
        fail: p.fail,
        band: p.review.withValues(alpha: 0.22),
        rebar: p.rebar,
        coverMm: coverMm,
        bottomBar: bottomBar,
        bottomSpacingMm: bottomSpacingMm,
        topBar: topBar,
        topSpacingMm: topSpacingMm,
        transverseAsPerM2: transverseAsPerM2,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _CombinedPainter extends CustomPainter {
  _CombinedPainter({
    required this.lengthMm,
    required this.widthMm,
    required this.thicknessMm,
    required this.c1xMm,
    required this.c2xMm,
    required this.a1Mm,
    required this.a2Mm,
    required this.spacingMm,
    required this.resultantFromC1Mm,
    required this.qMaxKnm2,
    required this.qMinKnm2,
    required this.rebar,
    required this.coverMm,
    required this.bottomBar,
    required this.bottomSpacingMm,
    required this.topBar,
    required this.topSpacingMm,
    required this.transverseAsPerM2,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.fail,
    required this.band,
  });

  final double lengthMm, widthMm, thicknessMm;
  final double c1xMm, c2xMm, a1Mm, a2Mm, spacingMm, resultantFromC1Mm;
  final double qMaxKnm2, qMinKnm2;
  final Color ink, muted, accent, fail, band, rebar;
  final double coverMm, bottomSpacingMm, topSpacingMm, transverseAsPerM2;
  final BarLayer bottomBar, topBar;

  @override
  void paint(Canvas canvas, Size size) {
    final lMm = lengthMm <= 0 ? 1.0 : lengthMm;
    const left = 34.0, right = 26.0, top = 44.0;
    // The base, the columns above it, and the pressure trapezoid below it.
    final colH = math.min(70.0, math.max(40.0, size.height * 0.24));
    final pressureH = math.max(34.0, size.height * 0.20);
    final drawW = size.width - left - right;
    final s = drawW / lMm;

    final baseTop = top + colH;
    final baseH = math.max(14.0, math.min(28.0, thicknessMm / 1000.0 * s));
    final baseBottom = baseTop + baseH;
    final ox = left;

    double xOf(double mm) => ox + mm * s;

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wFace
      ..color = ink.withValues(alpha: 0.85);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wBar
      ..color = muted.withValues(alpha: 0.55);
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wBar
      ..color = muted.withValues(alpha: 0.75);

    // Middle third of the base: the band the resultant has to stay inside for
    // the linear pressure below to be the pressure the engine used.
    final thirdStart = xOf(lMm / 3);
    final thirdEnd = xOf(2 * lMm / 3);
    canvas.drawRect(
      Rect.fromLTRB(thirdStart, baseTop - 10, thirdEnd, baseBottom),
      Paint()..color = band,
    );

    // The base.
    final baseRect = Rect.fromLTRB(ox, baseTop, xOf(lMm), baseBottom);
    canvas.drawRect(baseRect, Paint()..color = ink.withValues(alpha: 0.10));
    canvas.drawRect(baseRect, stroke);

    // The steel the engine designed, where it sits: the bottom layer on the
    // cover, the top layer the same distance off the top face, both at the
    // spacing the engine gave. A layer with no design is not drawn and its call
    // is a dash - the picture and the call cannot disagree.
    final coverPx = math.max(3.0, coverMm * s);
    final bottomY = baseBottom - coverPx;
    final topY = baseTop + coverPx;
    final dotPaint = Paint()..color = rebar;
    void layer(BarLayer l, double y, double spacingMm) {
      if (!l.known) return;
      final raw = spacingMm <= 0 ? 2 : (lMm / spacingMm).floor() + 1;
      final n = raw.clamp(2, 80);
      for (var k = 0; k < n; k++) {
        final x = ox + (xOf(lMm) - ox) * k / (n - 1);
        canvas.drawCircle(Offset(x, y), 1.6, dotPaint);
      }
    }

    layer(bottomBar, bottomY, bottomSpacingMm);
    layer(topBar, topY, topSpacingMm);

    // The cover, from the base's bottom face to the bar it holds off it.
    final cxd = ox + 7;
    canvas.drawLine(Offset(cxd, baseBottom), Offset(cxd, bottomY), soft);
    _text(
      canvas,
      'c = ${mmText(coverMm)}',
      Offset(ox + 2, baseBottom + 10),
      size: 8,
      color: muted,
    );

    // The thickness at the right end, and the length under everything.
    final tx = xOf(lMm) + 10;
    canvas.drawLine(Offset(tx, baseTop), Offset(tx, baseBottom), soft);
    canvas.drawLine(Offset(tx - 3, baseTop), Offset(tx + 3, baseTop), soft);
    canvas.drawLine(
      Offset(tx - 3, baseBottom),
      Offset(tx + 3, baseBottom),
      soft,
    );
    _text(
      canvas,
      't = ${mmText(thicknessMm)}',
      Offset(size.width - 4, 34),
      size: 8.5,
      color: muted,
      alignRight: true,
    );

    // The width, as a note: this is an elevation, so B is out of the picture.
    _text(
      canvas,
      'B = ${mmText(widthMm)}',
      Offset(size.width - 4, 22),
      size: 8.5,
      color: muted,
      alignRight: true,
    );

    // The two columns, standing on the base at their edge distances.
    // a1 and a2 are measured to the column **centres**, which is the engine's
    // own convention: it takes a1 = L/2 - the resultant and then calls
    // L/2 - a1 the centroid's distance from column 1. Drawn as clear overhangs
    // instead, the two columns came out 500 mm closer than the dimension line
    // beside them said, and the resultant fell off the centre line by the
    // half-column that had been counted twice.
    void column(double centreMm, double cxMm, String label) {
      final x1 = xOf(centreMm - cxMm / 2);
      final x2 = xOf(centreMm + cxMm / 2);
      final r = Rect.fromLTRB(x1, baseTop - colH, x2, baseTop);
      canvas.drawRect(r, Paint()..color = ink.withValues(alpha: 0.16));
      canvas.drawRect(r, stroke);
      _text(
        canvas,
        label,
        Offset((x1 + x2) / 2, baseTop - colH + 4),
        size: 9.5,
        color: ink,
        centre: true,
      );
      // Its centre line, which is what the resultant is measured from.
      _dashed(
        canvas,
        Offset((x1 + x2) / 2, baseTop - colH - 8),
        Offset((x1 + x2) / 2, baseBottom + 6),
        dash,
      );
    }

    column(a1Mm, c1xMm, 'C1');
    column(lMm - a2Mm, c2xMm, 'C2');

    // The centroid: the middle of the base, dashed, labelled.
    final mid = xOf(lMm / 2);
    _dashed(
      canvas,
      Offset(mid, baseTop - colH - 14),
      Offset(mid, baseBottom + 10),
      dash,
    );
    _text(
      canvas,
      'centre',
      Offset(mid, baseBottom + 14),
      size: 8.5,
      color: muted,
      centre: true,
    );

    // The resultant, where it lands, measured from column 1's centre.
    final c1Centre = a1Mm;
    final xResMm = (c1Centre + resultantFromC1Mm).clamp(-lMm * 0.1, lMm * 1.1);
    final xRes = xOf(xResMm);
    final inside = xResMm >= lMm / 3 && xResMm <= 2 * lMm / 3;
    final resColour = inside ? accent : fail;
    final resPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wFace
      ..color = resColour;
    // An arrow from above down to the base.
    final arrowTop = baseTop - colH - 20;
    canvas.drawLine(
      Offset(xRes, arrowTop),
      Offset(xRes, baseTop + 2),
      resPaint,
    );
    final head = Path()
      ..moveTo(xRes - 5, baseTop - 6)
      ..lineTo(xRes, baseTop + 2)
      ..lineTo(xRes + 5, baseTop - 6);
    canvas.drawPath(head, resPaint);
    _text(
      canvas,
      'R',
      Offset(xRes, arrowTop - 13),
      size: 11,
      color: resColour,
      centre: true,
      bold: true,
    );

    // The pressure under the base: the trapezoid the engine computed, qMax at
    // one edge and qMin at the other. Linear only while the resultant is inside
    // the band above, which is why the two are drawn together.
    final qMax = qMaxKnm2;
    final qMin = qMinKnm2;
    final qTop = baseBottom + 16;
    final maxH = pressureH;
    double yOf(double q) {
      final span = math.max(qMax.abs(), 1e-6);
      final h = (q / span) * maxH;
      return qTop + maxH - h.clamp(0.0, maxH);
    }

    final leftY = yOf(qMax);
    final rightY = yOf(qMin);
    final trap = Path()
      ..moveTo(xOf(0), qTop + maxH)
      ..lineTo(xOf(0), leftY)
      ..lineTo(xOf(lMm), rightY)
      ..lineTo(xOf(lMm), qTop + maxH)
      ..close();
    canvas.drawPath(trap, Paint()..color = accent.withValues(alpha: 0.10));
    canvas.drawPath(
      trap,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = DrawingInk.wBar
        ..color = accent.withValues(alpha: 0.85),
    );
    // The baseline it sits on.
    canvas.drawLine(
      Offset(xOf(0), qTop + maxH),
      Offset(xOf(lMm), qTop + maxH),
      soft,
    );

    // Arrows, because a filled trapezoid says how much and not which way: the
    // soil pushes up on the base, and the sheet draws the same arrows for the
    // same reason. Equal lengths under uniform pressure, a wedge under an
    // eccentric one.
    final arrow = Paint()
      ..color = accent.withValues(alpha: 0.55)
      ..strokeWidth = DrawingInk.wBar
      ..style = PaintingStyle.stroke;
    const arrows = 9;
    for (var k = 0; k <= arrows; k++) {
      final t = k / arrows;
      final x = xOf(lMm * t);
      final q = qMax + (qMin - qMax) * t;
      final top = yOf(q);
      canvas.drawLine(Offset(x, qTop + maxH - 2), Offset(x, top + 3), arrow);
      final head = Path()
        ..moveTo(x - 2.5, top + 6)
        ..lineTo(x, top + 2)
        ..lineTo(x + 2.5, top + 6);
      canvas.drawPath(head, arrow);
    }

    _text(
      canvas,
      _f(qMax),
      Offset(xOf(0) - 6, leftY - 6),
      size: 9,
      color: accent,
      alignRight: true,
    );
    _text(
      canvas,
      _f(qMin),
      Offset(xOf(lMm) + 6, rightY - 6),
      size: 9,
      color: accent,
    );
    _text(
      canvas,
      unitOf('kN/m²'),
      Offset(xOf(lMm / 2), qTop + maxH + 4),
      size: 8,
      color: muted,
      centre: true,
    );

    // Dimensions: the length under everything, the column spacing inside it.
    // Dimensions, one row each, under everything: the length, the column
    // spacing, then the resultant's offset from C1's centre in its own colour.
    // Stacked rather than overlaid, because three numbers on one line read as
    // one number.
    final c2Centre = lMm - a2Mm;
    final dimY = qTop + maxH + 26;
    _dimension(canvas, xOf(0), xOf(lMm), dimY, _f(lMm, 0), soft, muted);
    _dimension(
      canvas,
      xOf(c1Centre),
      xOf(c2Centre),
      dimY + 18,
      _f(spacingMm, 0),
      soft,
      muted,
    );
    _dimension(
      canvas,
      xOf(c1Centre),
      xRes,
      dimY + 36,
      _f(resultantFromC1Mm, 0),
      soft,
      resColour,
    );

    // The three layers, named. A direction the engine gives only an area for
    // prints the area: it is the engine's own number, and a bar invented for it
    // would be a number nobody designed.
    final legend = [
      '${bottomBar.callAt(bottomSpacingMm)}  bottom',
      '${topBar.callAt(topSpacingMm)}  top',
      'As = ${transverseAsPerM2.toStringAsFixed(0)} mm²/m  transverse',
    ];
    var ly2 = math.min(dimY + 26, size.height - 32);
    for (final line in legend) {
      _text(
        canvas,
        line,
        Offset(ox, ly2),
        size: 8.5,
        color: ink.withValues(alpha: 0.85),
      );
      ly2 += 10;
    }
  }

  String _f(double v, [int places = 0]) => v.toStringAsFixed(places);

  void _dashed(Canvas canvas, Offset a, Offset b, Paint p) {
    const dash = 4.0, gap = 3.0;
    final total = (b - a).distance;
    if (total <= 0) return;
    final dir = (b - a) / total;
    var t = 0.0;
    while (t < total) {
      final end = math.min(t + dash, total);
      canvas.drawLine(a + dir * t, a + dir * end, p);
      t = end + gap;
    }
  }

  void _dimension(
    Canvas canvas,
    double x1,
    double x2,
    double y,
    String label,
    Paint p,
    Color colour,
  ) {
    canvas.drawLine(Offset(x1, y), Offset(x2, y), p);
    canvas.drawLine(Offset(x1, y - 3), Offset(x1, y + 3), p);
    canvas.drawLine(Offset(x2, y - 3), Offset(x2, y + 3), p);
    _text(
      canvas,
      label,
      Offset((x1 + x2) / 2, y - 12),
      size: 8.5,
      color: colour,
      centre: true,
    );
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    required double size,
    required Color color,
    bool centre = false,
    bool alignRight = false,
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: size,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = centre
        ? at.dx - tp.width / 2
        : (alignRight ? at.dx - tp.width : at.dx);
    tp.paint(canvas, Offset(dx, at.dy));
  }

  @override
  bool shouldRepaint(covariant _CombinedPainter old) =>
      old.lengthMm != lengthMm ||
      old.thicknessMm != thicknessMm ||
      old.c1xMm != c1xMm ||
      old.c2xMm != c2xMm ||
      old.a1Mm != a1Mm ||
      old.a2Mm != a2Mm ||
      old.resultantFromC1Mm != resultantFromC1Mm ||
      old.qMaxKnm2 != qMaxKnm2 ||
      old.qMinKnm2 != qMinKnm2;
}
