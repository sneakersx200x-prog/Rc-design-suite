import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/project_store.dart';

import 'full_project_fixture.dart';

import 'loads_fixture.dart';

// A fresh install has to reach a number. These hold the two halves of that:
// the project's own geometry drives the model, and the beams screen computes
// from it with no workbook anywhere.

void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  setUp(() {
    final p = Project(
      name: 'his building',
      modules: {
        'model': {
          'xSpans': [4.0, 4.0],
          'ySpans': [7.0, 7.0],
          'floors': 3,
          'storeyHeightM': 3.0,
        },
      },
    );
    // A project is handed loads, not a design load: the design load is their
    // own factored result, and the screen refuses to design on a number it was
    // handed instead. 12 kN/m2 is what these inputs produce.
    putLoadsFor(p, 12.0);
    // And the grades, because the beams screen designs on them now: without
    // them the rows are a refusal and this file is about the numbers.
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    AppState.instance.project = p;
  });

  tearDown(() => AppState.instance.project = null);

  testWidgets('the beams screen designs the project\'s own grid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: BeamsScreen()));
    await tester.pumpAndSettle();
    // Two bays along X and two along Y give three lines each way, and the rows
    // print the spans they were designed on.
    expect(find.textContaining('4.0 + 4.0'), findsWidgets);
    expect(find.textContaining('7.0 + 7.0'), findsWidgets);
    // And a number from the engine, not a placeholder.
    expect(find.textContaining('kN/m'), findsWidgets);
    expect(find.textContaining('bottom'), findsWidgets);
  });

  testWidgets(
    'a project with no geometry still opens on the default building',
    (tester) async {
      final empty = Project(name: 'empty');
      putLoadsFor(empty, 10.0);
      // The grades, because a screen that prints a beam designs on them: this
      // test is about the geometry a project with none still opens on.
      empty.setValue('slab', 'fcu', 30.0);
      empty.setValue('slab', 'fy', 400.0);
      AppState.instance.project = empty;
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: BeamsScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('5.0 + 5.0'), findsWidgets);
      expect(find.textContaining('WORKBOOK DID NOT LOAD'), findsNothing);
    },
  );
}
