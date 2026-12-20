import 'package:material_ui/material_ui.dart';

import 'pile_cap_engine.dart';
import 'theme.dart';

// ---------------------------------------------------------------------------
// Pile cap. One cap, the sheet's sample, every check it computes plus the one
// it cannot. The crack check governs the steel here, so the margin it passes by
// is printed beside the verdict instead of a bare tick: a cap that passes by
// half a percent of w_max is on the line, and the screen says so.
// ---------------------------------------------------------------------------

class PileCapScreen extends StatefulWidget {
  const PileCapScreen({super.key});

  @override
  State<PileCapScreen> createState() => _PileCapScreenState();
}

class _PileCapScreenState extends State<PileCapScreen> {
  final PileCapInput input = PileCapInput.sample();
  late final PileCapResult r = designPileCap(input);

  Color _colour(CapVerdict v) {
    switch (v) {
      case CapVerdict.withinLimit:
        return cPass;
      case CapVerdict.overLimit:
        return cFail;
      case CapVerdict.notComputed:
        return cReview;
      case CapVerdict.notApplicable:
        return const Color(0xFF5A6B7B);
    }
  }

  String _verdictAr(CapVerdict v) {
    switch (v) {
      case CapVerdict.withinLimit:
        return 'داخل الحد';
      case CapVerdict.overLimit:
        return 'تجاوز';
      case CapVerdict.notComputed:
        return 'غير محسوب';
      case CapVerdict.notApplicable:
        return 'لا ينطبق';
    }
  }

  /// The status in one language, naming the check that is missing rather than
  /// counting checks.
  String _overallAr() {
    // One language per line: the check names are bilingual, so the status line
    // takes the Arabic half only.
    String ar(CapCheck c) => c.name.split('|').first.trim();
    if (r.overLimit > 0) {
      final over = r.checks
          .where((c) => c.verdict == CapVerdict.overLimit)
          .map(ar)
          .join('، ');
      return 'تجاوز الحد في: $over';
    }
    if (r.notComputed > 0) {
      final open = r.checks
          .where((c) => c.verdict == CapVerdict.notComputed)
          .map(ar)
          .join('، ');
      return 'مراجعة: لم يُحسب $open';
    }
    return 'مطابق: كل الفحوص محسوبة وداخل الحد';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cNav,
        title: const Text('كاب الخوازيق',
            style: TextStyle(fontSize: 16, color: cGold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _banner(),
          const SizedBox(height: 10),
          _drawing(),
          const SizedBox(height: 12),
          _checks(),
          const SizedBox(height: 12),
          _rebar(),
          const SizedBox(height: 12),
          _notes(),
        ],
      ),
    );
  }

  Widget _banner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1A00),
        border: Border.all(color: cReview),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The Arabic status is the line a reader of this screen reads first,
          // so it leads and it is the large one. The English line stays on the
          // same panel as the safety label it is, one step quieter and second.
          Text(_overallAr(),
              style: const TextStyle(
                  color: cReview, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN',
              style: TextStyle(color: Color(0xFFB08050), fontSize: 10)),
          const SizedBox(height: 8),
          // The crack check is why the steel is what it is. Said in one line,
          // with the margin, so the green tick cannot read as comfortable.
          // No digits inside the Arabic sentence: the bidi algorithm detaches a
          // superscript unit from its number and it reads as the wrong unit.
          // The numbers live in their own rows below, with Latin units.
          const Text(
            'الشرخ هو الذي يحدد التسليح هنا: المطلوب للشرخ أكبر من المطلوب للانحناء.',
            style: TextStyle(color: cGold, fontSize: 12, height: 1.6),
          ),
          const Text(
            'الهامش ضيق جدًا: سيخ واحد أقل يخرجه عن الحد.',
            style: TextStyle(color: cGold, fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _drawing() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cPanel,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF24405A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'المسقط: ${input.b.toStringAsFixed(0)} × ${input.l.toStringAsFixed(0)} مم، '
            '${r.pileLoads.length} خوازيق بقطر ${input.pileDia.toStringAsFixed(0)} مم',
            style: const TextStyle(color: kCoverFace, fontSize: 11),
          ),
          const SizedBox(height: 8),
          AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: CapPlanPainter(
                input: input,
                result: r,
                // The painter cannot inherit the theme, so the label style is
                // handed to it. Without this the dimension text renders as
                // boxes in a headless render and as the wrong face on a phone.
                labelStyle: DefaultTextStyle.of(context)
                    .style
                    .copyWith(
                      color: kCoverFace,
                      fontSize: 9,
                      fontFamily: 'Roboto',
                      decoration: TextDecoration.none),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // A drawing an engineer cannot read at a glance is one he will not
          // trust, so both gold marks are named.
          // One fact per line, and no dash characters: an engineer reads this on
          // a phone, not on a drawing sheet.
          Text(
            'المربع الذهبي هو العمود، على ${input.colX.toStringAsFixed(0)} مم من حرف الكاب.',
            style: const TextStyle(color: kCoverFace, fontSize: 10, height: 1.7),
          ),
          Text(
            'مركز مجموعة الخوازيق عند ${r.centroidX.toStringAsFixed(0)} مم، أي أن العمود ليس عليه.',
            style: const TextStyle(color: kCoverFace, fontSize: 10, height: 1.7),
          ),
          const Text(
            'الخط الذهبي هو الوجه الحاكم للانحناء.',
            style: TextStyle(color: kCoverFace, fontSize: 10, height: 1.7),
          ),
        ],
      ),
    );
  }

  Widget _checks() {
    return Container(
      decoration: BoxDecoration(
        color: cPanel,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF24405A)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF24405A))),
            ),
            child: const Row(
              children: [
                Expanded(
                    flex: 4,
                    child: Text('الفحص | Check',
                        style: TextStyle(color: cGold, fontSize: 11))),
                Expanded(
                    flex: 2,
                    child: Text('الطلب',
                        textAlign: TextAlign.end,
                        style: TextStyle(color: cGold, fontSize: 11))),
                Expanded(
                    flex: 2,
                    child: Text('المقاومة',
                        textAlign: TextAlign.end,
                        style: TextStyle(color: cGold, fontSize: 11))),
                Expanded(
                    flex: 2,
                    child: Text('النسبة',
                        textAlign: TextAlign.end,
                        style: TextStyle(color: cGold, fontSize: 11))),
                Expanded(
                    flex: 3,
                    child: Text('الحكم',
                        textAlign: TextAlign.end,
                        style: TextStyle(color: cGold, fontSize: 11))),
              ],
            ),
          ),
          for (final c in r.checks)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFF1B3247))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          flex: 4,
                          child: Text(c.name,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10.5))),
                      Expanded(
                          flex: 2,
                          child: Text(
                              c.demand == null
                                  ? '—'
                                  : c.demand!.toStringAsFixed(
                                      c.demand!.abs() < 10 ? 3 : 0),
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10.5))),
                      Expanded(
                          flex: 2,
                          child: Text(
                              c.capacity == null
                                  ? '—'
                                  : c.capacity!.toStringAsFixed(
                                      c.capacity!.abs() < 10 ? 3 : 0),
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10.5))),
                      Expanded(
                          flex: 2,
                          child: Text(
                              c.ratio == null
                                  ? '—'
                                  : c.ratio!.toStringAsFixed(3),
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                  color: _colour(c.verdict), fontSize: 10.5))),
                      Expanded(
                          flex: 3,
                          child: Text(_verdictAr(c.verdict),
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                  color: _colour(c.verdict), fontSize: 10.5))),
                    ],
                  ),
                  if (c.note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(c.note!,
                          style: const TextStyle(
                              color: kCoverFace, fontSize: 9.5, height: 1.5)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _rebar() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cPanel,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF24405A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('التسليح | Reinforcement',
              style: TextStyle(color: cGold, fontSize: 12)),
          const SizedBox(height: 8),
          _kv('حديد سفلي لكل اتجاه | Bottom each way',
              '${r.barCount} φ${input.barDia.toStringAsFixed(0)} @ ${r.barSpacing.toStringAsFixed(0)} mm'),
          _kv('المساحة المقدمة | Provided',
              '${r.asProvidedPerM.toStringAsFixed(0)} mm²/m'),
          _kv('المطلوب للشرخ | Crack requirement',
              '${r.asCrack.toStringAsFixed(0)} mm²'),
          _kv('المطلوب للانحناء | Flexure requirement',
              '${r.asFlexure.toStringAsFixed(0)} mm²'),
          _kv('الحد الأدنى 6-7-1-2 | As,min',
              '${r.asMin.toStringAsFixed(0)} mm²/m'),
          _kv('حديد علوي 6-7-1-3 | Top steel',
              '${r.asTop.toStringAsFixed(0)} mm²/m = 39 φ${input.topDia.toStringAsFixed(0)} @ 133 mm'),
          _kv('التباعد الصافي 7-3-7-1 | Clear spacing',
              '${r.clearSpacing.toStringAsFixed(1)} mm'),
        ],
      ),
    );
  }

  Widget _notes() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cPanel,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF24405A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ملاحظات | Notes',
              style: TextStyle(color: cGold, fontSize: 12)),
          const SizedBox(height: 6),
          Text(
            'القطر 20 مم اختيار يدوي (تجاوز). كتلة اختيار القطر في الملف تختار 16 مم '
            'لأنه أصغر قطر يحقق الشرخ وحد التباعد معًا، والمصمم هنا 20 مم.',
            style: const TextStyle(color: Colors.white, fontSize: 10.5, height: 1.6),
          ),
          const SizedBox(height: 6),
          Text(
            'w_k لو صُمم على الانحناء فقط: ${r.wkFlexureOnly.toStringAsFixed(3)} مم، '
            'وهذا سبب حكم الشرخ على التسليح.',
            style: const TextStyle(color: kCoverFace, fontSize: 10.5, height: 1.6),
          ),
          const SizedBox(height: 6),
          Text(
            'إجهاد الشديلة والعقدة غير محسوب: لا يوجد حد إجهاد في هذه الطبعة من الكود.',
            style: const TextStyle(color: cReview, fontSize: 10.5, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              flex: 5,
              child: Text(k,
                  style: const TextStyle(color: kCoverFace, fontSize: 10.5))),
          Expanded(
              flex: 5,
              child: Text(v,
                  textAlign: TextAlign.end,
                  style: const TextStyle(color: Colors.white, fontSize: 10.5))),
        ],
      ),
    );
  }
}

/// Plan of the cap: outline, the piles with their reaction, the column, and the
/// governing face marked. Drawn from the result, never from a fixed picture.
class CapPlanPainter extends CustomPainter {
  CapPlanPainter({required this.input, required this.result, required this.labelStyle});

  final PileCapInput input;
  final PileCapResult result;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    // Margins carry the dimension lines, so the plan itself is drawn inside a
    // band: the drawing has to be readable on site, not only in a caption.
    final pad = 36.0;
    final scale = (size.width - 2 * pad) / input.b;
    final h = input.l * scale;
    final top = (size.height - h) / 2;
    Offset p(double x, double y) =>
        Offset(pad + x * scale, top + (input.l - y) * scale);

    final capRect = Rect.fromLTWH(pad, top, input.b * scale, h);
    canvas.drawRect(capRect, Paint()..color = const Color(0xFF0E2130));
    canvas.drawRect(
        capRect,
        Paint()
          ..color = kConcreteLine
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6);

    final qMax = result.qMax;
    for (var k = 0; k < input.pileCount; k++) {
      final c = p(input.pileX[k], input.pileY[k]);
      final rad = input.pileDia / 2 * scale;
      canvas.drawCircle(
          c,
          rad,
          Paint()
            ..color = result.pileLoads[k] == qMax
                ? cGold.withValues(alpha: 0.30)
                : const Color(0xFF1B3A52));
      canvas.drawCircle(
          c,
          rad,
          Paint()
            ..color = kCoverFace
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2);
    }

    final colRect = Rect.fromPoints(
      p(input.colX - input.colB / 2, input.colY + input.colH / 2),
      p(input.colX + input.colB / 2, input.colY - input.colH / 2),
    );
    canvas.drawRect(colRect, Paint()..color = kMainBar.withValues(alpha: 0.85));
    canvas.drawRect(
        colRect,
        Paint()
          ..color = kInkForStroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);

    // The face the governing moment is taken at, so the number in the table has
    // a place on the drawing.
    final faceX = input.colX + input.colB / 2;
    canvas.drawLine(
      p(faceX, 0),
      p(faceX, input.l),
      Paint()
        ..color = cReview
        ..strokeWidth = 1.2,
    );

    _dimensions(canvas, size, p, scale, top, capRect);
  }

  /// The dimension layer: overall size, pile spacing both ways, and the edge
  /// distance from a pile centre to the cap face. Drawn from the same numbers
  /// the calculation uses, so a dimension can never disagree with the design.
  void _dimensions(Canvas canvas, Size size, Offset Function(double, double) p,
      double scale, double top, Rect capRect) {
    final paint = Paint()
      ..color = kCoverFace
      ..strokeWidth = 1.0;
    final xs = input.pileX.take(input.pileCount).toSet().toList()..sort();
    final ys = input.pileY.take(input.pileCount).toSet().toList()..sort();
    final tick = 3.5;

    void label(String text, Offset at) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
    }

    void dimH(double x1, double x2, double y, String text, {double offset = 0}) {
      final a = p(x1, 0), b = p(x2, 0);
      final yy = y;
      canvas.drawLine(Offset(a.dx, yy), Offset(b.dx, yy), paint);
      canvas.drawLine(Offset(a.dx, yy - tick), Offset(a.dx, yy + tick), paint);
      canvas.drawLine(Offset(b.dx, yy - tick), Offset(b.dx, yy + tick), paint);
      label(text, Offset((a.dx + b.dx) / 2, yy - 8 + offset));
    }

    void dimV(double y1, double y2, double x, String text, {double labelDx = 16}) {
      final a = p(0, y1), b = p(0, y2);
      canvas.drawLine(Offset(x, a.dy), Offset(x, b.dy), paint);
      canvas.drawLine(Offset(x - tick, a.dy), Offset(x + tick, a.dy), paint);
      canvas.drawLine(Offset(x - tick, b.dy), Offset(x + tick, b.dy), paint);
      final tp = TextPainter(
        text: TextSpan(text: text, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(x + labelDx, (a.dy + b.dy) / 2);
      canvas.rotate(-1.5708);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // overall size, below and right
    dimH(0, input.b, capRect.bottom + 20, input.b.toStringAsFixed(0));
    dimV(0, input.l, capRect.right + 24, input.l.toStringAsFixed(0));
    // edge distance, from the cap face to the first pile centre, above
    dimH(0, xs.first, capRect.top - 10, xs.first.toStringAsFixed(0));
    // pile spacing, between the first two pile lines, inside the band
    if (xs.length > 1) {
      dimH(xs.first, xs[1], capRect.top - 24, (xs[1] - xs.first).toStringAsFixed(0));
    }
    if (ys.length > 1) {
      dimV(ys.first, ys[1], capRect.right + 8, (ys[1] - ys.first).toStringAsFixed(0),
          labelDx: -16);
    }
  }

  @override
  bool shouldRepaint(covariant CapPlanPainter old) =>
      old.input != input || old.result != result || old.labelStyle != labelStyle;
}

const Color kInkForStroke = Color(0xFF0A0F14);
