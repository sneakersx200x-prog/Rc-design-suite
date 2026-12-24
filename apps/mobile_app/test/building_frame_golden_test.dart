@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/influence/influence_screen.dart';

import 'package:astruct/design/tokens.dart';

import 'schedule_materials_fixture.dart';

Future<void> _loadFonts() async {
  const files = {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  };
  for (final entry in files.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Widget _wrap(Widget child) {
  final p = SheetPalette.dark.asPalette;
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.brand,
        brightness: Brightness.dark,
        surface: p.surface,
      ),
    ),
    home: Directionality(textDirection: TextDirection.rtl, child: child),
  );
}

void main() {
  setUpAll(_loadFonts);
  // The screen refuses on purpose with no project open, so the frame it is asked
  // to draw has to exist: his materials and his loads make the project's model.
  setUp(projectWithMaterials);

  testWidgets('building frame tab: X axis, real sections', (tester) async {
    tester.view.physicalSize = const Size(1080, 5200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 3)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_building_frame.png'),
    );
  });

  testWidgets('building frame tab: Y axis, pinned base', (tester) async {
    tester.view.physicalSize = const Size(1080, 5200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 3)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Y').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مفصلي').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_building_frame_y.png'),
    );
  });
}
