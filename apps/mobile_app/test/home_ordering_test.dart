import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/app_bottom_bar.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/module_glyphs.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/design/tokens.dart' as palette;

// The home screen opens on the project, and the way to start another one is
// beside it.
//
// It used to be behind the projects list in the bar: to add a project the
// engineer tapped Projects, then New project, and the home screen - the one
// page that is about the project he has open - offered no way to open or start
// one at all while a project was open. "Add project is important up here with
// the project card" is the complaint this test holds.

Future<void> _pumpHome(WidgetTester t) async {
  AppState.instance.project = null;
  AppState.instance.startProjectIfNone('Riverside Tower');
  AppState.instance.setLanguage('en');
  t.view.physicalSize = const Size(360, 900);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      builder: (context, child) => palette.SheetScope(
        palette: palette.SheetPalette.light,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const HomePremium(),
    ),
  );
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

double _top(WidgetTester t, Finder f) => t.getTopLeft(f).dy;

void main() {
  testWidgets('the project card and Add project are above the modules', (
    t,
  ) async {
    await _pumpHome(t);
    final add = find.byKey(const ValueKey('home-add-project'));
    final open = find.byKey(const ValueKey('home-open-project'));
    final firstModule = find.byKey(const ValueKey('home-module-beams'));
    expect(add, findsOneWidget);
    expect(open, findsOneWidget);
    expect(firstModule, findsOneWidget);

    expect(_top(t, add), lessThan(_top(t, firstModule)));
    expect(_top(t, open), lessThan(_top(t, firstModule)));
    expect(_top(t, find.text('Riverside Tower')), lessThan(_top(t, add)));
  });

  testWidgets('the bar carries no Add project', (t) async {
    await _pumpHome(t);
    final bar = find.byType(AppBottomBar);
    expect(bar, findsOneWidget);
    for (final key in [
      'bar-modules',
      'bar-projects',
      'bar-tools',
      'bar-settings',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    expect(
      find.descendant(
        of: bar,
        matching: find.byKey(const ValueKey('home-add-project')),
      ),
      findsNothing,
    );
  });

  testWidgets('the home groups modules, inputs and tools in catalogue order', (
    t,
  ) async {
    await _pumpHome(t);
    final beams = find.byKey(const ValueKey('home-module-beams'));
    final inputs = find.byKey(const ValueKey('home-group-inputs'));
    final tools = find.byKey(const ValueKey('home-group-tools'));
    final glyph = find.descendant(
      of: beams,
      matching: find.byType(ModuleGlyph),
    );
    final beamEntry = kNavCatalogue.singleWhere((entry) => entry.id == 'beams');
    expect(
      t.widget<ModuleGlyph>(glyph).accent,
      palette.ModuleInk.on(beamEntry.ink, palette.SheetPalette.light),
    );
    final scroll = find.byType(Scrollable).first;
    await t.scrollUntilVisible(inputs, 500, scrollable: scroll);
    expect(t.state<ScrollableState>(scroll).position.pixels, greaterThan(0));
    final inputOffset = t.state<ScrollableState>(scroll).position.pixels;
    await t.scrollUntilVisible(tools, 500, scrollable: scroll);
    expect(
      t.state<ScrollableState>(scroll).position.pixels,
      greaterThan(inputOffset),
    );
  });
}
