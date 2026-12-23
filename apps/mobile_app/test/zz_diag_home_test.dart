@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/project_store.dart';

import 'package:astruct/app_version.dart';
>>>>>>> c5ac554 (goldens: the release number is the test's, and eight more files leave /downloads)
import 'app_frame.dart';

Future<void> _fonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  // The release number is not in the picture: it changes every release, and a
  // golden re-cut every release is a picture nobody reads. zz_release_render
  // is the one guard on the real number.
  setUp(() => setBuildStampForTest('v1.0.0 · 1'));
  tearDown(() => setBuildStampForTest(null));

  setUpAll(_fonts);
  testWidgets('home, dark, the same frame as the browser run', (tester) async {
    late Directory tmp;
    await tester.runAsync(() async {
      tmp = await Directory.systemTemp.createTemp('diag');
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore(root: tmp);
      AppState.instance.project = null;
      await AppState.instance.ensureLoaded();
      AppState.instance.setLanguage('en');
    });
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.87;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        builder: appSheetScope,
        home: const HomePremium(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/diag-home-dark.png'),
    );
  });
}
