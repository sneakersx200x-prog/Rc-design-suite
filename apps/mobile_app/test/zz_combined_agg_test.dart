import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/combined_footing_project.dart';

// The combined footing now carries the clear-spacing check the pile cap had.
//
// It used to print "1.5 x the 20 mm aggregate" on a page whose engine held no
// aggregate and made no such check. The sentence is back because the check is
// back, and the check is the project's number.

void main() {
  setUp(CombinedFootingProject.resetShared);

  CombinedFootingInput base({double? agg}) => CombinedFootingInput(
    qAllKnm2: 200,
    fcu: 30,
    fy: 400,
    maxAggregateMm: agg,
  );

  test('no aggregate: the footing is designed, the spacing check says REVIEW', () {
    // The design does not need the aggregate; the clear-spacing verdict does.
    // Refusing the whole footing would stop a project that has entered its soil
    // and grades, and a check that cannot be made is REVIEW, not a refusal.
    final d = CombinedFootingDesign.tryFrom(base());
    expect(d, isNotNull);
    expect(d!.clearSpacingFloorMm, isNull);
    expect(d.clearSpacingOk, isNull);
  });

  test('a 20 mm aggregate: the floor is 1.5 x 20 and the verdict is real', () {
    final d = CombinedFootingDesign.tryFrom(base(agg: 20))!;
    expect(d.clearSpacingFloorMm, closeTo(30, 1e-9));
    expect(d.clearSpacingOk, d.clearSpacingTopMm >= 30);
  });

  test('a 40 mm aggregate raises the floor above a 30 mm one', () {
    final small = CombinedFootingDesign.tryFrom(base(agg: 20))!;
    final large = CombinedFootingDesign.tryFrom(base(agg: 40))!;
    expect(large.clearSpacingFloorMm! > small.clearSpacingFloorMm!, isTrue);
  });
}
