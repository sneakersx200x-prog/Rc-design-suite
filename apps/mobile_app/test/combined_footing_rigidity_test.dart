import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/combined_footing_engine.dart';

// 6-7-3, p.6-73: a combined footing is rigid when K_r >= 0.50 OR the adjacent
// spacing is under the span limit - the page says either condition.
//
// The engine had 0.050, a factor of ten the unsafe way, and required both. The
// two cases below are the ones that separate the old line from the clause: a
// stiff strip whose spacing is long is rigid by K_r alone, and a strip under the
// spacing limit is rigid by spacing alone even when K_r is small.
void main() {
  CombinedFootingDesign build({
    required double thicknessMm,
    required double spacingMm,
  }) => CombinedFootingDesign.tryFrom(
    CombinedFootingInput(
      qAllKnm2: 200,
      fcu: 30,
      fy: 400,
      thicknessMm: thicknessMm,
      spacingMm: spacingMm,
    ),
  )!;

  test(
    'a stiff strip is rigid by K_r alone, with no help from the spacing',
    () {
      final d = build(thicknessMm: 400, spacingMm: 6000);
      expect(
        d.relativeStiffnessKr,
        greaterThan(0.50),
        reason: 'K_r here is 0.80',
      );
      expect(d.adjacentSpacingMm, greaterThan(d.spanLimitMm));
      expect(
        d.rigid,
        isTrue,
        reason:
            'K_r = 0.80 is above the clause 0.50, and the page says either '
            'condition is enough. The old line required both and called this '
            'flexible',
      );
    },
  );

  test('the threshold is 0.50 and a strip under it is not rigid on K_r', () {
    final d = build(thicknessMm: 300, spacingMm: 6000);
    expect(d.relativeStiffnessKr, lessThan(0.50), reason: 'K_r here is 0.34');
    expect(
      d.relativeStiffnessKr,
      greaterThan(0.050),
      reason: 'and above 0.050',
    );
    expect(
      d.rigid,
      isFalse,
      reason:
          'K_r = 0.34 is under the clause 0.50 and the spacing is long, so this '
          'strip is flexible - the old 0.050 would have called it stiff',
    );
  });

  test('a strip under the spacing limit is rigid whatever K_r is', () {
    final d = build(thicknessMm: 300, spacingMm: 1);
    expect(d.relativeStiffnessKr, lessThan(0.50));
    expect(
      d.rigid,
      isTrue,
      reason: 'the spacing is under the span limit, which is enough on its own',
    );
  });
}
