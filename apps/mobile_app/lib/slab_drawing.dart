// The panel in plan with its bars where they go, and the bar shape for one bar
// of each type, the way his sheet's schedule shows it.
//
// Bottom bars run in both directions at their own spacing; the top bars are the
// stubs over the supports, which is where the hogging steel sits. The bar calls
// are the ones the app chose, so the drawing and the numbers cannot drift apart.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design/tokens.dart';
import 'l10n.dart';
import 'slab_two_way.dart';

class SlabDrawing extends StatelessWidget {
  const SlabDrawing({super.key, required this.design});
  final TwoWayDesign design;

  @override
  Widget build(BuildContext context) {
    final b = design.bars;
    return Container(
      decoration: BoxDecoration(
        color: Sheet.p.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Sheet.p.hairline),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: 190,
          width: double.infinity,
          child: CustomPaint(
            size: Size.infinite,
            painter: SlabPlanPainter(
              longSpan: design.longSpan,
              shortSpan: design.shortSpan,
              bottomShort: b[0],
              topShort: b[1],
              bottomLong: b[2],
              topLong: b[3],
              ink: Sheet.p.ink,
              soft: Sheet.p.muted,
              bar: Sheet.p.brand,
              top: Sheet.p.review,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 18, runSpacing: 6, children: [
          for (var i = 0; i < 4; i++)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${['B1', 'B2', 'B3', 'B4'][i]}  ',
                  style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: Sheet.p.ink)),
              SizedBox(
                width: 46,
                height: 22,
                child: CustomPaint(
                  painter: BarShapePainter(
                    hook: i == 0 || i == 2 ? 1 : 0,
                    color: i == 1 || i == 3 ? Sheet.p.review : Sheet.p.brand,
                  ),
                ),
              ),
            ]),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 14, runSpacing: 4, children: [
          _mark('B1', b[0], 'bottom, short'),
          _mark('B2', b[1], 'top, short'),
          _mark('B3', b[2], 'bottom, long'),
          _mark('B4', b[3], 'top, long'),
        ]),
      ]),
    );
  }

  Widget _mark(String mark, BarLine line, String what) => Row(mainAxisSize: MainAxisSize.min, children: [
        Text('$mark  ',
            style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Sheet.p.ink)),
        Text(sym('Ø${line.diameter.toStringAsFixed(0)} @ ${line.spacingMm.toStringAsFixed(0)}'),
            style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10,
                color: Sheet.p.ink)),
        Text('  ${tr(what)}',
            style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 9.5,
                color: Sheet.p.muted)),
      ]);
}

/// The shape of one bar: a straight bar with hooks turned up at both ends for a
/// bottom bar, or an L with its leg down for a top bar over a support. The shape
/// only; the cut length needs the anchorage rule, which is not built yet, so no
/// length is printed rather than a length that is not his.
class BarShapePainter extends CustomPainter {
  const BarShapePainter({required this.hook, required this.color});
  final int hook;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const inset = 4.0;
    final y = size.height - inset;
    if (hook == 1) {
      canvas.drawLine(Offset(inset, y), Offset(size.width - inset, y), p);
      canvas.drawLine(Offset(inset, y), Offset(inset, y - 9), p);
      canvas.drawLine(Offset(size.width - inset, y), Offset(size.width - inset, y - 9), p);
    } else {
      canvas.drawLine(Offset(inset, y - 9), Offset(size.width - inset, y - 9), p);
      canvas.drawLine(Offset(inset, y - 9), Offset(inset, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant BarShapePainter old) => old.hook != hook || old.color != color;
}

class SlabPlanPainter extends CustomPainter {
  const SlabPlanPainter({
    required this.longSpan,
    required this.shortSpan,
    required this.bottomShort,
    required this.topShort,
    required this.bottomLong,
    required this.topLong,
    required this.ink,
    required this.soft,
    required this.bar,
    required this.top,
  });

  final double longSpan, shortSpan;
  final BarLine bottomShort, topShort, bottomLong, topLong;
  final Color ink, soft, bar, top;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 26.0;
    final canvasWidth = size.width;
    final w = size.width - 2 * pad;
    final h = size.height - 2 * pad;
    final s = math.min(w / longSpan, h / shortSpan);
    final pw = longSpan * s, ph = shortSpan * s;
    final left = pad + (w - pw) / 2, topY = pad + (h - ph) / 2;

    final edge = Paint()
      ..color = ink.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final bottom = Paint()
      ..color = bar.withValues(alpha: 0.85)
      ..strokeWidth = 0.7;
    final topPaint = Paint()
      ..color = top.withValues(alpha: 0.9)
      ..strokeWidth = 0.7;

    canvas.drawRect(Rect.fromLTWH(left, topY, pw, ph), edge);

    void text(String t, Offset at,
        {Color? color, double size = 8, FontWeight weight = FontWeight.w400, bool leftAlign = false}) {
      final tp = TextPainter(
        text: TextSpan(
            text: t,
            style: TextStyle(
                color: color ?? soft,
                fontSize: size,
                fontWeight: weight,
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'])),
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      // A call placed beside the panel is anchored on its own edge, so a long
      // call grows away from the panel instead of lying on the bars.
      final x = leftAlign ? at.dx : at.dx - tp.width / 2;
      tp.paint(canvas, Offset(x.clamp(2.0, math.max(2.0, canvasWidth - 2 - tp.width)), at.dy - tp.height / 2));
    }

    // Every bar, at its own spacing, to the scale of the panel. The picture is
    // dense because a real slab is dense: at 175 over 6 m that is 35 bars, and a
    // drawing that shows seven of them tells a man on site nothing he can build.
    double step(double spacingMm) => spacingMm / 1000 * s;
    int count(double lengthM, double spacingMm) => (lengthM * 1000 / spacingMm).floor() + 1;

    for (var x = left + step(bottomShort.spacingMm) / 2; x < left + pw; x += step(bottomShort.spacingMm)) {
      canvas.drawLine(Offset(x, topY + 3), Offset(x, topY + ph - 3), bottom);
    }
    for (var y = topY + step(bottomLong.spacingMm) / 2; y < topY + ph; y += step(bottomLong.spacingMm)) {
      canvas.drawLine(Offset(left + 3, y), Offset(left + pw - 3, y), bottom);
    }
    // Top bars over the four supports: a strip along each edge, inside the
    // panel, filled with its own bars at their spacing.
    const stripDepth = 22.0;
    for (var x = left + step(topShort.spacingMm) / 2; x < left + pw; x += step(topShort.spacingMm)) {
      canvas.drawLine(Offset(x, topY + 2), Offset(x, topY + stripDepth), topPaint);
      canvas.drawLine(Offset(x, topY + ph - stripDepth), Offset(x, topY + ph - 2), topPaint);
    }
    for (var y = topY + step(topLong.spacingMm) / 2; y < topY + ph; y += step(topLong.spacingMm)) {
      canvas.drawLine(Offset(left + 2, y), Offset(left + stripDepth, y), topPaint);
      canvas.drawLine(Offset(left + pw - stripDepth, y), Offset(left + pw - 2, y), topPaint);
    }

    // The two spans, outside the panel.
    text(sym('${longSpan.toStringAsFixed(1)} m'), Offset(left + pw / 2, topY - 12), color: ink, size: 9, weight: FontWeight.w600);
    text(sym('${shortSpan.toStringAsFixed(1)} m'), Offset(left - 34, topY + ph / 2), color: ink, size: 9, weight: FontWeight.w600);

    // The calls on the drawing itself.
    // The count of each mark, so the density is stated and not guessed at.
    text(sym('${count(longSpan, bottomShort.spacingMm)} × B1  ·  ${count(shortSpan, bottomLong.spacingMm)} × B3'),
        Offset(left + pw / 2, topY + ph + 24), color: bar, size: 8);
    text(sym('${count(longSpan, topShort.spacingMm)} × B2  ·  ${count(shortSpan, topLong.spacingMm)} × B4'),
        Offset(left + pw / 2, topY - 38), color: top, size: 8);

    // Calls sit outside the panel so they never lie on the bars they name.
    text(sym('B1 Ø${bottomShort.diameter.toStringAsFixed(0)}@${bottomShort.spacingMm.toStringAsFixed(0)}'),
        Offset(left + pw / 2, topY + ph + 12), color: bar, size: 8.5);
    text(sym('B3 Ø${bottomLong.diameter.toStringAsFixed(0)}@${bottomLong.spacingMm.toStringAsFixed(0)}'),
        Offset(left + pw + 6, topY + ph * 0.72), color: bar, size: 8.5, leftAlign: true);
    text(sym('B2 Ø${topShort.diameter.toStringAsFixed(0)}@${topShort.spacingMm.toStringAsFixed(0)}'),
        Offset(left + pw / 2, topY - 26), color: top, size: 8.5);
    text(sym('B4 Ø${topLong.diameter.toStringAsFixed(0)}@${topLong.spacingMm.toStringAsFixed(0)}'),
        Offset(left - 34, topY + ph * 0.86), color: top, size: 8.5);
  }

  @override
  bool shouldRepaint(covariant SlabPlanPainter old) =>
      old.longSpan != longSpan || old.shortSpan != shortSpan || old.bottomShort.spacingMm != bottomShort.spacingMm;
}
