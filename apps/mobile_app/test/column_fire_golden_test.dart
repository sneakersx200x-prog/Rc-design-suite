@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/design/system/tokens.dart';

import 'loads_fixture.dart';

// The columns card end to end, tall enough to carry the fire block that the
// short capture cut off. A screenshot that stops before the claim is not
// evidence of the claim.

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

void main() {
  setUpAll(_loadFonts);

  testWidgets('the columns card including the fire block', (tester) async {
    // A project that is a project: the grid, his two grades, the cover and the
    // loads. The card is the card of a designed column, and the app designs
    // nothing on values nobody entered - an empty project is a refusal, not a
    // card, and the test was reading the refusal as a missing row.
    AppState.instance.project = Project(
      name: 'card',
      modules: {
        'app': {'language': 'en', 'theme': 'light'},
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
    putLoadsFor(AppState.instance.project!, 12.853);
    addTearDown(() => AppState.instance.project = null);
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: const ColumnScreen(),
      ),
    );
    await tester.pumpAndSettle();
    // Open the governing row's detail, then scroll to the fire block.
    await tester.tap(find.text('C8-G2').first);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ColumnScreen),
      matchesGoldenFile('goldens/column_fire_block.png'),
    );
  });
}
