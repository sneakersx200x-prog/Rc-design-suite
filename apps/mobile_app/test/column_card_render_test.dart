@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/system/tokens.dart';

import 'app_frame.dart';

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
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // The screen reads the project it is designing for: without one it draws
    // its empty state and there is no row to open. The sheet test sets one.
    final project = AppState.instance.startProjectIfNone('column card');
    enterLoads();
    enterCover();
    project.setValue('slab', 'fcu', 30.0);
    project.setValue('slab', 'fy', 400.0);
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
