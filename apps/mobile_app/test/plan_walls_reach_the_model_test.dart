import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_store.dart';
import 'package:astruct/design/system/tokens.dart';

import 'app_frame.dart';

import 'dart:ui' show Size, Brightness;

import 'package:material_ui/material_ui.dart' as mui;

import 'loads_fixture.dart';

// The model screen's own model is what the 3D tab draws. A wall that is in the
// project and not in that model is a building with no walls on the one screen
// that is a picture of it, and it looks as finished as a right one.

void main() {
  testWidgets('the walls of the plan reach the model the 3D draws', (
    tester,
  ) async {
    AppState.instance.project = Project(
      name: 'walls-3d',
      modules: {
        'app': {'language': 'en', 'theme': 'light'},
        'model': {
          'xSpans': [5.0, 5.0],
          'ySpans': [6.0],
          'floors': 3,
          'storeyHeightM': 3.1,
        },
        'slab': {'fcu': 30.0, 'fy': 400.0},
      },
    );
    putLoadsFor(AppState.instance.project!, 12.853);
    for (final w in [
      ('W1', 0.0, 0.0, 10.0, 0.0),
      ('W2', 10.0, 0.0, 10.0, 6.0),
      ('W3', 10.0, 6.0, 0.0, 6.0),
      ('W4', 0.0, 6.0, 0.0, 0.0),
      ('W5', 5.0, 0.0, 5.0, 6.0),
    ]) {
      saveWallRow(
        WallInput(
          id: w.$1,
          x0: w.$2,
          y0: w.$3,
          x1: w.$4,
          y1: w.$5,
          t: 250,
          height: 3100,
          length: 6000,
        ),
      );
    }
    addTearDown(() => AppState.instance.project = null);

    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      mui.MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.light),
        // The palette the app root publishes above the navigator, in the
        // brightness this harness hands the theme.
        builder: appSheetScope,
        home: const PlanScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final model = tester.state<PlanScreenState>(find.byType(PlanScreen)).model;
    expect(model.walls, isNotNull, reason: 'the 3D draws a box per wall');
    expect(
      [for (final w in model.walls!) w.id],
      ['W1', 'W2', 'W3', 'W4', 'W5'],
    );
    // The height is the row's own, not a number the screen made up.
    expect(model.walls!.every((w) => (w.heightM - 3.1).abs() < 1e-9), isTrue);

    // The store writes on a timer; let it land before the test ends.
    await tester.pump(const Duration(seconds: 1));
  });
}
