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
    this.coverMm = 40,
    this.stirrupMm = 8,
    this.barDiaMm = 16,
  });

  final double widthMm, depthMm;
  final double? asBottomMm2, asTopMm2;
  final double coverMm, stirrupMm, barDiaMm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SectionPainter(
        widthMm: widthMm,
        depthMm: depthMm,
        asBottom: asBottomMm2,
        asTop: asTopMm2,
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
    required this.widthMm,
    required this.depthMm,
    required this.asBottom,
    required this.asTop,
    required this.cover,
    required this.stirrup,
    required this.barDia,
  });

  final double widthMm, depthMm;
  final double? asBottom, asTop;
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
    // The count is computed once and both drawn and printed from it, so the
    // callout cannot claim a bar the section does not show.
    int countFor(double? area) =>
        area == null || area <= 0 ? 0 : math.max(2, (area / areaOne).ceil());
    final nBottom = countFor(asBottom);
    final nTop = countFor(asTop);
    void bars(int n, bool bottomRow) {
      if (n == 0) return;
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

    bars(nBottom, true);
    bars(nTop, false);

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
    // The bar calls, from the counts that were drawn, and the cover from the
    // face to the link.
    // The bar calls sit in their own legend line, left-aligned under the
    // dimension and not stacked on it: a callout read as part of a dimension
    // string is «b = 300 6T16», which is not an instruction anybody should get.
    final calls = <String>[
      if (nBottom > 0) '${nBottom}T${_n(barDia)} bottom',
      if (nTop > 0) '${nTop}T${_n(barDia)} top',
    ];
    if (calls.isNotEmpty) {
      _label(canvas, calls.join('   '), Offset(r.left, bY + 26), left: true);
    }
    final ccx = r.left + cover * s / 2;
    canvas.drawLine(Offset(ccx, r.top), Offset(ccx, r.top + inset), dim);
    _label(canvas, 'c = ${_n(cover)}', Offset(ccx + 20, r.top + inset / 2));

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

  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    double rotate = 0,
    bool left = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          letterSpacing: 0.9,
          fontWeight: FontWeight.w600,
          color: Color(0xAAFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(left ? 0 : -tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SectionPainter old) =>
      old.widthMm != widthMm ||
      old.depthMm != depthMm ||
      old.asBottom != asBottom ||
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
