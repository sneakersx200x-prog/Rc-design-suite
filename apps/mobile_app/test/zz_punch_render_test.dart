@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/punching_screen.dart';
import 'package:astruct/design/system/tokens.dart';

import 'app_frame.dart';

// The punching screen as it renders: his own state first (edge column, M
// blank, interior only), then an interior column with a moment, which is the
// only state where the exact block prints numbers.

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

  final dir = Directory('/downloads').existsSync()
      ? Directory('/downloads')
      : Directory.systemTemp.createTempSync('astruct-shot');

  testWidgets('the punching screen, his own state', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (context, child) => sheetScopeFor(Brightness.dark, child),
        theme: buildAstructTheme(Brightness.light),
        home: const PunchingScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PunchingScreen),
      matchesGoldenFile('${dir.path}/punch_shear.png'),
    );
  });

  testWidgets('the exact block on an interior column with a moment', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (context, child) =>
            sheetScopeFor(Theme.of(context).brightness, child),
        theme: buildAstructTheme(Brightness.light),
        home: const PunchingScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('interior').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(5), '50');
    await tester.pumpAndSettle();
    await tester.tap(find.text('EXACT').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PunchingScreen),
      matchesGoldenFile('${dir.path}/punch_exact.png'),
    );
  });
}
