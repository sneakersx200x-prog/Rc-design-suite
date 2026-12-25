@Tags(['golden'])
library;

// The site-layout screen, rendered so the drawing is reviewed as a drawing.
//   flutter test test/layout_screen_golden_test.dart --update-goldens
//
// The project is set up the way the app holds it: the values the engineer typed
// live in the project, and the screen starts from them.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/layout_screen.dart';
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
  for (final dir in ['test/fixtures/fonts']) {
    final iconFile = File('$dir/MaterialIcons-Regular.otf');
    if (!iconFile.existsSync()) continue;
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
      Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
    );
    await loader.load();
    break;
  }
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    AppState.instance.project = Project(
      name: 'Site',
      modules: {
        'layout': {'floors': 5, 'thickness': 140.0, 'fy': 400.0, 'live': 2.0},
        'slab': {'fcu': 30.0},
        'loads': {'live': 2.0},
      },
    );
  });

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // The screen keeps its fields in controllers created once, in initState. A
    // second pumpWidget of the same tree reuses that state, so a case would open
    // on the previous case's numbers. Tearing the tree down first makes every
    // case start from the project it set.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: LayoutScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  testWidgets('the plot and the inputs', (tester) async {
    await pump(tester);
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_plan_inputs.png'),
    );
  });

  testWidgets('the suggested grid drawn on the plot', (tester) async {
    await pump(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_plan_grid.png'),
    );
  });

  testWidgets('the columns, with one picked', (tester) async {
    await pump(tester);
    await tester.tap(find.text('COLUMNS'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_columns.png'),
    );
    // Tapping a row selects that column and goes back to the plan.
    await tester.tap(find.text('C7'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_plan_selected.png'),
    );
  });

  testWidgets('why this grid', (tester) async {
    await pump(tester);
    await tester.tap(find.text('WHY'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_why.png'),
    );
  });

  testWidgets('the same screen in Arabic', (tester) async {
    AppState.instance.project = Project(
      name: 'Site',
      modules: {
        'app': {'language': 'ar'},
        'layout': {'floors': 5, 'thickness': 140.0, 'fy': 400.0, 'live': 2.0},
        'slab': {'fcu': 30.0},
        'loads': {'live': 2.0},
      },
    );
    await pump(tester);
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_arabic.png'),
    );
  });

  // The empty-model case main asked for: a 12 x 18 m plot, no columns drawn, a
  // 1% fall, residential loads. Then the same plot with a steeper fall and a
  // heavier live load, so the two suggestions can be compared.
  void plot12x18({required double slope, required double live}) {
    AppState.instance.project = Project(
      name: 'Empty model',
      modules: {
        'layout': {
          'floors': 5,
          'thickness': 140.0,
          'fy': 400.0,
          'live': live,
          'slope': slope,
          'slopeDir': 0.0,
        },
        'slab': {'fcu': 30.0},
        'loads': {'live': live},
      },
    );
  }

  testWidgets('12 x 18 m plot, 1% fall, residential: the suggestion', (
    tester,
  ) async {
    plot12x18(slope: 1.0, live: 2.0);
    await pump(tester);
    await tester.enterText(find.byType(TextField).first, '12');
    await tester.pump();
    // Width 12, depth 18.
    await tester.enterText(find.byType(TextField).at(1), '18');
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_empty_12x18_slope1.png'),
    );
    await tester.tap(find.text('COLUMNS'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_empty_12x18_columns.png'),
    );
  });

  testWidgets('same plot, 3% fall and a 5 kN/m2 live load', (tester) async {
    plot12x18(slope: 3.0, live: 5.0);
    await pump(tester);
    await tester.enterText(find.byType(TextField).first, '12');
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(1), '18');
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_empty_12x18_slope3_ll5.png'),
    );
  });

  testWidgets('why the 12 x 18 grid stops at the 6 m the clause covers', (
    tester,
  ) async {
    plot12x18(slope: 1.0, live: 2.0);
    await pump(tester);
    await tester.enterText(find.byType(TextField).first, '12');
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(1), '18');
    await tester.pumpAndSettle();
    await tester.tap(find.text('WHY'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_why_span_limit.png'),
    );
  });

  testWidgets('the screen opens on the plot the project already holds', (
    tester,
  ) async {
    // A plot that has been taken once is the plot he is editing now: the screen
    // must not open on a default rectangle and invite a second one.
    AppState.instance.project = Project(
      name: 'Empty model',
      modules: {
        'layout': {
          'appliedBoundary': '0,0; 18,0; 18,12; 0,12',
          'floors': 5,
          'thickness': 140.0,
          'fy': 400.0,
          'live': 2.0,
        },
        'slab': {'fcu': 30.0},
      },
    );
    await pump(tester);
    expect(find.text('18.00'), findsWidgets);
    expect(find.text('12.00'), findsWidgets);
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_plot_from_project.png'),
    );
    // Down to the grid, so the bays drawn on the 18 x 12 plot can be read: they
    // have to be 4.50 and 4.00, and they have to add up to 18 and 12.
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_plot_from_project_grid.png'),
    );
  });

  testWidgets('a column taken off stays off when the screen is opened again', (
    tester,
  ) async {
    await pump(tester);
    // Pick a column from the table, which returns to the plan with it selected.
    await tester.tap(find.text('COLUMNS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('C7'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Take this column off'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // The bar at the foot of the sheet takes 60 points off the body, and the
    // row scrolls into the last of them: it is in the list and its centre is
    // not under the thumb. Bring it fully in before tapping it.
    await tester.ensureVisible(find.text('Take this column off'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take this column off'));
    await tester.pumpAndSettle();
    expect(
      AppState.instance.text('layout', 'manualRemoved', ''),
      contains('C7'),
    );

    // Opening the screen again keeps his edit: 19 columns, not 20.
    await tester.pumpWidget(const MaterialApp(home: LayoutScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('THE GRID'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('19'), findsWidgets);
    expect(find.textContaining('1 taken off'), findsOneWidget);
  });

  testWidgets('an L-shaped plot', (tester) async {
    await pump(tester);
    await tester.tap(find.text('L shape'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_plan_L.png'),
    );
  });

  // Table (4-10) at the two grades that matter: 420, which is what the table is
  // stated for, and 400, where the printed division and the multiplier used
  // disagree and the screen has to say so.
  void grade(double fy) {
    AppState.instance.project = Project(
      name: 'Empty model',
      modules: {
        'layout': {
          'floors': 5,
          'thickness': 140.0,
          'fy': fy,
          'live': 2.0,
          'slope': 1.0,
          'slopeDir': 0.0,
        },
        'slab': {'fcu': 30.0, 'thickness': 140.0, 'fy': fy},
        'loads': {'live': 2.0},
      },
    );
    // A test that ran before this one can leave its own thickness behind in the
    // shared state, and the field then opens on 1.4 instead of 140. The number
    // on the screen has to be the one this case set.
    AppState.instance.touch('layout', 'thickness', 140.0);
    AppState.instance.touch('layout', 'fy', fy);
    AppState.instance.touch('slab', 'thickness', 140.0);
    AppState.instance.touch('slab', 'fy', fy);
  }

  testWidgets('fy 420: the table as printed, no correction', (tester) async {
    grade(420);
    await pump(tester);
    await tester.enterText(find.byType(TextField).first, '12');
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(1), '18');
    await tester.pumpAndSettle();
    await tester.tap(find.text('WHY'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_why_fy420.png'),
    );
  });

  testWidgets('fy 400: the multiplier is applied and the screen says REVIEW', (
    tester,
  ) async {
    grade(400);
    await pump(tester);
    await tester.enterText(find.byType(TextField).first, '12');
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(1), '18');
    await tester.pumpAndSettle();
    await tester.tap(find.text('WHY'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(LayoutScreen),
      matchesGoldenFile('goldens/layout_why_fy400.png'),
    );
  });
}
