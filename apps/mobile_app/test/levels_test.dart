import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/levels.dart';
import 'package:astruct/levels_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'app_frame.dart';

// His survey, at his sheet's numbers, stated by the test: the app no longer
// opens on them, so a test that wants a building with levels enters them.
const hisSurvey = LevelsInput(
  benchmarkLevelM: 12.500,
  backsightM: 1.420,
  points: [
    SurveyPoint(
      label: 'Natural ground',
      readingM: 2.315,
      role: SurveyRole.naturalGround,
    ),
    SurveyPoint(
      label: 'Ground floor slab',
      readingM: 1.905,
      role: SurveyRole.groundFloor,
    ),
  ],
  foundingDepthM: 1.500,
  groundSlopeX: 0.0,
  groundSlopeY: 0.0,
);

// The arithmetic is worked by hand on the defaults, not read back from the
// engine: a test that asks the code what the code does proves nothing. The
// numbers below are the ones on the screen.
void main() {
  _closureTests();
  Levels defaults({LevelsInput? input}) => Levels(
    input: input ?? hisSurvey,
    floors: 5,
    heightsM: const [3.1, 3.1, 3.1, 3.1, 3.1],
    slabThicknessM: 0.14,
    footingThicknessM: 0.60,
  );

  test('instrument height is the benchmark plus the backsight', () {
    // 12.500 + 1.420 = 13.920
    expect(defaults().instrumentHeightM, closeTo(13.920, 1e-9));
  });

  test('a point level is the instrument height less the reading', () {
    final l = defaults();
    // 13.920 - 2.315 = 11.605 natural ground
    expect(l.naturalGroundM, closeTo(11.605, 1e-9));
    // 13.920 - 1.905 = 12.015 ground floor
    expect(l.groundFloorM, closeTo(12.015, 1e-9));
  });

  test('the footing hangs off the ground floor by the founding depth', () {
    final l = defaults();
    // 12.015 - 1.500 = 10.515
    expect(l.bottomOfFootingM, closeTo(10.515, 1e-9));
    // 10.515 + 0.600 = 11.115
    expect(l.topOfFootingM, closeTo(11.115, 1e-9));
    // 11.605 - 10.515 = 1.090 of dig
    expect(l.excavationDepthM, closeTo(1.090, 1e-9));
  });

  test('storeys are counted from the ground floor, not from zero', () {
    final l = defaults();
    // 12.015 + 3.1 = 15.115, soffit 15.115 - 0.14 = 14.975
    expect(l.storeyLevelM(1), closeTo(15.115, 1e-9));
    expect(l.soffitOfM(1), closeTo(14.975, 1e-9));
    // five storeys: 12.015 + 15.5 = 27.515
    expect(l.roofLevelM, closeTo(27.515, 1e-9));
  });

  test('moving the benchmark moves every level by the same amount', () {
    final before = defaults();
    final after = defaults(
      input: const LevelsInput(
        benchmarkLevelM: 13.000,
        backsightM: 1.420,
        points: [
          SurveyPoint(
            label: 'Natural ground',
            readingM: 2.315,
            role: SurveyRole.naturalGround,
          ),
          SurveyPoint(
            label: 'Ground floor slab',
            readingM: 1.905,
            role: SurveyRole.groundFloor,
          ),
        ],
        foundingDepthM: 1.500,
        groundSlopeX: 0.0,
        groundSlopeY: 0.0,
      ),
    );
    // The benchmark moved 0.5 m, so every level is 0.5 m higher and none of
    // the differences between them moves at all.
    expect(
      after.instrumentHeightM! - before.instrumentHeightM!,
      closeTo(0.5, 1e-9),
    );
    expect(after.naturalGroundM! - before.naturalGroundM!, closeTo(0.5, 1e-9));
    expect(after.groundFloorM! - before.groundFloorM!, closeTo(0.5, 1e-9));
    expect(
      after.bottomOfFootingM! - before.bottomOfFootingM!,
      closeTo(0.5, 1e-9),
    );
    expect(after.roofLevelM! - before.roofLevelM!, closeTo(0.5, 1e-9));
    expect(
      after.excavationDepthM! - before.excavationDepthM!,
      closeTo(0, 1e-9),
    );
  });

  test('a survey with no ground floor reading has no ground floor', () {
    final l = defaults(
      input: const LevelsInput(
        benchmarkLevelM: 12.500,
        backsightM: 1.420,
        foundingDepthM: 1.500,
        groundSlopeX: 0.0,
        groundSlopeY: 0.0,
        points: [
          SurveyPoint(
            label: 'Natural ground',
            readingM: 2.315,
            role: SurveyRole.naturalGround,
          ),
        ],
      ),
    );
    expect(l.groundFloorM, isNull);
    expect(l.bottomOfFootingM, isNull);
    expect(l.storeyLevelM(1), isNull);
    // Not a pass and not a failure: the check says what is missing.
    expect(l.checks.every((c) => c.ok != false), isTrue);
    expect(l.checks.any((c) => c.ok == null), isTrue);
  });

  test('a floor below the ground is a failure, not a rounding', () {
    final l = defaults(
      input: const LevelsInput(
        benchmarkLevelM: 12.500,
        backsightM: 1.420,
        foundingDepthM: 1.500,
        groundSlopeX: 0.0,
        groundSlopeY: 0.0,
        points: [
          SurveyPoint(
            label: 'Natural ground',
            readingM: 1.000, // level 12.920, above the floor at 12.015
            role: SurveyRole.naturalGround,
          ),
          SurveyPoint(
            label: 'Ground floor slab',
            readingM: 1.905,
            role: SurveyRole.groundFloor,
          ),
        ],
      ),
    );
    final check = l.checks.firstWhere(
      (c) => c.name == 'Ground floor above natural ground',
    );
    expect(check.ok, isFalse);
    expect(check.state, 'FAIL');
  });

  test('the schedule prints every level with how it was got', () {
    final rows = defaults().schedule();
    final names = [for (final r in rows) r.name];
    expect(names.first, 'Benchmark BM1');
    expect(names, contains('Instrument height'));
    expect(names, contains('Bottom of footing'));
    expect(names, contains('Top of footing'));
    expect(names, contains('Storey 5 top'));
    expect(names, contains('Storey 5 soffit'));
    // 2 survey + benchmark + HI + 2 footing + 5 storeys x 2
    expect(rows.length, 2 + 2 + 2 + 10);
    for (final r in rows) {
      expect(r.source, isNotEmpty);
    }
    expect(levelText(12.015), '+12.015');
    expect(levelText(-1.25), '-1.250');
  });

  test('the model supplies the heights, the survey the datum', () {
    final model = BuildingModel(
      floors: 3,
      storeyHeightM: 3.4,
      slabThicknessM: 0.16,
    );
    final l = Levels.of(model, input: hisSurvey);
    // 12.015 + 3 x 3.4 = 22.215
    expect(l.storeyLevelM(3), closeTo(22.215, 1e-9));
    // 22.215 - 0.16 = 22.055
    expect(l.soffitOfM(3), closeTo(22.055, 1e-9));
  });
  _missingReadingTests();
  _benchmarkEnteredTests();
}

// The closure check is a check, not a caption.
//
// It printed "roof - ground floor = the sum of the heights" with a fixed pass
// before: two numbers side by side and nothing comparing them. A survey that
// does not close is exactly the input error this screen exists to catch, so the
// check compares the two and can say no.
void _closureTests() {
  test('every storey sits its own height above the one below it', () {
    final levels = Levels(
      input: hisSurvey,
      floors: 4,
      heightsM: const [3.1, 2.9, 3.3, 3.0],
      slabThicknessM: 0.14,
      footingThicknessM: 0.714,
    );
    final ffl = levels.groundFloorM!;
    expect(levels.storeyLevelM(1)! - ffl, closeTo(3.1, 1e-9));
    for (var n = 1; n < 4; n++) {
      expect(
        levels.storeyLevelM(n + 1)! - levels.storeyLevelM(n)!,
        closeTo(levels.heightsM[n], 1e-9),
        reason: 'storey ${n + 1} is its own height above storey $n',
      );
    }
    // And the ends agree with the sum of the steps: the closure the check
    // prints.
    expect(
      levels.roofLevelM! - ffl,
      closeTo(levels.heightsM.fold(0.0, (a, b) => a + b), 1e-9),
    );
    final check = levels.checks.firstWhere(
      (c) => c.name == 'Storey heights add up to the roof',
    );
    expect(check.ok, isTrue);
    expect(check.detail, contains('against the sum of the heights'));
  });
}

// A missing reading is not a level. The chain rule holds here too: a point with
// no reading gives null, and every level that hangs off it gives null, with the
// reason in the source line the screen prints.
void _missingReadingTests() {
  test('a reading of zero is no reading, and the levels below it are null', () {
    final levels = Levels(
      input: const LevelsInput(
        benchmarkLabel: 'BM1',
        benchmarkLevelM: 12.5,
        backsightM: 1.42,
        points: [
          SurveyPoint(
            label: 'Natural ground',
            readingM: 0,
            role: SurveyRole.naturalGround,
          ),
          SurveyPoint(
            label: 'Ground floor slab',
            readingM: 0,
            role: SurveyRole.groundFloor,
          ),
        ],
        foundingDepthM: 1.5,
      ),
      floors: 3,
      heightsM: const [3.1, 3.1, 3.1],
      slabThicknessM: 0.14,
      footingThicknessM: 0.714,
    );
    // The instrument is still known: the benchmark and the backsight are both
    // entered, and nothing else depends on the staff.
    expect(levels.instrumentHeightM, closeTo(13.92, 1e-9));
    expect(levels.naturalGroundM, isNull);
    expect(levels.groundFloorM, isNull);
    expect(levels.bottomOfFootingM, isNull);
    expect(levels.topOfFootingM, isNull);
    expect(levels.storeyLevelM(1), isNull);
    expect(levels.roofLevelM, isNull);
    expect(levels.excavationDepthM, isNull);
    expect(levels.columnLengthAt(0, 0), isNull);

    final byName = {for (final e in levels.schedule()) e.name: e};
    expect(byName['Natural ground']!.levelM, isNull);
    expect(byName['Natural ground']!.source, contains('no reading'));
    expect(byName['Bottom of footing']!.levelM, isNull);
    expect(byName['Bottom of footing']!.source, contains('no ground floor'));
    expect(byName['Storey 1 top']!.levelM, isNull);
    expect(byName['Storey 1 top']!.source, contains('no datum'));
  });

  test('one reading missing does not take the other with it', () {
    final levels = Levels(
      input: const LevelsInput(
        benchmarkLevelM: 12.5,
        backsightM: 1.42,
        points: [
          SurveyPoint(
            label: 'Natural ground',
            readingM: 2.315,
            role: SurveyRole.naturalGround,
          ),
          SurveyPoint(
            label: 'Ground floor slab',
            readingM: 0,
            role: SurveyRole.groundFloor,
          ),
        ],
      ),
      floors: 2,
      heightsM: const [3.1, 3.1],
      slabThicknessM: 0.14,
      footingThicknessM: 0.714,
    );
    expect(levels.naturalGroundM, closeTo(11.605, 1e-9));
    expect(levels.groundFloorM, isNull);
    expect(levels.bottomOfFootingM, isNull);
    // The dig depth needs both ends, so it is null as well.
    expect(levels.excavationDepthM, isNull);
  });
}

// A datum the app opened on is not a datum he set.
void _benchmarkEnteredTests() {
  test('no benchmark entered: no instrument height and no levels', () {
    final levels = Levels(
      input: const LevelsInput(backsightM: 1.420),
      floors: 2,
      heightsM: const [3.1, 3.1],
      slabThicknessM: 0.14,
      footingThicknessM: 0.714,
    );
    expect(levels.instrumentHeightM, isNull);
    expect(levels.naturalGroundM, isNull);
    expect(levels.groundFloorM, isNull);
    expect(levels.storeyLevelM(1), isNull);
    final byName = {for (final e in levels.schedule()) e.name: e};
    expect(byName['Benchmark BM1']!.levelM, isNull);
    expect(byName['Benchmark BM1']!.source, contains('not entered'));
    expect(byName['Instrument height']!.levelM, isNull);
    expect(byName['Instrument height']!.source, contains('no benchmark'));
  });

  test('the app writes the level he types and then the schedule runs', () {
    AppState.instance.startProjectIfNone('benchmark test');
    // A new project has not written the mark's level, so the schedule is null.
    expect(AppState.instance.levels.instrumentHeightM, isNull);
    AppState.instance.touch('levels', 'bmLevel', 12.5);
    // The mark has a level now, but the instrument still has none: the
    // backsight is a reading he takes, and the app does not take it for him.
    expect(AppState.instance.levels.instrumentHeightM, isNull);
    AppState.instance.touch('levels', 'backsight', 1.420);
    final levels = AppState.instance.levels;
    expect(levels.instrumentHeightM, isNotNull);
    expect(levels.instrumentHeightM, closeTo(13.92, 1e-9));
  });

  testWidgets('the site is flat in one tap, and the screen keeps saying so', (
    tester,
  ) async {
    AppState.instance.startProjectIfNone('flat site test');
    for (final k in [
      'bmLevel',
      'backsight',
      'nglReading',
      'fflReading',
      'foundingDepth',
      'slopeX',
      'slopeY',
    ]) {
      AppState.instance.clearInput('levels', k);
    }
    // Everything entered except the fall of the ground.
    enterSurvey(slopeX: 0, slopeY: 0);
    AppState.instance.clearInput('levels', 'slopeX');
    AppState.instance.clearInput('levels', 'slopeY');
    // The one reading is at one point: away from it the ground is unknown.
    expect(AppState.instance.levels.naturalGroundAt(15, 0), isNull);

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const LevelsScreen()));
    await tester.pumpAndSettle();

    final offer = find.textContaining('tap to say so');
    await tester.scrollUntilVisible(
      offer,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    // The project holds no fall yet, so the block is the offer, not the record.
    expect(find.text('The site is flat'), findsNothing);

    await tester.tap(offer);
    await tester.pumpAndSettle();

    // He said flat, and what he said is what the project holds.
    expect(AppState.instance.levelsInput.groundSlopeX, 0.0);
    expect(AppState.instance.levelsInput.groundSlopeY, 0.0);
    expect(
      AppState.instance.levels.naturalGroundAt(15, 0),
      closeTo(AppState.instance.levels.naturalGroundM!, 1e-9),
    );
    // And the screen says the flat site is his decision, not the app's.
    expect(find.text('The site is flat'), findsOneWidget);
    expect(find.textContaining('because he said so'), findsOneWidget);
    // The write is scheduled, not immediate: let it land before the test ends.
    await tester.pump(const Duration(seconds: 1));
  });

  test('every survey box is empty until he fills it, and a box he empties '
      'takes its level away', () {
    AppState.instance.startProjectIfNone('empty boxes test');
    // The project is shared by every test in this file, so the survey is taken
    // back out first: this test is about a project with nothing entered.
    for (final k in [
      'bmLevel',
      'backsight',
      'nglReading',
      'fflReading',
      'foundingDepth',
      'slopeX',
      'slopeY',
    ]) {
      AppState.instance.clearInput('levels', k);
    }
    final i = AppState.instance.levelsInput;
    expect(i.benchmarkLevelM, isNull);
    expect(i.backsightM, isNull);
    expect(i.points.every((p) => p.readingM == null), isTrue);
    expect(i.foundingDepthM, isNull);
    expect(i.groundSlopeX, isNull);
    expect(i.groundSlopeY, isNull);
    // The ground at a point away from the reading needs the fall of the site.
    expect(AppState.instance.levels.naturalGroundAt(15, 0), isNull);

    enterSurvey();
    // The column's length is measured from the top of the footing, so the
    // footing has to exist: an allowable bearing pressure from the soil report
    // is what gives it a thickness.
    enterFootingInputs();
    expect(AppState.instance.levels.columnLengthAt(0, 0), isNotNull);

    // Emptying one field puts that input back to unknown, and the number that
    // hangs off it goes with it.
    AppState.instance.clearInput('levels', 'foundingDepth');
    expect(AppState.instance.levelsInput.foundingDepthM, isNull);
    expect(AppState.instance.levels.bottomOfFootingM, isNull);
    expect(AppState.instance.levels.columnLengthAt(0, 0), isNull);
  });

  test('a missing footing thickness is REVIEW, not a pass', () {
    // The survey is entered but the footings design has given no thickness, so
    // the top of footing has no level. The check that compares it to the ground
    // floor used to answer PASS on (null ?? 0): a check that cannot be made is
    // neither a pass nor a failure.
    final l = Levels(
      input: const LevelsInput(
        benchmarkLevelM: 12.5,
        backsightM: 1.234,
        points: [
          SurveyPoint(
            label: 'Natural ground',
            readingM: 1.9,
            role: SurveyRole.naturalGround,
          ),
          SurveyPoint(
            label: 'Ground floor slab',
            readingM: 0.4,
            role: SurveyRole.groundFloor,
          ),
        ],
        foundingDepthM: 1.8,
      ),
      floors: 2,
      heightsM: const [3.0, 3.0],
      slabThicknessM: 0.14,
      footingThicknessM: null,
    );
    expect(l.groundFloorM, closeTo(13.334, 1e-9));
    expect(l.bottomOfFootingM, closeTo(11.534, 1e-9));
    expect(l.topOfFootingM, isNull);
    final check = l.checks.firstWhere(
      (c) => c.name == 'Top of footing below the ground floor',
    );
    expect(check.ok, isNull);
    expect(check.state, 'REVIEW');
  });
}
