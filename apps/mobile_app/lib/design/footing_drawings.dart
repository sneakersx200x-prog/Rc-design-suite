// A footing drawn as a section: the pad, the column stub on it, the mesh one
// line above the base, the soil line and the two dimensions a sheet gives.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class FootingSectionDrawing extends StatelessWidget {
  const FootingSectionDrawing({
    super.key,
    required this.sizeBM,
    required this.sizeLM,
    required this.thicknessMm,
    required this.columnBMm,
    required this.columnHMm,
  });

  final double sizeBM, sizeLM, thicknessMm, columnBMm, columnHMm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _FootingPainter(
        sizeBM,
        sizeLM,
        thicknessMm,
        columnBMm,
        columnHMm,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _FootingPainter extends CustomPainter {
  _FootingPainter(this.b, this.l, this.tMm, this.cbMm, this.chMm);
  final double b, l, tMm, cbMm, chMm;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0, right = 20.0, top = 26.0, bottom = 44.0;
    final bM = b <= 0 ? 2.0 : b;
    final lM = l <= 0 ? 2.0 : l;
    final tM = tMm / 1000.0;
    // Vertical extent: stub height plus the pad plus the soil.
    final stubH = math.min(chMm / 1000.0, lM * 0.5);
    final totalH = stubH + tM + 0.5;
    final s = math.min(
      (size.width - left - right) / bM,
      (size.height - top - bottom) / totalH,
    );
    final w = bM * s;
    final ox = left + (size.width - left - right - w) / 2;
    final baseY = size.height - bottom - 0.5 * s * 0.4;

    final padRect = Rect.fromLTWH(ox, baseY - tM * s, w, tM * s);
    final stubRect = Rect.fromLTWH(
      ox + (w - cbMm / 1000.0 * s) / 2,
      padRect.top - stubH * s,
      cbMm / 1000.0 * s,
      stubH * s,
    );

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

    // Soil line and its hatch.
    canvas.drawLine(
      Offset(ox - 14, padRect.bottom),
      Offset(ox + w + 14, padRect.bottom),
      soft,
    );
    for (var x = ox - 12; x < ox + w + 12; x += 7) {
      canvas.drawLine(
        Offset(x, padRect.bottom + 1),
        Offset(x + 4, padRect.bottom + 5),
        soft,
      );
    }

    for (final r in [padRect, stubRect]) {
      canvas.drawRect(r, Paint()..color = Colors.white.withValues(alpha: 0.05));
      canvas.save();
      canvas.clipRect(r);
      for (var x = r.left - r.height; x < r.right + r.height; x += 6) {
        canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), soft);
      }
      canvas.restore();
      canvas.drawRect(r, ink);
    }

    // Mesh one line above the base, and the column bars carried into the stub.
    final meshY = padRect.bottom - (40 + 8 + 8) / 1000.0 * s;
    canvas.drawLine(
      Offset(padRect.left + 4, meshY),
      Offset(padRect.right - 4, meshY),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = MColors.blue500,
    );
    for (final x in [stubRect.left + 6, stubRect.right - 6]) {
      canvas.drawLine(
        Offset(x, stubRect.top),
        Offset(x, padRect.top + tM * s * 0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = MColors.blue500.withValues(alpha: 0.8),
      );
    }

    // B under the pad, t at the right of it.
    final by = padRect.bottom + 18;
    canvas.drawLine(Offset(padRect.left, by), Offset(padRect.right, by), dim);
    canvas.drawLine(
      Offset(padRect.left, by - 4),
      Offset(padRect.left, by + 4),
      dim,
    );
    canvas.drawLine(
      Offset(padRect.right, by - 4),
      Offset(padRect.right, by + 4),
      dim,
    );
    _label(
      canvas,
      'B = ${bM.toStringAsFixed(2)} m',
      Offset(padRect.center.dx, by + 11),
    );

    final tx = padRect.right + 12;
    canvas.drawLine(Offset(tx, padRect.top), Offset(tx, padRect.bottom), dim);
    canvas.drawLine(
      Offset(tx - 3, padRect.top),
      Offset(tx + 3, padRect.top),
      dim,
    );
    canvas.drawLine(
      Offset(tx - 3, padRect.bottom),
      Offset(tx + 3, padRect.bottom),
      dim,
    );
    _label(
      canvas,
      't = ${tMm.toStringAsFixed(0)}',
      Offset(tx + 13, padRect.center.dy),
      rotate: -math.pi / 2,
    );

    _label(
      canvas,
      'column ${cbMm.toStringAsFixed(0)}',
      Offset(stubRect.center.dx, stubRect.top - 10),
    );
  }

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
  bool shouldRepaint(covariant _FootingPainter old) =>
      old.b != b || old.l != l || old.tMm != tMm || old.cbMm != cbMm;
}
