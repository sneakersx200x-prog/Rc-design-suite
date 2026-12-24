import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_guide_screen.dart';
import 'package:astruct/walls_engine.dart';

// The engine can be right and the screen still not say it. These pump the guide
// screen the engineer actually reads, so a REVIEW or a table row that never
// reaches a card fails here.

WallInput wall({double n = 1500, double m = 150, double rho = 0.5}) =>
    WallInput(
      t: 200,
      hw: 3000,
      lw: 4000,
      lf: 4000,
      braced: true,
      support: Support.multiple,
      n: n,
      m: m,
      rho: rho,
      fcu: 30,
      fy: 240,
    );

Future<void> pump(WidgetTester t, WallInput i) async {
  t.view.physicalSize = const Size(360, 14000);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  AppState.instance.project = Project(
    name: 'r',
    modules: {
      'app': {'language': 'ar', 'theme': 'light'},
    },
  );
  AppState.instance.revision.value++;
  await t.pumpWidget(MaterialApp(home: WallGuideScreen(input: i)));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('a wall in full tension shows the 0.80 per cent row', (t) async {
    await pump(t, wall(n: -800, m: 100));
    expect(find.textContaining('the whole section in tension'), findsOneWidget);
    expect(find.textContaining('٠٫٨٠'), findsWidgets);
  });

  testWidgets('a wall with no vertical steel says REVIEW on the screen', (
    t,
  ) async {
    await pump(t, wall(rho: 0));
    // How many widgets carry the clause number is the layout, not the
    // behaviour; the subject is that the screen says REVIEW.
    expect(find.textContaining('٦-٥-٣'), findsWidgets);
    expect(find.textContaining('REVIEW'), findsOneWidget);
    // The class this engine does not design must not print a steel figure for
    // the wall: no percentage and no area.
    expect(find.textContaining('٪ من المقطع'), findsNothing);
  });

  testWidgets('no axial and no moment says REVIEW on the screen', (t) async {
    await pump(t, wall(n: 0, m: 0));
    expect(find.textContaining('حالة القطاع'), findsOneWidget);
    expect(find.textContaining('REVIEW'), findsOneWidget);
  });
}
