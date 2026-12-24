// No grades, no steel.
//
// This page is where steel is cut from. The schedule used to design every
// element on fcu 30 and fy 400 typed into its own code, so a project that held
// no grades got a full schedule of another building's steel. Now the grades are
// the project's, and an element whose grades the project does not carry is not
// printed at all.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/project_store.dart';

import 'schedule_materials_fixture.dart';

void main() {
  tearDown(() => AppState.instance.project = null);

  test(
    'a project with no grades prints no steel, and says which grade is missing',
    () {
      AppState.instance.project = Project(name: 'no grades');
      final elements = scheduleElementsForTest();
      expect(elements, isNotEmpty, reason: 'the families are still named');
      for (final e in elements) {
        expect(
          e.rows.where((r) => r.counted),
          isEmpty,
          reason: '${e.code} printed steel for a project with no grades',
        );
        expect(e.gap, GapKind.noMaterials, reason: '${e.code} names its gap');
      }
      final row = elements.first.rows.single;
      expect(row.cannotCount, contains('concrete grade'));
      expect(row.cannotCount, contains('steel grade'));
    },
  );

  test('the same project with grades prints the rows', () {
    final p = Project(name: 'with grades');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    // The aggregate the bars are checked against: the schedule prints no bars
    // for a project that holds none, the same way it prints none without grades.
    p.setValue('cover', 'aggregateSize', 20);
    putHisLoads(p);
    AppState.instance.project = p;
    final elements = scheduleElementsForTest();
    final counted = elements
        .where((e) => e.rows.any((r) => r.counted))
        .toList();
    expect(
      counted,
      isNotEmpty,
      reason: 'the grades are there, so the rows are',
    );
    expect(
      elements.any((e) => e.gap == GapKind.noMaterials),
      isFalse,
      reason:
          'no element may say it has no materials when the project has them',
    );
  });
}
