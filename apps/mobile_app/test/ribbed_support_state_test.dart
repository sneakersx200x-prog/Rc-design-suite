import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

// The support state is entered, never assumed. A panel whose support is not
// entered has no support moment at all, and null is not zero: a zero hogging
// moment would design a top steel of nothing and look like a pass.
void main() {
  RibbedPanelDesign panel(RibbedSupportState? support) => ribbedPanelDesign(
    dimensions: const RibbedDimensions(
      kind: RibbedKind.ribbed,
      ribSpacingMm: 500,
      ribWidthMm: 120,
      toppingMm: 70,
      depthMm: 300,
    ),
    shortSpanM: 5,
    longSpanM: 7,
    wuKnm2: 12.85,
    liveLoadKnm2: 3,
    flangeComplete: true,
    toppingMm: 70,
    coverMm: 25,
    barMm: 12,
    fcu: 30,
    fy: 400,
    oneWay: false,
    support: support,
  );

  test('no support state means no support moment, not a zero one', () {
    final d = panel(null);
    expect(d.support, isNull);
    expect(d.topSteel, isNull);
    expect(d.hoggingKNmPerM, isNull);
    expect(d.refused, isFalse); // the sagging side still designs
  });

  test(
    'a continuous panel takes Eq 6-2 and a simply supported one nothing',
    () {
      final continuous = panel(RibbedSupportState.continuous);
      expect(continuous.support, RibbedSupportState.continuous);
      expect(continuous.hoggingKNmPerM, isNotNull);
      expect(continuous.topSteel, isNotNull);
      expect(continuous.topSteel!.asRequiredMm2, greaterThan(0));
      final sagging = continuous.moments!.mShortKNmPerM;
      expect(continuous.hoggingKNmPerM! / sagging, closeTo(0.5, 0.02));

      final simply = panel(RibbedSupportState.simplySupported);
      expect(simply.support, RibbedSupportState.simplySupported);
      expect(simply.hoggingKNmPerM, isNull);
      expect(simply.topSteel, isNull);
    },
  );

  test('an end span takes Eq 6-3, which is lighter than a continuous one', () {
    final end = panel(RibbedSupportState.endSpan);
    final continuous = panel(RibbedSupportState.continuous);
    expect(end.hoggingKNmPerM, isNotNull);
    expect(end.hoggingKNmPerM!, lessThan(continuous.hoggingKNmPerM!));
    // ignore: avoid_print
    print(
      'SUPPORT continuous=${continuous.hoggingKNmPerM!.toStringAsFixed(1)} '
      'end=${end.hoggingKNmPerM!.toStringAsFixed(1)} '
      'topSteel=${continuous.topSteel!.asRequiredMm2.toStringAsFixed(0)}',
    );
  });
}
