@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/design/system/tokens.dart';

import 'app_frame.dart';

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

  for (final light in [true, false]) {
    testWidgets('home ${light ? 'light' : 'dark'}', (tester) async {
      AppState.instance.project = Project(
        name: 'Villa Maadi',
        modules: {
          'app': {'language': 'en', 'theme': light ? 'light' : 'dark'},
        },
      );
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      // The brand mark is an asset: without precaching it, the first golden in
      // the loop captures the header before the image has decoded, and the mark
      // is missing for a reason that has nothing to do with the theme.
      await tester.runAsync(() async {
        await precacheImage(
          const AssetImage('assets/brand/mark_small.png'),
          tester.element(find.byType(Container).first),
        );
      });
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAstructTheme(light ? Brightness.light : Brightness.dark),
          builder: appSheetScope,
          home: const HomePremium(),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(HomePremium),
          matchesGoldenFile('goldens/home_${light ? 'light' : 'dark'}.png'));
>>>>>>> 4ccb292 (goldens: the ten files that wrote to /downloads, into the repository with the rest)
    });
  }
}
