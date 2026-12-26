import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drawing_ink.dart';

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
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, height),
    painter: _ShapePainter(shape, DrawingInk.of(context)),
  );
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.shape, this.ink);
  final BarShape shape;
  final DrawingInk ink;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = ink.mainBar
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final l = 6.0,
        r = size.width - 6,
        t = size.height * 0.30,
        b = size.height * 0.70;
    switch (shape) {
      // One language for the ends, so a shape reads without its label: a plain
      // end is a dot, a bar that runs past the box is a break (two slashes), and
      // a bend is drawn as a bend. The upturns that used to sit on the straight
      // and continuous bars read as hooks, and a bar that is cut straight would
      // have been bent on site to match the picture.
      case BarShape.bottomStraight:
        canvas.drawLine(Offset(l, b), Offset(r, b), p);
        _end(canvas, Offset(l, b));
        _end(canvas, Offset(r, b));
        break;
      case BarShape.bottomBentUp:
        canvas.drawLine(Offset(l, b), Offset(r * 0.55, b), p);
        canvas.drawLine(Offset(r * 0.55, b), Offset(r, t), p);
        _end(canvas, Offset(l, b));
        _end(canvas, Offset(r, t));
        break;
      case BarShape.topContinuous:
        canvas.drawLine(Offset(l - 3, t), Offset(r + 3, t), p);
        _break(canvas, p, Offset(l - 1, t));
        _break(canvas, p, Offset(r + 1, t));
        break;
      case BarShape.extraTopLeft:
        canvas.drawLine(Offset(l, t), Offset(r * 0.5, t), p);
        _end(canvas, Offset(l, t));
        _end(canvas, Offset(r * 0.5, t));
        break;
      case BarShape.extraTopRight:
        canvas.drawLine(Offset(r * 0.5, t), Offset(r, t), p);
        _end(canvas, Offset(r * 0.5, t));
        _end(canvas, Offset(r, t));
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
        canvas.drawCircle(
          bar,
          2.2,
          Paint()..color = ink.mainBar.withValues(alpha: 0.85),
        );
        canvas.drawArc(
          Rect.fromCircle(center: bar, radius: 3.4),
          math.pi,
          135 * math.pi / 180,
          false,
          p,
        );
        final end = Offset(
          bar.dx + 3.4 * math.cos(-math.pi / 4),
          bar.dy + 3.4 * math.sin(-math.pi / 4),
        );
        canvas.drawLine(
          end,
          end + Offset(math.cos(math.pi / 4), math.sin(math.pi / 4)) * 9,
          p,
        );
        break;
    }
  }

  /// A plain end: the bar stops here and is cut straight.
  void _end(Canvas canvas, Offset at) =>
      canvas.drawCircle(at, 2.0, Paint()..color = ink.mainBar);

  /// A bar that runs past the box: two short slashes across it, the usual break.
  void _break(Canvas canvas, Paint p, Offset at) {
    canvas.drawLine(at + const Offset(-1, -5), at + const Offset(3, 5), p);
    canvas.drawLine(at + const Offset(3, -5), at + const Offset(7, 5), p);
  }

  @override
  bool shouldRepaint(covariant _ShapePainter old) => old.shape != shape;
}

/// The six beam shapes with their marks, as one strip.
class BeamBarShapes extends StatelessWidget {
  const BeamBarShapes({super.key});
  @override
  Widget build(BuildContext context) {
    final ink = DrawingInk.of(context);
    return Wrap(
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
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 8.5,
                  color: ink.dim,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
