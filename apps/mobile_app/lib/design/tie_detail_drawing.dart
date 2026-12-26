import 'dart:math' as math;
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'drawing_ink.dart';
import 'tokens.dart';
import '../stirrup_detail.dart';

// The tie as a detail, not a sentence: the section with the closed tie inside
// it, then the same corner at twice the scale, where the 135 degree bend and its
// 10 dia return can actually be read, wrapped on the corner bar.
//
// Every number drawn here is read from the StirrupDetail the engine built. The
// painter formats them; it does not compute them, and it holds no number of its
// own except the pixel margins. Colours come from the sheet palette, so the
// drawing is visible in the light theme as well as the dark one.

/// The dimension texts, built once from the tie and drawn by the painter. Kept
/// apart from the canvas so a test can read exactly what the drawing says
/// without reading pixels.
class TieDetailLabels {
  const TieDetailLabels({
    required this.width,
    required this.depth,
    required this.cover,
    required this.hookReturn,
    required this.hookAngle,
    required this.diameter,
    required this.spacing,
  });

  factory TieDetailLabels.of(StirrupDetail t) => TieDetailLabels(
    width: 'b − 2c = ${mm(t.widthNetMm)}',
    depth: 'h − 2c = ${mm(t.depthNetMm)}',
    cover: 'c = ${mm(t.coverMm)}',
    hookReturn: '10Ø = ${mm(t.hook.returnMm)}',
    hookAngle: '${mm(t.hook.angleDeg)}°',
    diameter: 'Ø${mm(t.diaMm)}',
    spacing: t.oneSpacing
        ? 's = ${mm(t.spacingMidMm)}'
        : 's = ${mm(t.spacingMidMm)} / ${mm(t.spacingEndMm)} ends',
  );

  final String width, depth, cover, hookReturn, hookAngle, diameter, spacing;
}

/// A length in millimetres as it is printed: whole numbers stay whole, and a
/// half millimetre does not become a false precision.
String mm(double v) => (v - v.roundToDouble()).abs() < 1e-9
    ? v.toStringAsFixed(0)
    : v.toStringAsFixed(1);

class TieDetailDrawing extends StatelessWidget {
  const TieDetailDrawing({
    super.key,
    required this.tie,
    required this.barCount,
  });

  final StirrupDetail tie;
  final int barCount;

  // Its own layer: a drawing is one picture, and a test that asks for this
  // drawing has to get this drawing and not the page it sits on. Without the
  // boundary the golden of the detail and the golden of the spacing inside it
  // came out pixel for pixel the same, so the second one proved nothing.
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _TiePainter(
        tie,
        barCount,
        context.palette,
        DrawingInk.of(context),
      ),
      child: const SizedBox.expand(),
    ),
  );
}

class _TiePainter extends CustomPainter {
  _TiePainter(this.tie, this.bars, this.pal, this.inkSet);

  final StirrupDetail tie;
  final int bars;
  final SheetPalette pal;
  final DrawingInk inkSet;

  // The tie is the link, the bars it wraps are the main steel, and the hook is
  // the same link turned through 135 degrees. Three names, three inks from the
  // theme: no drawing picks a gold of its own.
  Color get _steel => inkSet.link;
  Color get _hookPen => inkSet.text;
  Color get _bar => inkSet.mainBar;

  @override
  void paint(Canvas canvas, Size size) {
    final labels = TieDetailLabels.of(tie);

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = pal.ink.withValues(alpha: 0.55);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = pal.ink.withValues(alpha: 0.13);
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = pal.muted.withValues(alpha: 0.85);
    final steel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = _steel;
    final hook = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..color = _hookPen;
    final barFill = Paint()..color = _bar;

    // ---- panel A: the section, at a scale that fits the left two thirds ----
    final wA = size.width * 0.55;
    const topA = 16.0, bottomA = 40.0, leftA = 38.0;
    final sA = math.min(
      (wA - leftA - 6) / tie.bMm,
      (size.height - topA - bottomA) / tie.hMm,
    );
    final originA = Offset(
      leftA + (wA - leftA - 6 - tie.bMm * sA) / 2,
      topA + (size.height - topA - bottomA - tie.hMm * sA) / 2,
    );

    void section(
      Offset origin,
      double s, {
      required bool dims,
      bool zoom = false,
    }) {
      Offset p(double xMm, double yMm) =>
          Offset(origin.dx + xMm * s, origin.dy + yMm * s);

      final face = Rect.fromPoints(p(0, 0), p(tie.bMm, tie.hMm));
      canvas.drawRect(face, Paint()..color = pal.ink.withValues(alpha: 0.04));
      canvas.save();
      canvas.clipRect(face);
      for (
        var x = face.left - face.height;
        x < face.right + face.height;
        x += 8
      ) {
        canvas.drawLine(
          Offset(x, face.bottom),
          Offset(x + face.height, face.top),
          soft,
        );
      }
      canvas.restore();
      canvas.drawRect(face, ink);

      final inset = tie.coverMm + tie.diaMm + tie.barDiaMm / 2;
      final tieRect = Rect.fromPoints(
        p(tie.coverMm, tie.coverMm),
        p(tie.bMm - tie.coverMm, tie.hMm - tie.coverMm),
      );
      if (tie.shape == TieShape.circle) {
        canvas.drawCircle(tieRect.center, tieRect.width / 2, steel);
      } else {
        // The tie is one bar: along the top edge, down the right, along the
        // bottom, up the left, and it stops at the corner bar, where the hook
        // takes over. The corner is left open there: a closed corner drawn
        // under the hook reads as a second bar and hides the bend.
        final topY = tie.coverMm + tie.diaMm / 2;
        final rightX = tie.bMm - tie.coverMm - tie.diaMm / 2;
        final bottomY = tie.hMm - tie.coverMm - tie.diaMm / 2;
        final path = Path()
          ..moveTo(p(inset, topY).dx, p(inset, topY).dy)
          ..lineTo(p(rightX, topY).dx, p(rightX, topY).dy)
          ..lineTo(p(rightX, bottomY).dx, p(rightX, bottomY).dy)
          ..lineTo(p(topY, bottomY).dx, p(topY, bottomY).dy)
          ..lineTo(p(topY, inset).dx, p(topY, inset).dy);
        canvas.drawPath(path, steel..strokeJoin = StrokeJoin.round);
      }

      // The longitudinal bars, so the hook has a bar to be wrapped on.
      final barR = math.max(1.6, tie.barDiaMm / 2 * s);
      final positions = <Offset>[
        p(inset, inset),
        p(tie.bMm - inset, inset),
        p(inset, tie.hMm - inset),
        p(tie.bMm - inset, tie.hMm - inset),
      ];
      final perFace = ((bars - 4) / 2).round().clamp(0, 6);
      for (var i = 1; i <= perFace; i++) {
        final f = i / (perFace + 1);
        final x = inset + (tie.bMm - 2 * inset) * f;
        positions.add(p(x, inset));
        positions.add(p(x, tie.hMm - inset));
      }
      for (final c in positions) {
        canvas.drawCircle(c, barR, barFill);
      }

      // The hook: a 135 degree bend whose centre is the corner bar, so the bend
      // runs around the bar, then the 10 dia return into the core.
      final centre = p(inset, inset);
      final bend = tie.hook.bendRadiusMm * s;
      final start = Offset(centre.dx - bend, centre.dy);
      final end = Offset(
        centre.dx + bend * math.cos(-math.pi / 4),
        centre.dy + bend * math.sin(-math.pi / 4),
      );
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: bend),
        math.pi,
        tie.hook.angleDeg * math.pi / 180,
        false,
        hook,
      );
      final tip =
          end +
          Offset(math.cos(math.pi / 4), math.sin(math.pi / 4)) *
              (tie.hook.returnMm * s);
      canvas.drawLine(end, tip, hook);
      // The two ends of the hook, marked so the eye finds them at this scale.
      canvas.drawCircle(start, 1.4, Paint()..color = _hookPen);
      canvas.drawCircle(tip, 1.4, Paint()..color = _hookPen);

      if (zoom) {
        // At the magnified scale the two dimensions that make the hook a hook
        // are drawn on it: the angle at the bend, the return along its own line.
        final midAngle =
            Offset(math.cos(math.pi * 1.36), math.sin(math.pi * 1.36)) *
            (bend + 8 * s);
        _label(canvas, labels.hookAngle, centre + midAngle);
        final n = Offset(math.cos(-math.pi / 4), math.sin(-math.pi / 4));
        final a = end + n * (6 * s), b2 = tip + n * (6 * s);
        canvas.drawLine(a, b2, dim);
        canvas.drawLine(a, a + Offset(3, -3), dim);
        canvas.drawLine(b2, b2 + Offset(3, -3), dim);
        _label(
          canvas,
          labels.hookReturn,
          Offset.lerp(a, b2, 0.5)! + n * (9 * s),
        );
      }

      if (!dims) return;

      final by = tieRect.bottom + 13;
      canvas.drawLine(Offset(tieRect.left, by), Offset(tieRect.right, by), dim);
      canvas.drawLine(
        Offset(tieRect.left, by - 4),
        Offset(tieRect.left, by + 4),
        dim,
      );
      canvas.drawLine(
        Offset(tieRect.right, by - 4),
        Offset(tieRect.right, by + 4),
        dim,
      );
      _label(canvas, labels.width, Offset(tieRect.center.dx, by + 11));

      final hx = tieRect.left - 13;
      canvas.drawLine(Offset(hx, tieRect.top), Offset(hx, tieRect.bottom), dim);
      canvas.drawLine(
        Offset(hx - 4, tieRect.top),
        Offset(hx + 4, tieRect.top),
        dim,
      );
      canvas.drawLine(
        Offset(hx - 4, tieRect.bottom),
        Offset(hx + 4, tieRect.bottom),
        dim,
      );
      _label(
        canvas,
        labels.depth,
        Offset(hx - 11, tieRect.center.dy),
        rotate: -math.pi / 2,
      );

      // The cover: a leader out of the gap between the tie and the concrete
      // face, because 25 mm at this scale cannot be dimensioned in place.
      final gapY = tieRect.top + tieRect.height * 0.55;
      final gapTo = Offset(tieRect.right + 16, gapY - 9);
      canvas.drawLine(Offset(tieRect.right, gapY), gapTo, dim);
      canvas.drawCircle(
        Offset(tieRect.right, gapY),
        1.5,
        Paint()..color = pal.muted,
      );
      _label(canvas, labels.cover, gapTo + const Offset(13, 0));
    }

    section(originA, sA, dims: true);

    // ---- panel B: the same corner, magnified ------------------------------
    // The region it shows is 130 mm of the section, so the scale follows the
    // panel: the corner, the bar and the whole return are always in frame.
    final panelB = Rect.fromLTRB(
      size.width * 0.575,
      6,
      size.width - 3,
      size.height - 6,
    );
    const zoomMm = 130.0;
    final sB = math.min(panelB.width, panelB.height) / zoomMm;
    final originB = Offset(
      panelB.left + panelB.width * 0.15,
      panelB.top + panelB.height * 0.15,
    );

    canvas.save();
    canvas.clipRect(panelB);
    section(originB, sB, dims: false, zoom: true);
    canvas.restore();

    // The panel's frame, and the callout from the corner it magnifies.
    canvas.drawRRect(
      RRect.fromRectAndRadius(panelB, const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = pal.muted.withValues(alpha: 0.55),
    );
    final cornerA = Offset(
      originA.dx + tie.coverMm * sA,
      originA.dy + tie.coverMm * sA,
    );
    final bubble = math.max(7.0, tie.barDiaMm * 2.4 * sA);
    canvas.drawCircle(
      cornerA,
      bubble,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = pal.muted.withValues(alpha: 0.5),
    );
    canvas.drawLine(
      Offset(cornerA.dx + bubble, cornerA.dy),
      Offset(panelB.left, cornerA.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = pal.muted.withValues(alpha: 0.5),
    );
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    double rotate = 0,
    double? align,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: DrawingInk.tCallout,
          letterSpacing: track(0.3),
          fontWeight: FontWeight.w600,
          color: pal.inkSoft,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    final dx = align == null ? -tp.width / 2 : 0.0;
    tp.paint(canvas, Offset(dx, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TiePainter old) =>
      old.tie != tie || old.bars != bars || old.pal != pal;
}

/// The ties down the storey, from the side: one at the base, the next at the
/// end-zone spacing, then at the middle spacing, with both spacings
/// dimensioned. It shows what the schedule's count is counting.
class TieSpacingDrawing extends StatelessWidget {
  const TieSpacingDrawing({super.key, required this.tie});

  final StirrupDetail tie;

  // Its own layer too: this is the strip of spacings down a storey, and it is
  // the thing the sheet is showing when it answers "where do the ties go".
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _SpacingPainter(tie, context.palette, DrawingInk.of(context)),
      child: const SizedBox.expand(),
    ),
  );
}

class _SpacingPainter extends CustomPainter {
  _SpacingPainter(this.tie, this.pal, this.inkSet);
  final StirrupDetail tie;
  final SheetPalette pal;
  final DrawingInk inkSet;

  @override
  void paint(Canvas canvas, Size size) {
    // One storey, to scale, bottom at the base: the confinement length at each
    // end with its closer ties, the middle with its own, and the bottom zone
    // named, because that is the lap zone - where the longitudinal bars are
    // spliced and where the closer ties are doing their work.
    final storey = tie.storeyHeightMm > 0 ? tie.storeyHeightMm : 1.0;
    final confine = tie.confineLengthMm.clamp(0.0, storey / 2);
    const left = 52.0, right = 60.0, top = 12.0, bottom = 12.0;
    final s = math.min(
      (size.height - top - bottom) / storey,
      (size.width - left - right) / math.max(tie.bMm, 1),
    );
    final w = tie.bMm * s;
    final ox = left + (size.width - left - right - w) / 2;
    final base = size.height - bottom;

    final face = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = pal.ink.withValues(alpha: 0.45);
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = pal.muted.withValues(alpha: 0.85);
    final steel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = inkSet.link;

    // The two confinement zones, shaded so the spacing change is visible before
    // a single number is read.
    for (final from in [0.0, storey - confine]) {
      canvas.drawRect(
        Rect.fromLTRB(ox, base - (from + confine) * s, ox + w, base - from * s),
        Paint()..color = pal.review.withValues(alpha: 0.10),
      );
    }

    canvas.drawLine(Offset(ox, base), Offset(ox, base - storey * s), face);
    canvas.drawLine(
      Offset(ox + w, base),
      Offset(ox + w, base - storey * s),
      face,
    );

    // The ties are drawn as a scheme, not one line per tie: at 100 mm over a
    // 3 m storey the real spacing is four pixels and thirty ties read as a
    // ladder. Each zone shows a few of its ties and carries its own spacing, so
    // the drawing says where the closer ties are and how far apart, which is
    // what it is for.
    // first tie at half the end spacing from the face.
    // No explicit dimension in the 2025 print we hold.
    // Detailing origin, not a code clause.
    // Does not change any quantity (5 ties in the 450 zone either way).
    // revert to 0 = one line, no numbers move.
    //
    // Why: a tie sitting on the beam soffit is in the way of the beam's own bars.
    // The screen prints this distance with the same words, so the number on the
    // drawing is never read as a clause.
    final zones = <(double, double, double, int)>[
      (0, confine, tie.spacingEndMm, tie.endZoneTies),
      (confine, storey - confine, tie.spacingMidMm, tie.midZoneTies),
      (storey - confine, storey, tie.spacingEndMm, tie.endZoneTies),
    ];
    for (final (from, to, spacing, count) in zones) {
      final shown = count.clamp(1, 4);
      for (var i = 0; i < shown; i++) {
        final y =
            from +
            spacing / 2 +
            (to - from - spacing) * (i / math.max(1, shown - 1));
        final yy = base - y * s;
        canvas.drawLine(Offset(ox, yy), Offset(ox + w, yy), steel);
        final leftSide = i.isEven;
        canvas.drawLine(
          Offset(ox, yy),
          Offset(ox + (leftSide ? 6 : 2), yy),
          steel,
        );
        canvas.drawLine(
          Offset(ox + w, yy),
          Offset(ox + w - (leftSide ? 2 : 6), yy),
          steel,
        );
      }
    }

    // The spacings at the left, one per zone; the zone lengths at the right,
    // with the storey's own height outside them. Two sides, so nothing has to
    // share a column of numbers.
    for (final (from, to, spacing, _) in zones) {
      _text(
        canvas,
        mm(spacing),
        Offset(ox - 26, base - (from + to) / 2 * s),
        rotate: -math.pi / 2,
      );
    }

    final dx = ox + w + 8;
    void zone(double from, double to, String text) {
      final a = base - from * s, b = base - to * s;
      canvas.drawLine(Offset(dx, a), Offset(dx, b), dim);
      canvas.drawLine(Offset(dx - 3, a), Offset(dx + 3, a), dim);
      canvas.drawLine(Offset(dx - 3, b), Offset(dx + 3, b), dim);
      _text(canvas, text, Offset(dx + 5, (a + b) / 2), alignLeft: true);
    }

    zone(0, confine, mm(confine));
    zone(storey - confine, storey, mm(confine));

    // The storey's own height, outside the two zone dimensions.
    final tx = dx + 26;
    canvas.drawLine(Offset(tx, base), Offset(tx, base - storey * s), dim);
    canvas.drawLine(Offset(tx - 3, base), Offset(tx + 3, base), dim);
    canvas.drawLine(
      Offset(tx - 3, base - storey * s),
      Offset(tx + 3, base - storey * s),
      dim,
    );
    _text(
      canvas,
      mm(storey),
      Offset(tx + 4, base - storey * s / 2),
      rotate: -math.pi / 2,
    );

    // The bottom zone, named: the lap zone.
    _text(
      canvas,
      tr('LAP'),
      Offset(ox - 44, base - confine * s / 2),
      rotate: -math.pi / 2,
    );
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    double rotate = 0,
    bool alignLeft = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: DrawingInk.tDim,
          letterSpacing: track(0.2),
          fontWeight: FontWeight.w600,
          color: pal.inkSoft,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(alignLeft ? 0 : -tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpacingPainter old) =>
      old.tie != tie || old.pal != pal;
}
