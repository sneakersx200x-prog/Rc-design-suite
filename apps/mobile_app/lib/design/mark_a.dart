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

class MarkA {
  const MarkA._();

  /// The box the coordinates are written in.
  static const Size design = Size(180, 210);

  /// The one stroke width the letter is drawn at, in design units.
  static const double stroke = 1.5;

  /// The weight the letter carries once the opening has finished: the app
  /// icon's own, so the mark the reader keeps is the icon on his home screen
  /// and not a second drawing of it.
  static const double iconStroke = 4.0;

  /// The letter's ink on the black ground: the user's accent, and the only
  /// thing on the first screen that is not grey.
  static const Color ink = Color(0xFFF2F2EE);

  /// The apex, where the two legs meet.
  static const Offset apex = Offset(90, 30);

  /// The three beams, and the height they sit at.
  static const List<double> beamYs = [100, 130, 160];

  /// Where a beam meets the legs, for the beam at [y]: the legs run from the
  /// apex to (32, 192) and (148, 192), so the half width at a height is the
  /// same fraction of the base's half width.
  static double beamHalfWidth(double y) => 58 * (y - 30) / 162;

  /// The cube in the upper triangle: centre, radius, and the three spokes.
  static const Offset cubeCentre = Offset(90, 72);
  static const double cubeRadius = 11;

  /// The cube's six corners, starting at the top and running clockwise.
  static List<Offset> cubeCorners() => [
    for (final a in const [90, 30, 330, 270, 210, 150])
      Offset(
        cubeCentre.dx + cubeRadius * math.cos(a * math.pi / 180),
        cubeCentre.dy - cubeRadius * math.sin(a * math.pi / 180),
      ),
  ];

  /// The letter, in design units.
  static Path path() {
    final p = Path();
    // The legs, meeting at one point.
    p.moveTo(apex.dx, apex.dy);
    p.lineTo(32, 192);
    p.moveTo(apex.dx, apex.dy);
    p.lineTo(148, 192);
    // The three beams, each ending on the legs.
    for (final y in beamYs) {
      final dx = beamHalfWidth(y);
      p.moveTo(apex.dx - dx, y);
      p.lineTo(apex.dx + dx, y);
    }
    // The two feet, and the tick at each end.
    p.moveTo(18, 198);
    p.lineTo(58, 198);
    p.moveTo(122, 198);
    p.lineTo(162, 198);
    p.moveTo(18, 198);
    p.lineTo(18, 188);
    p.moveTo(162, 198);
    p.lineTo(162, 188);
    // The cube: a pointed hexagon, and three spokes from its centre.
    final hex = cubeCorners();
    p.moveTo(hex[0].dx, hex[0].dy);
    for (var i = 1; i < 6; i++) {
      p.lineTo(hex[i].dx, hex[i].dy);
    }
    p.close();
    for (final i in const [0, 4, 2]) {
      p.moveTo(cubeCentre.dx, cubeCentre.dy);
      p.lineTo(hex[i].dx, hex[i].dy);
    }
    return p;
  }

  /// The paint the letter is drawn with at [scale] design units to the pixel.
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

  /// Draws the letter fitted into [box], keeping its proportions, in the middle.
  static void paint(
    Canvas c,
    Size box, {
    Color color = ink,
    double width = stroke,
  }) {
    final s = math.min(box.width / design.width, box.height / design.height);
    c.save();
    c.translate(
      (box.width - design.width * s) / 2,
      (box.height - design.height * s) / 2,
    );
    c.scale(s);
    c.drawPath(path(), paintAt(s, color: color, width: width));
    c.restore();
  }
}

/// The letter as a widget, so a screen can place it like any other child.
class MarkAView extends StatelessWidget {
  const MarkAView({
    super.key,
    this.width = 180,
    this.color,
    this.strokeWidth = MarkA.stroke,
  });

  final double width;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * MarkA.design.height / MarkA.design.width,
      child: CustomPaint(
        painter: _MarkAPainter(color ?? MarkA.ink, strokeWidth),
      ),
    );
  }
}

class _MarkAPainter extends CustomPainter {
  const _MarkAPainter(this.color, this.strokeWidth);
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) =>
      MarkA.paint(canvas, size, color: color, width: strokeWidth);

  @override
  bool shouldRepaint(covariant _MarkAPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}
