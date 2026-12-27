// The charts room has to open, draw, and move with the design.
//
// The two diagrams are a painter each, so a build that throws or a chart that
// draws the wrong section would not fail anything else in the suite. These pump
// the screen, read what it printed, and change the section on the spot.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/charts_design_iso.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

import 'full_project_fixture.dart';

import 'schedule_materials_fixture.dart';

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

void main() {
  // The room designs its column groups on its own isolate. A widget test's clock
  // does not run an isolate, so the design is computed inline here and the
  // screen's behaviour is the same; the app itself never takes this path.
  setUp(() {
    chartsDesignInline = true;
    resetChartsDesignCacheForTest();
  });
  tearDown(() {
    chartsDesignInline = false;
    resetChartsDesignCacheForTest();
  });

  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  setUpAll(_loadManrope);

  setUp(() async {
    // A screen that writes an edit writes it into the open project, so the
    // tests need one open - a real store on a temporary directory, the same way
    // the persistence tests do it.
    final tmp = await Directory.systemTemp.createTemp('charts-test');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = await AppState.instance.store.create('charts');
    // The grades and the seven loads: the chart draws the column the project
    // designs, and a project with no grades designs nothing - the grades are the
    // project's, and the screen reads its config from the project, so a test
    // that wants a curve has to give it a building to draw. Written into the
    // store's own project, so an edit the screen saves lands where the store
    // reads it.
    final project = AppState.instance.project!;
    project.setValue('slab', 'fcu', 30);
    project.setValue('slab', 'fy', 400);
    putHisLoads(project);
    // The grades as well as the loads. The column engine refuses a building
    // whose grade is not entered - there is no fallback to the app's own 30/400
    // any more, on purpose - so a project with the loads and no grade draws a
    // refusal card where the curve should be, and every finder below is empty.
    AppState.instance.project!
      ..setValue('slab', 'fcu', 30)
      ..setValue('slab', 'fy', 400);
  });

  testWidgets('the room settles while its design is on another isolate', (
    tester,
  ) async {
    // The app's own path: the design runs on an isolate. `pumpAndSettle` here is
    // the thing that used to hang - the screen designed every column group
    // inside build, and the settle waited for frames that never stopped coming.
    chartsDesignInline = false;
    resetChartsDesignCacheForTest();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ChartsScreen()));
    // The settle itself is the assertion: before the fix this line never
    // returned. Whether the design has landed by now is a race - a fast machine
    // can finish the isolate inside the settle - so nothing here depends on it.
    await tester.pumpAndSettle();

    // Give the isolate a real turn, the way the app does when it opens, and
    // then the room draws the chart.
    await tester.runAsync(
      () => warmChartsDesign(
        AppState.instance.model,
        overrides: const {},
        config: ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
          fcu: materialsFromAppState().fcu,
          fy: materialsFromAppState().fy,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Designing the column groups'),
      findsNothing,
      reason: 'the design lands and the chart replaces the waiting line',
    );
    expect(find.text('WHAT-IF'), findsWidgets);
    chartsDesignInline = true;
  });

  testWidgets('a design that never comes back does not leave the room waiting', (
    tester,
  ) async {
    // The question the isolate raises: if the isolate throws or never returns,
    // does the room sit on "Designing..." for ever - the same freeze with a
    // progress line? It waits eight seconds and then designs on this thread,
    // which is what the room did before the isolate existed.
    chartsDesignInline = false;
    chartsDesignStall = true;
    resetChartsDesignCacheForTest();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ChartsScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Designing the column groups'), findsOneWidget);

    // The eight seconds pass on the test's own clock.
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();

    chartsDesignStall = false;
    chartsDesignInline = true;
    expect(
      find.textContaining('Designing the column groups'),
      findsNothing,
      reason: 'the room stops waiting and draws, late rather than never',
    );
    expect(find.text('WHAT-IF'), findsWidgets);
  });

  testWidgets('opens on the governing column and draws its curve', (
    tester,
  ) async {
    final design = convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design;
    var worst = design.groups.first;
    var worstU = 0.0;
    for (final g in design.groups) {
      final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
      if (u > worstU) {
        worstU = u;
        worst = g;
      }
    }

    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChartsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // The picker carries the governing row, and the diagram was built.
    // The room opens on the governing row: the curve it drew is that row's.

    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<InteractionPainter>()
        .toList();
    expect(painter, isNotEmpty, reason: 'the M-N diagram was not drawn');
    final curve = painter.first.curve;
    expect(curve.points.length, greaterThan(10));

    // The diagram closes on its own section's axial capacity, and the point it
    // plotted is a real row's: the magnified axial of one of the design's rows,
    // with that row's equivalent moment.
    expect(curve.axialCapacityKN, closeTo(curve.section.axialCapacityKN, 1e-9));
    final plotted = design.groups.where(
      (g) =>
          (g.pdKN - painter.first.nKN).abs() < 1e-6 &&
          (g.mEqXKNm - painter.first.mKNm).abs() < 1e-6,
    );
    expect(
      plotted,
      isNotEmpty,
      reason: 'the plotted point is not any row\'s (equivalent moment, magnified axial)',
    );
    // And the verdict drawn is the verdict the curve gives for that point.
    expect(
      painter.first.inside,
      curve.contains(painter.first.mKNm, painter.first.nKN),
    );

    // The biaxial tab draws its own chart from the row.
    await tester.tap(find.text('BIAXIAL'));
    await tester.pumpAndSettle();
    final biaxial = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<BiaxialPainter>()
        .toList();
    expect(biaxial, isNotEmpty);
    expect(biaxial.first.contour.utilisation, closeTo(worst.bendingUtil, 1e-9));
  });

  testWidgets('the header and the badge print one reading of one demand', (
    tester,
  ) async {
    final design = convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design;
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChartsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<InteractionPainter>()
        .first;
    final read = painter.curve.demandAt(painter.mKNm, painter.nKN);

    // The line under the code and the badge are the same number to the digit
    // they share: three places in the header, two in the badge.
    expect(
      find.textContaining(
        'the curve reads ${read.utilisation.toStringAsFixed(3)}',
      ),
      findsOneWidget,
      reason: 'the header has to carry the curve\'s own reading',
    );
    // The badge carries the same reading, unless the ring itself is outside the
    // code's band: a ring under the minimum is named rather than read as a
    // capacity, and the number stays in the header above, in the same line the
    // screen already prints. This row's ring is 0.79% of a 450x450 against the
    // 0.80% minimum of cl. 6-4-7(a) p.6-55, so the badge says UNDER-MINIMUM and
    // printing a capacity beside it would read as one.
    final steelPct =
        painter.curve.section.steelAreaMm2 /
        painter.curve.section.grossAreaMm2 *
        100;
    if (steelPct < design.config.muMin * 100) {
      expect(
        find.textContaining('UNDER-MINIMUM'),
        findsWidgets,
        reason: 'a ring under the minimum is named, not read as a capacity',
      );
    } else {
      expect(
        find.textContaining('${read.utilisation.toStringAsFixed(2)}×'),
        findsWidgets,
        reason: 'the badge has to carry the same reading',
      );
    }
    // And the row's own check is printed beside it, named as the row's.
    expect(find.textContaining('the row checks'), findsWidgets);
    expect(find.textContaining('governed by'), findsWidgets);
    // The row the point came from is the row the screen designed.
    final plotted = design.groups.where(
      (g) =>
          (g.pdKN - painter.nKN).abs() < 1e-6 &&
          (g.mEqXKNm - painter.mKNm).abs() < 1e-6,
    );
    expect(plotted, isNotEmpty);
  });

  testWidgets(
    'a ring over the code maximum is outside, whatever the curve says',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 7200);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: ChartsScreen()));
      await tester.pumpAndSettle();

      // The what-if ring, turned on and walked up past the ceiling.
      await tester.tap(find.text('WHAT-IF'));
      await tester.pumpAndSettle();
      expect(find.textContaining('WHAT-IF'), findsWidgets);

      final plus = find.text('+');
      expect(plus, findsOneWidget);
      // Up to the ceiling the row actually has, not a fixed number of taps.
      // Thirty taps was a distance, and it reached 4% of the 500x500 the room
      // used to open on and only 3.8% of the 450x450 it opens on now; the
      // ceiling is the row's own steelMaxPct, which is not 4% for every column.
      final overMax = find.textContaining('-column maximum');
      var taps = 0;
      while (overMax.evaluate().isEmpty && taps < 80) {
        await tester.tap(plus);
        await tester.pump();
        taps++;
      }
      await tester.pumpAndSettle();

      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<InteractionPainter>()
          .first;
      final pct =
          painter.curve.section.steelAreaMm2 /
          painter.curve.section.grossAreaMm2 *
          100;
      expect(pct, greaterThan(4.0));
      // The verdict is about the steel, and it says so in the same line.
      expect(
        // The sentence names the column's own position - interior, edge or
        // corner - because the ceiling differs for each (cl. 6-4-7, Table 6-7).
        // What the test is about is that the over-max ring is named at all.
        find.textContaining('-column maximum'),
        findsWidgets,
        reason: 'a ring the code does not allow is not a section that carries',
      );
      expect(find.textContaining('WHAT-IF'), findsWidgets);
    },
  );

  testWidgets('changing the section moves the curve and the point', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChartsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    InteractionPainter painterNow() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<InteractionPainter>()
        .first;

    final before = painterNow().curve;
    final sectionBefore = before.section;

    // The section field, the first one in the panel: type a bigger b.
    final fields = find.byType(TextField);
    expect(fields, findsWidgets);
    await tester.enterText(
      fields.first,
      '${sectionBefore.depthMm.round() + 100}',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    // The edit is a design edit: it goes into the project and the row is
    // designed again on the new section, after the screen's own debounce.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    final after = painterNow().curve;
    expect(after.section.depthMm, sectionBefore.depthMm + 100);
    // And the point moved with it: the section under the point is the one the
    // row now carries, not a second section beside it.
    expect(painterNow().curve.section.depthMm, after.section.depthMm);
    // The curve itself moved: a bigger section carries more axial and more
    // moment, and it is not the same polyline redrawn.
    expect(after.axialCapacityKN, greaterThan(before.axialCapacityKN));
    expect(after.momentCapacityAt(0), greaterThan(before.momentCapacityAt(0)));
  });

  testWidgets('the diagram says what bounds it, and measures itself', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChartsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Which of the three limits decides this column, in words.
    expect(find.textContaining('the diagram is bounded by'), findsOneWidget);
    // The curve's own measure: how many points, and the range and unit each way.
    final measure = find.textContaining('points');
    expect(measure, findsOneWidget);
    final text = tester.widget<Text>(measure).data!;
    expect(text, contains('kN·m'));
    expect(text, contains('kN'));
    expect(text, contains('M 0…'));
  });

  testWidgets('touching the diagram reads the curve at that axial', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChartsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Nothing is probed until a finger lands on the diagram.
    expect(find.textContaining('probe:'), findsNothing);

    final chart = find.byKey(const ValueKey('mn-chart'));
    expect(chart, findsOneWidget);
    final box = tester.getRect(chart);
    await tester.tapAt(Offset(box.center.dx, box.top + box.height * 0.55));
    await tester.pumpAndSettle();

    final probe = find.textContaining('probe:');
    expect(probe, findsOneWidget);
    final text = tester.widget<Text>(probe).data!;
    expect(text, contains('kN'));
    expect(text, contains('kN·m'));
    // The read is a number, not a placeholder.
    expect(text, isNot(contains('NaN')));
    expect(text, isNot(contains('Infinity')));
  });

  testWidgets(
    'the screen says the point is the load, and what-if is not a design',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 7200);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ChartsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // The question he will ask first, answered on the screen.
      expect(
        find.textContaining('it does not move when the steel changes'),
        findsOneWidget,
      );
      // And the ring he tries on is labelled as not a design, once it is on.
      expect(find.textContaining('WHAT-IF is not a design'), findsNothing);
      await tester.ensureVisible(find.text('WHAT-IF'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('WHAT-IF'));
      await tester.pumpAndSettle();
      expect(find.textContaining('WHAT-IF is not a design'), findsOneWidget);
    },
  );

  testWidgets('the chip the header names is the chip on screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChartsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // The header names a row; that row's chip has to be visible, not parked
    // off the end of the strip while three other chips sit under his thumb.
    final header = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere(
          (t) => t.contains('×') && t.contains('mm') && t.contains('·'),
        );
    final code = header.split('·').first.trim();
    final chip = find.textContaining(code);
    expect(chip, findsWidgets, reason: 'the header names $code');
    expect(
      chip.hitTestable(),
      findsWidgets,
      reason:
          'the chip for $code is off screen while the header talks about it',
    );

    // Whole, not half: a chip parked on the edge shows the header's code and
    // loses the section after it.
    final strip = tester.getRect(
      find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
    );
    final label = tester.getRect(chip.first);
    expect(
      label.left,
      greaterThanOrEqualTo(strip.left - 0.5),
      reason: 'the left of "$code" is cut off by the strip edge',
    );
    expect(
      label.right,
      lessThanOrEqualTo(strip.right + 0.5),
      reason: 'the right of "$code" is cut off by the strip edge',
    );
  });

  testWidgets('every chip on the strip has room for its own name', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChartsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final strip = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    expect(strip, findsOneWidget);
    final chips = find.descendant(
      of: strip,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Text &&
            RegExp(r'^[A-Z]\d+-G\d+\s+\d+×\d+$').hasMatch(w.data ?? ''),
      ),
    );
    expect(chips, findsWidgets, reason: 'the strip drew no chips');

    // A name that does not fit its own chip is a name he reads short: the chip
    // "C2-G1 450×45" is not C2-G1 450×450. The measurement is the one the
    // painter makes, not a guess from the picture.
    for (var i = 0; i < chips.evaluate().length; i++) {
      final f = chips.at(i);
      final name = tester.widget<Text>(f).data!;
      final box = tester.getRect(
        find.ancestor(of: f, matching: find.byType(Container)).first,
      );
      final text = tester.getRect(f);
      expect(
        text.width,
        lessThanOrEqualTo(box.width - 2 * 12 + 0.5),
        reason: '"$name" is wider than the chip that holds it',
      );
      final painter = TextPainter(
        text: TextSpan(text: name, style: tester.widget<Text>(f).style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.of(tester.element(f)).textScaler,
        maxLines: 1,
      )..layout();
      expect(
        painter.didExceedMaxLines,
        isFalse,
        reason: '"$name" needs more than the one line the chip gives it',
      );
    }
  });

  testWidgets('the selected chip is whole at the first and the last column', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ChartsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final strip = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    final stripRect = tester.getRect(strip);
    final chips = find.descendant(
      of: strip,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Text &&
            RegExp(r'^[A-Z]\d+-G\d+\s+\d+×\d+$').hasMatch(w.data ?? ''),
      ),
    );
    expect(chips, findsWidgets);

    String header() => tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere(
          (t) => t.contains('×') && t.contains('mm') && t.contains('·'),
        )
        .split('·')
        .first
        .trim();

    // The chip the header names has to be whole, wherever in the strip it is:
    // the faded edge may only ever be a neighbour, never the selection.
    void selectedIsWhole(String when) {
      final code = header();
      final chip = find.descendant(
        of: strip,
        matching: find.textContaining(code),
      );
      expect(chip, findsWidgets, reason: '$when: no chip for $code');
      final r = tester.getRect(chip.first);
      expect(
        r.left,
        greaterThanOrEqualTo(stripRect.left - 0.5),
        reason: '$when: the selected chip $code runs off the left edge',
      );
      expect(
        r.right,
        lessThanOrEqualTo(stripRect.right + 0.5),
        reason: '$when: the selected chip $code runs off the right edge',
      );
    }

    // Walk to the first column.
    for (var i = 0; i < 30; i++) {
      final live = chips.hitTestable();
      final before = header();
      await tester.tap(live.first);
      await tester.pumpAndSettle();
      selectedIsWhole('walking left, step $i');
      if (header() == before) break;
    }
    final firstCode = header();
    expect(firstCode, startsWith('C'));
    selectedIsWhole('at the first column');

    // And to the last.
    for (var i = 0; i < 40; i++) {
      final live = chips.hitTestable();
      final before = header();
      await tester.tap(live.last);
      await tester.pumpAndSettle();
      selectedIsWhole('walking right, step $i');
      if (header() == before) break;
    }
    expect(
      header(),
      isNot(firstCode),
      reason: 'the walk never reached another column',
    );
    selectedIsWhole('at the last column');
  });
}
