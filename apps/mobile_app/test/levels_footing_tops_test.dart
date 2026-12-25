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
    final deepest = AppState.instance.deepestFootingThicknessM;
    expect(
      deepest,
      isNotNull,
      reason: 'the footings are designed at 250 kN/m2',
    );
    expect(t(levels.topOfFootingM), t(levels.topOfFootingFor(deepest!)));
    expect(t(levels.topOfFootingM), '+11.015');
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
      final thicknesses = rows.map((r) => r.$2).toSet();
      expect(
        thicknesses.length,
        1,
        reason:
            'this test is the all-the-same case; the project holds '
            '${thicknesses.length} thicknesses',
      );

      await openLevelsTab(tester);
      await scrollToFootingBlock(tester);

      // The number on the screen is the engine's number, printed once.
      expect(find.text('All ${rows.length} footings'), findsOneWidget);
      expect(
        find.text(t(levels.topOfFootingFor(rows.first.$2 / 1000))),
        findsWidgets,
      );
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
