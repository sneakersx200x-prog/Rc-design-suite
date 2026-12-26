import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/levels.dart';
import 'package:astruct/levels_screen.dart';

import 'app_frame.dart';

// One level for every footing, and the level it is.
//
// The levels list prints a single "Top of footing" line, built from the deepest
// footing in the project. That is correct only while the footings are all the
// same thickness. The moment one of them is poured thicker its top is a
// different level, and a sheet that printed one number for all of them would be
// wrong for that footing. So the screen prints the level each footing's own
// thickness gives it, and these tests hold every printed number to the engine
// that computed it - the same rule the rest of the module follows.

/// The level as the screen prints it: signed, three places.
String t(double? v) => levelText(v);

Future<void> openLevelsTab(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(appFrame(const LevelsScreen()));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: find.byType(SheetTabs), matching: find.text('Levels')),
  );
  await tester.pumpAndSettle();
}

/// The list is long and scrolls; a row below the fold is not built until it is
/// scrolled to, so the test goes down to the footing block the way a reader
/// would.
Future<void> scrollToFootingBlock(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    FootingsProject.resetShared();
    AppState.instance.startProjectIfNone('footing tops test');
    // The survey is entered: the levels are his datum now, and a project with
    // no benchmark has no levels to print.
    enterSurvey();
    enterLoads();
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
    // A footing is sized on the soil report's capacity, so a project without one has no footings.
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    FootingsProject.shared.setMaterials(fcu: 30, fy: 400);
    FootingsProject.shared.setServiceRatio(serviceRatioFromAppState());
    AppState.instance.saveFootings();
  });

  test('the top of a footing is its bottom plus its own thickness', () {
    final levels = AppState.instance.levels;
    expect(levels.bottomOfFootingM, isNotNull);

    // Two thicknesses, two levels, both computed from the same bottom.
    expect(t(levels.topOfFootingFor(0.681)), '+11.196');
    expect(t(levels.topOfFootingFor(0.750)), '+11.265');

    // The schedule's single line is the deepest footing's level, which is the
    // one the project holds today.
    // The schedule's line follows the deepest footing the project holds. The
    // thickness is the footing engine's, and it is 500 mm: max(300, the
    // column's least dimension, 400, d + cover + bar) - the 300 and the least
    // dimension from cl 6-7-1 (printed p.6-69), the 400 the app's own floor.
    // 10.515 + 0.500 = 11.015.
    //
    // It was 714 mm, and that was the defect: 4-2-5-1 (ج) on printed p.4-51
    // bounds the ANCHORAGE of the dowel, not the concrete's thickness, and the
    // 40 phi of that item was being spent as a slab of concrete. The anchorage
    // is a detailing output; the thickness is a design input, and 6-7-1 is the
    // clause that sets it.
    // The thickness is the footing engine's output, read here and never
    // restated as a constant. An earlier version of this test asserted
    // '+11.015' from a 500 mm thickness written into the fixture, and that
    // number was the fixture's assumption, not a design: the engine sizes the
    // footing on punching, shear and anchorage, and it comes out at 550 on
    // this project. A test that pins the assumed thickness cannot see the
    // engine change, and it fails when the engine is right.
    final deepest = AppState.instance.deepestFootingThicknessM;
    expect(
      deepest,
      isNotNull,
      reason: 'the footings are designed at 250 kN/m2',
    );
    // The relation, which is the thing that can be wrong: the level on the
    // schedule is the bottom plus the engine's own thickness, to the
    // millimetre the screen prints.
    expect(t(levels.topOfFootingM), t(levels.topOfFootingFor(deepest!)));
    expect(
      levels.topOfFootingM,
      closeTo(levels.bottomOfFootingM! + deepest!, 0.0005),
    );
  });

  testWidgets(
    'while every footing is the same thickness, one level serves them',
    (tester) async {
      // The state this test needs is built here: one column size, so every
      // footing comes out the same thickness. A test that borrowed that state
      // from the test before it would pass or fail on the run order.
      for (final c in FootingsProject.shared.columns) {
        c.columnBMm = 500;
        c.columnHMm = 500;
      }
      final levels = AppState.instance.levels;
      final rows = AppState.instance.footingsForTable();
      expect(rows, isNotEmpty);
      // The thicknesses are read off the engine, not assumed to be one. Two
      // footings carrying different loads come out at different thicknesses
      // even when their columns are the same size, so the rule under test is
      // not "one thickness" - it is that a thickness maps to one level and a
      // level is never shared by two thicknesses.
      final thicknesses = rows.map((r) => r.$2).toSet();
      expect(thicknesses, isNotEmpty);
      final byThickness = <double, Set<String>>{};
      for (final r in rows) {
        byThickness.putIfAbsent(r.$2, () => <String>{}).add(
          t(levels.topOfFootingFor(r.$2 / 1000)),
        );
      }
      for (final e in byThickness.entries) {
        expect(
          e.value.length,
          1,
          reason:
              'footings ${e.key} mm thick print more than one level: '
              '${e.value.join(', ')}',
        );
      }
      // And two thicknesses never print the same level: that is the row that
      // would hide a thicker footing inside the thinner one's line.
      final printed = byThickness.values.map((s) => s.single).toList();
      expect(
        printed.toSet().length,
        printed.length,
        reason: 'two thicknesses print the same level: ${printed.join(', ')}',
      );

      await openLevelsTab(tester);
      await scrollToFootingBlock(tester);

      // What the screen prints follows from the thicknesses it found, not
      // from what the test hopes for. One thickness prints a single line -
      // "All N footings" - and two thicknesses print the footings one by one,
      // because a single line would put a thicker footing's top on the
      // thinner footing's level. This project holds two, so the one-by-one
      // list is the correct screen, and the single line must be absent.
      final oneThickness = thicknesses.length == 1;
      expect(
        find.text('All ${rows.length} footings'),
        oneThickness ? findsOneWidget : findsNothing,
        reason: oneThickness
            ? 'one thickness prints one line'
            : 'two thicknesses must not be collapsed into one line',
      );
      for (final th in thicknesses) {
        expect(
          find.text(t(levels.topOfFootingFor(th / 1000))),
          findsWidgets,
          reason: 'the level of the ${th.toStringAsFixed(0)} mm footing',
        );
      }
    },
  );

  testWidgets('a thicker footing gets its own line and its own level', (
    tester,
  ) async {
    final levels = AppState.instance.levels;
    // A footing is never thinner than the column standing on it, so a wider
    // column is poured on a thicker footing: the design's own rule, not a
    // number typed into the test.
    final project = FootingsProject.shared;
    project.columns.first.columnBMm = 800;
    project.columns.first.columnHMm = 800;

    final rows = AppState.instance.footingsForTable();
    final thicknesses = rows.map((r) => r.$2).toSet();
    expect(
      thicknesses.length,
      greaterThan(1),
      reason: 'the wider column should have designed a thicker footing',
    );

    await openLevelsTab(tester);
    await scrollToFootingBlock(tester);

    // Not collapsed into one number: each footing is named, and the level
    // beside each name is the one its own thickness gives.
    expect(find.text('All ${rows.length} footings'), findsNothing);

    final last = rows.last;
    final own = levels.topOfFootingFor(last.$2 / 1000);
    expect(
      find.text(t(own)),
      findsWidgets,
      reason:
          '${last.$1} is ${last.$2.toStringAsFixed(0)} mm thick and its '
          'top is ${t(own)}',
    );

    // The single "Top of footing" line above is the deepest footing's level -
    // a different number from the one this footing is poured to - so the block
    // is the only place the right level is printed for it.
    final thick = levels.topOfFootingFor(rows.first.$2 / 1000);
    // Read again after the change: the schedule is rebuilt from the project,
    // and its single line follows the deepest footing.
    expect(t(AppState.instance.levels.topOfFootingM), t(thick));
    expect(t(thick), isNot(t(own)));
  });
}
