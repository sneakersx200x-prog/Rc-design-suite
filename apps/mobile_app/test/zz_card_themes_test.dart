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
import 'package:astruct/design/tokens.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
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
          name: 'render', modules: {'app': {'language': 'en', 'theme': mode}});
      AppState.instance.revision.value++;
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(mode == 'light' ? Brightness.light : Brightness.dark),
        builder: (context, child) {
          Sheet.follow(Theme.of(context).brightness);
          return child ?? const SizedBox.shrink();
        },
        home: const ColumnScreen(),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('G1').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.textContaining('Published size'), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      final dir = Directory('/downloads').existsSync()
          ? Directory('/downloads')
          : Directory.systemTemp.createTempSync('astruct-shot');
      await expectLater(find.byType(ColumnScreen),
          matchesGoldenFile('${dir.path}/card_$mode.png'));
    });
  }
}
