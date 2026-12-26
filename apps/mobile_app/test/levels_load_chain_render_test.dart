@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/levels.dart';
import 'package:astruct/levels_screen.dart';
import 'package:astruct/load_chain_screen.dart';
import 'package:astruct/footing_screen.dart';

import 'package:astruct/design/sheet_scaffold.dart';

import 'app_frame.dart';

// The two screens, rendered, with the numbers on them held against the engines
// that produced them.
//
// A screen that prints a plausible number the engine did not compute is the
// defect this whole round is about, so every figure checked here is read off
// the engine and looked for on the screen as text. The pictures are recorded
// beside them so the layout is seen and not assumed.

/// The reference images, beside every other golden in the repository. The path
/// is absolute so the writer and the comparator mean the same file: a relative
/// one is read against the test file's own folder, which is one level below the
/// folder it was written to.
Directory _shots() {
  final dir = Directory('${Directory.current.path}/test/goldens');
  return dir.existsSync()
      ? dir
      : Directory.systemTemp.createTempSync('astruct-shots');
}

void main() {
  setUp(() {
    // The project the screens read. Nothing is written to a file: AppState
    // holds it in memory for the test.
    //
    // The survey is entered, because a screen with no datum is a screen of
    // dashes now: the mark's level, its backsight and the two readings are
    // inputs, and the app says so rather than computing a building off the
    // numbers it opened on. A project the engineer has set up is what these
    // pictures are of.
    AppState.instance.startProjectIfNone('levels test');
    enterSurvey();
    // And the design inputs the footings screen refuses to design without:
    // exposure, aggregate, the four covers, the fire period, the slab's
    // thickness, f_cu and f_y, and the haunch. A project without them is a
    // project with no design, and the screen says so instead of designing on
    // the app's own numbers.
    AppState.instance.touch('cover', 'exposure', 'carbonation');
    AppState.instance.touch('cover', 'aggregate', 'carbonate');
    for (final k in ['slab', 'beam', 'column', 'footing']) {
      AppState.instance.touch('cover', k, k == 'footing' ? 50.0 : 25.0);
    }
    AppState.instance.touch('cover', 'fireHours', 2.0);
    AppState.instance.touch('cover', 'slabThickness', 140.0);
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
    // The areal loads: without them the chain is not drawn at all - the screen
    // says so in words - so every area below it reads zero and the test that
    // held C1's area to the engine was comparing against a chain that never
    // existed. The tag kept it from running, so nobody saw it.
    enterLoads();
    // And the footing inputs: without q_all and the founding depth the footings
    // screen designs nothing and prints no rows, so the row this test holds up
    // did not exist to be found.
    enterFootingInputs();
    AppState.instance.touch('footings', 'haunchSingle', 400.0);
    AppState.instance.touch('footings', 'haunchCombined', 300.0);
    // And the loads. The chain screen refuses without them - "the project has no
    // the dead load ... and the live load" - so the test that looks for its
    // edges on screen has to enter what the screen says it is missing.
    enterLoads();
    // And the soil report's pressure, the founding depth and the two grades the
    // footings design refuses without - the screen names which are missing, and
    // this is that list.
    enterFootingInputs();
  });

  testWidgets('the levels screen prints the levels the engine computed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(appFrame(const LevelsScreen()));
    await tester.pumpAndSettle();

    final levels = AppState.instance.levels;
    // The first number the survey gives, on the tab that is open. The rest of
    // the schedule is on the Levels tab and is held to the engine's own values
    // in levels_test, which compares them number by number.
    //
    // The survey tab is longer than one screen now that the flat-site block is
    // on it, so the test scrolls to the figures the way a reader does instead
    // of asserting about a row that was never built.
    // Scrolled to the figure rather than by a fixed number of pixels: the
    // survey tab grew, and a drag of 700 now stops above the numbers, which is
    // what the first assertion here was measuring - a scroll position, not a
    // level.
    await tester.scrollUntilVisible(
      find.text(levelText(levels.instrumentHeightM)),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text(levelText(levels.instrumentHeightM)), findsWidgets);

    // Back to the top before the picture. The golden is the tab as a reader
    // opens it, and a capture taken mid-scroll cuts the first card in half -
    // which is what the old master's replacement showed.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await tester.pumpAndSettle();

    final dir = _shots();
    await expectLater(
      find.byType(LevelsScreen),
      matchesGoldenFile('${dir.path}/levels_survey.png'),
    );

    // Back to the top before leaving the tab, so the list below is recorded
    // from where a reader opens it.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 700));
    await tester.pumpAndSettle();

    // The list of every level, from the same object.
    await tester.tap(
      find.descendant(
        of: find.byType(SheetTabs),
        matching: find.text('Levels'),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LevelsScreen),
      matchesGoldenFile('${dir.path}/levels_list.png'),
    );

    // The section, drawn from that list.
    await tester.tap(
      find.descendant(
        of: find.byType(SheetTabs),
        matching: find.text('Section'),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LevelsScreen),
      matchesGoldenFile('${dir.path}/levels_section.png'),
    );
  });

  testWidgets('the load chain screen shows the edges the chain built', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(appFrame(const LoadChainScreen()));
    await tester.pumpAndSettle();

    final chain = AppState.instance.buildingChain.storeys[0].chain;
    // C1's own numbers, as the chain computed them.
    final paths = chain.pathsTo('C1');
    final area = paths.fold(0.0, (a, p) => a + p.areaM2);
    expect(find.text(area.toStringAsFixed(3)), findsWidgets);
    // And the route a reader is meant to be able to name.
    expect(find.textContaining('via'), findsWidgets);

    final dir = _shots();
    await expectLater(
      find.byType(LoadChainScreen),
      matchesGoldenFile('${dir.path}/load_chain_columns.png'),
    );

    // A panel, read the other way: the same edges, from the slab end.
    await tester.tap(find.text('Panels').last);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LoadChainScreen),
      matchesGoldenFile('${dir.path}/load_chain_panels.png'),
    );

    await tester.tap(find.text('Totals').last);
    await tester.pumpAndSettle();
    expect(find.text(chain.panelTotalKN!.toStringAsFixed(2)), findsWidgets);
    await expectLater(
      find.byType(LoadChainScreen),
      matchesGoldenFile('${dir.path}/load_chain_totals.png'),
    );
  });

  testWidgets('the footings screen starts from the model\'s columns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // The rows are the model's, on the load the chain gives them. The project
    // seeded its footings when it opened - before this test's loads existed -
    // and a row designed on nothing prints Pu 0 under a pad at the minimum
    // size, which is what the master of this picture was recording. Entered
    // here rather than in setUp so the levels and the chain pictures above are
    // the pictures they were.
    enterFootingsFromModel();

    await tester.pumpWidget(appFrame(const FootingScreen()));
    await tester.pumpAndSettle();

    // The row list is the INPUTS tab, so the row is looked for on the tab it
    // lives on: the assert used to run before the tap and could never find it.
    await tester.tap(find.text('INPUTS').last);
    await tester.pumpAndSettle();
    // The first row is C1, on the load the chain gives it, and it says its
    // moment has not been entered rather than printing a zero.
    expect(find.text('C1'), findsWidgets);

    final dir = _shots();
    await expectLater(
      find.byType(FootingScreen),
      matchesGoldenFile('${dir.path}/footings_from_model.png'),
    );
  });
}
