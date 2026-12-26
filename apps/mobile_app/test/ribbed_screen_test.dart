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

import 'app_frame.dart';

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
      // The panel is designed on the project's design load, which is the
      // loads' own result: a project with an empty load box has no panel.
      'loads': {
        'gConc': 25.0,
        'finishes': 1.995,
        'plaster': 0.4,
        'partitions': 1.0,
        'extra': 0.0,
        'roofFinishes': 2.0,
        'live': 2.0,
        'roofLive': 2.0,
      },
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
          'flange': 'complete',
          'support': 'continuous',
        },
    },
  );
  AppState.instance.revision.value++;
}

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(400, 900);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  // The app frame, not a bare MaterialApp: every sheet screen reads its
  // palette from a SheetScope, and without one the screen asserts before it
  // paints a single field. The harness is the same one the goldens use, so the
  // picture a test takes is the picture the app draws - direction, palette and
  // theme included.
  await t.pumpWidget(appFrame(const RibbedScreen()));
  await t.pumpAndSettle();
}

/// Opens the strip that names what the project has not set.
///
/// It is closed by default: the line carries the first name and the count, and
/// the whole list is one tap away. A test that wants a name has to open it,
/// which is the point of the strip.
Future<void> _openUnset(WidgetTester t) async {
  await t.tap(find.textContaining('Not computed:'));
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
    await _openUnset(t);
    expect(find.text('short span'), findsWidgets);
  });

  testWidgets('closed, the strip names the first input and how many are left', (
    t,
  ) async {
    _project();
    await _pump(t);
    // The first name and the count: enough to know what to type first and how
    // far he has to go, without eleven lines pushing the numbers off the sheet.
    expect(
      find.textContaining('Not computed: short span is not set, and'),
      findsOneWidget,
    );
    // The rest stays behind the tap, and out of the tree until then.
    expect(find.text('long span'), findsNothing);
    expect(find.text('support state'), findsNothing);
  });

  testWidgets(
    'a set panel designs, and the caveats sit above the numbers',
    tags: 'golden', // the two pixel comparisons: see dart_test.yaml
    (t) async {
      _project(panel: true);
      await _pump(t);
      expect(find.textContaining('No panel is designed yet'), findsNothing);
      // The caveats are the first thing on the page, above any number. Changed
      // on 24 Dec 2026: five warnings printed one above the other pushed every
      // number off the first screen, and a list of warnings is read as noise. The
      // count is printed, the one that moves a design number is printed in full,
      // and the rest open on a tap.
      expect(find.textContaining('caveats'), findsOneWidget);
      expect(
        find.textContaining('distribution-steel rule of 6-1'),
        findsNothing,
      );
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
      expect(
        find.textContaining('distribution-steel rule of 6-1'),
        findsOneWidget,
      );
      await expectLater(
        find.byType(RibbedScreen),
        matchesGoldenFile('goldens/x_ribbed_caveats_open.png'),
      );
      // The numbers are below the fold; scrolling to them proves they are there.
      await t.scrollUntilVisible(find.text('alpha'), 200);
      await t.pumpAndSettle();
      expect(find.text('alpha'), findsOneWidget);
    },
  );

  testWidgets('the tab badge goes away on a tap and comes back on the next', (
    t,
  ) async {
    _project(panel: true);
    await _pump(t);
    // The badge is the only sign that something is folded away, so it has to
    // return when the caveats close again: a badge that disappears after the
    // first tap leaves the next caveat hidden with nothing to say so.
    expect(find.textContaining('DESIGN \u2022'), findsOneWidget);
    expect(find.textContaining('distribution-steel rule of 6-1'), findsNothing);
    await t.tap(find.textContaining('caveats'));
    await t.pumpAndSettle();
    expect(find.textContaining('DESIGN \u2022'), findsNothing);
    expect(
      find.textContaining('distribution-steel rule of 6-1'),
      findsOneWidget,
    );
    await t.tap(find.textContaining('caveats'));
    await t.pumpAndSettle();
    expect(find.textContaining('DESIGN \u2022'), findsOneWidget);
    expect(find.textContaining('distribution-steel rule of 6-1'), findsNothing);
  });

  testWidgets('a complete flange designs from table 6-2-a again', (t) async {
    // The table on p.6-9 was held open on 24 Dec 2026 while two readings of the
    // page disagreed. Read again at 450 dpi: it is printed (أ-٢-٦), which reads
    // 6-2-a in the print's mirror numbering, and its title names two-way ribbed
    // slabs with a complete flange. The path is open and the citation stands.
    _project(panel: true);
    await _pump(t);
    expect(find.textContaining('under confirmation'), findsNothing);
    expect(find.text('6-2-a'), findsOneWidget);
    expect(find.textContaining('Table 6-2-a, p.6-9'), findsOneWidget);
    expect(find.text('alpha'), findsOneWidget);
  });

  testWidgets('the centre-to-centre span comes from the grid when it can', (
    t,
  ) async {
    // A grid with one spacing in each direction says exactly what the panel's
    // centre-to-centre span is, so the screen reads it and does not ask. The
    // grid is the project's own data, not a default one.
    _project(panel: true);
    final p = AppState.instance.project!;
    p.setValue('model', 'xSpans', [5.4]);
    p.setValue('model', 'ySpans', [7.4]);
    await _pump(t);
    expect(find.textContaining('the project grid'), findsOneWidget);
    expect(find.text('5400 mm'), findsOneWidget);
    expect(find.textContaining('No panel is designed yet'), findsNothing);
  });

  testWidgets('a grid with several spacings does not pick a bay', (t) async {
    // Two spacings in a direction do not say which bay this panel is, so the
    // grid gives nothing and the typed value stands. Choosing the nearest
    // spacing would be a guess dressed as a project value.
    _project(panel: true);
    AppState.instance.project!.setValue('model', 'xSpans', [4.0, 6.0]);
    await _pump(t);
    expect(find.textContaining('entered on this screen'), findsWidgets);
    expect(find.textContaining('No panel is designed yet'), findsNothing);
  });

  testWidgets('the support state is asked for and designs the top steel', (
    t,
  ) async {
    _project(panel: true);
    await _pump(t);
    expect(find.text('continuous'), findsOneWidget);
    expect(find.text('Top steel at the support'), findsOneWidget);
  });

  testWidgets('without a support state the screen asks instead of assuming', (
    t,
  ) async {
    _project(panel: true);
    AppState.instance.project!.setValue('ribbed', 'support', '');
    await _pump(t);
    expect(find.textContaining('No panel is designed yet'), findsOneWidget);
    await _openUnset(t);
    expect(find.text('support state'), findsWidgets);
  });
}
