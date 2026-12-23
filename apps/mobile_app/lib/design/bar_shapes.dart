import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

// The bar shapes as his workbook's Bars sheet draws them, one per mark:
// B1 bottom straight, B2 bottom bent-up, B3 top continuous, B4 extra top left,
// B5 extra top right, B6 stirrups. Each shape is drawn in its own box so the
// mark and the drawing cannot be confused with its neighbour.

enum BarShape {
  bottomStraight,
  bottomBentUp,
  topContinuous,
  extraTopLeft,
  extraTopRight,
  stirrup,
}

extension BarShapeText on BarShape {
  String get mark => switch (this) {
    BarShape.bottomStraight => 'B1',
    BarShape.bottomBentUp => 'B2',
    BarShape.topContinuous => 'B3',
    BarShape.extraTopLeft => 'B4',
    BarShape.extraTopRight => 'B5',
    BarShape.stirrup => 'B6',
  };

  String get description => switch (this) {
        BarShape.bottomStraight => 'bottom straight',
        BarShape.bottomBentUp => 'bottom bent-up',
        BarShape.topContinuous => 'top continuous',
        BarShape.extraTopLeft => 'extra top left',
        BarShape.extraTopRight => 'extra top right',
        BarShape.stirrup => 'stirrups, closed, 135° hook',
      };
}

class BarShapeDrawing extends StatelessWidget {
  const BarShapeDrawing({
    super.key,
    required this.shape,
    this.width = 78,
    this.height = 34,
  });
  final BarShape shape;
  final double width, height;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(width, height), painter: _ShapePainter(shape));
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.shape);
  final BarShape shape;

  static const _steel = Color(0xFFE0B44A);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = _steel
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final l = 6.0,
        r = size.width - 6,
        t = size.height * 0.30,
        b = size.height * 0.70;
    switch (shape) {
      case BarShape.bottomStraight:
        canvas.drawLine(Offset(l, b), Offset(r, b), p);
        // End hooks, the way his sheet shows a straight bar with its ends.
        canvas.drawLine(Offset(l, b), Offset(l, b - 8), p);
        canvas.drawLine(Offset(r, b), Offset(r, b - 8), p);
        break;
      case BarShape.bottomBentUp:
        canvas.drawLine(Offset(l, b), Offset(r * 0.55, b), p);
        canvas.drawLine(Offset(r * 0.55, b), Offset(r, t), p);
        canvas.drawLine(Offset(l, b), Offset(l, b - 8), p);
        break;
      case BarShape.topContinuous:
        canvas.drawLine(Offset(l, t), Offset(r, t), p);
        canvas.drawLine(Offset(l, t), Offset(l, t + 8), p);
        canvas.drawLine(Offset(r, t), Offset(r, t + 8), p);
        break;
      case BarShape.extraTopLeft:
        canvas.drawLine(Offset(l, t), Offset(r * 0.5, t), p);
        canvas.drawLine(Offset(l, t), Offset(l, t + 8), p);
        canvas.drawLine(Offset(r * 0.5, t), Offset(r * 0.5, t + 8), p);
        break;
      case BarShape.extraTopRight:
        canvas.drawLine(Offset(r * 0.5, t), Offset(r, t), p);
        canvas.drawLine(Offset(r, t), Offset(r, t + 8), p);
        canvas.drawLine(Offset(r * 0.5, t), Offset(r * 0.5, t + 8), p);
        break;
      case BarShape.stirrup:
        // The closed tie with its hook, bent around the corner bar: the same
        // detail the columns screen draws, small. A rectangle with two loose
        // ticks at opposite corners (what was here) reads as a tie that is not
        // closed and says nothing about the hook.
        final rect = Rect.fromLTRB(l + 8, t - 2, r - 8, b + 2);
        final legX = rect.left + 1;
        final bar = Offset(legX + 3.4, rect.top + 3.4);
        final tiePath = Path()
          ..moveTo(bar.dx, rect.top)
          ..lineTo(rect.right - 2, rect.top)
          ..lineTo(rect.right - 2, rect.bottom)
          ..lineTo(legX, rect.bottom)
          ..lineTo(legX, bar.dy);
        canvas.drawPath(tiePath, p..strokeJoin = StrokeJoin.round);
        canvas.drawCircle(bar, 2.2, Paint()..color = _steel.withValues(alpha: 0.85));
        canvas.drawArc(Rect.fromCircle(center: bar, radius: 3.4), math.pi,
            135 * math.pi / 180, false, p);
        final end = Offset(bar.dx + 3.4 * math.cos(-math.pi / 4),
            bar.dy + 3.4 * math.sin(-math.pi / 4));
        canvas.drawLine(
            end,
            end + Offset(math.cos(math.pi / 4), math.sin(math.pi / 4)) * 9,
            p);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ShapePainter old) => old.shape != shape;
}

/// The six beam shapes with their marks, as one strip.
class BeamBarShapes extends StatelessWidget {
  const BeamBarShapes({super.key});
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 8,
    children: [
      for (final s in BarShape.values)
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BarShapeDrawing(shape: s),
            Text(
              '${s.mark} ${s.description}',
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 8.5,
                color: Color(0xFF7E93AA),
              ),
            ),
          ],
        ),
    ],
  );
}
