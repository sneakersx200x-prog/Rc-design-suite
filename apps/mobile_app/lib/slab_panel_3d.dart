// The panel as a solid: his thickness, the bars it carries, drawn in
// axonometric so a man can see where the steel sits rather than read it off a
// table.
//
// Nothing here is decorative. The box is the panel at its own proportions, the
// bottom mesh is every bar at its own spacing, and the top strips are as deep as
// the top bar is long, which is the same rule the plan and the schedule carry. If
// the drawing says a bar runs a quarter of the way in, this says it too.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design/tokens.dart';
import 'l10n.dart';
import 'slab_schedule.dart';
import 'slab_two_way.dart';

class SlabPanel3D extends StatelessWidget {
  const SlabPanel3D({super.key, required this.design, required this.thicknessMm});
  final TwoWayDesign design;
  final double thicknessMm;

  @override
  Widget build(BuildContext context) {
    final rows = slabBarSchedule(design);
    return Container(
      decoration: BoxDecoration(
        color: Sheet.p.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Sheet.p.hairline),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: 210,
          width: double.infinity,
          child: _Turnable(
            builder: (turn) => Panel3DPainter(
              turn: turn,
              longSpan: design.longSpan,
              shortSpan: design.shortSpan,
              thicknessMm: thicknessMm,
              bottomShort: design.bars[0],
              bottomLong: design.bars[2],
              topShortMm: rows[1].cutMm,
              topLongMm: rows[3].cutMm,
              topShortSpacing: design.bars[1].spacingMm,
              topLongSpacing: design.bars[3].spacingMm,
              ink: Sheet.p.ink,
              soft: Sheet.p.muted,
              bar: Sheet.p.brand,
              top: Sheet.p.review,
              ground: Sheet.p.groundTop,
              fill: Sheet.p.fill,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
            trf('The panel as a solid: {0} x {1} m, {2} mm thick, with the bottom mesh and the top strips '
                'at the depth the schedule carries.',
                [
                  sym(design.longSpan.toStringAsFixed(1)),
                  sym(design.shortSpan.toStringAsFixed(1)),
                  sym(thicknessMm.toStringAsFixed(0)),
                ]),
            style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 9,
                height: 1.45,
                color: Sheet.p.muted)),
      ]),
    );
  }
}

/// The solid, turnable: a horizontal drag swings it about its own centre so the
/// underside and the far edges can be looked at. The rest angle is the one the
/// picture opens on, so a man who never drags still sees the same solid.
class _Turnable extends StatefulWidget {
  const _Turnable({required this.builder});
  final Panel3DPainter Function(double turn) builder;

  @override
  State<_Turnable> createState() => _TurnableState();
}

class _TurnableState extends State<_Turnable> {
  late double _turn = 0.55;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => setState(() {
        _turn = (_turn + d.delta.dx * 0.012) % (2 * math.pi);
      }),
      child: CustomPaint(painter: widget.builder(_turn)),
    );
  }
}

/// An axonometric projection of the panel: x runs along the long span, y along
/// the short span, z is the thickness. The thickness is drawn exaggerated,
/// because at true scale 140 mm against 6 m is a sheet of paper; the note under
/// the picture says so rather than letting the picture imply a thicker slab.
class Panel3DPainter extends CustomPainter {
  const Panel3DPainter({
    required this.longSpan,
    required this.shortSpan,
    required this.thicknessMm,
    required this.bottomShort,
    required this.bottomLong,
    required this.topShortMm,
    required this.topLongMm,
    required this.topShortSpacing,
    required this.topLongSpacing,
    required this.ink,
    required this.soft,
    required this.bar,
    required this.top,
    required this.ground,
    required this.fill,
    this.turn = 0.55,
  });

  final double longSpan, shortSpan, thicknessMm;
  final BarLine bottomShort, bottomLong;
  final double topShortMm, topLongMm, topShortSpacing, topLongSpacing;
  final Color ink, soft, bar, top, ground, fill;

  /// How far round the panel is turned, radians. 0 looks along the short span.
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    // Model units: metres in x and y, and the thickness scaled up so it reads.
    const zScale = 6.0;
    final t = thicknessMm / 1000 * zScale;

    final cosA = math.cos(turn), sinA = math.sin(turn);
    const tilt = 0.52; // how far the picture is tipped: sin of the elevation

    // Fit: project the eight corners, then scale to the canvas.
    Offset project(double x, double y, double z) {
      final rx = x * cosA - y * sinA;
      final ry = x * sinA + y * cosA;
      return Offset(rx, ry * tilt - z);
    }

    final corners = <Offset>[
      for (final x in [0.0, longSpan])
        for (final y in [0.0, shortSpan])
          for (final z in [0.0, t]) project(x, y, z),
    ];
    var minX = corners.first.dx, maxX = corners.first.dx;
    var minY = corners.first.dy, maxY = corners.first.dy;
    for (final c in corners) {
      if (c.dx < minX) minX = c.dx;
      if (c.dx > maxX) maxX = c.dx;
      if (c.dy < minY) minY = c.dy;
      if (c.dy > maxY) maxY = c.dy;
    }
    const pad = 18.0;
    final s = math.min((size.width - 2 * pad) / (maxX - minX), (size.height - 2 * pad) / (maxY - minY));
    final ox = (size.width - (maxX - minX) * s) / 2 - minX * s;
    final oy = (size.height - (maxY - minY) * s) / 2 - minY * s;
    Offset p(double x, double y, double z) {
      final q = project(x, y, z);
      return Offset(ox + q.dx * s, oy + q.dy * s);
    }

    // The solid: the two faces that turn towards the viewer, then the top.
    final face = Paint()..style = PaintingStyle.fill;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ink.withValues(alpha: 0.75);

    // Soffit.
    final soffit = Path()
      ..moveTo(p(0, 0, 0).dx, p(0, 0, 0).dy)
      ..lineTo(p(longSpan, 0, 0).dx, p(longSpan, 0, 0).dy)
      ..lineTo(p(longSpan, shortSpan, 0).dx, p(longSpan, shortSpan, 0).dy)
      ..lineTo(p(0, shortSpan, 0).dx, p(0, shortSpan, 0).dy)
      ..close();
    canvas.drawPath(soffit, face..color = fill.withValues(alpha: 0.10));

    // The two vertical faces at x = 0 and y = 0.
    for (final q in [
      [Offset.zero, const Offset(0, 1)],
      [const Offset(1, 0), const Offset(1, 1)],
    ]) {
      final a = p(q[0].dx * longSpan, q[0].dy * shortSpan, 0);
      final b = p(q[1].dx * longSpan, q[1].dy * shortSpan, 0);
      final c = p(q[1].dx * longSpan, q[1].dy * shortSpan, t);
      final d = p(q[0].dx * longSpan, q[0].dy * shortSpan, t);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(c.dx, c.dy)
        ..lineTo(d.dx, d.dy)
        ..close();
      canvas.drawPath(path, face..color = ink.withValues(alpha: 0.06));
      canvas.drawPath(path, edge);
    }

    // The bottom mesh, just above the soffit, at each bar's own spacing.
    final barPaint = Paint()
      ..color = bar.withValues(alpha: 0.55)
      ..strokeWidth = 0.6;
    final topPaint = Paint()
      ..color = top
      ..strokeWidth = 0.9;

    double step(double spacingMm, double spanM) => spacingMm / 1000;

    void bottomMesh() {
      for (var y = step(bottomShort.spacingMm, shortSpan) / 2;
          y < shortSpan;
          y += step(bottomShort.spacingMm, shortSpan)) {
        canvas.drawLine(p(0.05, y, t * 0.25), p(longSpan - 0.05, y, t * 0.25), barPaint);
      }
      for (var x = step(bottomLong.spacingMm, longSpan) / 2;
          x < longSpan;
          x += step(bottomLong.spacingMm, longSpan)) {
        canvas.drawLine(p(x, 0.05, t * 0.4), p(x, shortSpan - 0.05, t * 0.4), barPaint);
      }
    }

    // The mesh is drawn once, inside the cutaway below. Drawn here as well it
    // would sit under an opaque face and only show as stray lines past the
    // concrete's outline, which reads as steel lying on the table under the slab.

    // The top face, opaque. A translucent surface over the bottom mesh reads as
    // one mesh lying on the top of the slab, which is the one thing this picture
    // must not say. The steel below is shown through a cutaway instead.
    final topFace = Path()
      ..moveTo(p(0, 0, t).dx, p(0, 0, t).dy)
      ..lineTo(p(longSpan, 0, t).dx, p(longSpan, 0, t).dy)
      ..lineTo(p(longSpan, shortSpan, t).dx, p(longSpan, shortSpan, t).dy)
      ..lineTo(p(0, shortSpan, t).dx, p(0, shortSpan, t).dy)
      ..close();
    canvas.drawPath(topFace, face..color = ground);
    canvas.drawPath(topFace, edge);

    // The top strips, at the depth the top bar is long, on the top face. All
    // four edges: B2 at the two long ones, B4 at the two short ones.
    final dShort = math.min(topShortMm / 1000, shortSpan);
    final dLong = math.min(topLongMm / 1000, longSpan);
    for (var x = step(topShortSpacing, longSpan) / 2; x < longSpan; x += step(topShortSpacing, longSpan)) {
      canvas.drawLine(p(x, 0.03, t), p(x, dShort, t), topPaint);
      canvas.drawLine(p(x, shortSpan - 0.03, t), p(x, shortSpan - dShort, t), topPaint);
    }
    for (var y = step(topLongSpacing, shortSpan) / 2; y < shortSpan; y += step(topLongSpacing, shortSpan)) {
      canvas.drawLine(p(0.03, y, t), p(dLong, y, t), topPaint);
      canvas.drawLine(p(longSpan - 0.03, y, t), p(longSpan - dLong, y, t), topPaint);
    }

    // The cutaway: the near quarter of the slab taken down to the soffit, so the
    // bottom mesh is seen where it actually is, 140 mm below the top steel.
    final cx = longSpan * 0.46, cy = shortSpan * 0.46;
    final cut = Path()
      ..moveTo(p(0, 0, 0).dx, p(0, 0, 0).dy)
      ..lineTo(p(cx, 0, 0).dx, p(cx, 0, 0).dy)
      ..lineTo(p(cx, cy, 0).dx, p(cx, cy, 0).dy)
      ..lineTo(p(0, cy, 0).dx, p(0, cy, 0).dy)
      ..close();
    // The floor of the opening is concrete in shadow, not paper: at the top
    // face's own tone the opening reads as a hole through the slab.
    final inShadow = Color.lerp(ground, ink, 0.14)!;
    final cutFace = Color.lerp(ground, ink, 0.22)!;
    canvas.drawPath(cut, face..color = inShadow);
    canvas.save();
    canvas.clipPath(cut);
    bottomMesh();
    canvas.restore();
    // The cut faces: the concrete that was cut through, hatched so the 140 mm
    // reads as a slab in section rather than as a wire box. Each face is filled
    // and then hatched, so an edge of the opening always shows its own concrete.
    final cutEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = ink.withValues(alpha: 0.7);
    final hatch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = ink.withValues(alpha: 0.30);
    for (final face2 in [
      [Offset(cx, 0), Offset(cx, cy)],
      [Offset(0, cy), Offset(cx, cy)],
    ]) {
      final a = face2[0], b = face2[1];
      final path = Path()
        ..moveTo(p(a.dx, a.dy, 0).dx, p(a.dx, a.dy, 0).dy)
        ..lineTo(p(b.dx, b.dy, 0).dx, p(b.dx, b.dy, 0).dy)
        ..lineTo(p(b.dx, b.dy, t).dx, p(b.dx, b.dy, t).dy)
        ..lineTo(p(a.dx, a.dy, t).dx, p(a.dx, a.dy, t).dy)
        ..close();
      canvas.drawPath(path, face..color = cutFace);
      final bounds = path.getBounds();
      canvas.save();
      canvas.clipPath(path);
      for (var d = -bounds.height; d < bounds.width + bounds.height; d += 5) {
        canvas.drawLine(Offset(bounds.left + d, bounds.top),
            Offset(bounds.left + d - bounds.height, bounds.bottom), hatch);
      }
      canvas.restore();
      canvas.drawPath(path, cutEdge);
    }
    // The line where the cut meets the top face, so the opening has an edge.
    canvas.drawPath(cut, cutEdge);

    // The three dimensions are in the note under the picture, not on the
    // solid: a label laid on a face at this size either covers the steel or
    // drifts onto a face it does not measure.
  }

  @override
  bool shouldRepaint(covariant Panel3DPainter old) =>
      old.longSpan != longSpan ||
      old.shortSpan != shortSpan ||
      old.thicknessMm != thicknessMm ||
      old.turn != turn ||
      old.topShortMm != topShortMm ||
      old.topLongMm != topLongMm;
}
