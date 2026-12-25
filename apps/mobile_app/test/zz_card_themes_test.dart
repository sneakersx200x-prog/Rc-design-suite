@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/system/tokens.dart';

import 'app_frame.dart';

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

  for (final mode in ['light', 'dark']) {
    testWidgets('card in $mode', (tester) async {
      AppState.instance.project = Project(
        name: 'render',
        modules: {
          'app': {'language': 'en', 'theme': mode},
        },
      );
      AppState.instance.revision.value++;
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      // The screen designs on a project: with none it draws its empty state
      // and there is no row to open, which is what "Bad state: No element"
      // was on the G1 tap.
      final project = AppState.instance.startProjectIfNone('card themes');
      enterLoads();
      enterCover();
      project.setValue('slab', 'fcu', 30.0);
      project.setValue('slab', 'fy', 400.0);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAstructTheme(
            mode == 'light' ? Brightness.light : Brightness.dark,
          ),
          builder: appSheetScope,
          home: const ColumnScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('G1').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Published size'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(ColumnScreen),
        matchesGoldenFile('goldens/card_$mode.png'),
      );
    });
  }
}
