import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/building_model.dart';

import 'app_frame.dart';

// The Beams screen is the app's own model, with no workbook in the path. A
// build with no file open has to show beam lines and their numbers, not an
// error card: that is the whole point of the standalone app.

void main() {
  testWidgets('beams render from the model with no workbook', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // A beam's load comes off the slabs, and the slabs' load is the project's
    // own: without the survey and the seven loads there is no design load, and
    // the screen says so instead of printing a line designed on nothing.
    final p = AppState.instance.startProjectIfNone('beams standalone');
    enterSurvey();
    enterLoads();
    // And the grades: the section depth and the steel come off them, and a
    // project without them has no beam to show - which is the refusal working,
    // not the standalone screen failing.
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    await tester.pumpWidget(const MaterialApp(home: BeamsScreen()));
    // The loads were written just before this frame and the project store
    // saves them on a timer; let it run so the test does not end with a timer
    // still pending.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final model = BuildingModel();
    // Every line in the model is on the screen, by name.
    for (final line in model.beamLines) {
      expect(
        find.text(line.name),
        findsOneWidget,
        reason: '${line.name} must appear without a workbook',
      );
    }
    // And no error card of the kind the workbook path shows.
    expect(find.textContaining('WORKBOOK DID NOT LOAD'), findsNothing);
    expect(
      find.textContaining('workbook'),
      findsNothing,
      reason: 'the default path must not talk about a file it does not need',
    );
  });

  testWidgets('a line row carries the engine\'s own load and section', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // A beam's load comes off the slabs, and the slabs' load is the project's
    // own: without the survey and the seven loads there is no design load, and
    // the screen says so instead of printing a line designed on nothing.
    AppState.instance.startProjectIfNone('beams standalone');
    enterSurvey();
    enterLoads();
    await tester.pumpWidget(const MaterialApp(home: BeamsScreen()));
    // The loads were written just before this frame and the project store
    // saves them on a timer; let it run so the test does not end with a timer
    // still pending.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.textContaining('load '), findsWidgets);
    expect(find.textContaining('bottom'), findsWidgets);
  });
}
