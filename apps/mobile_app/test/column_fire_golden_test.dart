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
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // The screen reads the project it is designing for: without one it draws
    // its empty state and the row it opens does not exist. The sheet test
    // sets one the same way.
    final project = AppState.instance.startProjectIfNone('column fire');
    enterLoads();
    enterCover();
    project.setValue('slab', 'fcu', 30.0);
    project.setValue('slab', 'fy', 400.0);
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
