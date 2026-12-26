/// الإطار اللي بيتحلل، مرسوم جنب أرقامه.
///
/// The hall frame was solved and never drawn: a rise could be typed, the
/// numbers moved with it, and nothing on the screen showed the frame the
/// numbers belong to. So the drawing carries the things the analysis reads and
/// the things it produces:
///
///   - the crown at the height the thrust is measured on, `h + rise`, which is
///     the number the closed form divides by, so a frame whose drawing and
///     whose arithmetic disagree cannot happen here;
///   - the sloping span L′ of the rafter, the length the depth ratio is read
///     on when the frame is inclined;
///   - the hinge at the crown, drawn only for the three-hinged frame, because
///     the hinge is what makes that frame determinate and puts its crown
///     moment at zero;
///   - the base as it is held: a hinge for the three- and two-hinged frames,
///     a fixed footing for the fixed one;
///   - the reactions the analysis returns, V and H, and the two moments that
///     separate the systems: the eave's and the crown's.
///
/// Every number on it comes from [HallFrameResult]; nothing is measured off
/// the drawing.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/system/tokens.dart';
import '../l10n.dart';
import 'frame_system.dart';
import 'hall_frame.dart';
import 'influence_painters.dart';

/// The frame in elevation, beside the numbers it produced.
class HallFrameElevation extends StatelessWidget {
  const HallFrameElevation({
    super.key,
    required this.geometry,
    required this.result,
    required this.loadKNm,
    this.height = 215,
  });

  final HallFrameGeometry geometry;
  final HallFrameResult result;

  /// The factored load on the beam, kN/m, as the analysis was fed it.
  final double loadKNm;

  final double height;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _HallFrameElevationPainter(
          g: geometry,
          r: result,
          loadKNm: loadKNm,
          ink: p.textPrimary,
          faint: p.textSecondary,
          accent: p.brand,
          load: p.accent,
          surface: p.surface,
        ),
      ),
    );
  }
}

class _HallFrameElevationPainter extends CustomPainter {
  _HallFrameElevationPainter({
    required this.g,
    required this.r,
    required this.loadKNm,
    required this.ink,
    required this.faint,
    required this.accent,
    required this.load,
    required this.surface,
  });

  final HallFrameGeometry g;
  final HallFrameResult r;
  final double loadKNm;
  final Color ink, faint, accent, load, surface;

  @override
  void paint(Canvas canvas, Size size) {
    // A frame with no bay or no height has no elevation to draw, and dividing
    // the scale by it would draw one out of nothing.
    if (g.spanM <= 0 || g.heightM <= 0) return;
    final span = g.spanM;
    final colH = g.heightM;
    final rise = g.inclined ? g.riseM : 0.0;
    final crownH = colH + rise;

    const leftM = 84.0, rightM = 14.0, topM = 26.0, botM = 44.0;
    final availW = math.max(20.0, size.width - leftM - rightM);
    final availH = math.max(20.0, size.height - topM - botM);
    final scale = math.min(availW / span, availH / crownH);
    final frameW = span * scale;
    final x0 = leftM + (availW - frameW) / 2;
    // centred in the panel: a wide frame is limited by the width and would
    // otherwise sit at the bottom with an empty band above it
    final baseY = topM + (availH + crownH * scale) / 2;

    double px(double x) => x0 + x * scale;
    double py(double y) => baseY - y * scale;

    /// The top member's height at [x]: the rafter's line when the frame is
    /// inclined, the beam's when it is level.
    double topAt(double x) {
      if (!g.inclined || span <= 0) return colH;
      final half = span / 2;
      return x <= half
          ? colH + (x / half) * rise
          : colH + ((span - x) / half) * rise;
    }

    // ---- the ground, and the two bases as they are held -------------------
    final ground = Paint()
      ..color = faint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (final x in [0.0, span]) {
      final cx = px(x);
      canvas.drawLine(Offset(cx - 17, baseY), Offset(cx + 17, baseY), ground);
      for (var i = 0; i < 4; i++) {
        final t = cx - 15 + i * 9.0;
        canvas.drawLine(Offset(t, baseY), Offset(t - 5, baseY + 7), ground);
      }
    }
    if (g.type == HallFrameType.fixed) {
      // a fixed base is the footing itself: a thick block on the ground
      final footing = Paint()..color = ink;
      for (final x in [0.0, span]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(px(x), baseY + 2.5),
            width: 30,
            height: 5,
          ),
          footing,
        );
      }
    } else {
      // a hinge: the frame turns there, so the moment is zero by the detail
      for (final x in [0.0, span]) {
        canvas.drawCircle(
          Offset(px(x), baseY),
          4.4,
          Paint()
            ..color = surface
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          Offset(px(x), baseY),
          4.4,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
    }
    final memberStroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    // ---- the members ------------------------------------------------------
    canvas.drawLine(
      Offset(px(0), py(0)),
      Offset(px(0), py(colH)),
      memberStroke,
    );
    canvas.drawLine(
      Offset(px(span), py(0)),
      Offset(px(span), py(colH)),
      memberStroke,
    );
    if (g.inclined) {
      final crown = Offset(px(span / 2), py(crownH));
      canvas.drawLine(Offset(px(0), py(colH)), crown, memberStroke);
      canvas.drawLine(Offset(px(span), py(colH)), crown, memberStroke);
    } else {
      canvas.drawLine(
        Offset(px(0), py(colH)),
        Offset(px(span), py(colH)),
        memberStroke,
      );
    }

    // ---- the hinge at the crown, only where there is one ------------------
    final crownPt = Offset(px(span / 2), py(crownH));
    if (g.type == HallFrameType.threeHinged) {
      canvas.drawCircle(
        crownPt,
        5.0,
        Paint()
          ..color = surface
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        crownPt,
        5.0,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    // ---- the load on the beam --------------------------------------------
    final arrow = Paint()
      ..color = load
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    // الحمل الموزّع: خط على ارتفاع ثابت فوق العضو، والأسهم منه عليه. والأسهم
    // بعيدة عن القمة، لأن عزم القمة مكتوب فوقها ومش بيتقري لو حاجة عدّت عليه.
    const tailY = 24.0;
    final tails = Path();
    for (var i = 0; i <= 24; i++) {
      final x = span * i / 24;
      final y = py(topAt(x)) - tailY;
      if (i == 0) {
        tails.moveTo(px(x), y);
      } else {
        tails.lineTo(px(x), y);
      }
    }
    canvas.drawPath(
      tails,
      Paint()
        ..color = load.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    for (final t in const [0.06, 0.20, 0.80, 0.94]) {
      final x = span * t;
      final yTop = py(topAt(x));
      _arrow(
        canvas,
        Offset(px(x), yTop - tailY),
        Offset(px(x), yTop - 3),
        arrow,
      );
    }
    drawLabel(
      canvas,
      'w = ${fmt(loadKNm)} kN/m',
      const Offset(2, 2),
      color: load,
      size: 11,
      bold: true,
      bounds: size,
    );

    // ---- the reactions the analysis returns ------------------------------
    final forceInk = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    // V, up the frame's inside at each base
    for (final x in [0.0, span]) {
      final inward = x == 0 ? 1.0 : -1.0;
      final cx = px(x) + inward * 13;
      _arrow(canvas, Offset(cx, baseY - 26), Offset(cx, baseY - 4), forceInk);
      // H, inward along the base
      _arrow(
        canvas,
        Offset(px(x) + inward * 3, baseY - 7),
        Offset(px(x) + inward * 27, baseY - 7),
        forceInk,
      );
    }
    drawLabel(
      canvas,
      'V = ${fmt(r.vKN)} kN',
      Offset(px(0) + 34, baseY - 30),
      color: ink,
      size: 11,
      bold: true,
      bounds: size,
    );
    drawLabel(
      canvas,
      'H = ${fmt(r.hKN)} kN',
      Offset(px(0) + 34, baseY - 16),
      color: accent,
      size: 11,
      bold: true,
      bounds: size,
    );

    // ---- the two moments that separate the systems -----------------------
    // الوصلة: عزمها من المحرك، في الكارت برضه، لكن مكانه هنا عند الوصلة نفسها
    drawLabel(
      canvas,
      'M = ${fmt(r.mEaveKNm)} kN·m',
      Offset(px(0) + 6, py(colH) + 34),
      color: faint,
      size: 11,
      bounds: size,
    );
    drawLabel(
      canvas,
      'M = ${fmt(r.mCrownKNm)} kN·m',
      Offset(crownPt.dx, crownPt.dy - 26),
      color: accent,
      size: 11,
      bold: true,
      align: TextAlign.center,
      bounds: size,
    );

    // ---- the names and the two dimensions ---------------------------------
    drawLabel(
      canvas,
      tr('Crown'),
      Offset(crownPt.dx + 9, crownPt.dy + 2),
      color: accent,
      size: 11,
      bounds: size,
    );
    drawLabel(
      canvas,
      tr('Column'),
      Offset(px(span) - 52, py(colH / 2) - 7),
      color: faint,
      size: 11,
      bounds: size,
    );
    drawLabel(
      canvas,
      tr('Beam'),
      Offset(px(span) - 44, py(topAt(span * 0.78)) + 30),
      color: faint,
      size: 11,
      bounds: size,
    );

    // the crown height, on the left: the number the thrust divides by
    final dimLeft = x0 - 20;
    final dim = Paint()
      ..color = faint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(dimLeft, py(0)), Offset(dimLeft, py(crownH)), dim);
    canvas.drawLine(
      Offset(dimLeft - 4, py(0)),
      Offset(dimLeft + 4, py(0)),
      dim,
    );
    canvas.drawLine(
      Offset(dimLeft - 4, py(crownH)),
      Offset(dimLeft + 4, py(crownH)),
      dim,
    );
    drawLabel(
      canvas,
      tr('Crown height'),
      Offset(dimLeft - 8, py(crownH) + (py(0) - py(crownH)) / 2 - 18),
      color: faint,
      size: 11,
      align: TextAlign.right,
      bounds: size,
    );
    drawLabel(
      canvas,
      '${g.inclined ? 'h + rise' : 'h'} = ${fmt(crownH)} m',
      Offset(dimLeft - 8, py(crownH) + (py(0) - py(crownH)) / 2 - 3),
      color: ink,
      size: 11,
      bold: true,
      align: TextAlign.right,
      bounds: size,
    );

    // البحر المائل L′: الضلعين مع بعض، زي ما النسبة بتتقاس عليه في المحاضرة
    // ص 7 - فالمقاس مرسوم على الضلعين، والقمة بتقسمه.
    if (g.inclined && rise > 0) {
      final yL = 18.0;
      final p1 = Offset(px(0), py(colH) + yL);
      final p2 = Offset(px(span / 2), py(crownH) + yL);
      final p3 = Offset(px(span), py(colH) + yL);
      final dimLine = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawPath(
        Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy),
        dimLine,
      );
      for (final q in [p1, p2, p3]) {
        canvas.drawLine(
          Offset(q.dx, q.dy - 4),
          Offset(q.dx, q.dy + 4),
          dimLine,
        );
      }
      final midX = span * 0.26;
      drawLabel(
        canvas,
        tr('Inclined span'),
        Offset(px(midX), py(topAt(midX)) + 24),
        color: faint,
        size: 11,
        align: TextAlign.center,
        bounds: size,
      );
      drawLabel(
        canvas,
        "L' = ${fmt(g.inclinedSpanM)} m",
        Offset(px(midX), py(topAt(midX)) + 38),
        color: accent,
        size: 11,
        bold: true,
        align: TextAlign.center,
        bounds: size,
      );
    }

    // the bay, under the base line
    final spanY = baseY + 26;
    canvas.drawLine(Offset(px(0), spanY), Offset(px(span), spanY), dim);
    canvas.drawLine(Offset(px(0), spanY - 4), Offset(px(0), spanY + 4), dim);
    canvas.drawLine(
      Offset(px(span), spanY - 4),
      Offset(px(span), spanY + 4),
      dim,
    );
    drawLabel(
      canvas,
      'L = ${fmt(span)} m',
      Offset(px(span / 2), spanY + 5),
      color: ink,
      size: 11,
      bold: true,
      align: TextAlign.center,
      bounds: size,
    );
  }

  void _arrow(Canvas canvas, Offset from, Offset to, Paint paint) {
    canvas.drawLine(from, to, paint);
    final d = to - from;
    final len = d.distance;
    if (len < 1e-6) return;
    final u = d / len;
    final n = Offset(-u.dy, u.dx);
    final head = 4.5;
    final back = to - u * head;
    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(back.dx + n.dx * head * 0.55, back.dy + n.dy * head * 0.55)
      ..lineTo(back.dx - n.dx * head * 0.55, back.dy - n.dy * head * 0.55)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = paint.color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_HallFrameElevationPainter old) =>
      old.g.type != g.type ||
      old.g.spanM != g.spanM ||
      old.g.heightM != g.heightM ||
      old.g.inclined != g.inclined ||
      old.g.riseM != g.riseM ||
      old.r.vKN != r.vKN ||
      old.r.hKN != r.hKN ||
      old.r.mEaveKNm != r.mEaveKNm ||
      old.r.mCrownKNm != r.mCrownKNm ||
      old.loadKNm != loadKNm ||
      old.ink != ink;
}
