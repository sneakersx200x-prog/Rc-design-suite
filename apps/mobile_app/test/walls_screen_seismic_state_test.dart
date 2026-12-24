import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_engine.dart' as plan;
import 'package:astruct/wall_guide_screen.dart';
import 'package:astruct/walls_engine.dart' as guide;
import 'package:astruct/walls_screen.dart';

// Two states the engineer actually meets: a project with no walls, which is
// the common one because the default project has none, and a project with a
// wall, where the thickness verdict has to reach the card.

void _project() {
  AppState.instance.project = Project(
    name: 'r',
    modules: {
      'app': {'language': 'ar', 'theme': 'dark'},
    },
  );
  AppState.instance.revision.value++;
}

guide.WallInput engineWall({bool? seismic, double? hu = 3000}) =>
    guide.WallInput(
      t: 200,
      hw: 3000,
      lw: 1000,
      lf: 3000,
      braced: true,
      support: guide.Support.multiple,
      n: 1500,
      m: 150,
      rho: 0.8,
      fcu: 30,
      fy: 240,
      seismicWall: seismic,
      huMm: hu,
    );

void main() {
  testWidgets('a project with no walls says so, and not as a failure', (
    tester,
  ) async {
    _project();
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: WallsScreen(walls: <plan.WallInput>[])),
    );
    await tester.pumpAndSettle();

    // The empty state names the project, not an error.
    expect(find.text('لسه مفيش حوائط'), findsOneWidget);
    expect(find.textContaining('هذا المشروع بلا حوائط'), findsOneWidget);
    // And it does not wear a failure word.
    expect(find.textContaining('FAIL'), findsNothing);
    expect(find.textContaining('فاشل'), findsNothing);
  });

  testWidgets(
    'a wall with the question unanswered shows the floor as a stand-in',
    (tester) async {
      _project();
      tester.view.physicalSize = const Size(400, 14000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: WallGuideScreen(input: engineWall())),
      );
      await tester.pumpAndSettle();

      final row = find.textContaining('6-8-3-2');
      expect(row, findsWidgets);
      // The stand-in says it is one, and names what would replace it.
      expect(find.textContaining('بديل'), findsWidgets);
    },
  );

  testWidgets('a wall stated as not seismic drops the floor', (tester) async {
    _project();
    tester.view.physicalSize = const Size(400, 14000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: WallGuideScreen(input: engineWall(seismic: false))),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('مش واجب'), findsWidgets);
  });
}
