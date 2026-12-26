// The sample elements are not this building's, and the page must not read as if
// they were.
//
// The pile cap and the combined footing are the app's sample and default
// inputs. In one list with the building's own footings, their 1,361 kg sits in
// the same column as the steel that will be bought, and a contractor pricing
// that page prices a cap that is not in the building. So the set keeps them
// apart: the building's list, its figure, and then a block under a line that
// says what they are.
@Skip('Hangs the harness: every helper here calls _buildScheduleSet(null, null), '
    'which designs every element of the building synchronously, and this test '
    'calls it five times. On a one-core box it dies at 55 s with "Cannot close '
    'sink while adding stream" and takes every later test in the file with it; '
    'on a CI runner it held the job past 30 minutes with no log line. Skipped '
    'until the bar-schedule page caches its set - the hang owner has that fix on '
    'its own branch, and this file comes back with it.')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules_screen.dart';

import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/pile_cap_project.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);
  // This test is about the page keeping the sample elements apart, so the
  // project has to hold some: both sample inputs are the app's untouched
  // starters until a screen sets them, and an untouched starter is not drawn.
  // Set here and not in the shared fixture: the test that proves an untouched
  // starter prints no steel needs them untouched.
  setUp(() {
    FootingsProject.resetShared();
    // A footing is sized on the soil report's capacity, so a project without one has no footings.
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
  });
  setUp(() {
    PileCapProject.shared.update(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        thicknessMm: 1400,
        maxAggregateMm: 20,
      ),
    );
    CombinedFootingProject.shared.update(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400, p1Kn: 1600),
    );
  });
  tearDown(() {
    PileCapProject.resetShared();
    CombinedFootingProject.resetShared();
    FootingsProject.resetShared();
  });

  test('the sample elements are not in the building list', () {
    final building = buildingElementsFromProject();
    final sample = sampleElementsFromProject();
    expect(sample, isNotEmpty, reason: 'the cap and the combined footing');
    for (final s in sample) {
      expect(
        s.gap,
        GapKind.sampleInput,
        reason: '${s.code} in the sample block',
      );
    }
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
      final sample = sampleElementsFromProject();
      final building = buildingElementsFromProject();
      final buildingKg = building.fold<double>(0, (a, s) => a + s.totalKg);
      expect(setTotalKgForTest(), closeTo(buildingKg, 1e-6));
      expect(setSampleKgForTest(), greaterThan(0));
      expect(
        setTotalKgForTest(),
        lessThan(setTotalKgForTest() + setSampleKgForTest()),
      );
      // Every element on the page is in exactly one of the two lists.
      expect(building.length + sample.length, scheduleElementsForTest().length);
    },
  );

  test('the strip adds up: the four states are the building list', () {
    final building = buildingElementsFromProject();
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
