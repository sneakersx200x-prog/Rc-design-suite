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

// The column card as it renders after the sizing change: the published size,
// the demand at that size, the capacity at that size and the check's own
// verdict. A render of the widget tree, not a photograph of a device.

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

  testWidgets('the column card, with the size check on it', (tester) async {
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
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.light),
        home: const ColumnScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // The list opens first; take the governing row into the card.
    final first = find.textContaining('G1').first;
    await tester.tap(first);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('Published size'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(ColumnScreen),
      matchesGoldenFile('goldens/column_card.png'),
    );
  });
}
