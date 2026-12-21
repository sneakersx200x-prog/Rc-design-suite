import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/project_store.dart';

// Light means light. The column card once painted dark while the theme handed
// to it was light, because the palette read the project setting and nothing
// else. These tests hold the two halves of the fix: the tree's brightness wins
// when the app publishes it, and a light card is light on the page, in the ink
// and in its tints, not a dark card with lighter text.

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  tearDown(() => Sheet.inTree = null);

  test('a light tree paints the light palette even when the project says dark', () {
    AppState.instance.project =
        Project(name: 't', modules: {'app': {'theme': 'dark'}});
    Sheet.follow(Brightness.light);
    expect(Sheet.p.ground, SheetPalette.light.ground);
    expect(Sheet.p.ink, SheetPalette.light.ink);
    // A light page with dark ink, and enough contrast to read.
    expect(Sheet.p.ground.computeLuminance(), greaterThan(0.8));
    expect(Sheet.p.ink.computeLuminance(), lessThan(0.2));
    expect(_contrast(Sheet.p.ink, Sheet.p.ground), greaterThan(4.5));
  });

  test('a dark tree paints the dark palette even when the project says light', () {
    AppState.instance.project =
        Project(name: 't', modules: {'app': {'theme': 'light'}});
    Sheet.follow(Brightness.dark);
    expect(Sheet.p.ground, SheetPalette.dark.ground);
    expect(Sheet.p.ground.computeLuminance(), lessThan(0.2));
    expect(_contrast(Sheet.p.ink, Sheet.p.ground), greaterThan(4.5));
  });

  test('with nothing published, the project setting decides', () {
    AppState.instance.project =
        Project(name: 't', modules: {'app': {'theme': 'light'}});
    expect(Sheet.p.ground, SheetPalette.light.ground);
    AppState.instance.project =
        Project(name: 't', modules: {'app': {'theme': 'dark'}});
    expect(Sheet.p.ground, SheetPalette.dark.ground);
  });

  for (final light in [true, false]) {
    testWidgets('the column card is ${light ? 'light' : 'dark'} when drawn in that theme',
        (tester) async {
      // The project is set to the opposite of the theme under test: the tree
      // must win, because that is the theme the pixels are drawn in.
      AppState.instance.project = Project(
          name: 't', modules: {'app': {'theme': light ? 'dark' : 'light'}});
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: buildAstructTheme(light ? Brightness.light : Brightness.dark),
        builder: (context, child) {
          Sheet.follow(Theme.of(context).brightness);
          return child ?? const SizedBox.shrink();
        },
        home: const ColumnScreen(),
      ));
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      final ground = light ? SheetPalette.light.ground : SheetPalette.dark.ground;
      expect(scaffold.backgroundColor, ground,
          reason: 'the page must be the palette ground of the theme it is drawn in');
      expect(scaffold.backgroundColor!.computeLuminance(), light ? greaterThan(0.8) : lessThan(0.2));
      // The card surface and the ink come from the same palette, so a light
      // page cannot carry dark-theme text.
      final ink = light ? SheetPalette.light.ink : SheetPalette.dark.ink;
      expect(_contrast(ink, ground), greaterThan(4.5));
    });
  }
}
