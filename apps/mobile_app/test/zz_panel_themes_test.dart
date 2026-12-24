@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/panel_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/slab_engine.dart';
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
    testWidgets('panel ${light ? 'light' : 'dark'}', (tester) async {
      AppState.instance.project = Project(
        name: 'render',
        modules: {
          'app': {'language': 'en', 'theme': light ? 'light' : 'dark'},
          // The panel is designed on the project's own design load now: a
          // project with an empty load box designs nothing, which is the rule
          // this page's own refusal states.
          'loads': {
            'gConc': 25.0,
            'finishes': 1.995,
            'plaster': 0.4,
            'partitions': 1.0,
            'extra': 0.0,
            'roofFinishes': 2.0,
            'live': 2.0,
            'roofLive': 2.0,
          },
        },
      );
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAstructTheme(light ? Brightness.light : Brightness.dark),
          builder: appSheetScope,
          home: const PanelScreen(
            inputs: SlabInputs(
              fcu: 30,
              fy: 400,
              cover: 20,
              barDiameter: 10,
              thickness: 140,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // The golden is in the repository with the rest. It was written to
      // /downloads and compared there, where no file ever existed, so this
      // test could not pass on any machine.
      await expectLater(
        find.byType(PanelScreen),
        matchesGoldenFile('goldens/panel_${light ? 'light' : 'dark'}.png'),
      );
    });
  }
}
