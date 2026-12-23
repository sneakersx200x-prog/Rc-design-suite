// The cap in plan: the outline, the piles on their grid, the column stub and
// the two dimensions a sheet gives, with the piles picked out in blue.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pile_cap_engine.dart';
import 'tokens.dart';

class PileCapPlanDrawing extends StatelessWidget {
  const PileCapPlanDrawing({super.key, required this.input});
  final PileCapInput input;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PlanPainter(input),
      child: const SizedBox.expand(),
    );
  }
}

class _PlanPainter extends CustomPainter {
  _PlanPainter(this.i);
  final PileCapInput i;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 34.0;
    final s = math.min(
      (size.width - 2 * pad) / i.b,
      (size.height - 2 * pad - 18) / i.l,
    );
    final w = i.b * s, h = i.l * s;
    final r = Rect.fromLTWH((size.width - w) / 2, pad, w, h);

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.85);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.25);
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = Colors.white.withValues(alpha: 0.35);

    canvas.drawRect(r, Paint()..color = Colors.white.withValues(alpha: 0.04));
    canvas.drawRect(r, ink);

    // Pile grid: hairlines through the centres.
    final centres = <Offset>[];
    for (var k = 0; k < i.pileCount; k++) {
      final x = r.left + (i.pileX[k] / i.b) * w;
      final y = r.top + (i.pileY[k] / i.l) * h;
      centres.add(Offset(x, y));
    }
    for (final c in centres) {
      canvas.drawLine(Offset(c.dx, r.top), Offset(c.dx, r.bottom), soft);
      canvas.drawLine(Offset(r.left, c.dy), Offset(r.right, c.dy), soft);
    }

    // Column stub.
    final col = Rect.fromLTWH(
      r.left + (i.colX / i.b) * w - i.colB / 2 * s,
      r.top + (i.colY / i.l) * h - i.colH / 2 * s,
      i.colB * s,
      i.colH * s,
    );
    canvas.drawRect(col, Paint()..color = Colors.white.withValues(alpha: 0.07));
    canvas.drawRect(col, ink);

    // Piles.
    final rad = math.max(4.0, i.pileDia / 2 * s);
    for (final c in centres) {
      canvas.drawCircle(
        c,
        rad,
        Paint()..color = MColors.blue500.withValues(alpha: 0.18),
      );
      canvas.drawCircle(
        c,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = MColors.blue500,
      );
    }

    // b under, l at the left.
    final by = r.bottom + 16;
    canvas.drawLine(Offset(r.left, by), Offset(r.right, by), dim);
    canvas.drawLine(Offset(r.left, by - 4), Offset(r.left, by + 4), dim);
    canvas.drawLine(Offset(r.right, by - 4), Offset(r.right, by + 4), dim);
    _label(canvas, 'b = ${_n(i.b)}', Offset(r.center.dx, by + 11));

    final lx = r.left - 14;
    canvas.drawLine(Offset(lx, r.top), Offset(lx, r.bottom), dim);
    canvas.drawLine(Offset(lx - 4, r.top), Offset(lx + 4, r.top), dim);
    canvas.drawLine(Offset(lx - 4, r.bottom), Offset(lx + 4, r.bottom), dim);
    _label(
      canvas,
      'l = ${_n(i.l)}',
      Offset(lx - 12, r.center.dy),
      rotate: -math.pi / 2,
    );
  }

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  void _label(Canvas canvas, String text, Offset at, {double rotate = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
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
  bool shouldRepaint(covariant _PlanPainter old) => old.i != i;
}
