// The panel opened out: the top face with its strips above, the bottom mesh
// below, and the distance between them stated on a leader.
//
// Two plates, drawn from the same direction and at the same shear as the plan
// above them, so the picture belongs to the same drawing. There is no cutaway
// and no hidden face: the one thing this picture has to say is how far the
// steel sits from the face, and a pair of plates says it without a face that can
// be read the wrong way round.
//
// The gap is drawn wider than it is. At 140 mm on a 5 by 6 m panel the true
// separation is under three per cent of the width, which is a hairline; the
// number on the leader is the real one and the note says the gap is exaggerated,
// the same way the plan prints true spacing instead of a schematic.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design/tokens.dart';
import 'l10n.dart';
import 'slab_schedule.dart';
import 'slab_two_way.dart';

class SlabPanel3D extends StatelessWidget {
  const SlabPanel3D({
    super.key,
    required this.design,
    required this.thicknessMm,
  });
  final TwoWayDesign design;
  final double thicknessMm;

  @override
  Widget build(BuildContext context) {
    final rows = slabBarSchedule(design);
    return Container(
      decoration: BoxDecoration(
        color: context.palette.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.palette.hairline),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 300,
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
                label: trf('{0} mm', [sym(thicknessMm.toStringAsFixed(0))]),
                ink: context.palette.ink,
                soft: context.palette.muted,
                bar: context.palette.brand,
                top: context.palette.review,
                ground: context.palette.groundTop,
                fill: context.palette.fill,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            trf(
              'The panel opened out: the top face with its strips above, the bottom mesh below, {0} mm '
              'apart. The gap is drawn wider than it is so it can be seen; {0} mm is the real distance. '
              'Panel {1} x {2} m, {0} mm thick.',
              [
                sym(thicknessMm.toStringAsFixed(0)),
                sym(design.longSpan.toStringAsFixed(1)),
                sym(design.shortSpan.toStringAsFixed(1)),
              ],
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9,
              height: lineHeight(1.45),
              color: context.palette.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// The pair, turnable: a horizontal drag swings both plates about the same
/// centre so the steel can be seen from another side. The rest angle is the one
/// the picture opens on, so a man who never drags still sees the same picture.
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

/// An axonometric projection of the pair: x runs along the long span, y along
/// the short span, z is up. The plate thickness and the gap are drawn at their
/// own exaggerated scale, and the note under the picture says so rather than
/// letting the picture imply a thicker slab.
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
    required this.label,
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

  /// The real distance between the two steel layers, printed on the leader.
  final String label;

  final Color ink, soft, bar, top, ground, fill;

  /// How far round the panel is turned, radians. 0 looks along the short span.
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn thickness of one plate and the drawn gap between the plates, both
    // exaggerated. The real distance is the label, not this.
    const plate = 0.07;
    const gap = 1.15;

    final cosA = math.cos(turn), sinA = math.sin(turn);
    const tilt = 0.52; // sin of the elevation

    Offset project(double x, double y, double z) {
      final rx = x * cosA - y * sinA;
      final ry = x * sinA + y * cosA;
      return Offset(rx, ry * tilt - z);
    }

    // Fit: project every corner of both plates, then scale to the canvas.
    final corners = <Offset>[
      for (final x in [0.0, longSpan])
        for (final y in [0.0, shortSpan])
          for (final z in [-plate, gap + plate]) project(x, y, z),
    ];
    var minX = corners.first.dx, maxX = corners.first.dx;
    var minY = corners.first.dy, maxY = corners.first.dy;
    for (final c in corners) {
      if (c.dx < minX) minX = c.dx;
      if (c.dx > maxX) maxX = c.dx;
      if (c.dy < minY) minY = c.dy;
      if (c.dy > maxY) maxY = c.dy;
    }
    // Room on the left for the leader and its number.
    const pad = 12.0, padLeft = 34.0;
    final s = math.min(
      (size.width - pad - padLeft) / (maxX - minX),
      (size.height - 2 * pad) / (maxY - minY),
    );
    final ox =
        padLeft +
        (size.width - pad - padLeft - (maxX - minX) * s) / 2 -
        minX * s;
    final oy = (size.height - (maxY - minY) * s) / 2 - minY * s;
    Offset p(double x, double y, double z) {
      final q = project(x, y, z);
      return Offset(ox + q.dx * s, oy + q.dy * s);
    }

    Path plateAt(double z) => Path()
      ..moveTo(p(0, 0, z).dx, p(0, 0, z).dy)
      ..lineTo(p(longSpan, 0, z).dx, p(longSpan, 0, z).dy)
      ..lineTo(p(longSpan, shortSpan, z).dx, p(longSpan, shortSpan, z).dy)
      ..lineTo(p(0, shortSpan, z).dx, p(0, shortSpan, z).dy)
      ..close();

    final face = Paint()..style = PaintingStyle.fill;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ink.withValues(alpha: 0.75);

    /// The two side faces that turn towards the viewer, between two heights.
    void sides(double zTop, double zBot, Color tone) {
      for (final q in [
        [Offset.zero, Offset(1, 0)],
        [Offset.zero, Offset(0, 1)],
      ]) {
        final a = p(q[0].dx * longSpan, q[0].dy * shortSpan, zBot);
        final b = p(q[1].dx * longSpan, q[1].dy * shortSpan, zBot);
        final c = p(q[1].dx * longSpan, q[1].dy * shortSpan, zTop);
        final d = p(q[0].dx * longSpan, q[0].dy * shortSpan, zTop);
        final path = Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(c.dx, c.dy)
          ..lineTo(d.dx, d.dy)
          ..close();
        canvas.drawPath(path, face..color = tone);
        canvas.drawPath(path, edge);
      }
    }

    // The concrete itself: a mottled surface, not a flat fill. The dots are
    // seeded from the panel's own dimensions, so the same slab always draws the
    // same surface and a render can be compared with the last one; nothing here
    // is random from run to run.
    final seed = (longSpan * 1000 + shortSpan * 100 + thicknessMm).round();
    void concrete(Path face, Color base) {
      canvas.save();
      canvas.clipPath(face);
      final b = face.getBounds();
      final rnd = math.Random(seed);
      final dark = Paint()..color = ink.withValues(alpha: 0.06);
      final light = Paint()..color = ground.withValues(alpha: 0.06);
      // The dots are a surface, not noise: the count follows the face's own
      // area, so a face drawn small does not carry the same fifteen hundred
      // dots as a face drawn large and read as a smudge.
      final dots = (b.width * b.height / 45).round().clamp(60, 1400);
      for (var i = 0; i < dots; i++) {
        final o = Offset(
          b.left + rnd.nextDouble() * b.width,
          b.top + rnd.nextDouble() * b.height,
        );
        final r = 0.5 + rnd.nextDouble() * 1.0;
        canvas.drawCircle(o, r, rnd.nextDouble() < 0.6 ? dark : light);
      }
      // A few faint trowel marks, along the pour direction. They are strokes
      // that start and end on the face: a mark that runs edge to edge reads as
      // a gridline drawn over the concrete, and a gridline in the middle of a
      // slab is a false line, not a texture.
      final trowel = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = ink.withValues(alpha: 0.045);
      for (var i = 0; i < 12; i++) {
        final y = b.top + rnd.nextDouble() * b.height;
        final x0 = b.left + rnd.nextDouble() * b.width * 0.6;
        final len = b.width * (0.15 + rnd.nextDouble() * 0.25);
        canvas.drawLine(
          Offset(x0, y),
          Offset(x0 + len, y + rnd.nextDouble() * 2),
          trowel,
        );
      }
      canvas.restore();
    }

    final barPaint = Paint()
      ..color = bar.withValues(alpha: 0.60)
      ..strokeWidth = 0.6;

    double stepOf(double spacingMm) => spacingMm / 1000;

    // The lower plate: the bottom mesh, at each bar's own spacing.
    final lowerTop = Color.lerp(ground, soft, 0.40)!;
    sides(0, -plate, Color.lerp(ground, soft, 0.55)!);
    canvas.drawPath(plateAt(0), face..color = lowerTop);
    concrete(plateAt(0), lowerTop);
    canvas.save();
    canvas.clipPath(plateAt(0));
    for (
      var y = stepOf(bottomShort.spacingMm) / 2;
      y < shortSpan;
      y += stepOf(bottomShort.spacingMm)
    ) {
      canvas.drawLine(p(0.04, y, 0), p(longSpan - 0.04, y, 0), barPaint);
    }
    for (
      var x = stepOf(bottomLong.spacingMm) / 2;
      x < longSpan;
      x += stepOf(bottomLong.spacingMm)
    ) {
      canvas.drawLine(p(x, 0.04, 0), p(x, shortSpan - 0.04, 0), barPaint);
    }
    canvas.restore();
    canvas.drawPath(plateAt(0), edge);

    // The leader: the real distance, between the two plates, standing clear of
    // both so nothing covers it. The line is vertical because the plates are
    // separated along the picture's vertical; the ticks run from the line to the
    // plates' own left corners, so each end touches the face it measures to.
    Offset leftCorner(Path path) {
      var best = Offset(double.infinity, 0);
      for (final metric in path.computeMetrics()) {
        for (var t = 0.0; t <= 1.0; t += 0.02) {
          final o = metric.getTangentForOffset(metric.length * t)!.position;
          if (o.dx < best.dx) best = o;
        }
      }
      return best;
    }

    final lowerCorner = leftCorner(plateAt(0));
    final upperCorner = leftCorner(plateAt(gap));
    final lx = math.min(lowerCorner.dx, upperCorner.dx) - 18;
    final lead = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = soft;
    canvas.drawLine(
      Offset(lx, upperCorner.dy),
      Offset(lx, lowerCorner.dy),
      lead,
    );
    canvas.drawLine(
      Offset(lx, upperCorner.dy),
      upperCorner + const Offset(-1, 0),
      lead,
    );
    canvas.drawLine(
      Offset(lx, lowerCorner.dy),
      lowerCorner + const Offset(-1, 0),
      lead,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9,
          color: soft,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(
        lx - 6 - tp.width,
        (upperCorner.dy + lowerCorner.dy) / 2 - tp.height / 2,
      ),
    );

    // The upper plate: the top face and its strips, at the depth the top bar is
    // long, on all four edges: B2 at the two long ones and B4 at the two short.
    sides(gap + plate, gap, Color.lerp(ground, soft, 0.55)!);
    // A tone off the page's own ground: at the ground's own value the face is
    // paper, and paper in the middle of a slab reads as a hole.
    canvas.drawPath(
      plateAt(gap + plate),
      face..color = Color.lerp(ground, soft, 0.32)!,
    );
    concrete(plateAt(gap + plate), Color.lerp(ground, soft, 0.32)!);
    final dShort = math.min(topShortMm / 1000, shortSpan);
    final dLong = math.min(topLongMm / 1000, longSpan);
    canvas.save();
    canvas.clipPath(plateAt(gap + plate));
    final zt = gap + plate;
    // A bar drawn where two bars are less than two pixels apart is not two bars:
    // each line's antialiasing lands on its neighbour's gap and the strip reads
    // as orange concrete. Where the spacing is that tight the steel is drawn
    // fainter, so it reads as steel at that spacing rather than as a tint on the
    // concrete; where the bars are resolvable they keep their full weight.
    Paint barLine(double stepM, double along) {
      final px = (p(along + stepM, 0, zt) - p(along, 0, zt)).distance;
      return Paint()
        ..color = bar.withValues(alpha: px < 2.0 ? 0.28 : 0.60)
        ..strokeWidth = 0.5;
    }

    final xPaint = barLine(stepOf(topShortSpacing), 0);
    final yPaint = barLine(stepOf(topLongSpacing), 0);
    for (
      var x = stepOf(topShortSpacing) / 2;
      x < longSpan;
      x += stepOf(topShortSpacing)
    ) {
      canvas.drawLine(p(x, 0.03, zt), p(x, dShort, zt), xPaint);
      canvas.drawLine(
        p(x, shortSpan - 0.03, zt),
        p(x, shortSpan - dShort, zt),
        xPaint,
      );
    }
    for (
      var y = stepOf(topLongSpacing) / 2;
      y < shortSpan;
      y += stepOf(topLongSpacing)
    ) {
      canvas.drawLine(p(0.03, y, zt), p(dLong, y, zt), yPaint);
      canvas.drawLine(
        p(longSpan - 0.03, y, zt),
        p(longSpan - dLong, y, zt),
        yPaint,
      );
    }
    canvas.restore();
    canvas.drawPath(plateAt(zt), edge);
  }

  @override
  bool shouldRepaint(covariant Panel3DPainter old) =>
      old.longSpan != longSpan ||
      old.shortSpan != shortSpan ||
      old.thicknessMm != thicknessMm ||
      old.turn != turn ||
      old.topShortMm != topShortMm ||
      old.topLongMm != topLongMm ||
      old.label != label;
}
