import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/frame_loads_screen.dart';
import 'package:astruct/plan_screen.dart';

import 'app_frame.dart';

// A project he has just made, with nothing entered on it yet.
//
// This is the state the app is in the moment he taps "new project": a plan, a
// building, and no survey and no loads. The screens may say the inputs are not
// entered; what they may not do is throw. A null-check on a load that does not
// exist yet is the app broken at the first thing he tries.
void main() {
  Future<void> openEach(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // A new project: no survey, no loads, nothing typed.
    AppState.instance.startProjectIfNone('new project');
    expect(AppState.instance.loadsResult, isNull);
    expect(AppState.instance.model.designLoadKnm2, isNull);

    for (final screen in <Widget>[
      const PlanScreen(),
      const BuildingScreen(),
      const FrameLoadsScreen(),
      const AnalysisScreen(),
    ]) {
      await tester.pumpWidget(appFrame(screen));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: '${screen.runtimeType} threw on a project with no loads',
      );
    }
  }

  testWidgets('a project with nothing entered opens without throwing', (
    tester,
  ) async {
    await openEach(tester);
  });

  testWidgets('and it says the loads are not entered, not blank', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    AppState.instance.startProjectIfNone('new project');
    await tester.pumpWidget(appFrame(const FrameLoadsScreen()));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('not entered'),
      findsWidgets,
      reason: 'the page must name the missing input',
    );
  });
}
