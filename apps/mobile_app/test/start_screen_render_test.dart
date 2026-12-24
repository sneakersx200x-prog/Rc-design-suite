@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_version.dart';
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

/// The pictures are decoded off the test's fake clock, so each round gives the
/// decode a real turn and then draws the frame after it; without that the mark
/// is a blank where its file should be.
Future<void> _decode(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 20));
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
      // The real release, read from the generated file instead of typed here:
      // a literal in a test is how a picture went out saying v1.0.0 build 1
      // while the app said 1.17.2 (25). The version has one source.
      version: kAppVersion,
      buildNumber: '$kAppBuild',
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
    await _decode(tester);
    await expectLater(
      find.byType(StartScreen),
      matchesGoldenFile('goldens/start_screen.png'),
    );
  });

  testWidgets('the start screen at rest, in Arabic', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    StartIntro.playedThisRun = true;
    // The language his phone opens on. `AppState.language` is what `tr` reads,
    // and a project that carries 'ar' in its file is what makes it Arabic, so
    // this is the screen he actually sees, not the app's first launch.
    AppState.instance.setLanguage('ar');
    addTearDown(() => AppState.instance.setLanguage('en'));
    await tester.pumpWidget(_app(playIntro: false));
    await _decode(tester);
    // The assertion that the language took: a golden of an English screen under
    // an Arabic name would guard nothing.
    expect(find.text('ابدأ تصميم'), findsOneWidget);
    expect(find.text('Start a design'), findsNothing);
    await expectLater(
      find.byType(StartScreen),
      matchesGoldenFile('goldens/start_screen_ar.png'),
    );
  });

  testWidgets('the opening no longer plays: the first frame is that screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    StartIntro.playedThisRun = false;
    await tester.pumpWidget(_app(playIntro: true));
    // 280 ms was a third of the way into the turn over, and it was a picture of
    // its own. The turn over is gone, so this frame is the resting screen to
    // the pixel: the same golden the test above holds.
    await tester.pump(const Duration(milliseconds: 280));
    await _decode(tester);
    // The cycle opens on the letter, and the opening is not played: this frame
    // is the resting screen to the pixel.
    expect(find.byKey(kMarkKey), findsOneWidget);
    expect(find.byKey(kLogoKey), findsNothing);
    await expectLater(
      find.byType(StartScreen),
      matchesGoldenFile('goldens/start_screen.png'),
    );
  });
}
