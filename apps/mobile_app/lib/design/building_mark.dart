// The architectural drawing the mark turns over to: a ruled elevation in the
// mark's own design box, at the mark's own weight and colour.
//
// It is a path, not a picture: two end columns, three floor lines, a window
// block with its four bolts, and the ground with its end ticks. The geometry is
// ruled in the same 180 x 210 box the mark uses, so the two drawings sit on one
// axis and turn about the same centre.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'mark_a.dart';

/// The building's own coordinates, in the mark's design box.
class BuildingGeometry {
  const BuildingGeometry._();

  /// The two end columns.
  static const double leftColumn = 26;
  static const double rightColumn = 154;
  static const double roofY = 44;
  static const double groundY = 178;

  /// The three floor lines, which are the letter's beam family.
  static const List<double> floorYs = [92, 122, 152];

  /// The window block, its four bolts, and the ground's end ticks.
  static const Rect window = Rect.fromLTRB(74, 58, 106, 84);
  static const double boltRadius = 2.6;
  static const double boltInset = 8;
  static const double groundLeft = 12;
  static const double groundRight = 168;
  static const double tickHeight = 8;
  static const double strokeWidth = 4.5;
}

/// The building's lines: columns, floors, the window block and the ground.
List<(Offset, Offset)> buildingSegments() {
  const g = BuildingGeometry.leftColumn;
  const r = BuildingGeometry.rightColumn;
  final out = <(Offset, Offset)>[
    // The two columns, from the roof to the ground.
    (
      const Offset(g, BuildingGeometry.roofY),
      const Offset(g, BuildingGeometry.groundY),
    ),
    (
      const Offset(r, BuildingGeometry.roofY),
      const Offset(r, BuildingGeometry.groundY),
    ),
  ];
  // The three floor lines, across the columns.
  for (final y in BuildingGeometry.floorYs) {
    out.add((Offset(g, y), Offset(r, y)));
  }
  // The window block: four sides, and the four bolts.
  const w = BuildingGeometry.window;
  out.addAll([
    (w.topLeft, w.topRight),
    (w.topRight, w.bottomRight),
    (w.bottomRight, w.bottomLeft),
    (w.bottomLeft, w.topLeft),
  ]);
  for (final c in [
    w.topLeft +
        const Offset(BuildingGeometry.boltInset, BuildingGeometry.boltInset),
    Offset(
      w.right - BuildingGeometry.boltInset,
      w.top + BuildingGeometry.boltInset,
    ),
    Offset(
      w.right - BuildingGeometry.boltInset,
      w.bottom - BuildingGeometry.boltInset,
    ),
    Offset(
      w.left + BuildingGeometry.boltInset,
      w.bottom - BuildingGeometry.boltInset,
    ),
  ]) {
    // A bolt is a short cross: two strokes, so it reads as a fixing and not as
    // a fifth line of the drawing.
    const k = BuildingGeometry.boltRadius;
    out.add((c + const Offset(-k, 0), c + const Offset(k, 0)));
    out.add((c + const Offset(0, -k), c + const Offset(0, k)));
  }
  // The ground, and the tick at each end.
  out.addAll([
    (
      const Offset(BuildingGeometry.groundLeft, BuildingGeometry.groundY),
      const Offset(BuildingGeometry.groundRight, BuildingGeometry.groundY),
    ),
    (
      const Offset(BuildingGeometry.groundLeft, BuildingGeometry.groundY),
      const Offset(
        BuildingGeometry.groundLeft,
        BuildingGeometry.groundY - BuildingGeometry.tickHeight,
      ),
    ),
    (
      const Offset(BuildingGeometry.groundRight, BuildingGeometry.groundY),
      const Offset(
        BuildingGeometry.groundRight,
        BuildingGeometry.groundY - BuildingGeometry.tickHeight,
      ),
    ),
  ]);
  return out;
}

/// The building as a widget: a ruled elevation in the mark's own ink.
class BuildingMarkView extends StatelessWidget {
  const BuildingMarkView({
    super.key,
    this.width = 180,
    this.color = MarkA.ink,
    this.strokeWidth = BuildingGeometry.strokeWidth,
  });

  final double width;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * MarkA.design.height / MarkA.design.width,
      child: CustomPaint(
        painter: _BuildingPainter(color: color, strokeWidth: strokeWidth),
      ),
    );
  }
}

class _BuildingPainter extends CustomPainter {
  const _BuildingPainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(
      size.width / MarkA.design.width,
      size.height / MarkA.design.height,
    );
    canvas.save();
    canvas.translate(
      (size.width - MarkA.design.width * s) / 2,
      (size.height - MarkA.design.height * s) / 2,
    );
    canvas.scale(s);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final (a, b) in buildingSegments()) {
      canvas.drawLine(a, b, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BuildingPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}
