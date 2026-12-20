// A slab drawn as a cut: the plate hatched, the main bars on the bottom layer,
// the cover and the thickness dimensioned the way a sheet dimensions them.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class SlabSectionDrawing extends StatelessWidget {
  const SlabSectionDrawing({
    super.key,
    required this.thicknessMm,
    required this.coverMm,
    required this.barDiaMm,
    this.spacingMm,
  });

  final double thicknessMm, coverMm, barDiaMm;

  /// Null when the screen does not compute a spacing; the drawing then shows
  /// the bars without inventing one.
  final double? spacingMm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SlabPainter(thicknessMm, coverMm, barDiaMm, spacingMm),
      child: const SizedBox.expand(),
    );
  }
}

class _SlabPainter extends CustomPainter {
  _SlabPainter(this.t, this.cover, this.barDia, this.spacing);
  final double t, cover, barDia;
  final double? spacing;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0, right = 18.0, top = 30.0, bottom = 46.0;
    // The plate is long and thin: fit its depth, then take a width that keeps
    // the section honest without filling the card.
    final depthPx = math.min(size.height - top - bottom, 120.0);
    final s = depthPx / math.max(t, 1);
    final w = math.min(size.width - left - right, (t * 6.5) * s);
    final r = Rect.fromLTWH(left + (size.width - left - right - w) / 2, top, w, t * s);

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.85);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.28);
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = Colors.white.withValues(alpha: 0.35);

    canvas.drawRect(r, Paint()..color = Colors.white.withValues(alpha: 0.05));
    canvas.save();
    canvas.clipRect(r);
    for (var x = r.left - r.height; x < r.right + r.height; x += 6) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), soft);
    }
    canvas.restore();
    canvas.drawRect(r, ink);

    // Cover line and the bottom layer of bars.
    final coverY = r.bottom - cover * s;
    canvas.drawLine(Offset(r.left, coverY), Offset(r.right, coverY), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = MColors.blue500.withValues(alpha: 0.45));
    final barY = coverY - barDia * s / 2;
    final step = spacing == null ? (r.width / 7) : math.max(9.0, spacing! * s);
    for (var x = r.left + 8; x <= r.right - 6; x += step) {
      canvas.drawCircle(Offset(x, barY), math.max(2.2, barDia * s / 2), Paint()..color = MColors.blue500);
    }

    // Thickness at the left, cover at the right.
    final tx = r.left - 14;
    canvas.drawLine(Offset(tx, r.top), Offset(tx, r.bottom), dim);
    canvas.drawLine(Offset(tx - 4, r.top), Offset(tx + 4, r.top), dim);
    canvas.drawLine(Offset(tx - 4, r.bottom), Offset(tx + 4, r.bottom), dim);
    _label(canvas, 't = ${_n(t)}', Offset(tx - 11, r.center.dy), rotate: -math.pi / 2);

    final cx = r.right + 12;
    canvas.drawLine(Offset(cx, coverY), Offset(cx, r.bottom), dim);
    canvas.drawLine(Offset(cx - 3, coverY), Offset(cx + 3, coverY), dim);
    canvas.drawLine(Offset(cx - 3, r.bottom), Offset(cx + 3, r.bottom), dim);
    _label(canvas, 'cover ${_n(cover)}', Offset(cx + 14, (coverY + r.bottom) / 2), rotate: -math.pi / 2);

    _label(canvas, 'bars  ${_n(barDia)} mm', Offset(r.center.dx, r.top - 14));
  }

  String _n(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  void _label(Canvas canvas, String text, Offset at, {double rotate = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontSize: 9.5,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w600,
          color: Color(0xAAFFFFFF),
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
  bool shouldRepaint(covariant _SlabPainter old) =>
      old.t != t || old.cover != cover || old.barDia != barDia || old.spacing != spacing;
}
