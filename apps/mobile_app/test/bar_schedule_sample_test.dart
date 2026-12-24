// The sample elements are not this building's, and the page must not read as if
// they were.
//
// The pile cap and the combined footing are the app's sample and default
// inputs. In one list with the building's own footings, their 1,361 kg sits in
// the same column as the steel that will be bought, and a contractor pricing
// that page prices a cap that is not in the building. So the set keeps them
// apart: the building's list, its figure, and then a block under a line that
// says what they are.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules_screen.dart';

import 'schedule_materials_fixture.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);

  // The cap and the combined footing used to sit in the sample block, printing
  // a starter input's steel under a heading that said it was not counted. They
  // are refusals now: a cap the engineer has not set is not in the project, and
  // the row says so in the building list instead of printing steel that belongs
  // to nothing. The sample block is therefore empty, and this test says so
  // rather than being deleted - an empty list is the claim.
  test('nothing is printed from a starter input any more', () {
    final building = buildingElementsForTest();
    final sample = sampleElementsForTest();
    expect(sample, isEmpty, reason: 'no element is a sample input now');
    for (final b in building) {
      expect(
        b.gap,
        isNot(GapKind.sampleInput),
        reason: '${b.code} is a sample element and must not be in the list',
      );
    }
    // The refusal is the row's: the element carries no gap of its own, and the
    // row says why there is nothing to count.
    final cap = building.firstWhere((e) => e.kind == 'Pile cap');
    expect(cap.rows.single.gap, GapKind.notBuiltYet);
    expect(cap.rows.single.counted, isFalse);
    expect(cap.rows.single.cannotCount, contains('no pile cap in the project'));
    final combined = building.firstWhere((e) => e.kind == 'Combined footing');
    expect(combined.rows.single.gap, GapKind.notBuiltYet);
    expect(combined.rows.single.counted, isFalse);
    for (final b in building) {
      expect(
        b.gap,
        isNot(GapKind.sampleInput),
        reason: '${b.code} is a sample element and must not be in the list',
      );
    }
  });

  test(
    'the steel figure excludes the sample, and says how many it leaves out',
    () {
      final sample = sampleElementsForTest();
      final building = buildingElementsForTest();
      final buildingKg = building.fold<double>(0, (a, s) => a + s.totalKg);
      expect(setTotalKgForTest(), closeTo(buildingKg, 1e-6));
      // Nothing is left out any more: the sample block is empty, so the figure
      // on the page is every element the page prints.
      expect(setSampleKgForTest(), 0);
      // Every element on the page is in exactly one of the two lists.
      expect(building.length + sample.length, scheduleElementsForTest().length);
    },
  );

  test('the strip adds up: the four states are the building list', () {
    final building = buildingElementsForTest();
    final counted = building.where((e) => e.rows.any((r) => r.counted)).length;
    final noBarCall = building
        .where((e) => e.gap == null && !e.rows.any((r) => r.counted))
        .length;
    final notBuilt = building.where((e) => e.gap == GapKind.notBuiltYet).length;
    final notInEither = building
        .where((e) => e.gap == GapKind.notInEither)
        .length;
    expect(
      counted + noBarCall + notBuilt + notInEither,
      building.length,
      reason:
          'the strip must partition the list, not mix element and row counts',
    );
  });
}
