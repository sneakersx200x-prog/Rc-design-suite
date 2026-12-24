// The app's mark: a geometric letter A, drawn as one path.
//
// It is a path in the code, not an asset: the same geometry draws the letter on
// the first screen, the letter the opening turns on its side, and the app icon.
// An image would be three files that can disagree, and a letter that is one
// pixel different in the icon and on the screen is two marks.
//
// The drawing is ruled, not traced: the apex is a single point, the three beams
// sit on the legs at their own height, and the cube in the upper triangle is a
// hexagon with three spokes from its centre. The specification carries the
// coordinates, and `mark_a_test.dart` holds the path to them.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// One stroke of the mark: a path and the weight it is drawn at.
///
/// The mark is not one line at one weight. It is the letter at 12, its beam at
/// 9, its two feet at 8, the window's wall at 3.5 and the dimension line at 1.5,
/// and a single stroked path cannot carry five weights. So the mark is five
/// strokes, each with its own, and they are drawn in order.
class MarkStroke {
  const MarkStroke(this.path, this.width);
  final Path path;
  final double width;
}

class MarkA {
  const MarkA._();

  /// The box the coordinates are written in.
  static const Size design = Size(180, 210);

  /// The letter's own weight, in design units: the legs.
  static const double stroke = 12;

  /// The weight the letter is drawn at when it is a hairline drawing rather
  /// than the icon.
  static const double hairline = 1.5;

  /// The letter's ink on the black ground: the user's accent, and the only
  /// thing on the first screen that is not grey.
  static const Color ink = Color(0xFFF2F2EE);

  /// The apex, where the two legs meet.
  static const Offset apex = Offset(90, 10);

  /// Where the legs land.
  static const Offset leftFoot = Offset(35, 178);
  static const Offset rightFoot = Offset(145, 178);

  /// The one beam across the legs, and its weight.
  static const double beamY = 132;
  static const double beamWidth = 9;

  /// The two feet, and their weight.
  static const double feetY = 175;
  static const double feetWidth = 8;
  static const double feetHalfLength = 22;

  /// The window: its rectangle, its wall, and the four bolts inside it.
  static const Rect window = Rect.fromLTRB(72, 78, 107, 113);
  static const double windowWall = 3.5;
  static const double boltRadius = 3.2;
  static const double boltInset = 10;

  /// The dimension line under the feet, and the ticks at its ends.
  static const double dimensionY = 198;
  static const double dimensionLeft = 45;
  static const double dimensionRight = 135;
  static const double dimensionTick = 7;
  static const double dimensionWidth = 1.5;

  /// Where a leg is at a height: the legs are straight, so the x is the same
  /// fraction of the run that the height is of the rise.
  static double legX(double y, {bool right = false}) {
    final t = (y - apex.dy) / (leftFoot.dy - apex.dy);
    return right
        ? apex.dx + (rightFoot.dx - apex.dx) * t
        : apex.dx + (leftFoot.dx - apex.dx) * t;
  }

  /// The mark's strokes, in the order they are drawn.
  static List<MarkStroke> strokes() {
    final letter = Path()
      ..moveTo(apex.dx, apex.dy)
      ..lineTo(leftFoot.dx, leftFoot.dy)
      ..moveTo(apex.dx, apex.dy)
      ..lineTo(rightFoot.dx, rightFoot.dy);

    final beam = Path()
      ..moveTo(legX(beamY), beamY)
      ..lineTo(legX(beamY, right: true), beamY);

    final feet = Path()
      ..moveTo(leftFoot.dx - feetHalfLength, feetY)
      ..lineTo(leftFoot.dx + feetHalfLength, feetY)
      ..moveTo(rightFoot.dx - feetHalfLength, feetY)
      ..lineTo(rightFoot.dx + feetHalfLength, feetY);

    final win = MarkA.window;
    final windowPath = Path()
      ..addRect(win)
      ..addOval(
        Rect.fromCircle(
          center: win.topLeft + const Offset(boltInset, boltInset),
          radius: boltRadius,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(win.right - boltInset, win.top + boltInset),
          radius: boltRadius,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(win.right - boltInset, win.bottom - boltInset),
          radius: boltRadius,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(win.left + boltInset, win.bottom - boltInset),
          radius: boltRadius,
        ),
      );

    final dimension = Path()
      ..moveTo(dimensionLeft, dimensionY)
      ..lineTo(dimensionRight, dimensionY)
      ..moveTo(dimensionLeft, dimensionY - dimensionTick)
      ..lineTo(dimensionLeft, dimensionY + dimensionTick)
      ..moveTo(dimensionRight, dimensionY - dimensionTick)
      ..lineTo(dimensionRight, dimensionY + dimensionTick);

    return [
      MarkStroke(letter, stroke),
      MarkStroke(beam, beamWidth),
      MarkStroke(feet, feetWidth),
      MarkStroke(windowPath, windowWall),
      MarkStroke(dimension, dimensionWidth),
    ];
  }

  /// The whole mark as one path, for a caller that only needs its bounds.
  static Path path() {
    final p = Path();
    for (final s in strokes()) {
      p.addPath(s.path, Offset.zero);
    }
    return p;
  }

  /// The paint a stroke is drawn with at [scale] design units to the pixel.
  static Paint paintAt(
    double scale, {
    Color color = ink,
    double width = stroke,
  }) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width * scale
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Draws the mark fitted into [box], keeping its proportions, in the middle.
  ///
  /// [weight] scales every stroke: 1 is the icon's own weights, and a fraction
  /// of it draws the same geometry as a hairline.
  static void paint(
    Canvas c,
    Size box, {
    Color color = ink,
    double weight = 1,
  }) {
    final s = math.min(box.width / design.width, box.height / design.height);
    c.save();
    c.translate(
      (box.width - design.width * s) / 2,
      (box.height - design.height * s) / 2,
    );
    c.scale(s);
    for (final stroke in strokes()) {
      c.drawPath(
        stroke.path,
        paintAt(s, color: color, width: stroke.width * weight),
      );
    }
    c.restore();
  }
}

/// The letter as a widget, so a screen can place it like any other child.
class MarkAView extends StatelessWidget {
  const MarkAView({super.key, this.width = 180, this.color, this.weight = 1});

  final double width;
  final Color? color;

  /// 1 draws the icon's own weights; a fraction draws the same geometry as a
  /// hairline.
  final double weight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * MarkA.design.height / MarkA.design.width,
      child: CustomPaint(painter: _MarkAPainter(color ?? MarkA.ink, weight)),
    );
  }
}

class _MarkAPainter extends CustomPainter {
  const _MarkAPainter(this.color, this.weight);
  final Color color;
  final double weight;

  @override
  void paint(Canvas canvas, Size size) =>
      MarkA.paint(canvas, size, color: color, weight: weight);

  @override
  bool shouldRepaint(covariant _MarkAPainter old) =>
      old.color != color || old.weight != weight;
}
