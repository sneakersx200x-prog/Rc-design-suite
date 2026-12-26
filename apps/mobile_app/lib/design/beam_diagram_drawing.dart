// The beam's shear and moment, drawn from what the sheet holds.
//
// The sheet holds one shear at the support and three moments: a sagging one at
// midspan and a hogging one at each support. It does not hold a load run, so
// there is no curve to draw. What this draws is those four values, at the
// sections they belong to, to a common scale, with the sign shown by which side
// of the span line they fall on. Nothing here is interpolated.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drawing_ink.dart';

class BeamDiagramDrawing extends StatelessWidget {
  const BeamDiagramDrawing({
    super.key,
    required this.spanM,
    required this.mPos,
    required this.mNegLeft,
    required this.mNegRight,
    required this.qSupport,
  });

  final double spanM;
  final double? mPos, mNegLeft, mNegRight, qSupport;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BeamDiagramPainter(
      ink: DrawingInk.of(context),
      spanM: spanM,
      mPos: mPos,
      mNegLeft: mNegLeft,
      mNegRight: mNegRight,
      qSupport: qSupport,
    ),
  );
}

class _BeamDiagramPainter extends CustomPainter {
  _BeamDiagramPainter({
    required this.ink,
    required this.spanM,
    required this.mPos,
    required this.mNegLeft,
    required this.mNegRight,
    required this.qSupport,
  });

  final DrawingInk ink;
  final double spanM;
  final double? mPos, mNegLeft, mNegRight, qSupport;

  @override
  void paint(Canvas canvas, Size size) {
    final left = 26.0, right = size.width - 26.0;
    final axisY = size.height * 0.44;
    final span = math.max(1.0, right - left);

    final values = [
      mPos,
      mNegLeft,
      mNegRight,
      qSupport,
    ].whereType<double>().toList();
    if (values.isEmpty) {
      _text(
        canvas,
        'no values in the row yet',
        Offset(left, axisY - 6),
        ink.dim,
        11,
      );
      return;
    }
    final biggest = values.map((v) => v.abs()).reduce(math.max);
    final scale = biggest == 0 ? 0.0 : (size.height * 0.26) / biggest;

    // The span itself, with a support at each end and the midspan marked.
    final axis = Paint()
      ..color = ink.face.withValues(alpha: 0.75)
      ..strokeWidth = DrawingInk.wFace;
    canvas.drawLine(Offset(left, axisY), Offset(right, axisY), axis);

    final support = Path()
      ..moveTo(left, axisY + 2)
      ..lineTo(left - 7, axisY + 13)
      ..lineTo(left + 7, axisY + 13)
      ..close();
    canvas.drawPath(support, Paint()..color = ink.dim);
    final support2 = Path()
      ..moveTo(right, axisY + 2)
      ..lineTo(right - 7, axisY + 13)
      ..lineTo(right + 7, axisY + 13)
      ..close();
    canvas.drawPath(support2, Paint()..color = ink.dim);

    final midX = left + span / 2;
    canvas.drawLine(
      Offset(midX, axisY - 4),
      Offset(midX, axisY + 4),
      Paint()
        ..color = ink.dim
        ..strokeWidth = DrawingInk.wDim,
    );

    // Moment: sagging above the span, hogging below, each at its own section.
    // Which side of the line a value falls on is its sense, not its sign in the
    // cell: the row stores both moments as positive magnitudes, and the sagging
    // one is the midspan value while the two support values are hogging.
    void bar(
      double x,
      double v,
      String label,
      String cell, {
      required bool up,
    }) {
      final h = v.abs() * scale;
      if (h < 0.6) return;
      final rect = Rect.fromLTRB(
        x - 15,
        up ? axisY - h : axisY,
        x + 15,
        up ? axisY : axisY + h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()..color = (up ? ink.mainBar : ink.link).withValues(alpha: 0.22),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = DrawingInk.wFace
          ..color = up ? ink.mainBar : ink.link,
      );

      final t = _text(
        canvas,
        label,
        Offset(x, up ? rect.top - 15 : rect.bottom + 3),
        ink.face,
        10.5,
        align: TextAlign.center,
        weight: FontWeight.w700,
      );
      _text(
        canvas,
        cell,
        Offset(x, up ? rect.top - 27 : rect.bottom + 16),
        ink.dim,
        8,
        align: TextAlign.center,
      );
      // The painter's own text is centred on x.
      if (t == null) return;
    }

    if (mNegLeft != null)
      bar(left + 15, mNegLeft!, _num(mNegLeft!), 'AF10', up: false);
    if (mPos != null) bar(midX, mPos!, _num(mPos!), 'AH10', up: true);
    if (mNegRight != null)
      bar(right - 15, mNegRight!, _num(mNegRight!), 'AG10', up: false);

    // Shear: the sheet holds one value at the support, so it is drawn once at
    // each support as the same stored value, not as a stepped diagram.
    if (qSupport != null) {
      final q = qSupport!;
      final y = size.height - 40;
      final line = Paint()
        ..color = ink.mainBar.withValues(alpha: 0.55)
        ..strokeWidth = DrawingInk.wFace;
      canvas.drawLine(Offset(left + 18, y), Offset(right - 18, y), line);
      for (final x in [left + 18, right - 18]) {
        final dir = x < midX ? 1.0 : -1.0;
        canvas.drawLine(
          Offset(x, y),
          Offset(x + 16 * dir, y),
          Paint()
            ..color = ink.mainBar
            ..strokeWidth = DrawingInk.wFace,
        );
        final head = Path()
          ..moveTo(x + 16 * dir, y)
          ..lineTo(x + 10 * dir, y - 3.4)
          ..lineTo(x + 10 * dir, y + 3.4)
          ..close();
        canvas.drawPath(head, Paint()..color = ink.mainBar);
      }
      _text(
        canvas,
        'Q at support ${_num(q)} kN   AI10 / AJ10',
        Offset(midX, y - 18),
        ink.dim,
        8.5,
        align: TextAlign.center,
      );
    }

    // The span dimension, at the foot of the drawing.
    final dy = size.height - 8;
    canvas.drawLine(
      Offset(left, dy),
      Offset(right, dy),
      Paint()
        ..color = ink.dim.withValues(alpha: 0.5)
        ..strokeWidth = DrawingInk.wDim,
    );
    for (final x in [left, right]) {
      canvas.drawLine(
        Offset(x, dy - 3),
        Offset(x, dy + 3),
        Paint()
          ..color = ink.dim
          ..strokeWidth = DrawingInk.wDim,
      );
    }
    _text(
      canvas,
      'L = ${_num(spanM)} m   M10',
      Offset(midX, dy - 12),
      ink.dim,
      8.5,
      align: TextAlign.center,
    );
  }

  String _num(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  TextPainter? _text(
    Canvas canvas,
    String s,
    Offset at,
    Color color,
    double size, {
    TextAlign align = TextAlign.left,
    FontWeight weight = FontWeight.w500,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: size,
          color: color,
          fontWeight: weight,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final dx = align == TextAlign.center ? at.dx - tp.width / 2 : at.dx;
    tp.paint(canvas, Offset(dx, at.dy));
    return tp;
  }

  @override
  bool shouldRepaint(covariant _BeamDiagramPainter old) =>
      old.spanM != spanM ||
      old.mPos != mPos ||
      old.mNegLeft != mNegLeft ||
      old.mNegRight != mNegRight ||
      old.qSupport != qSupport;
}
