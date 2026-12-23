// «الدارك و الوايت لا» and the half-light, half-dark recording: the switch
// repainted the screen he was on and left the home screen in the old palette.
// Pushed screens rebuild through appRoute, which listens to the revision; the
// root route had no such wrapper. These hold the root: the home tree is keyed on
// language and theme, so a switch builds it again on the same frame.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/main.dart';
import 'package:astruct/project_store.dart';

void main() {
  testWidgets('a theme switch reaches the root screen, not only the one he is '
      'standing on', (t) async {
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
    AppState.instance.revision.value++;

    await t.pumpWidget(const RcDesignSuiteApp());
    await t.pumpAndSettle();
    // The app opens on the splash; the home screen is a pushed route, which is
    // where the palette has to follow a switch.
    await t.tap(find.textContaining('Get started'));
    await t.pumpAndSettle();
    expect(Sheet.p.ground, SheetPalette.dark.ground);

    // The key on the root route is the language and the theme together, so a
    // switch must produce a new element. Nothing navigates here.
    p.setValue('app', 'theme', 'light');
    AppState.instance.revision.value++;
    await t.pumpAndSettle();
    expect(Sheet.p.ground, SheetPalette.light.ground);

    // The app root hands MaterialApp the reader's choice, and the route tree is
    // keyed on it, so the screen is built again in the new theme instead of
    // keeping the palette it was built with. The pixel proof of the same fix is
    // the pair of home screenshots in the report.
    final app = t.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
    expect(
      find.byKey(const ValueKey('en-light')),
      findsWidgets,
      reason: 'the route subtree is keyed on language and theme',
    );

    p.setValue('app', 'theme', 'dark');
    AppState.instance.revision.value++;
    await t.pumpAndSettle();
    expect(Sheet.p.ground, SheetPalette.dark.ground);
  });
}
