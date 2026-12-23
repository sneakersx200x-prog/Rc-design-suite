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
    AppState.instance.project = Project(
      name: 'tie',
      modules: {
        'app': {'language': language, 'theme': theme},
      },
    );
    AppState.instance.revision.value++;
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(language == 'ar' ? 'التفصيل' : 'DETAIL'));
    await tester.pumpAndSettle();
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
