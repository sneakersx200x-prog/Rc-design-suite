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
  for (final dir in ['/tmp/flutter', '/tmp/tc/flutter']) {
    final iconFile = File('$dir/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (!iconFile.existsSync()) continue;
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.sublistView(iconFile.readAsBytesSync())));
    await loader.load();
    break;
  }
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    AppState.instance.project = Project(name: 'Site', modules: {
      'layout': {'floors': 5, 'thickness': 140.0, 'fy': 400.0, 'live': 2.0},
      'slab': {'fcu': 30.0},
      'loads': {'live': 2.0},
    });
  });

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LayoutScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  testWidgets('the plot and the inputs', (tester) async {
    await pump(tester);
    await expectLater(find.byType(LayoutScreen), matchesGoldenFile('goldens/layout_plan_inputs.png'));
  });

  testWidgets('the suggested grid drawn on the plot', (tester) async {
    await pump(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -760));
    await tester.pumpAndSettle();
    await expectLater(find.byType(LayoutScreen), matchesGoldenFile('goldens/layout_plan_grid.png'));
  });

  testWidgets('the columns, with one picked', (tester) async {
    await pump(tester);
    await tester.tap(find.text('COLUMNS'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(LayoutScreen), matchesGoldenFile('goldens/layout_columns.png'));
    // Tapping a row selects that column and goes back to the plan.
    await tester.tap(find.text('C7'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -760));
    await tester.pumpAndSettle();
    await expectLater(find.byType(LayoutScreen), matchesGoldenFile('goldens/layout_plan_selected.png'));
  });

  testWidgets('why this grid', (tester) async {
    await pump(tester);
    await tester.tap(find.text('WHY'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(LayoutScreen), matchesGoldenFile('goldens/layout_why.png'));
  });

  testWidgets('the same screen in Arabic', (tester) async {
    AppState.instance.project = Project(name: 'Site', modules: {
      'app': {'language': 'ar'},
      'layout': {'floors': 5, 'thickness': 140.0, 'fy': 400.0, 'live': 2.0},
      'slab': {'fcu': 30.0},
      'loads': {'live': 2.0},
    });
    await pump(tester);
    await expectLater(find.byType(LayoutScreen), matchesGoldenFile('goldens/layout_arabic.png'));
  });

  testWidgets('an L-shaped plot', (tester) async {
    await pump(tester);
    await tester.tap(find.text('L shape'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await expectLater(find.byType(LayoutScreen), matchesGoldenFile('goldens/layout_plan_L.png'));
  });
}
