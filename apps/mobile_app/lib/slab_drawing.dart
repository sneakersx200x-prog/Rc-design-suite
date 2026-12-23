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
import 'slab_schedule.dart';
import 'slab_two_way.dart';

class SlabDrawing extends StatelessWidget {
  const SlabDrawing({super.key, required this.design});
  final TwoWayDesign design;

  static const _family = 'Manrope';
  static const _fallback = ['NotoSansArabic'];

  @override
  Widget build(BuildContext context) {
    final b = design.bars;
    final rows = slabBarSchedule(design);
    final total = scheduleTotal(rows, design.shortSpan * design.longSpan);
    return Container(
      decoration: BoxDecoration(
        color: Sheet.p.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Sheet.p.hairline),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 220,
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
                topShortLengthMm: rows[1].cutMm,
                topLongLengthMm: rows[3].cutMm,
                ink: Sheet.p.ink,
                soft: Sheet.p.muted,
                bar: Sheet.p.brand,
                top: Sheet.p.review,
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Two and two, deliberately: four across does not fit, and three then
          // one reads as a mistake.
          for (var i = 0; i < 4; i += 2) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _shapeCell(rows[i])),
                const SizedBox(width: 10),
                Expanded(child: _shapeCell(rows[i + 1])),
              ],
            ),
            const SizedBox(height: 10),
          ],
          _schedule(rows, total),
        ],
      ),
    );
  }

  /// One mark: the call, the shape drawn at a size that leaves room for its
  /// dimension text, the cut length under it, and where the bar sits.
  Widget _shapeCell(SlabBarRow r) {
    final top = r.mark == 'B2' || r.mark == 'B4';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              r.mark,
              style: const TextStyle(
                fontFamily: _family,
                fontFamilyFallback: _fallback,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: null,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                sym(
                  'Ø${r.bar.diameter.toStringAsFixed(0)} @ ${r.bar.spacingMm.toStringAsFixed(0)}',
                ),
                style: TextStyle(
                  fontFamily: _family,
                  fontFamilyFallback: _fallback,
                  fontSize: 10,
                  color: Sheet.p.muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 34,
          width: double.infinity,
          child: CustomPaint(
            painter: BarShapePainter(
              hook: r.shape == BarShape.hookedBoth ? 1 : 0,
              color: top ? Sheet.p.review : Sheet.p.brand,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          sym('${(r.cutMm / 1000).toStringAsFixed(2)} m'),
          style: TextStyle(
            fontFamily: _family,
            fontFamilyFallback: _fallback,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Sheet.p.ink,
          ),
        ),
        Text(
          tr(r.role),
          style: TextStyle(
            fontFamily: _family,
            fontFamilyFallback: _fallback,
            fontSize: 9.5,
            color: Sheet.p.muted,
          ),
        ),
      ],
    );
  }

  /// His sheet's schedule, in his order: mark, bar, shape, cut length, number,
  /// weight. The number is the one the drawing prints for that mark, so the two
  /// cannot disagree.
  Widget _schedule(List<SlabBarRow> rows, SlabScheduleTotal total) {
    TextStyle cell() => TextStyle(
      fontFamily: _family,
      fontFamilyFallback: _fallback,
      fontSize: 9.5,
      color: Sheet.p.ink,
    );

    Widget line(List<String> v, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              v[0],
              style: cell().copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              v[1],
              style: cell().copyWith(color: Sheet.p.muted, fontSize: 9),
            ),
          ),
          SizedBox(
            width: 34,
            child: Text(
              v[2],
              style: cell().copyWith(color: Sheet.p.muted, fontSize: 9),
            ),
          ),
          SizedBox(
            width: 46,
            child: Text(
              v[3],
              style: cell().copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          SizedBox(
            width: 32,
            child: Text(v[4], style: cell(), textAlign: TextAlign.right),
          ),
          SizedBox(
            width: 54,
            child: Text(v[5], style: cell(), textAlign: TextAlign.right),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 2),
        line([
          tr('Mark'),
          tr('Bar'),
          tr('Shape'),
          tr('Cut'),
          tr('No.'),
          tr('Weight'),
        ]),
        Divider(height: 8, thickness: 0.5, color: Sheet.p.hairline),
        for (final r in rows)
          line([
            r.mark,
            sym(
              'Ø${r.bar.diameter.toStringAsFixed(0)}@${r.bar.spacingMm.toStringAsFixed(0)}',
            ),
            switch (r.shape) {
              BarShape.hookedBoth => tr('U'),
              BarShape.hookedOne => tr('L'),
              BarShape.straight => tr('ST'),
            },
            sym('${(r.cutMm / 1000).toStringAsFixed(2)} m'),
            sym('${r.number}'),
            sym('${r.weightKg.toStringAsFixed(1)} kg'),
          ]),
        Divider(height: 8, thickness: 0.5, color: Sheet.p.hairline),
        // The total is its own row: the label gets the width it needs instead of
        // the mark column's 26 points, which split the Arabic word in two.
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr('Total'),
                  style: cell().copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                sym('${total.kg.toStringAsFixed(1)} kg'),
                style: cell().copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          trf(
            'Cut lengths: a bottom bar is the span plus 0.75 Ld at each end, hooked (his Bars!I46); '
            'a top bar is span/4 plus 0.15 m past the support axis (his Bars!I42). Ld is his ladder, '
            'Bars!L39 and L40: 50 d at fcu 30, 1.3 on a top bar. The plan prints the total of each '
            'top mark, which is two strips, one at each support. Total {0} kg over {1} m² is {2} kg/m².',
            [
              sym(total.kg.toStringAsFixed(1)),
              sym(total.areaM2.toStringAsFixed(1)),
              sym(total.kgPerM2.toStringAsFixed(2)),
            ],
          ),
          style: TextStyle(
            fontFamily: _family,
            fontFamilyFallback: _fallback,
            fontSize: 9,
            height: 1.45,
            color: Sheet.p.muted,
          ),
        ),
        const SizedBox(height: 6),
        // The one rule here that is his by analogy rather than his for slabs. It
        // is stated, not hidden: his workbook has no slab strip rule, and the
        // code clause for a slab's top-steel extent is not cited on this screen.
        Text(
          tr(
            'REVIEW: his workbook has no rule for a slab top strip. The length used is his own '
            'extra-top-bar rule, Bars!I42 (span/4 plus 0.15 m past the support axis); the code clause '
            'for how far a slab top bar runs is not stated here.',
          ),
          style: TextStyle(
            fontFamily: _family,
            fontFamilyFallback: _fallback,
            fontSize: 9,
            height: 1.45,
            color: Sheet.p.review,
          ),
        ),
      ],
    );
  }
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
      canvas.drawLine(
        Offset(size.width - inset, y),
        Offset(size.width - inset, y - 9),
        p,
      );
    } else {
      canvas.drawLine(
        Offset(inset, y - 9),
        Offset(size.width - inset, y - 9),
        p,
      );
      canvas.drawLine(Offset(inset, y - 9), Offset(inset, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant BarShapePainter old) =>
      old.hook != hook || old.color != color;
}

class SlabPlanPainter extends CustomPainter {
  const SlabPlanPainter({
    required this.longSpan,
    required this.shortSpan,
    required this.bottomShort,
    required this.topShort,
    required this.bottomLong,
    required this.topLong,
    required this.topShortLengthMm,
    required this.topLongLengthMm,
    required this.ink,
    required this.soft,
    required this.bar,
    required this.top,
  });

  final double longSpan, shortSpan;
  final BarLine bottomShort, topShort, bottomLong, topLong;

  /// The length of one top bar, mm: the strip a top mark fills is as deep as the
  /// bar is long, drawn to the same scale as the panel, so the picture cannot
  /// imply a hogging length the schedule does not carry.
  final double topShortLengthMm, topLongLengthMm;
  final Color ink, soft, bar, top;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 20.0;
    final canvasWidth = size.width;
    // A gutter on each side for the call that names the bars running that way,
    // so a call never has to be clamped back across the bars it names.
    const sideGutter = 54.0;
    final w = size.width - 2 * pad - 2 * sideGutter;
    final h = size.height - 2 * pad;
    final s = math.min(w / longSpan, h / shortSpan);
    final pw = longSpan * s, ph = shortSpan * s;
    final left = pad + sideGutter + (w - pw) / 2, topY = pad + (h - ph) / 2;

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

    void text(
      String t,
      Offset at, {
      Color? color,
      double size = 8,
      FontWeight weight = FontWeight.w400,
      bool leftAlign = false,
      bool rightAlign = false,
    }) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            color: color ?? soft,
            fontSize: size,
            fontWeight: weight,
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
          ),
        ),
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      // A call placed beside the panel is anchored on its own edge, so a long
      // call grows away from the panel instead of lying on the bars.
      final x = leftAlign
          ? at.dx
          : rightAlign
          ? at.dx - tp.width
          : at.dx - tp.width / 2;
      tp.paint(
        canvas,
        Offset(
          x.clamp(2.0, math.max(2.0, canvasWidth - 2 - tp.width)),
          at.dy - tp.height / 2,
        ),
      );
    }

    // Every bar, at its own spacing, to the scale of the panel. The picture is
    // dense because a real slab is dense: at 175 over 6 m that is 35 bars, and a
    // drawing that shows seven of them tells a man on site nothing he can build.
    double step(double spacingMm) => spacingMm / 1000 * s;
    int count(double lengthM, double spacingMm) =>
        (lengthM * 1000 / spacingMm).floor() + 1;

    for (
      var x = left + step(bottomShort.spacingMm) / 2;
      x < left + pw;
      x += step(bottomShort.spacingMm)
    ) {
      canvas.drawLine(Offset(x, topY + 3), Offset(x, topY + ph - 3), bottom);
    }
    for (
      var y = topY + step(bottomLong.spacingMm) / 2;
      y < topY + ph;
      y += step(bottomLong.spacingMm)
    ) {
      canvas.drawLine(Offset(left + 3, y), Offset(left + pw - 3, y), bottom);
    }
    // Top bars over the four supports: a strip along each edge, as deep as the
    // bar is long at the panel's own scale, filled with its bars at their
    // spacing. A strip drawn at a convenient depth would be a length the
    // schedule does not carry.
    final stripShort = topShortLengthMm / 1000 * s; // B2, along the long edges
    final stripLong = topLongLengthMm / 1000 * s; // B4, along the short edges
    for (
      var x = left + step(topShort.spacingMm) / 2;
      x < left + pw;
      x += step(topShort.spacingMm)
    ) {
      canvas.drawLine(
        Offset(x, topY + 2),
        Offset(x, topY + stripShort),
        topPaint,
      );
      canvas.drawLine(
        Offset(x, topY + ph - stripShort),
        Offset(x, topY + ph - 2),
        topPaint,
      );
    }
    for (
      var y = topY + step(topLong.spacingMm) / 2;
      y < topY + ph;
      y += step(topLong.spacingMm)
    ) {
      canvas.drawLine(
        Offset(left + 2, y),
        Offset(left + stripLong, y),
        topPaint,
      );
      canvas.drawLine(
        Offset(left + pw - stripLong, y),
        Offset(left + pw - 2, y),
        topPaint,
      );
    }

    // The two spans, outside the panel.
    text(
      sym('${longSpan.toStringAsFixed(1)} m'),
      Offset(left + pw / 2, topY - 12),
      color: ink,
      size: 9,
      weight: FontWeight.w600,
    );
    text(
      sym('${shortSpan.toStringAsFixed(1)} m'),
      Offset(left - sideGutter + 18, topY + ph / 2),
      color: ink,
      size: 9,
      weight: FontWeight.w600,
    );

    // The calls on the drawing itself.
    // The count of each mark, so the density is stated and not guessed at.
    text(
      sym(
        '${count(longSpan, bottomShort.spacingMm)} × B1  ·  ${count(shortSpan, bottomLong.spacingMm)} × B3',
      ),
      Offset(left + pw / 2, topY + ph + 24),
      color: bar,
      size: 8,
    );
    // The total of each top mark, not the per-strip count: the schedule prints
    // one number per mark, and two numbers for the same mark on one screen read
    // as a contradiction however carefully the note explains them.
    text(
      sym(
        '${count(longSpan, topShort.spacingMm) * 2} × B2  ·  ${count(shortSpan, topLong.spacingMm) * 2} × B4',
      ),
      Offset(left + pw / 2, topY - 38),
      color: top,
      size: 8,
    );

    // Calls sit outside the panel so they never lie on the bars they name.
    text(
      sym(
        'B1 Ø${bottomShort.diameter.toStringAsFixed(0)}@${bottomShort.spacingMm.toStringAsFixed(0)}',
      ),
      Offset(left + pw / 2, topY + ph + 12),
      color: bar,
      size: 8.5,
    );
    text(
      sym(
        'B3 ${bottomLong.diameter.toStringAsFixed(0)}@${bottomLong.spacingMm.toStringAsFixed(0)}',
      ),
      Offset(left + pw + 6, topY + ph * 0.72),
      color: bar,
      size: 9,
      leftAlign: true,
    );
    text(
      sym(
        'B2 Ø${topShort.diameter.toStringAsFixed(0)}@${topShort.spacingMm.toStringAsFixed(0)}',
      ),
      Offset(left + pw / 2, topY - 26),
      color: top,
      size: 8.5,
    );
    text(
      sym(
        'B4 ${topLong.diameter.toStringAsFixed(0)}@${topLong.spacingMm.toStringAsFixed(0)}',
      ),
      Offset(left - 6, topY + ph * 0.86),
      color: top,
      size: 9,
      rightAlign: true,
    );
  }

  @override
  bool shouldRepaint(covariant SlabPlanPainter old) =>
      old.longSpan != longSpan ||
      old.shortSpan != shortSpan ||
      old.bottomShort.spacingMm != bottomShort.spacingMm;
}
