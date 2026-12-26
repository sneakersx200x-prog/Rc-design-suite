import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';

import 'schedule_materials_fixture.dart';

// The critical region's floor is the engineer's number, not the app's.
//
// cl 6-8-2 fixes 500 mm for a seismic column and gives no number for an
// ordinary one, so 450 was the app's own choice - and a choice nobody could
// change is a rule wearing an assumption's clothes.

void main() {
  setUp(projectWithMaterials);

  test('the floor opens at 450 and follows the project', () {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('confine test');
    projectWithMaterials();
    final p = AppState.instance.project!;
    // Nothing entered: the app's own 450, and the project does not hold it.
    expect(AppState.instance.hasInput('columns', 'confineMin'), isFalse);
    expect(columnsConfigFromAppState().confineMinMm, 450);

    // Entered: the design takes his number.
    p.setValue('columns', 'confineMin', 600.0);
    expect(columnsConfigFromAppState().confineMinMm, 600);
  });
}
