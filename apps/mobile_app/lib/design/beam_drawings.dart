// The beam section and its moment diagram, drawn with the same hairlines,
// ticks and hatches as the splash. The bars are sized from the sheet's own
// steel areas, so the picture follows the numbers rather than a sketch.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class BeamSectionDrawing extends StatelessWidget {
  const BeamSectionDrawing({
    super.key,
    required this.widthMm,
    required this.depthMm,
    this.asBottomMm2,
    this.asTopMm2,
    this.bottomCount,
    this.topCount,
    this.coverMm = 40,
    this.stirrupMm = 8,
    this.barDiaMm = 16,
  });

  final double widthMm, depthMm;
  final double? asBottomMm2, asTopMm2;

  /// The number of bars the schedule chose, when there is one.
  ///
  /// The painter can work a count out of an area and a diameter, and that is a
  /// different number from the one the schedule printed: the schedule counts
  /// whole bars of the project's own diameters inside a row width. A section
  /// that draws four where the sheet says three is worse than no section,
  /// because the reader counts what he sees.
  final int? bottomCount, topCount;
  final double coverMm, stirrupMm, barDiaMm;

  @override
  Widget build(BuildContext context) {
    // The ink comes from the sheet the drawing sits on, not from a literal.
    // These labels were painted 0xAAFFFFFF: white on the light sheet, which is
    // white on white. The dimension was there, measured, drawn, and invisible -
    // a drawing that is nearly right is trusted exactly as much as one that is.
    final ink = SheetPalette.of(context).ink;
    return CustomPaint(
      painter: _SectionPainter(
        labelInk: ink,
        widthMm: widthMm,
        depthMm: depthMm,
        asBottom: asBottomMm2,
        asTop: asTopMm2,
        bottomCount: bottomCount,
        topCount: topCount,
        cover: coverMm,
        stirrup: stirrupMm,
        barDia: barDiaMm,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _SectionPainter extends CustomPainter {
  _SectionPainter({
    required this.labelInk,
    required this.widthMm,
    required this.depthMm,
    required this.asBottom,
    required this.asTop,
    required this.bottomCount,
    required this.topCount,
    required this.cover,
    required this.stirrup,
    required this.barDia,
  });

  final Color labelInk;
  final double widthMm, depthMm;
  final double? asBottom, asTop;
  final int? bottomCount, topCount;
  final double cover, stirrup, barDia;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, right = 18.0, top = 16.0, bottom = 34.0;
    final s = math.min(
      (size.width - left - right) / widthMm,
      (size.height - top - bottom) / depthMm,
    );
    final ox = left + (size.width - left - right - widthMm * s) / 2;
    final oy = top + (size.height - top - bottom - depthMm * s) / 2;
    final r = Rect.fromLTWH(ox, oy, widthMm * s, depthMm * s);

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.85);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.30);
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = Colors.white.withValues(alpha: 0.35);
    final accent = Paint()..color = MColors.blue500;

    // Concrete, cut and hatched the way a section is.
    canvas.drawRect(r, Paint()..color = Colors.white.withValues(alpha: 0.04));
    canvas.save();
    canvas.clipRect(r);
    for (var x = r.left - r.height; x < r.right + r.height; x += 7) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), soft);
    }
    canvas.restore();
    canvas.drawRect(r, ink);

    // Stirrup.
    final st = Rect.fromLTRB(
      r.left + cover * s,
      r.top + cover * s,
      r.right - cover * s,
      r.bottom - cover * s,
    );
    canvas.drawRect(
      st,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = MColors.blue500.withValues(alpha: 0.55),
    );

    // Bars: the count the steel area asks for, at the bar diameter shown.
    final areaOne = math.pi * barDia * barDia / 4;
    final inset = (cover + stirrup + barDia / 2) * s;
    void bars(double? area, int? chosen, bool bottomRow) {
      if (area == null || area <= 0) return;
      final n = chosen ?? math.max(2, (area / areaOne).ceil());
      final usable = r.width - 2 * inset;
      final step = n > 1 ? usable / (n - 1) : 0.0;
      final y = bottomRow ? r.bottom - inset : r.top + inset;
      for (var i = 0; i < n; i++) {
        canvas.drawCircle(
          Offset(r.left + inset + step * i, y),
          math.max(2.2, barDia / 2 * s),
          accent,
        );
      }
    }

    bars(asBottom, bottomCount, true);
    bars(asTop, topCount, false);

    // Dimensions: b under, t at the left, ticks at the ends.
    final bY = r.bottom + 14;
    canvas.drawLine(Offset(r.left, bY), Offset(r.right, bY), dim);
    canvas.drawLine(Offset(r.left, bY - 4), Offset(r.left, bY + 4), dim);
    canvas.drawLine(Offset(r.right, bY - 4), Offset(r.right, bY + 4), dim);
    canvas.drawLine(Offset(r.left, r.bottom + 2), Offset(r.left, bY - 4), dim);
    canvas.drawLine(
      Offset(r.right, r.bottom + 2),
      Offset(r.right, bY - 4),
      dim,
    );
    _label(canvas, 'b = ${_n(widthMm)}', Offset(r.center.dx, bY + 11));

    final tX = r.left - 16;
    canvas.drawLine(Offset(tX, r.top), Offset(tX, r.bottom), dim);
    canvas.drawLine(Offset(tX - 4, r.top), Offset(tX + 4, r.top), dim);
    canvas.drawLine(Offset(tX - 4, r.bottom), Offset(tX + 4, r.bottom), dim);
    _label(
      canvas,
      't = ${_n(depthMm)}',
      Offset(tX - 12, r.center.dy),
      rotate: -math.pi / 2,
    );
  }

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  void _label(Canvas canvas, String text, Offset at, {double rotate = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          letterSpacing: 0.9,
          fontWeight: FontWeight.w600,
          color: labelInk,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SectionPainter old) =>
      old.labelInk != labelInk ||
      old.widthMm != widthMm ||
      old.depthMm != depthMm ||
      old.asBottom != asBottom ||
      old.bottomCount != bottomCount ||
      old.topCount != topCount ||
      old.asTop != asTop;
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
      painter: _MomentPainter(spanM, muPos, muNegLeft, muNegRight),
      child: const SizedBox.expand(),
    );
  }
}

class _MomentPainter extends CustomPainter {
  _MomentPainter(this.spanM, this.muPos, this.muNegLeft, this.muNegRight);
  final double spanM, muPos, muNegLeft, muNegRight;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 26.0, right = 26.0, top = 22.0, bottom = 30.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    final maxM = [
      muPos.abs(),
      muNegLeft.abs(),
      muNegRight.abs(),
    ].reduce(math.max);
    if (maxM <= 0) return;

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = Colors.white.withValues(alpha: 0.75);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.28);
    final accent = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = MColors.blue500;

    final baseY = top + h * 0.55;
    final scale = h * 0.45 / maxM;
    final x0 = left, x1 = left + w;

    // The span and its supports.
    canvas.drawLine(Offset(x0, baseY), Offset(x1, baseY), soft);
    for (final x in [x0, x1]) {
      final path = Path()
        ..moveTo(x - 5, baseY + 8)
        ..lineTo(x + 5, baseY + 8)
        ..lineTo(x, baseY)
        ..close();
      canvas.drawPath(path, ink);
    }

    // Hogging at both ends, sagging at midspan, joined as a parabola.
    final mL = baseY - muNegLeft.abs() * scale;
    final mR = baseY - muNegRight.abs() * scale;
    final mP = baseY + muPos.abs() * scale;
    final path = Path()
      ..moveTo(x0, mL)
      ..quadraticBezierTo((x0 + x1) / 2, baseY + (mP - baseY) * 1.7, x1, mR);
    canvas.drawPath(path, accent);

    // Ticks at the three values.
    for (final e in [
      [Offset(x0, mL), 'M- ${muNegLeft.toStringAsFixed(2)}'],
      [Offset(x1, mR), 'M- ${muNegRight.toStringAsFixed(2)}'],
    ]) {
      final p = e[0] as Offset;
      canvas.drawLine(Offset(p.dx, p.dy - 3), Offset(p.dx, p.dy + 3), ink);
      _label(
        canvas,
        e[1] as String,
        Offset(p.dx + (p.dx == x0 ? 2 : -2), p.dy - 10),
        align: p.dx == x0 ? TextAlign.left : TextAlign.right,
      );
    }
    _label(
      canvas,
      'M+ ${muPos.toStringAsFixed(2)}',
      Offset((x0 + x1) / 2, mP + 10),
    );

    // Span dimension under the supports.
    final dY = baseY + 18;
    canvas.drawLine(Offset(x0, dY), Offset(x1, dY), soft);
    _label(
      canvas,
      'L = ${spanM.toStringAsFixed(2)} m',
      Offset((x0 + x1) / 2, dY + 9),
    );
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    TextAlign align = TextAlign.center,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          letterSpacing: 0.7,
          fontWeight: FontWeight.w600,
          color: Color(0xAAFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = align == TextAlign.center
        ? -tp.width / 2
        : (align == TextAlign.left ? 0 : -tp.width);
    tp.paint(canvas, Offset(at.dx + dx, at.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _MomentPainter old) =>
      old.muPos != muPos ||
      old.muNegLeft != muNegLeft ||
      old.muNegRight != muNegRight ||
      old.spanM != spanM;
}
