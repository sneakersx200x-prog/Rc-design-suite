library;

// The hollow block screen: the refusal when the project has not set the panel,
// and the design when it has, with the caveats above the numbers.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/ribbed_screen.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

/// A project with every input the screen needs, or with the panel left out.
void _project({bool panel = false}) {
  AppState.instance.project = Project(
    name: 'ribbed',
    modules: {
      'app': {'language': 'en'},
      'slab': {'fcu': 30.0, 'fy': 400.0},
      'cover': {
        'slab': 20.0,
        'beam': 25.0,
        'column': 25.0,
        'footing': 50.0,
        'fireHours': 2.0,
        'slabThickness': 160.0,
        'exposure': 'carbonation',
        'aggregate': 'carbonate',
      },
      if (panel)
        'ribbed': {
          'shortSpanM': 5.0,
          'longSpanM': 7.0,
          'liveKnm2': 3.0,
          'ribSpacingMm': 500.0,
          'ribWidthMm': 120.0,
          'toppingMm': 70.0,
          'depthMm': 300.0,
          // The clear span is 5.00 m on a 400 mm column: 5.40 m centre to
          // centre, and the design span is 6-2-1-1's effective span.
          'ccShortSpanM': 5.4,
          'ccLongSpanM': 7.4,
          'bearingMm': 250.0,
          'colAMm': 400.0,
          'colBMm': 400.0,
          'flange': 'incomplete',
        },
    },
  );
  AppState.instance.revision.value++;
}

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(400, 900);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    const MaterialApp(debugShowCheckedModeBanner: false, home: RibbedScreen()),
  );
  await t.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);
  tearDown(() => AppState.instance.project = null);

  testWidgets('no panel: refused, and the inputs it names are listed', (
    t,
  ) async {
    _project();
    await _pump(t);
    expect(find.textContaining('No panel is designed yet'), findsOneWidget);
    expect(find.text('short span'), findsWidgets);
  });

  testWidgets('a set panel designs, and the caveats sit above the numbers', (
    t,
  ) async {
    _project(panel: true);
    await _pump(t);
    expect(find.textContaining('No panel is designed yet'), findsNothing);
    // The caveats are the first thing on the page, above any number. Changed
    // on 24 Dec 2026: five warnings printed one above the other pushed every
    // number off the first screen, and a list of warnings is read as noise. The
    // count is printed, the one that moves a design number is printed in full,
    // and the rest open on a tap.
    expect(find.textContaining('caveats'), findsOneWidget);
    expect(find.textContaining('6-1-3-6-10'), findsNothing);
    expect(
      find.textContaining('the design span is the effective span'),
      findsOneWidget,
    );
    expect(find.text('TWO WAY'), findsOneWidget);
    // The golden is the screen as it opens: one caveat, and a count.
    await expectLater(
      find.byType(RibbedScreen),
      matchesGoldenFile('goldens/x_ribbed_design.png'),
    );
    await t.tap(find.textContaining('caveats'));
    await t.pumpAndSettle();
    expect(find.textContaining('6-1-3-6-10'), findsOneWidget);
    await expectLater(
      find.byType(RibbedScreen),
      matchesGoldenFile('goldens/x_ribbed_caveats_open.png'),
    );
    // The numbers are below the fold; scrolling to them proves they are there.
    await t.scrollUntilVisible(find.text('alpha'), 200);
    await t.pumpAndSettle();
    expect(find.text('alpha'), findsOneWidget);
  });

  testWidgets('the tab badge goes away on a tap and comes back on the next', (
    t,
  ) async {
    _project(panel: true);
    await _pump(t);
    // The badge is the only sign that something is folded away, so it has to
    // return when the caveats close again: a badge that disappears after the
    // first tap leaves the next caveat hidden with nothing to say so.
    expect(find.textContaining('DESIGN \u2022'), findsOneWidget);
    expect(find.textContaining('6-1-3-6-10'), findsNothing);
    await t.tap(find.textContaining('caveats'));
    await t.pumpAndSettle();
    expect(find.textContaining('DESIGN \u2022'), findsNothing);
    expect(find.textContaining('6-1-3-6-10'), findsOneWidget);
    await t.tap(find.textContaining('caveats'));
    await t.pumpAndSettle();
    expect(find.textContaining('DESIGN \u2022'), findsOneWidget);
    expect(find.textContaining('6-1-3-6-10'), findsNothing);
  });

  testWidgets(
    'a complete flange is refused: the p.6-9 table is not identified',
    (t) async {
      // Changed on 24 Dec 2026: a complete flange used to design from the table
      // printed on p.6-9. Two readings of that page disagree on its number and
      // its subject, so the panel is refused at any live load until the page is
      // read again. The heavy-load branch is no longer reached from a complete
      // flange.
      _project(panel: true);
      AppState.instance.project!.setValue('ribbed', 'flange', 'complete');
      await _pump(t);
      expect(find.textContaining('under confirmation'), findsOneWidget);
      expect(find.textContaining('(6-1-a)'), findsOneWidget);
      expect(find.text('alpha'), findsNothing);
      expect(find.textContaining('M short'), findsNothing);
    },
  );
}
