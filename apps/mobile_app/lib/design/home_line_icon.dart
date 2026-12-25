import 'package:material_ui/material_ui.dart';

import 'dashboard_palette.dart';

/// A shared 24-unit drawing family: one outline weight, rounded caps and
/// joints, no tinted field behind the path. The dashboard deck's slab, beam,
/// columns, grid, load, quantities and report outlines anchor this family.
enum DeckIconKind {
  beam,
  beamSection,
  slab,
  punch,
  columns,
  walls,
  footing,
  pileCap,
  pairedFooting,
  stairs,
  ribbed,
  panelled,
  rigidFrame,
  grid,
  frame,
  file,
  sliders,
  load,
  pin,
  wind,
  seismic,
  building,
  plan,
  level,
  chain,
  line,
  chart,
  terrain,
  aggregate,
  table,
  cad,
  calc,
  folder,
  settings,
  info,
  cube,
}

class HomeLineIcon extends StatelessWidget {
  const HomeLineIcon(this.kind, {super.key, required this.ink, this.size = 31});
  final DeckIconKind kind;
  final Color ink;
  final double size;

  /// Catalogue identity expressed in the exact saturated colours of the deck.
  static (DeckIconKind, Color) forModule(String id) => switch (id) {
    'beams' => (DeckIconKind.beamSection, DeckLight.blue),
    'slabs' => (DeckIconKind.slab, DeckDark.cyan),
    'punching' => (DeckIconKind.punch, DeckLight.pink),
    'columns' => (DeckIconKind.columns, DeckLight.amber),
    'walls' => (DeckIconKind.walls, DeckLight.violet),
    'footings' => (DeckIconKind.footing, DeckLight.teal),
    'pile-cap' => (DeckIconKind.pileCap, DeckLight.blue),
    'combined-footing' => (DeckIconKind.pairedFooting, DeckLight.violet),
    'stairs' => (DeckIconKind.stairs, DeckLight.green),
    'ribbed' => (DeckIconKind.ribbed, DeckLight.lime),
    'panelled' => (DeckIconKind.panelled, DeckLight.orange),
    'rigid-frame' => (DeckIconKind.rigidFrame, DeckLight.cyan),
    'project-data' => (DeckIconKind.file, DeckLight.blue),
    'inputs' => (DeckIconKind.sliders, DeckLight.violet),
    'loads' => (DeckIconKind.load, DeckLight.orange),
    'place' => (DeckIconKind.pin, DeckLight.green),
    'wind' => (DeckIconKind.wind, DeckLight.teal),
    'seismic' => (DeckIconKind.seismic, DeckLight.rose),
    'building' => (DeckIconKind.building, DeckLight.violet),
    'plan' || 'model' => (DeckIconKind.plan, DeckLight.cyan),
    'layout' => (DeckIconKind.grid, DeckLight.amber),
    'levels' => (DeckIconKind.level, DeckLight.lime),
    'load-chain' => (DeckIconKind.chain, DeckLight.green),
    'frame' || 'analysis' => (DeckIconKind.frame, DeckLight.blue),
    'frame-loads' => (DeckIconKind.frame, DeckLight.violet),
    'straining-actions' => (DeckIconKind.line, DeckLight.pink),
    'influence' => (DeckIconKind.line, DeckLight.blue),
    'charts' => (DeckIconKind.chart, DeckLight.cyan),
    'geotech' => (DeckIconKind.terrain, DeckLight.orange),
    'aggregate' => (DeckIconKind.aggregate, DeckLight.amber),
    'schedules' => (DeckIconKind.table, DeckLight.violet),
    'bars' || 'bar-schedules' => (DeckIconKind.table, DeckLight.blue),
    'autocad' => (DeckIconKind.cad, DeckLight.teal),
    'reports' => (DeckIconKind.file, DeckLight.green),
    'tools' => (DeckIconKind.calc, DeckLight.blue),
    'projects' => (DeckIconKind.folder, DeckLight.amber),
    'settings' => (DeckIconKind.settings, DeckLight.violet),
    _ => (DeckIconKind.info, DeckLight.cyan),
  };

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DeckIconPainter(kind, ink),
  );
}

class _DeckIconPainter extends CustomPainter {
  const _DeckIconPainter(this.kind, this.ink);
  final DeckIconKind kind;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final detail = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final solid = Paint()..color = ink;
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(double x1, double y1, double x2, double y2, [Paint? paint]) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint ?? pen);
    void box(
      double x1,
      double y1,
      double x2,
      double y2, [
      double radius = 1.5,
    ]) => canvas.drawRRect(
      RRect.fromLTRBR(x1, y1, x2, y2, Radius.circular(radius)),
      pen,
    );
    void ring(double x, double y, double r) =>
        canvas.drawCircle(Offset(x, y), r, pen);
    void path(List<Offset> points, {bool close = false}) {
      final p = Path()..addPolygon(points, close);
      canvas.drawPath(p, pen);
    }

    void footing() {
      path(const [
        Offset(2, 18),
        Offset(8, 14),
        Offset(16, 14),
        Offset(22, 18),
        Offset(22, 21),
        Offset(2, 21),
      ], close: true);
      path(const [Offset(9, 14), Offset(9, 4), Offset(15, 4), Offset(15, 14)]);
      for (final x in [10.8, 13.2]) {
        line(x, 6, x, 14, detail);
      }
      line(5, 18.5, 19, 18.5, detail);
    }

    void document() {
      path(const [
        Offset(6, 3),
        Offset(14, 3),
        Offset(19, 8),
        Offset(19, 21),
        Offset(6, 21),
      ], close: true);
      path(const [Offset(14, 3), Offset(14, 8), Offset(19, 8)]);
    }

    void arrowDown(double x, double a, double b) {
      line(x, a, x, b);
      path([Offset(x - 2, b - 2), Offset(x, b), Offset(x + 2, b - 2)]);
    }

    switch (kind) {
      case DeckIconKind.beamSection:
        // A beam in elevation, longer than it is deep: the beam, the stirrups
        // inside it, three bars through the top and three through the bottom, a
        // bearing block at each end, and the span dimensioned underneath.
        canvas.drawRect(const Rect.fromLTRB(2.0, 5.0, 22.0, 13.0), pen);
        for (var x = 4.4; x < 21.6; x += 2.4) {
          line(x, 6.0, x, 12.0, detail);
        }
        line(3.2, 6.7, 20.8, 6.7, pen);
        line(3.2, 11.3, 20.8, 11.3, pen);
        for (final x in [2.0, 22.0]) {
          canvas.drawRect(
            Rect.fromCenter(center: Offset(x, 13.9), width: 2.6, height: 1.8),
            solid,
          );
        }
        line(1.0, 17.6, 23.0, 17.6, detail);
        line(1.0, 16.2, 1.0, 19.0, detail);
        line(23.0, 16.2, 23.0, 19.0, detail);
        line(12.0, 16.9, 12.0, 18.3, detail);
      case DeckIconKind.beam:
        box(2, 7, 22, 16);
        for (final x in [6.0, 10.0, 14.0, 18.0]) {
          line(x, 9, x, 14, detail);
        }
        line(4, 9.8, 20, 9.8, detail);
        line(4, 13.4, 20, 13.4, detail);
        path(const [Offset(6, 16), Offset(4, 20), Offset(8, 20)], close: true);
        path(const [
          Offset(18, 16),
          Offset(16, 20),
          Offset(20, 20),
        ], close: true);
      case DeckIconKind.slab:
        // A slab panel in plan, the way the deck draws it: the panel, the bars
        // both ways inside it, a column at each corner, and the span
        // dimensioned along the bottom with a tick at each end.
        canvas.drawRect(const Rect.fromLTRB(2.0, 4.0, 22.0, 15.0), pen);
        for (var x = 4.6; x < 21.4; x += 2.6) {
          line(x, 5.2, x, 13.8, detail);
        }
        for (var y = 6.0; y < 13.4; y += 2.2) {
          line(3.2, y, 20.8, y, detail);
        }
        for (final c in [
          const Offset(2.0, 4.0),
          const Offset(22.0, 4.0),
          const Offset(2.0, 15.0),
          const Offset(22.0, 15.0),
        ]) {
          canvas.drawRect(
            Rect.fromCenter(center: c, width: 2.4, height: 2.4),
            solid,
          );
        }
        line(1.0, 18.4, 23.0, 18.4, detail);
        line(1.0, 17.0, 1.0, 19.8, detail);
        line(23.0, 17.0, 23.0, 19.8, detail);
      case DeckIconKind.punch:
        box(2, 6, 22, 18);
        ring(12, 12, 4.2);
        box(10.6, 10.6, 13.4, 13.4, 0.4);
        line(3.5, 9, 6, 9, detail);
        line(18, 15, 20.5, 15, detail);
      case DeckIconKind.columns:
        box(4, 4, 20, 20);
        box(6.5, 6.5, 17.5, 17.5, 0.6);
        for (final x in [8.7, 15.3]) {
          for (final y in [8.7, 15.3]) {
            canvas.drawCircle(Offset(x, y), 1.35, solid);
          }
        }
      case DeckIconKind.walls:
        box(3, 7, 21, 17, 1.0);
        line(5, 9.5, 19, 9.5, detail);
        line(5, 14.5, 19, 14.5, detail);
        for (final x in [6.0, 10.0, 14.0, 18.0]) {
          canvas.drawCircle(Offset(x, 9.5), 1.05, solid);
          canvas.drawCircle(Offset(x, 14.5), 1.05, solid);
        }
      case DeckIconKind.footing:
        footing();
      case DeckIconKind.pileCap:
        box(3, 10, 21, 14);
        for (final x in [6.0, 12.0, 18.0]) {
          line(x, 14, x, 20);
        }
        box(10, 5, 14, 10, 0.5);
      case DeckIconKind.pairedFooting:
        box(3, 16, 21, 20);
        box(6, 7, 9, 16, 0.5);
        box(15, 7, 18, 16, 0.5);
      case DeckIconKind.stairs:
        path(const [
          Offset(3, 19),
          Offset(7, 19),
          Offset(7, 15),
          Offset(11, 15),
          Offset(11, 11),
          Offset(15, 11),
          Offset(15, 7),
          Offset(20, 7),
        ]);
        line(3, 21, 20, 12);
      case DeckIconKind.ribbed:
        path(const [
          Offset(3, 7),
          Offset(21, 7),
          Offset(21, 11),
          Offset(18, 11),
          Offset(18, 17),
          Offset(15, 17),
          Offset(15, 11),
          Offset(9, 11),
          Offset(9, 17),
          Offset(6, 17),
          Offset(6, 11),
          Offset(3, 11),
        ], close: true);
      case DeckIconKind.panelled:
        path(const [
          Offset(2, 9),
          Offset(9, 9),
          Offset(9, 2),
          Offset(15, 2),
          Offset(15, 9),
          Offset(22, 9),
          Offset(22, 15),
          Offset(15, 15),
          Offset(15, 22),
          Offset(9, 22),
          Offset(9, 15),
          Offset(2, 15),
        ], close: true);
        line(4, 12, 20, 12, detail);
        line(12, 4, 12, 20, detail);
      case DeckIconKind.rigidFrame:
        path(const [
          Offset(3, 21),
          Offset(3, 4),
          Offset(21, 4),
          Offset(21, 21),
          Offset(17, 21),
          Offset(17, 8),
          Offset(7, 8),
          Offset(7, 21),
        ], close: true);
        path(const [
          Offset(5, 18),
          Offset(5, 6),
          Offset(19, 6),
          Offset(19, 18),
        ]);
        for (final x in [5.0, 19.0]) {
          canvas.drawCircle(Offset(x, 6), 1.2, solid);
        }
      case DeckIconKind.grid:
        box(4, 4, 20, 20);
        for (final a in [9.3, 14.7]) {
          line(a, 4, a, 20);
          line(4, a, 20, a);
        }
      case DeckIconKind.frame:
        path(const [
          Offset(5, 20),
          Offset(5, 5),
          Offset(19, 5),
          Offset(19, 20),
        ]);
        line(3, 20, 7, 20);
        line(17, 20, 21, 20);
        line(5, 10, 10, 5);
        line(14, 5, 19, 10);
      case DeckIconKind.file:
        document();
        line(9, 12, 16, 12);
        line(9, 16, 16, 16);
      case DeckIconKind.sliders:
      case DeckIconKind.settings:
        line(4, 6, 8, 6);
        line(12, 6, 20, 6);
        ring(10, 6, 2);
        line(4, 12, 14, 12);
        line(18, 12, 20, 12);
        ring(16, 12, 2);
        line(4, 18, 7, 18);
        line(11, 18, 20, 18);
        ring(9, 18, 2);
      case DeckIconKind.load:
        for (final x in [7.0, 12.0, 17.0]) {
          arrowDown(x, 5, 13);
        }
        box(4, 17, 20, 20);
      case DeckIconKind.pin:
        final p = Path()
          ..moveTo(12, 21)
          ..cubicTo(9, 16, 5, 14, 5, 10)
          ..arcToPoint(const Offset(19, 10), radius: const Radius.circular(7))
          ..cubicTo(19, 14, 15, 16, 12, 21);
        canvas.drawPath(p, pen);
        ring(12, 10, 2.5);
      case DeckIconKind.wind:
        final p = Path()
          ..moveTo(3, 8)
          ..lineTo(15, 8)
          ..quadraticBezierTo(20, 8, 18, 4)
          ..moveTo(3, 12)
          ..lineTo(19, 12)
          ..quadraticBezierTo(23, 12, 22, 9)
          ..moveTo(3, 16)
          ..lineTo(12, 16)
          ..quadraticBezierTo(17, 16, 16, 20);
        canvas.drawPath(p, pen);
      case DeckIconKind.seismic:
        path(const [
          Offset(2, 12),
          Offset(6, 12),
          Offset(9, 5),
          Offset(13, 19),
          Offset(16, 8),
          Offset(18, 12),
          Offset(22, 12),
        ]);
      case DeckIconKind.building:
        box(5, 3, 19, 21);
        for (final y in [7.0, 11.0, 15.0]) {
          line(8, y, 10, y);
          line(14, y, 16, y);
        }
        box(10, 18, 14, 21, 0.5);
      case DeckIconKind.plan:
        box(4, 4, 20, 20);
        path(const [Offset(4, 10), Offset(11, 10), Offset(11, 4)]);
        path(const [Offset(11, 20), Offset(11, 14), Offset(20, 14)]);
      case DeckIconKind.level:
        line(4, 20, 21, 20);
        line(6, 6, 19, 6);
        line(6, 13, 17, 13);
        line(8, 4, 8, 20);
      case DeckIconKind.chain:
        box(3, 5, 13, 10, 2.5);
        box(11, 14, 21, 19, 2.5);
        line(8, 10, 16, 14);
      case DeckIconKind.line:
        line(3, 17, 21, 17);
        path(const [
          Offset(4, 17),
          Offset(10, 6),
          Offset(16, 14),
          Offset(21, 10),
        ]);
      case DeckIconKind.chart:
        path(const [Offset(4, 4), Offset(4, 20), Offset(21, 20)]);
        line(8, 17, 8, 13);
        line(13, 17, 13, 8);
        line(18, 17, 18, 5);
      case DeckIconKind.terrain:
        path(const [
          Offset(3, 10),
          Offset(7, 7),
          Offset(11, 9),
          Offset(16, 6),
          Offset(21, 10),
        ]);
        line(3, 14, 21, 14);
        line(3, 18, 21, 18);
        line(12, 4, 12, 21);
      case DeckIconKind.aggregate:
        ring(7, 8, 2.5);
        ring(16, 6, 2);
        ring(12, 15, 3);
        ring(19, 16, 1.5);
        ring(5, 18, 1.5);
      case DeckIconKind.table:
        box(4, 4, 20, 20);
        line(4, 9, 20, 9);
        line(4, 14, 20, 14);
        line(11, 9, 11, 20);
      case DeckIconKind.cad:
        path(const [Offset(4, 20), Offset(4, 5), Offset(20, 20)], close: true);
        path(const [Offset(8, 16), Offset(8, 12), Offset(12, 16)], close: true);
      case DeckIconKind.calc:
        box(5, 3, 19, 21);
        box(8, 6, 16, 9, 0.6);
        for (final x in [9.0, 12.0, 15.0]) {
          line(x, 13, x, 13.25);
          line(x, 17, x, 17.25);
        }
      case DeckIconKind.folder:
        path(const [
          Offset(3, 7),
          Offset(3, 19),
          Offset(21, 19),
          Offset(21, 8),
          Offset(12, 8),
          Offset(10, 5),
          Offset(5, 5),
          Offset(3, 7),
        ]);
      case DeckIconKind.info:
        ring(12, 12, 8);
        line(12, 11, 12, 16);
        line(12, 8, 12, 8.2);
      case DeckIconKind.cube:
        path(const [
          Offset(12, 3),
          Offset(20, 8),
          Offset(20, 16),
          Offset(12, 21),
          Offset(4, 16),
          Offset(4, 8),
        ], close: true);
        path(const [Offset(4, 8), Offset(12, 13), Offset(20, 8)]);
        line(12, 13, 12, 21);
    }
  }

  @override
  bool shouldRepaint(covariant _DeckIconPainter old) =>
      old.kind != kind || old.ink != ink;
}
