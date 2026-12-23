@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/cover_inputs.dart';
import 'package:astruct/inputs_screen.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    // The icon font ships with the engine; a golden without it draws boxes
    // where the status icons are.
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

  testWidgets('the defaults, untouched: his four numbers and no plaster', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: const InputsScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InputsScreen),
      matchesGoldenFile('goldens/inputs_covers_defaults.png'),
    );
  });

  testWidgets('the two routes: one passing plain, one only through plaster', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: InputsScreen(
          // The two cases the card has to show: the beam passing on plain cover,
          // and his column passing only through 25 mm of cement plaster.
          initial: const CoverInputs()
              .withValue('beam', 30)
              .withPlaster('column', 25, PlasterType.cementMortar),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InputsScreen),
      matchesGoldenFile('goldens/inputs_covers.png'),
    );
  });
}
