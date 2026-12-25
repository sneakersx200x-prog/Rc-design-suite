// «الدارك و الوايت لا» and the half-light, half-dark recording: the switch
// repainted the screen he was on and left the home screen in the old palette.
//
// The fix is one palette published above the navigator and read from the tree,
// so the screen he is standing on is rebuilt in the new palette on the frame he
// taps. This holds that from the root: the app is pumped whole, the theme is
// switched through the same call the settings screen makes, and the palette is
// read out of the tree at the screen that is up - which must not have changed.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/design/dashboard_screen.dart';
import 'package:astruct/materials/project_materials.dart';
import 'package:astruct/main.dart';
import 'package:astruct/project_store.dart';

/// The app keeps a motion running - the logo's own, since the start screen
/// turns his A over into it - so `pumpAndSettle` never returns on a screen that
/// carries it. A fixed number of frames is enough for the splash to hand over
/// and for a rebuild to land, and it makes no promise about a quiet frame that
/// never comes.
Future<void> settleFrames(WidgetTester tester, [int frames = 24]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('a theme switch reaches the screen he is standing on, without a '
      'restart', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);

    final p = Project(
      name: 'theme',
      modules: {
        'app': {'theme': 'dark', 'language': 'en'},
      },
    );
    AppState.instance.project = p;
    AppState.instance.adoptStoredTheme();
    AppState.instance.revision.value++;

    await t.pumpWidget(const RcDesignSuiteApp());
    await settleFrames(t);
    // The app opens on the dashboard now, so the splash's button is not always
    // there. When it is, it is pressed; when it is not, the home is already up.
    if (find.textContaining('Start a design').evaluate().isNotEmpty) {
      await t.tap(find.textContaining('Start a design'));
      await settleFrames(t);
    }
    expect(
      SheetPalette.of(t.element(find.byType(DashboardScreen))),
      same(SheetPalette.dark),
    );

    // The switch, through the same call the settings screen makes.
    AppState.instance.setThemeMode('light');
    await settleFrames(t);

    // The same screen is still up - nothing navigated, nothing restarted - and
    // it is now painted in the light palette.
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(
      SheetPalette.of(t.element(find.byType(DashboardScreen))),
      same(SheetPalette.light),
    );
    final app = t.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);

    AppState.instance.setThemeMode('dark');
    await settleFrames(t);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(
      SheetPalette.of(t.element(find.byType(DashboardScreen))),
      same(SheetPalette.dark),
    );
  });
}


/// The material cards' numbers for this fixture: the building his workbook
/// holds, so a recorded screen shows the sheet's figures rather than dashes.
ProjectMaterials _sheetMaterials() => projectMaterialsFor(
  project: null,
  rcConcreteM3: 289.5,
  pileCapM3: 62.7,
  perimeterM: 54,
  planAreaM2: 180,
  floors: 5,
  beamSoffitAreaM2: 432.2,
);
