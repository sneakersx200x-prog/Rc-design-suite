import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

// The five figures the ribbed and waffle checks compare against are the app's,
// not the clause's: the bodies of 6-2-2-1 and 6-2-3 have not been read. They
// are project inputs now, and these hold the two things that makes them worth
// having: the defaults move no design, and a project that changes one gets a
// different answer.
RibbedPanelDesign _panel({
  RibbedKind kind = RibbedKind.waffle,
  RibbedLimits? limits,
}) => ribbedPanelDesign(
  dimensions: RibbedDimensions(
    kind: kind,
    ribSpacingMm: 500,
    ribWidthMm: 120,
    toppingMm: 70,
    depthMm: 300,
    limits: limits ?? const RibbedLimits(),
  ),
  shortSpanM: 5,
  longSpanM: 7,
  wuKnm2: 12,
  liveLoadKnm2: 3,
  flangeComplete: true,
  toppingMm: 70,
  coverMm: 25,
  barMm: 12,
  fcu: 30,
  fy: 400,
  oneWay: false,
  bearingMm: 200,
);

void main() {
  test(
    'the defaults are the figures the engine used before they were inputs',
    () {
      const d = RibbedLimits();
      expect(d.spacingRibbedMm, 700);
      expect(d.spacingWaffleMm, 1500);
      expect(d.ribWidthFloorMm, 100);
      expect(d.toppingFloorMm, 50);
      expect(d.bearingMm, 200);
    },
  );

  test('a waffle at the defaults passes, and the same panel under a tighter project limit fails', () {
    final open = _panel();
    expect(open.limitFailures, isEmpty);

    final tight = _panel(limits: const RibbedLimits(spacingWaffleMm: 400));
    expect(
      tight.limitFailures,
      isNotEmpty,
      reason: 'a project limit of 400 mm on a 500 mm spacing did not fire',
    );
    expect(tight.limitFailures.first.required, contains('400'));
  });

  test('the ribbed and waffle limits are separate figures', () {
    // 500 mm is inside the waffle's 1500 and outside a ribbed limit of 400:
    // one number for both would make one of the two wrong.
    final ribbed = _panel(
      kind: RibbedKind.ribbed,
      limits: const RibbedLimits(spacingRibbedMm: 400),
    );
    final waffle = _panel(
      kind: RibbedKind.waffle,
      limits: const RibbedLimits(spacingRibbedMm: 400),
    );
    expect(ribbed.limitFailures, isNotEmpty);
    expect(waffle.limitFailures, isEmpty);
  });

  test('the bearing floor is the project own, and it refuses the panel', () {
    final d = ribbedPanelDesign(
      dimensions: const RibbedDimensions(
        kind: RibbedKind.waffle,
        ribSpacingMm: 500,
        ribWidthMm: 120,
        toppingMm: 70,
        depthMm: 300,
        limits: RibbedLimits(bearingMm: 300),
      ),
      shortSpanM: 5,
      longSpanM: 7,
      wuKnm2: 12,
      liveLoadKnm2: 3,
      flangeComplete: true,
      toppingMm: 70,
      coverMm: 25,
      barMm: 12,
      fcu: 30,
      fy: 400,
      oneWay: false,
      bearingMm: 250,
    );
    expect(d.refusalReason, contains('300'));
  });
}
