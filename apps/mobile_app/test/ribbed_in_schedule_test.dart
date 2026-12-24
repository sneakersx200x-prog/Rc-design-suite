// The schedule page and the ribbed screen design one panel, not two.
//
// The page used to say "the app has no hollow-block slab design yet". That was
// false: ribbed_slab.dart designs the panel and bar_schedules.dart counts it.
// The sentence sent an engineer to another tool for a number this app has.
//
// So the page now asks ribbed_project.dart - the same function the ribbed screen
// reads - for the panel. When the project has described it, the schedule prints
// the design's own counts; when it has not, the row says the panel is not
// described, which is a missing input and not a missing capability.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules_screen.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);

  test('the page does not claim the app cannot design a ribbed slab', () {
    final elements = scheduleElementsForTest();
    final hollow = elements.where((e) => e.kind == 'Hollow block slab').single;
    final waffle = elements.where((e) => e.kind == 'Waffle slab').single;

    for (final e in [hollow, waffle]) {
      for (final r in e.rows) {
        expect(
          r.cannotCount,
          isNot(contains('the app has no hollow-block slab design yet')),
          reason: 'the app designs the panel: ribbed_slab.dart',
        );
        expect(r.cannotCount, isNot(contains('no waffle slab design yet')));
      }
    }
  });

  test('an undescribed panel is a why-not row, not a number', () {
    final elements = scheduleElementsForTest();
    final hollow = elements.where((e) => e.kind == 'Hollow block slab').single;

    // The fixture sets no ribbed inputs, so there is no panel to count.
    expect(hollow.totalKg, 0);
    final row = hollow.rows.single;
    expect(row.count, 0);
    expect(row.cannotCount, contains('not described in this project yet'));
    // The row names the module that would design it, so the reader knows the
    // capability exists and only the inputs are missing.
    expect(row.cannotCount, contains('6-2-2-1'));
  });

  test('the waffle row says a panel is missing, not a capability', () {
    final waffle = scheduleElementsForTest()
        .where((e) => e.kind == 'Waffle slab')
        .single;
    final row = waffle.rows.single;
    expect(row.count, 0);
    expect(row.cannotCount, contains('not a capability the app lacks'));
    expect(row.cannotCount, contains('6-2-3'));
  });
}
