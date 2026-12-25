@Tags(['golden'])
library;

// The geotech screen at 360 on the sample soil: the refusal, where the
// recommendation and the pile used to be computed from ground nobody surveyed.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/project_store.dart';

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

  testWidgets('the geotech screen at 360 on the sample soil', (tester) async {
    // The Arabic sheet: this file's own assertions read the Arabic words, and
    // the sheet says the same thing in English now that every string is keyed.
    AppState.instance.project = Project(
      name: 'Site',
      modules: {
        'app': {'language': 'ar'},
      },
    );
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.light),
        home: const GeotechScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('عيّنة'), findsWidgets);
    expect(find.textContaining('مش موقعك'), findsWidgets);
    await expectLater(
      find.byType(GeotechScreen),
      matchesGoldenFile('goldens/geotech_sample_360.png'),
    );
  });
}
