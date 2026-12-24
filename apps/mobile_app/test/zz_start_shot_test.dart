@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:astruct/design/start_screen.dart';
import 'package:astruct/design/tokens.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Widget _app({required bool playIntro}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  home: SheetScope(
    palette: SheetPalette.dark,
    child: StartScreen(playIntro: playIntro),
  ),
);

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    // The shot carries the build the phone would report, so the line at the top
    // right is the line the app draws on a real install.
    PackageInfo.setMockInitialValues(
      appName: 'ASTRUCT',
      packageName: 'com.astruct.astruct',
      version: '1.17.1',
      buildNumber: '24',
      buildSignature: '',
      installerStore: null,
    );
  });

  testWidgets('the start screen at rest', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    StartIntro.playedThisRun = true;
    await tester.pumpWidget(_app(playIntro: false));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(StartScreen),
      matchesGoldenFile('goldens/start_screen.png'),
    );
  });

  testWidgets('the opening, a third of the way in', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    StartIntro.playedThisRun = false;
    await tester.pumpWidget(_app(playIntro: true));
    await tester.pump(const Duration(milliseconds: 280));
    await expectLater(
      find.byType(StartScreen),
      matchesGoldenFile('goldens/start_screen_turn.png'),
    );
  });
}
