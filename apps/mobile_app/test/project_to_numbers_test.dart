import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/project_store.dart';

// A fresh install has to reach a number. These hold the two halves of that:
// the project's own geometry drives the model, and the beams screen computes
// from it with no workbook anywhere.

void main() {
  setUp(() {
    AppState.instance.project = Project(
      name: 'his building',
      modules: {
        'model': {
          'xSpans': [4.0, 4.0],
          'ySpans': [7.0, 7.0],
          'floors': 3,
          'storeyHeightM': 3.0,
          'designLoadKnm2': 12.0,
        },
      },
    );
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
      AppState.instance.project = Project(name: 'empty');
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
