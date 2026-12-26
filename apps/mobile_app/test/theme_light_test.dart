import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

// Light means light. The column card once painted dark while the theme handed
// to it was light, because the palette read the project setting and nothing
// else. These tests hold the fix: the palette a widget paints in is the one
// published above it in the tree, and the project setting is only where the
// session starts.

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// The palette a widget actually reads, from the tree rather than from a
/// static: this is the same call every screen makes.
SheetPalette _paletteAt(WidgetTester t, Finder f) =>
    SheetPalette.of(t.element(f));

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  // setThemeMode saves the project, and the store debounces the write: the
  // timer outlives the test and the framework fails the run for it. The store
  // is a temporary one here, so the write lands nowhere and is disposed with
  // the test.
  late Directory tmp;
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-theme');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
  });
  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
  });

  testWidgets('a light tree paints the light palette even when the project '
      'says dark', (t) async {
    // The project says dark. The tree says light, and the tree is what the
    // pixels are drawn in, so the palette must be the light one.
    AppState.instance.project = Project(
      name: 't',
      modules: {
        'app': {'theme': 'dark'},
      },
    );
    AppState.instance.setThemeMode('dark');

    await t.pumpWidget(
      MaterialApp(
        theme: buildAstructTheme(Brightness.light),
        builder: appSheetScope,
        home: const ColumnScreen(),
      ),
    );
    await t.pumpAndSettle();

    final p = _paletteAt(t, find.byType(ColumnScreen));
    expect(p, same(SheetPalette.light));
    expect(p.ground.computeLuminance(), greaterThan(0.8));
    expect(p.ink.computeLuminance(), lessThan(0.2));
    expect(_contrast(p.ink, p.ground), greaterThan(4.5));
  });

  testWidgets('a dark tree paints the dark palette even when the project says '
      'light', (t) async {
    AppState.instance.project = Project(
      name: 't',
      modules: {
        'app': {'theme': 'light'},
      },
    );
    AppState.instance.setThemeMode('light');
    // Let the debounced save fire inside the test rather than after it.
    await t.pump(const Duration(milliseconds: 600));

    await t.pumpWidget(
      MaterialApp(
        theme: buildAstructTheme(Brightness.dark),
        builder: appSheetScope,
        home: const ColumnScreen(),
      ),
    );
    await t.pumpAndSettle();

    final p = _paletteAt(t, find.byType(ColumnScreen));
    expect(p, same(SheetPalette.dark));
    expect(p.ground.computeLuminance(), lessThan(0.2));
    expect(_contrast(p.ink, p.ground), greaterThan(4.5));
  });

  testWidgets('with no scope above it, a widget gets the dark palette', (
    t,
  ) async {
    // The app root always publishes a scope. A widget drawn outside it - a
    // painter built by a unit test, a golden pumped bare - has no palette of
    // its own to read, and the default is the app's own dark theme. It is
    // never the project setting: that is a session value, not a per-build
    // fallback, which is the coupling this refactor removed.
    AppState.instance.project = Project(
      name: 't',
      modules: {
        'app': {'theme': 'light'},
      },
    );
    AppState.instance.setThemeMode('light');
    // Let the debounced save fire inside the test rather than after it.
    await t.pump(const Duration(milliseconds: 600));

    await t.pumpWidget(
      MaterialApp(
        theme: buildAstructTheme(Brightness.light),
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    );
    final p = _paletteAt(t, find.byType(Scaffold));
    expect(p, same(SheetPalette.dark));
  });

  for (final light in [true, false]) {
    testWidgets(
      'the column card is ${light ? 'light' : 'dark'} when drawn in that theme',
      (tester) async {
        // The project is set to the opposite of the theme under test: the tree
        // must win, because that is the theme the pixels are drawn in.
        AppState.instance.project = Project(
          name: 't',
          modules: {
            'app': {'theme': light ? 'dark' : 'light'},
          },
        );
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAstructTheme(
              light ? Brightness.light : Brightness.dark,
            ),
            builder: appSheetScope,
            home: const ColumnScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        final ground = light
            ? SheetPalette.light.ground
            : SheetPalette.dark.ground;
        expect(
          scaffold.backgroundColor,
          ground,
          reason:
              'the page must be the palette ground of the theme it is drawn in',
        );
        expect(
          scaffold.backgroundColor!.computeLuminance(),
          light ? greaterThan(0.8) : lessThan(0.2),
        );
        // The card surface and the ink come from the same palette, so a light
        // page cannot carry dark-theme text.
        final ink = light ? SheetPalette.light.ink : SheetPalette.dark.ink;
        expect(_contrast(ink, ground), greaterThan(4.5));
      },
    );
  }
}
