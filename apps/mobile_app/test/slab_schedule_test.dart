// The bar schedule against his own panel: 5.0 by 6.0 m, 140 thick, fcu 30, a
// 10 mm bar. Every expected number below is worked out by hand from his rules,
// not read back out of the code, so a change in the code has to argue with this
// file.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/slab_schedule.dart';
import 'package:astruct/slab_two_way.dart';

TwoWayDesign _panel() => designTwoWaySolid(
  shortSpan: 5.0,
  longSpan: 6.0,
  wuKnm2: 12.85,
  wDeadKnm2: 6.4,
  wLiveKnm2: 2.0,
  fcu: 30,
  fy: 400,
  coverMm: 20,
  barMm: 10,
  shortContinuity: 1,
  longContinuity: 1,
  thicknessOverrideMm: 140,
)!;

void main() {
  test(
    'his panel: the anchorage the schedule uses is his ladder at fcu 30',
    () {
      final a = slabAnchorage(_panel());
      // 50 d at fcu 30, and 1.3 on a top bar: 500 and 650 for a 10 mm bar.
      expect(a.bottomMm, 500);
      expect(a.topMm, 650);
    },
  );

  test('his panel: four marks, his order, each with a count and a cut length', () {
    final rows = slabBarSchedule(_panel());
    expect(rows.map((r) => r.mark).toList(), ['B1', 'B2', 'B3', 'B4']);

    final b1 = rows[0], b2 = rows[1], b3 = rows[2], b4 = rows[3];

    // Bottom bars run the span and hook 0.75 Ld at each end: 0.75 x 500 = 375.
    expect(b1.cutMm, 5000 + 2 * 375); // 5750
    expect(b3.cutMm, 6000 + 2 * 375); // 6750

    // Top bars: a quarter of the span plus 0.15 m past the support axis.
    expect(b2.cutMm, 5000 / 4 + 150); // 1400
    expect(b4.cutMm, 6000 / 4 + 150); // 1650

    // One layer of a bottom bar across the panel, at its spacing.
    expect(b1.perStrip, (6000 / 175).floor() + 1); // 35
    expect(b3.perStrip, (5000 / 225).floor() + 1); // 23
    expect(b1.number, 35);
    expect(b3.number, 23);

    // A top bar is a strip at each of the two supports it serves.
    expect(b2.perStrip, (6000 / 125).floor() + 1); // 49
    expect(b4.perStrip, (5000 / 150).floor() + 1); // 34
    expect(b2.number, 98);
    expect(b4.number, 68);
  });

  test('his panel: the weight of each mark, and the total', () {
    final rows = slabBarSchedule(_panel());
    double kg(double m, double d) =>
        m * 0.00785 * 3.141592653589793 * d * d / 4;

    expect(rows[0].weightKg, closeTo(kg(35 * 5.75, 10), 1e-6)); // 124.11
    expect(rows[1].weightKg, closeTo(kg(98 * 1.40, 10), 1e-6)); // 84.59
    expect(rows[2].weightKg, closeTo(kg(23 * 6.75, 10), 1e-6)); // 95.70
    expect(rows[3].weightKg, closeTo(kg(68 * 1.65, 10), 1e-6)); // 69.19

    final total = scheduleTotal(rows, 30.0);
    expect(total.kg, closeTo(124.11 + 84.59 + 95.70 + 69.19, 0.05));
    expect(total.kgPerM2, closeTo(total.kg / 30.0, 1e-9));
  });

  test('the schedule counts the same bars the drawing draws', () {
    final d = _panel();
    final rows = slabBarSchedule(d);
    // The drawing prints one count per strip, so the schedule's per-strip
    // number is the drawing's number and the two cannot drift apart.
    expect(
      rows[0].perStrip,
      (d.longSpan * 1000 / d.bars[0].spacingMm).floor() + 1,
    );
    expect(
      rows[1].perStrip,
      (d.longSpan * 1000 / d.bars[1].spacingMm).floor() + 1,
    );
    expect(
      rows[2].perStrip,
      (d.shortSpan * 1000 / d.bars[2].spacingMm).floor() + 1,
    );
    expect(
      rows[3].perStrip,
      (d.shortSpan * 1000 / d.bars[3].spacingMm).floor() + 1,
    );
  });

  test('a bar with no hook carries no hook credit', () {
    // The rule is written down per row: the bottom rows say span + 2 x 0.75 Ld
    // and the top rows say span/4 + 0.15 m, and each names its cell.
    final rows = slabBarSchedule(_panel());
    expect(rows[0].shape, BarShape.hookedBoth);
    expect(rows[1].shape, BarShape.hookedOne);
    expect(rows[0].ruleSource.contains('I46'), isTrue);
    expect(rows[1].ruleSource.contains('I42'), isTrue);
  });
}
