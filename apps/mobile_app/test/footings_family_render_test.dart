@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/footing_screen.dart';

// The footings family as it renders: twelve rows that pass their bearing check
// and disclaim their model, so the family is OPEN and not CLEAN.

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

  testWidgets('the footings list with its family verdict', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: FootingScreen(),
      ),
    );
    await tester.pumpAndSettle();
    final dir = Directory('/downloads').existsSync()
        ? Directory('/downloads')
        : Directory.systemTemp.createTempSync('astruct-shot');
    await expectLater(
      find.byType(FootingScreen),
      matchesGoldenFile('${dir.path}/footings_open.png'),
    );
  });
}
