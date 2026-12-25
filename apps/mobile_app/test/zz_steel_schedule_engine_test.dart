// The steel figure is the schedule's own, from the engine.
//
// It used to be built inside the schedule page's file, so any path that was not
// that page got nothing: the results board printed "not computed" for a project
// that has a grade and a load, and the empty answer read as a building with no
// reinforcement. This holds the extraction: the engine function and the page's
// own total are the same number, on the building the app opens on.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/materials/steel_schedule.dart';

import 'results_project_fixture.dart';

void main() {
  test('the engine total equals the schedule page total', () {
    villaWithInputs();
    final page = setTotalKgForTest();
    final engine = steelScheduleKgFor(
      SteelScheduleInputs.fromAppState(model: BuildingModel()),
    );
    expect(page, greaterThan(0), reason: 'the page itself has no steel');
    expect(engine, isNotNull);
    expect(
      engine!,
      closeTo(page, 1e-6),
      reason: 'page $page against engine $engine',
    );
    // ignore: avoid_print
    print('schedule page $page kg, engine ${engine.toStringAsFixed(3)} kg');
  });

  test('a project with no grade gives null, not zero', () {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('empty');
    expect(
      steelScheduleKgFor(
        SteelScheduleInputs.fromAppState(model: BuildingModel()),
      ),
      isNull,
    );
  });
}
