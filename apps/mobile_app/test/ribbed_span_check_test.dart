import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

// 6-2-1-1-1 p.6-3: the design span is the greater of the clear span plus the
// slab thickness and 1.05 times the clear span, capped at centre to centre.
// The clear span is the smaller of the two, so a moment taken on it is under
// the code's, and the panel is not designed on it any more.
void main() {
  RibbedPanelDesign panel({
    required double shortSpanM,
    double? ccSpanShortM,
    double? bearingMm,
  }) => ribbedPanelDesign(
    dimensions: const RibbedDimensions(
      kind: RibbedKind.ribbed,
      ribSpacingMm: 500,
      ribWidthMm: 120,
      toppingMm: 70,
      depthMm: 300,
    ),
    shortSpanM: shortSpanM,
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
    ccSpanShortM: ccSpanShortM,
    bearingMm: bearingMm,
  );

  test('the effective span is the greater of the two terms', () {
    final check = ribbedSpanCheck(clearSpanM: 5, ccSpanM: 5.4, depthMm: 300)!;
    // clear + t = 5300, 1.05 * clear = 5250, centre to centre = 5400.
    expect(check.effectiveSpanM, closeTo(5.3, 1e-9));
    expect(check.governedBy, 'clear span plus the slab thickness');
    expect(check.underConservative, isTrue);
    expect(check.underPercent, closeTo(12.36, 0.01));
    expect(check.caveat, contains('5300'));
    expect(check.caveat, contains('5000'));
    expect(check.caveat, contains('12.4%'));
  });

  test('centre to centre caps it, and a clear span over it is impossible', () {
    final capped = ribbedSpanCheck(clearSpanM: 5, ccSpanM: 5.2, depthMm: 300)!;
    expect(capped.effectiveSpanM, closeTo(5.2, 1e-9));
    expect(capped.governedBy, 'the centre-to-centre distance');
    final bad = ribbedSpanCheck(clearSpanM: 5.5, ccSpanM: 5.4, depthMm: 300)!;
    expect(bad.impossible, isTrue);
    expect(bad.caveat, contains('cannot be built'));
  });

  test('the column widths only check the centre-to-centre span', () {
    final agrees = ribbedSpanCheck(
      clearSpanM: 5,
      ccSpanM: 5.4,
      depthMm: 300,
      columnWidthsMm: const [400, 400],
    )!;
    expect(agrees.fromColumnWidthsMm, closeTo(5400, 1e-9));
    expect(agrees.inconsistent, isFalse);
    final disagrees = ribbedSpanCheck(
      clearSpanM: 5,
      ccSpanM: 5.6,
      depthMm: 300,
      columnWidthsMm: const [400, 400],
    )!;
    expect(disagrees.inconsistent, isTrue);
    expect(disagrees.caveat, contains('one of the two is wrong'));
  });

  test('the design is taken on the effective span, not the clear one', () {
    final clearOnly = panel(shortSpanM: 5);
    final withCc = panel(shortSpanM: 5, ccSpanShortM: 5.4);
    expect(clearOnly.spanCheck, isNull);
    expect(withCc.spanCheck, isNotNull);
    final ratio =
        withCc.moments!.mShortKNmPerM / clearOnly.moments!.mShortKNmPerM;
    // ignore: avoid_print
    print(
      'SPAN clear=${clearOnly.moments!.mShortKNmPerM.toStringAsFixed(1)} '
      'effective=${withCc.moments!.mShortKNmPerM.toStringAsFixed(1)} '
      'ratio=${ratio.toStringAsFixed(4)} '
      'steelClear=${clearOnly.rib!.asRequiredMm2.toStringAsFixed(0)} '
      'steelEffective=${withCc.rib!.asRequiredMm2.toStringAsFixed(0)}',
    );
    // Not (1.06)^2: the ratio r = long / short moves with the span,
    // so the coefficient itself changes. The span term alone is +12.4%.
    expect(ratio, greaterThan(1.04));
    expect(ratio, lessThan(1.06 * 1.06));
    expect(
      withCc.rib!.asRequiredMm2,
      greaterThan(clearOnly.rib!.asRequiredMm2),
    );
  });

  test('a bearing under 200 mm refuses the panel and names the clause', () {
    final refused = panel(shortSpanM: 5, bearingMm: 150);
    expect(refused.refusalReason, contains('200'));
    expect(refused.refusalReason, contains('6-2-2-4'));
    final ok = panel(shortSpanM: 5, bearingMm: 250);
    expect(ok.refusalReason, isEmpty);
  });
}
