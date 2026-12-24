// The building the mark is a drawing of, ruled in the mark's own design units.
//
// It is a path, not a picture: the same three floor lines, the two end columns,
// the window block and the ground, at the mark's own stroke and colour, so the
// mark and the building are one family and both stay sharp at any size.
//
// The geometry is the letter's, grown up: the three beams are the floor lines,
// the legs are the columns at the ends, the cube is the window block and the two
// feet are the ground.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'mark_a.dart';

/// The building the mark becomes, in the mark's own design units, so the two
/// can be interpolated coordinate by coordinate.
class BuildingGeometry {
  const BuildingGeometry._();

  /// The building's outer edges: the two legs stand here.
  static const double leftColumn = 24;
  static const double rightColumn = 156;

  /// The ground: where the feet become one line.
  static const double groundY = 198;
  static const double groundLeft = 8;
  static const double groundRight = 172;

  /// The top of the facade, where the legs stop being a roof pitch.
  static const double roofY = 40;

  /// The window block: the cube's hexagon opens into this rectangle, and its
  /// three spokes keep their directions as the mullions.
  static const Rect window = Rect.fromLTRB(66, 58, 114, 94);
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

Offset _lerpO(Offset a, Offset b, double t) =>
    Offset(_lerp(a.dx, b.dx, t), _lerp(a.dy, b.dy, t));

/// The building's lines, at rest.
List<(Offset, Offset)> buildingSegments() => _segmentsAt(1);

/// The lines of the mark and the lines of the building, paired.
///
/// Each pair is one line at both ends: it is drawn once, at the position the
/// move puts it in.
List<(Offset, Offset)> _segmentsAt(double t) {
  final out = <(Offset, Offset)>[];
  const apex = MarkA.apex;

  // The legs, which become the two columns.
  out.add((
    _lerpO(
      apex,
      const Offset(BuildingGeometry.leftColumn, BuildingGeometry.roofY),
      t,
    ),
    _lerpO(
      const Offset(32, 192),
      const Offset(BuildingGeometry.leftColumn, BuildingGeometry.groundY),
      t,
    ),
  ));
  out.add((
    _lerpO(
      apex,
      const Offset(BuildingGeometry.rightColumn, BuildingGeometry.roofY),
      t,
    ),
    _lerpO(
      const Offset(148, 192),
      const Offset(BuildingGeometry.rightColumn, BuildingGeometry.groundY),
      t,
    ),
  ));

  // The three beams, which become the floor lines: the height stays, the span
  // opens to the building's width.
  for (final y in MarkA.beamYs) {
    final dx = MarkA.beamHalfWidth(y);
    out.add((
      _lerpO(
        Offset(apex.dx - dx, y),
        Offset(BuildingGeometry.leftColumn, y),
        t,
      ),
      _lerpO(
        Offset(apex.dx + dx, y),
        Offset(BuildingGeometry.rightColumn, y),
        t,
      ),
    ));
  }

  // The two feet, which meet and become the ground line.
  out.add((
    _lerpO(
      const Offset(18, 198),
      const Offset(BuildingGeometry.groundLeft, BuildingGeometry.groundY),
      t,
    ),
    _lerpO(
      const Offset(58, 198),
      const Offset(90, BuildingGeometry.groundY),
      t,
    ),
  ));
  out.add((
    _lerpO(
      const Offset(122, 198),
      const Offset(90, BuildingGeometry.groundY),
      t,
    ),
    _lerpO(
      const Offset(162, 198),
      const Offset(BuildingGeometry.groundRight, BuildingGeometry.groundY),
      t,
    ),
  ));
  // The two end ticks travel with the ground.
  out.add((
    _lerpO(
      const Offset(18, 198),
      const Offset(BuildingGeometry.groundLeft, BuildingGeometry.groundY),
      t,
    ),
    _lerpO(
      const Offset(18, 188),
      const Offset(BuildingGeometry.groundLeft, 188),
      t,
    ),
  ));
  out.add((
    _lerpO(
      const Offset(162, 198),
      const Offset(BuildingGeometry.groundRight, BuildingGeometry.groundY),
      t,
    ),
    _lerpO(
      const Offset(162, 188),
      const Offset(BuildingGeometry.groundRight, 188),
      t,
    ),
  ));

  // The cube: its hexagon opens into the window rectangle, and its three spokes
  // keep their directions, so the window's mullions are the cube's own lines.
  final hex = MarkA.cubeCorners();
  final rect = BuildingGeometry.window;
  final targets = <Offset>[
    Offset(rect.center.dx, rect.top), // top
    Offset(rect.right, rect.top + rect.height * 0.25), // upper right
    Offset(rect.right, rect.bottom - rect.height * 0.25), // lower right
    Offset(rect.center.dx, rect.bottom), // bottom
    Offset(rect.left, rect.bottom - rect.height * 0.25), // lower left
    Offset(rect.left, rect.top + rect.height * 0.25), // upper left
  ];
  for (var i = 0; i < 6; i++) {
    out.add((
      _lerpO(hex[i], targets[i], t),
      _lerpO(hex[(i + 1) % 6], targets[(i + 1) % 6], t),
    ));
  }
  for (final i in const [0, 4, 2]) {
    out.add((
      _lerpO(MarkA.cubeCentre, rect.center, t),
      _lerpO(hex[i], targets[i], t),
    ));
  }
  return out;
}

/// The building as a widget: a ruled elevation in the mark's own ink.
class BuildingMarkView extends StatelessWidget {
  const BuildingMarkView({
    super.key,
    this.width = 180,
    this.color = MarkA.ink,
    this.strokeWidth = MarkA.stroke,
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
