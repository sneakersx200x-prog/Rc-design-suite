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
    expect(t.rowText(), contains('4-3-1-3-2'));
    expect(t.rowText(), contains('4-66'));
  });

  test('a span over 6 m falls back to the span/depth ratio and says why', () {
    final t = _panel(longMm: 7000);
    expect(t.route, SlabThicknessRoute.spanDepth);
    // The ratio is on the short span (cl. 6-2-1-3-2, pp. 6-7 and 6-8), and the
    // design takes
    // the larger of it and Eq 4-82: 5000/40 = 125 mm against 145.3 mm from the
    // equation, so the equation governs and the case is recorded.
    expect(t.requiredMm, closeTo(145.3, 0.5));
    expect(t.floorGoverns, isTrue);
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
    // 7000/45 = 155.6 mm is under the 171.1 mm Eq 4-82 gives this short span,
    // so the equation value governs and the case is recorded rather than the
    // thinner ratio being taken.
    expect(at(2), closeTo(171.11, 0.05));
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
    expect(t.floorGoverns, isTrue);
    // The ratio is on the short span now: 5000/45 = 111.1 mm, under the
    // 134.69 the equation gives, so the equation governs.
    expect(t.ratioMm, closeTo(5000 / 45, 0.01));
    expect(t.equationFloorMm, closeTo(134.694, 0.01));
    expect(t.requiredMm, closeTo(134.694, 0.01));
    expect(t.rowText(), contains('governs'));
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
}
