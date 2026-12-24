// A simply supported one-way slab takes L/30, and the floor under it is 80 mm.
//
// cl. 6-2-1-2-1, printed p.6-4, read on the scan at 500 dpi: "t_min = L/30 for a
// simply supported slab, L/35 continuous one side, L/40 continuous both sides,
// where L is the effective span of the one-way slab", and item 3: not less than
// 80 mm cast in place under static loads, 120 mm under dynamic or moving loads.
//
// This test exists because the app sized a simply supported one-way slab at
// L/35 for a round - 30/35 = 0.857, a slab 14.29 % thinner than the clause
// allows - and no test named the number. The bug was in the selector between
// the two-way list [35, 40, 45] and the one-way list [30, 35, 40], not in the
// equation: every panel got the two-way list. So this test walks the engine's
// own panelThickness, not only the helper, because that is where the list was
// chosen.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/layout_engine.dart';
import 'package:astruct/slab_thickness_path.dart';

void main() {
  test('simply_supported_slab_takes_thirty', () {
    // 4000 mm effective span, simply supported: 4000/30 = 133.3 mm.
    final simply = oneWayMinThicknessMm(spanMm: 4000, continuity: 0);
    expect(
      kOneWaySpanDepthDivisor[0],
      30,
      reason: 'a simply supported slab takes L/30, not L/35',
    );
    expect(simply, closeTo(4000 / 30, 1e-9));
    expect(simply, greaterThanOrEqualTo(kMinThicknessStaticMm));
    expect(simply, greaterThan(4000 / 35));

    // Continuous one end: L/35 = 114.3. Continuous both ends: L/40 = 100.
    expect(
      oneWayMinThicknessMm(spanMm: 4000, continuity: 1),
      closeTo(4000 / 35, 1e-9),
    );
    expect(
      oneWayMinThicknessMm(spanMm: 4000, continuity: 2),
      closeTo(4000 / 40, 1e-9),
    );

    // The floor, not the ratio, governs a short span: 2000/30 = 66.7 -> 80.
    expect(
      oneWayMinThicknessMm(spanMm: 2000, continuity: 0),
      kMinThicknessStaticMm,
    );
    expect(
      oneWayMinThicknessMm(spanMm: 2000, continuity: 0, dynamicLoads: true),
      kMinThicknessDynamicMm,
    );
  });

  test('the engine chooses the one-way list for a one-way panel', () {
    // 4.00 by 8.00 m is L/S = 2.0, a one-way panel, simply supported.
    final simply = panelThickness(
      shortSpanM: 4.0,
      longSpanM: 8.0,
      fyMpa: 400,
      shortContinuity: 0,
      longContinuity: 0,
    );
    expect(
      simply.ratioMm,
      closeTo(4000 / 30, 1e-9),
      reason:
          'a simply supported one-way panel is L/30; 4000/35 = 114.3 is the '
          '14.29 % shortfall this test was written for',
    );
    expect(simply.requiredMm, greaterThanOrEqualTo(4000 / 30 - 1e-9));

    // Continuous both ends: L/40 = 100.
    final both = panelThickness(
      shortSpanM: 4.0,
      longSpanM: 8.0,
      fyMpa: 400,
      shortContinuity: 2,
      longContinuity: 2,
    );
    expect(both.ratioMm, closeTo(4000 / 40, 1e-9));

    // And a two-way panel keeps its own a/35 to a/45 list.
    final twoWay = panelThickness(
      shortSpanM: 5.0,
      longSpanM: 6.0,
      fyMpa: 400,
      shortContinuity: 0,
      longContinuity: 0,
    );
    expect(twoWay.ratioMm, closeTo(5000 / 35, 1e-9));
  });
}
