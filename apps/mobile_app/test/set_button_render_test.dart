@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/system/tokens.dart';

// The button in place, rendered from the widget tree itself so a person can see
// it without a phone in hand. It is a render of the app, not a photograph of a
// device: the share sheet behind it only exists on a phone.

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

  testWidgets('the whole-floor button on the building screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(Brightness.light),
      home: BuildingScreen(model: BuildingModel()),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    final dir = Directory('/downloads').existsSync()
        ? Directory('/downloads')
        : Directory.systemTemp.createTempSync('astruct-shot');
    await expectLater(
      find.byType(BuildingScreen),
      matchesGoldenFile('${dir.path}/set_button.png'),
    );
  });
}
