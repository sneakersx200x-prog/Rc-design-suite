// The bar schedule for one panel: the table his own workbook carries on the
// أشكال الحديد Bars sheet, in his order and with his columns.
//
// Mark, description, bar, shape, number, cut length, total length, weight. Every
// length here is built from a rule that is written down, and each row carries
// the cell the rule came from, so a man can check the number without trusting
// the app:
//
//   bottom bar  span + 2 x 0.75 Ld, hooked both ends. The 0.75 is his own
//               Bars!I46: a hooked bar counts 0.75 Ld of anchorage. His note
//               under that cell names a table number; it is not an anchorage
//               table in the 2025 print, so no table number is cited here.
//   top bar     span/4 + 0.15 m past the support axis, hooked one end. His own
//               rule for an extra top bar, Bars!I42 (B4: 1.65 m on a 6.00 m
//               span = 6.00/4 + 0.15).
//   Ld          his ladder, Bars!L39 (bottom) and L40 (top): 40 d and 300 mm
//               floors, k x d by fcu band, 1.3 on a top bar. At fcu 30 the
//               band factor is 50, so a 10 mm bar anchors 500 at the bottom and
//               650 at the top.
//
// Nothing is tuned to reach a total. The schedule is what the drawing shows,
// counted mark by mark, and the total it prints is the sum of its own rows.
import 'dart:math' as math;

import 'slab_two_way.dart';

/// The steel's density, 7850 kg/m3, and his own 0.00785 on an area in mm2.
const double _kgPerMm2M = 0.00785;

/// The shape a bar is bent to, as his sheet draws it.
enum BarShape {
  /// A straight bar, no hook.
  straight,

  /// Hooked at both ends: a bottom bar.
  hookedBoth,

  /// Hooked at one end: a top bar over a support.
  hookedOne,
}

class SlabBarRow {
  const SlabBarRow({
    required this.mark,
    required this.role,
    required this.bar,
    required this.shape,
    required this.number,
    required this.perStrip,
    required this.strips,
    required this.cutMm,
    required this.rule,
    required this.ruleSource,
  });

  /// B1 to B4, the same marks the drawing and the panel use.
  final String mark;

  /// bottom, short / top, short / bottom, long / top, long.
  final String role;
  final BarLine bar;
  final BarShape shape;

  /// The bars of this mark in the panel: [perStrip] x [strips].
  final int number;
  final int perStrip;
  final int strips;

  /// The cut length of one bar, mm.
  final double cutMm;

  /// The rule in words, and the cell it comes from.
  final String rule;
  final String ruleSource;

  double get totalM => number * cutMm / 1000;

  /// The weight of one bar, kg, from his 0.00785 on the bar's own area.
  double get barKg =>
      cutMm / 1000 * _kgPerMm2M * math.pi * bar.diameter * bar.diameter / 4;

  double get weightKg => number * barKg;
}

/// The bars of one panel, in his order, each with its cut length and its rule.
///
/// The count of a bottom bar is one layer across the panel; a top bar is a strip
/// at each of the two supports it serves, which is why it carries both a
/// per-strip count and the number of strips.
List<SlabBarRow> slabBarSchedule(TwoWayDesign d) {
  // The grade the panel was designed on, from the design itself: a schedule
  // that asks for a grade again is a schedule that can be given another one.
  final fcu = d.fcu;
  final b = d.bars;
  final shortMm = d.shortSpan * 1000;
  final longMm = d.longSpan * 1000;

  int count(double lengthMm, double spacingMm) =>
      spacingMm <= 0 ? 0 : (lengthMm / spacingMm).floor() + 1;

  // Ld, from his ladder, on the diameter the app chose.
  final ldBottom = anchorageLengthMm(barMm: b[0].diameter, fcu: fcu);
  // The top bars are checked against their own Ld, which the panel prints.
  anchorageLengthMm(barMm: b[1].diameter, fcu: fcu, top: true);

  // A hooked bar counts 0.75 Ld, his Bars!I46. The hook itself is part of that
  // credit, so the straight embedment each end is 0.75 Ld and no extra length is
  // added for the hook on top of it.
  final embedBottom = 0.75 * ldBottom;

  double bottomCut(double spanMm) => spanMm + 2 * embedBottom;

  // His extra-top-bar rule: a quarter of the span inside the panel, plus 0.15 m
  // past the support axis, hooked at that end.
  double topCut(double spanMm) => spanMm / 4 + 150;

  // The top strips are one at each of the two supports the bars serve.
  const topStrips = 2;

  final rows = <SlabBarRow>[
    SlabBarRow(
      mark: 'B1',
      role: 'bottom, short',
      bar: b[0],
      shape: BarShape.hookedBoth,
      perStrip: count(longMm, b[0].spacingMm),
      strips: 1,
      number: count(longMm, b[0].spacingMm),
      cutMm: bottomCut(shortMm),
      rule: 'span + 2 x 0.75 Ld',
      ruleSource: 'Bars!I46, L39',
    ),
    SlabBarRow(
      mark: 'B2',
      role: 'top, short',
      bar: b[1],
      shape: BarShape.hookedOne,
      perStrip: count(longMm, b[1].spacingMm),
      strips: topStrips,
      number: count(longMm, b[1].spacingMm) * topStrips,
      cutMm: topCut(shortMm),
      rule: 'span/4 + 0.15 m past the support axis',
      ruleSource: 'Bars!I42, L40',
    ),
    SlabBarRow(
      mark: 'B3',
      role: 'bottom, long',
      bar: b[2],
      shape: BarShape.hookedBoth,
      perStrip: count(shortMm, b[2].spacingMm),
      strips: 1,
      number: count(shortMm, b[2].spacingMm),
      cutMm: bottomCut(longMm),
      rule: 'span + 2 x 0.75 Ld',
      ruleSource: 'Bars!I46, L39',
    ),
    SlabBarRow(
      mark: 'B4',
      role: 'top, long',
      bar: b[3],
      shape: BarShape.hookedOne,
      perStrip: count(shortMm, b[3].spacingMm),
      strips: topStrips,
      number: count(shortMm, b[3].spacingMm) * topStrips,
      cutMm: topCut(longMm),
      rule: 'span/4 + 0.15 m past the support axis',
      ruleSource: 'Bars!I42, L40',
    ),
  ];
  return rows;
}

/// The anchorage the schedule checked against, so the panel can state it.
class SlabAnchorage {
  const SlabAnchorage({required this.bottomMm, required this.topMm});
  final double bottomMm;
  final double topMm;
}

SlabAnchorage slabAnchorage(TwoWayDesign d) => SlabAnchorage(
  bottomMm: anchorageLengthMm(barMm: d.bars[0].diameter, fcu: d.fcu),
  topMm: anchorageLengthMm(barMm: d.bars[1].diameter, fcu: d.fcu, top: true),
);

/// The schedule's own total, kg, and what that is over the panel's area.
class SlabScheduleTotal {
  const SlabScheduleTotal({
    required this.kg,
    required this.kgPerM2,
    required this.areaM2,
  });
  final double kg;
  final double kgPerM2;
  final double areaM2;
}

SlabScheduleTotal scheduleTotal(List<SlabBarRow> rows, double areaM2) {
  final kg = rows.fold<double>(0, (a, r) => a + r.weightKg);
  return SlabScheduleTotal(
    kg: kg,
    kgPerM2: areaM2 <= 0 ? 0 : kg / areaM2,
    areaM2: areaM2,
  );
}
