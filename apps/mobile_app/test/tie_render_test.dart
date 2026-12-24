@Tags(['golden'])
library;

// Renders of the tie detail, produced headlessly by `flutter test`, so the
// drawing is looked at with eyes before it is called finished. Both faces are
// loaded: without them a golden is a page of boxes.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/design/tie_detail_drawing.dart';

import 'loads_fixture.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) throw StateError('font not found: ${entry.value}');
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  Future<void> open(WidgetTester tester, String language, String theme) async {
    // A project that is a project: a grid, the floors, the two grades and the
    // cover. The tie block is drawn from the column's design, and the app
    // designs nothing on values nobody entered - a project with only a language
    // and a theme has no column, no detail, and no tie to draw.
    AppState.instance.project = Project(
      name: 'tie',
      modules: {
        'app': {'language': language, 'theme': theme},
        'model': {
          'xSpans': [5.0, 5.0, 5.0],
          'ySpans': [6.0, 6.0],
          'floors': 5,
          'storeyHeightM': 3.1,
        },
        'slab': {'fcu': 30.0, 'fy': 400.0},
        'cover': {
          'slab': 20.0,
          'beam': 25.0,
          'column': 25.0,
          'footing': 40.0,
          'slabThickness': 140.0,
          'columnLeast': 400.0,
          'fireHours': 2,
          'exposure': 'carbonation',
          'aggregate': 'carbonate',
          'aggregateSize': 20.0,
        },
      },
    );
    // The loads: a column is designed from the beam lines' own loads, and a
    // project with no loads has no beam line to carry anything into it.
    putLoadsFor(AppState.instance.project!, 12.853);
    AppState.instance.revision.value++;
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(language == 'ar' ? 'التفصيل' : 'DETAIL'));
    await tester.pumpAndSettle();
    // The sheet is a ListView: the tie block sits under the group's checks and
    // its values, so it is not built until it is scrolled to. A finder that
    // returns nothing here is a list that has not reached it, not a drawing
    // that is missing.
    for (
      var i = 0;
      i < 40 && find.byKey(const ValueKey('tie-block')).evaluate().isEmpty;
      i++
    ) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
    }
  }

  for (final (language, theme) in [('en', 'dark'), ('ar', 'light')]) {
    testWidgets('the tie block, $language $theme', (tester) async {
      await open(tester, language, theme);
      await expectLater(
        find.byKey(const ValueKey('tie-block')),
        matchesGoldenFile('goldens/column_tie_block_${language}_$theme.png'),
      );
    });
  }

  testWidgets('the tie drawing alone', (tester) async {
    await open(tester, 'en', 'dark');
    await expectLater(
      find.byType(TieDetailDrawing),
      matchesGoldenFile('goldens/tie_detail_drawing.png'),
    );
    await expectLater(
      find.byType(TieSpacingDrawing),
      matchesGoldenFile('goldens/tie_spacing_drawing.png'),
    );
  });
}
