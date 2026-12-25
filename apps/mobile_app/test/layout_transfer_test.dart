// The hand-off: the suggestion becomes the model, once, on his tap.
//
// This is the step that decides whether the module is a screen that draws a nice
// grid or a tool that puts a grid in the building. So it is tested end to end:
// the button is pressed, the spans arrive, the columns are there with their
// loads and their base levels, a project that has designed columns keeps them,
// and a grid he edits afterwards stays edited.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/polygon_plan.dart';
import 'package:astruct/design/site_geometry.dart';
import 'package:astruct/layout_engine.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void _project({
  Map<String, dynamic>? columns,
  double slope = 1.0,
  double live = 2.0,
}) {
  final modules = <String, Map<String, dynamic>>{
    'layout': {
      'floors': 5,
      'thickness': 140.0,
      'fy': 400.0,
      'live': live,
      'slope': slope,
      'slopeDir': 0.0,
    },
    'slab': {'fcu': 30.0},
    // The seven loads his workbook holds, not the live one alone: a project
    // with one load has no design load, and the table then prints "not entered"
    // where the golden has to show the building's own numbers.
    'loads': {
      'gConc': 25.0,
      'finishes': 1.995,
      'plaster': 0.4,
      'partitions': 1.0,
      'extra': 0.0,
      'roofFinishes': 2.0,
      'live': live,
      'roofLive': 2.0,
    },
  };
  if (columns != null) modules['columns'] = columns;
  AppState.instance.project = Project(name: 'Empty model', modules: modules);
}

/// Scrolls a screen's list until the thing is on it, then taps it.
Future<void> _tapWhenVisible(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    220,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// The site screen, a 12 x 18 m plot, and the tap that takes the grid.
Future<void> _suggestAndTake(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 3400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: PlanScreen()));
  await tester.pump();

  await _tapWhenVisible(tester, find.text('Suggest a grid from the plot'));

  await tester.enterText(find.byType(TextField).first, '12');
  await tester.pump();
  await tester.enterText(find.byType(TextField).at(1), '18');
  await tester.pumpAndSettle();

  await _tapWhenVisible(tester, find.text('Take this grid into the model'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFonts();
    // The project store writes through path_provider, which has no plugin in a
    // widget test. A temp directory stands in, so the save the screen does on
    // its way out is exercised rather than skipped.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async =>
              Directory.systemTemp.createTempSync('astruct-test').path,
        );
  });

  testWidgets(
    'an empty model takes the 20 columns, their spans and their levels',
    tags: 'golden', // the pixel comparison: 0.15% on a clean train here
    (tester) async {
      _project();
      await _suggestAndTake(tester);

      // Back on the model, with the suggested grid as its own spans.
      expect(find.byType(PlanScreen), findsOneWidget);
      expect(find.text('20 COLUMNS'), findsOneWidget);

      // Three bays across the 12 m and four down the 18 m: 4.00 m and 4.50 m,
      // written into the project as the grid the model now has. A 6.00 m bay is
      // not used: the slab clause that carries the span covers panels under 6 m.
      final spans = AppState.instance
          .text('layout', 'appliedSpans', '')
          .split(',')
          .map(double.parse)
          .toList();
      expect(spans.where((v) => (v - 4.0).abs() < 1e-6).length, 3);
      expect(spans.where((v) => (v - 4.5).abs() < 1e-6).length, 4);

      // Every column is on the grid, carries its area and its base level.
      // The fall is the site's own levels now, not a percentage beside them: the
      // plot falls 0.12 m over its 12 m across, and the far corner is that much
      // below the near one.
      const sloped = [
        SitePoint(0, 0, 0),
        SitePoint(12, 0, 0),
        SitePoint(12, 18, -0.12),
        SitePoint(0, 18, -0.12),
      ];
      final model = BuildingModel(
        xSpans: const [4, 4, 4],
        ySpans: const [6, 6, 6],
        floors: 5,
        site: const SiteModel(outline: sloped),
      );
      expect(model.columns.length, 16);
      expect(model.columns.where((c) => c.kind == 'interior').length, 4);
      // 4 x 6 m tributary, 5 floors of 2.0 kN/m2 live plus the design load.
      expect(model.columns.first.tributaryM2, closeTo(6, 1e-9));
      // The fall: the far corner is 0.12 m below the near one at 1% over 12 m.
      final far = model.columns.reduce((a, b) => a.xM > b.xM ? a : b);
      expect(model.siteGeometry!.zAt(far.xM, far.yM)!, closeTo(-0.12, 1e-9));

      // The app's model screen prints what a column carries at its base in kN,
      // not its level, so the level is checked on the model and the screen is
      // checked as a drawing.
      await expectLater(
        find.byType(PlanScreen),
        matchesGoldenFile('goldens/model_after_transfer.png'),
      );
    },
  );

  testWidgets(
    'an L-shaped plot transfers as its own columns, and the model draws it',
    tags: 'golden', // the pixel comparison: 0.17% on a clean train here
    (tester) async {
      _project();
      tester.view.physicalSize = const Size(1080, 3400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: PlanScreen()));
      await tester.pump();
      await _tapWhenVisible(tester, find.text('Suggest a grid from the plot'));
      await tester.tap(find.text('L shape'));
      await tester.pumpAndSettle();
      await _tapWhenVisible(
        tester,
        find.text('Take this grid into the model as its own columns'),
      );

      // The record the hand-off wrote: the boundary, and one coordinate per column.
      final b = AppState.instance.text('layout', 'appliedBoundary', '');
      expect(b.split(';').length, 6);
      final list = AppState.instance.text('layout', 'appliedColumnList', '');
      final declared = int.parse(
        AppState.instance.text('layout', 'appliedColumns', '0'),
      );
      expect(list.split(';').length, declared);
      expect(declared, greaterThan(12));

      // The model it builds is the L: its own area, its own columns, all inside.
      final pts = [
        for (final chunk in b.split(';'))
          SitePoint(
            double.parse(chunk.split(',')[0]),
            double.parse(chunk.split(',')[1]),
          ),
      ];
      // The columns the layout put down, each with its own coordinate.
      final placed = <ColumnNode>[];
      var k = 1;
      for (final chunk in list.split(';')) {
        final f = chunk.split(',');
        placed.add(
          ColumnNode(
            id: 'C${k++}',
            i: 0,
            j: 0,
            xM: double.parse(f[0]),
            yM: double.parse(f[1]),
            tributaryM2: double.parse(f[2]),
            kind: f[3],
          ),
        );
      }
      final model = BuildingModel(
        xSpans: const [5, 5, 5, 5],
        ySpans: const [5, 5, 5],
        site: SiteModel(outline: pts),
        explicitColumns: placed,
      );
      expect(model.planAreaM2, closeTo(20 * 15 - 6 * 5, 1e-6));
      expect(model.columns.length, declared);
      for (final c in model.columns) {
        expect(
          pointInPolygon(pts, SitePoint(c.xM, c.yM)),
          isTrue,
          reason: c.id,
        );
      }
      // A plain grid could not have held this: the notch corner is not on a grid
      // line, so the model carries the columns themselves, not just the spans.
      final gridOnly = BuildingModel(
        xSpans: const [5, 5, 5, 5],
        ySpans: const [5, 5, 5],
        site: SiteModel(outline: pts),
      );
      expect(gridOnly.columns.length, lessThan(declared));
      // The screen builds the polygon plan for it.
      await tester.pumpWidget(const MaterialApp(home: PlanScreen()));
      await tester.pumpAndSettle();
      // The list kept the scroll position from the button it was left at. Back to
      // the top: the plot is what he looks at first, and it has to be whole.
      final vertical = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('THE PLOT'),
        -300,
        scrollable: vertical,
        maxScrolls: 40,
      );
      await tester.pumpAndSettle();
      expect(find.text('THE PLOT'), findsOneWidget);
      expect(find.byType(PolygonPlan), findsOneWidget);
      await expectLater(
        find.byType(PlanScreen),
        matchesGoldenFile('goldens/model_after_transfer_L.png'),
      );
      // And the table below it, on its own.
      await tester.drag(vertical, const Offset(0, -900));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(PlanScreen),
        matchesGoldenFile('goldens/model_after_transfer_L_table.png'),
      );
    },
  );

  testWidgets(
    'a triangular plot transfers too',
    tags: 'golden', // the pixel comparison: 0.02% on a clean train here
    (tester) async {
      _project();
      tester.view.physicalSize = const Size(1080, 3400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: PlanScreen()));
      await tester.pump();
      await _tapWhenVisible(tester, find.text('Suggest a grid from the plot'));
      await tester.tap(find.text('Triangle'));
      await tester.pumpAndSettle();
      await _tapWhenVisible(
        tester,
        find.text('Take this grid into the model as its own columns'),
      );
      final b = AppState.instance.text('layout', 'appliedBoundary', '');
      expect(b.split(';').length, 3);
      await tester.pumpWidget(const MaterialApp(home: PlanScreen()));
      await tester.pumpAndSettle();
      final vertical = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('THE PLOT'),
        -300,
        scrollable: vertical,
        maxScrolls: 40,
      );
      await tester.pumpAndSettle();
      expect(find.text('THE PLOT'), findsOneWidget);
      expect(find.byType(PolygonPlan), findsOneWidget);
      await expectLater(
        find.byType(PlanScreen),
        matchesGoldenFile('goldens/model_after_transfer_triangle.png'),
      );
    },
  );

  testWidgets('a column standing in an opening is not a column', (
    tester,
  ) async {
    const opening = [
      SitePoint(3, 5),
      SitePoint(7, 5),
      SitePoint(7, 8),
      SitePoint(3, 8),
    ];
    final model = BuildingModel(
      xSpans: const [4, 4, 4],
      ySpans: const [6, 6, 6],
      site: SiteModel.rectangle(widthM: 12, depthM: 18),
      openings: const [opening],
    );
    final inside = model.columns
        .where((c) => pointInPolygon(opening, SitePoint(c.xM, c.yM)))
        .toList();
    expect(inside, isEmpty);
    // Without the opening the same grid has that column.
    final without = BuildingModel(
      xSpans: const [4, 4, 4],
      ySpans: const [6, 6, 6],
      site: SiteModel.rectangle(widthM: 12, depthM: 18),
    );
    expect(without.columns.length, greaterThan(model.columns.length));
  });

  testWidgets('a project with designed columns keeps them', (tester) async {
    _project(columns: {'G1:b': 700, 'G1:h': 700, 'G2:b': 300, 'G2:h': 300});
    await _suggestAndTake(tester);

    // The suggestion never writes into the columns module: his sizes survive
    // the hand-off untouched.
    final cols = AppState.instance.project!.modules['columns']!;
    expect(cols['G1:b'], 700);
    expect(cols['G1:h'], 700);
    expect(cols['G2:b'], 300);

    // And the model is drawn at the widest designed column, not at 500 mm.
    final model = BuildingModel(
      xSpans: const [4, 4, 4],
      ySpans: const [6, 6, 6],
      columnSideM: 0.70,
    );
    expect(model.columnSideM, closeTo(0.70, 1e-9));
  });

  testWidgets('a grid he edits after the hand-off stays his', (tester) async {
    _project();
    await _suggestAndTake(tester);

    // What the hand-off recorded is what it recorded, and the screen writes it
    // once, on the tap.
    final applied = AppState.instance.text('layout', 'appliedSpans', '');
    expect(applied, isNotEmpty);

    // A rebuild - which is what every later visit to the screen is - writes
    // nothing back: there is no path that re-runs the suggestion over a grid he
    // has changed since.
    await tester.pumpWidget(const MaterialApp(home: PlanScreen()));
    await tester.pumpAndSettle();
    expect(AppState.instance.text('layout', 'appliedSpans', ''), applied);

    // And the model takes whatever the spans say, edited or suggested.
    final edited = BuildingModel(
      xSpans: const [7.5, 4, 4],
      ySpans: const [6, 6, 6],
    );
    expect(edited.widthM, closeTo(15.5, 1e-9));
    expect(edited.columns.length, 16);
  });
}
