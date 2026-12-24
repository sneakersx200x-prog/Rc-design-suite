import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/slab_thickness_path.dart';

// A 5.0 by 5.9 m panel, fy 400, beta_p 0.5, one end continuous: inside every
// condition of Eq 4-82. It is 5.9 m and not 6.0 because the clause says «بحور
// أقل من ٦ متر» - less than six - so a panel exactly 6.00 m long is outside it
// and falls to the span/depth route.
SlabThickness _panel({
  double shortMm = 5000,
  double longMm = 5900,
  double live = 2.0,
  bool ordinaryUse = true,
  bool finishesTolerate = true,
}) => slabThickness(
  shortMm: shortMm,
  longMm: longMm,
  liveKnm2: live,
  fy: 400,
  betaP: 0.5,
  shortContinuity: 1,
  ordinaryUse: ordinaryUse,
  finishesTolerate: finishesTolerate,
);

void main() {
  test('a panel inside every condition takes Eq 4-82', () {
    final t = _panel();
    expect(t.route, SlabThicknessRoute.codeEquation);
    expect(t.requiredMm, closeTo(133.54, 0.6));
    expect(t.failedCondition, isNull);
    // The number the row prints is the one the code carries: 4-3-1-5-2 is not
    // in the print (recorded in /workspace/citation-verification.md), and the
    // row named it until the register was read.
    expect(t.rowText(), contains('4-3-1-3-2'));
    expect(t.rowText(), contains('4-66'));
  });

  test('a span over 6 m falls back to the span/depth ratio and says why', () {
    final t = _panel(longMm: 7000);
    expect(t.route, SlabThicknessRoute.spanDepth);
    // The ratio is on the short span (cl. 6-2-1-3-2, pp. 6-7 and 6-8): 5000/40
    // = 125 mm. Eq 4-82's value is carried beside it as the skip-deflection
    // permission, which this panel does not have, so it does not govern.
    expect(t.requiredMm, closeTo(125, 0.5));
    expect(t.skipDeflectionAvailable, isFalse);
    expect(t.floorGoverns, isFalse);
    expect(t.failedCondition, contains('6 m'));
    expect(t.rowText(), contains('6-2-1-3-2'));
    expect(t.rowText(), contains('did not hold'));
  });

  test('a live load over 5 kN/m2 falls back, naming the live load', () {
    final t = _panel(live: 7.5);
    expect(t.route, SlabThicknessRoute.spanDepth);
    expect(t.failedCondition, contains('live load'));
    expect(t.rowText(), contains('7.5'));
  });

  test('a declared heavy or deflection-sensitive use falls back', () {
    expect(_panel(ordinaryUse: false).route, SlabThicknessRoute.spanDepth);
    expect(_panel(finishesTolerate: false).route, SlabThicknessRoute.spanDepth);
  });

  test('the fallback ratio follows the support condition', () {
    double at(int continuity) => slabThickness(
      shortMm: 7000,
      longMm: 7000,
      liveKnm2: 2,
      fy: 400,
      betaP: 0.5,
      shortContinuity: continuity,
      ordinaryUse: true,
      finishesTolerate: true,
    ).requiredMm;
    expect(at(0), closeTo(7000 / 35, 0.01));
    expect(at(1), closeTo(7000 / 40, 0.01));
    // 7000/45 = 155.6 mm, the ratio alone: Eq 4-82 is not a floor under it.
    expect(at(2), closeTo(7000 / 45, 0.05));
  });

  test('the fallback never comes out under the equation for the short span', () {
    // Both ends continuous, so the ratio is the thinnest one, 6000/45 = 133.3,
    // which is under the 134.529 the equation gives this panel's short span.
    final t = slabThickness(
      shortMm: 5000,
      longMm: 6000,
      liveKnm2: 2,
      fy: 400,
      betaP: 0.5,
      shortContinuity: 2,
      ordinaryUse: true,
      finishesTolerate: true,
    );
    expect(t.route, SlabThicknessRoute.spanDepth);
    // The ratio is the floor: 5000/45 = 111.1 mm. The equation's 134.69 is
    // carried beside it as the permission this panel does not have, so it does
    // not raise the thickness.
    expect(t.ratioMm, closeTo(5000 / 45, 0.01));
    expect(t.equationFloorMm, closeTo(134.694, 0.01));
    expect(t.requiredMm, closeTo(111.11, 0.05));
    expect(t.skipDeflectionAvailable, isFalse);
  });

  test('the thickness never goes under 100 mm on the code path', () {
    final t = _panel(shortMm: 1200, longMm: 1400);
    expect(t.route, SlabThicknessRoute.codeEquation);
    expect(t.requiredMm, 100);
  });

  test(
    'an unread stiffness condition makes a pass provisional, not silent',
    () {
      final t = _panel();
      expect(t.stiffnessChecked, isFalse);
      expect(t.provisional, isTrue);
      expect(t.rowText(), contains('6-2-1-2-1'));
      expect(t.rowText(), contains('unchecked'));
    },
  );

  test('the clause is in force only when all five conditions pass', () {
    // A 5.9 m panel inside every readable condition, with both declarations
    // made: the clause applies, and the fifth condition (thickness at least
    // 100 mm or Eq 4-82) passes on the equation route.
    final inside = _panel();
    expect(inside.clauseApplies, isTrue);
    expect(inside.conditionsMet.length, 5);
    expect(inside.conditionLines().first, startsWith('PASS'));

    // A 6.00 m panel: the page says «بحور أقل من ٦ متر», so it fails the first
    // condition, and the thickness is then judged on the ratio route.
    final outside = _panel(longMm: 6000);
    expect(outside.clauseApplies, isFalse);
    expect(outside.conditionLines().first, startsWith('FAIL'));
    expect(outside.conditionLines().first, contains('6.00 m'));

    // A declared load that is not ordinary fails the second condition even
    // though every other one holds.
    expect(_panel(ordinaryUse: false).clauseApplies, isFalse);
    expect(_panel(live: 7.5).clauseApplies, isFalse);
    expect(_panel(finishesTolerate: false).clauseApplies, isFalse);

    // Every condition is printed, not only the first failure.
    expect(outside.conditionLines().length, 5);
  });

  test('a one-way slab is floored at L/30, L/35, L/40 and 80 mm', () {
    // cl. 6-2-1-2-2, p. 6-4. A different clause from the two-way ratios, with L
    // the effective span and no 100 mm anywhere in it.
    expect(
      oneWayMinThicknessMm(spanMm: 4000, continuity: 0),
      closeTo(4000 / 30, 1e-9),
    );
    expect(
      oneWayMinThicknessMm(spanMm: 4000, continuity: 1),
      closeTo(4000 / 35, 1e-9),
    );
    expect(
      oneWayMinThicknessMm(spanMm: 4000, continuity: 2),
      closeTo(4000 / 40, 1e-9),
    );
    // A short span is held at the absolute minimum, not at the ratio.
    expect(
      oneWayMinThicknessMm(spanMm: 2000, continuity: 2),
      closeTo(80, 1e-9),
    );
    // Dynamic or moving loads take the 120 mm minimum.
    expect(
      oneWayMinThicknessMm(spanMm: 2000, continuity: 2, dynamicLoads: true),
      closeTo(120, 1e-9),
    );
  });
}
