@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monsha/app_state.dart';
import 'package:monsha/design/system/tokens.dart';
import 'package:monsha/design/tokens.dart';
import 'package:monsha/project_store.dart';
import 'package:monsha/slabs_screen.dart';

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

Future<void> _shot(WidgetTester tester, String mode, String name) async {
  AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'en', 'theme': mode}
      });
  final brightness =
      AppState.instance.themeMode == 'light' ? Brightness.light : Brightness.dark;
  // The sheet's own palette decides the theme, never a brightness passed in by
  // hand: a theme that disagrees with Sheet.p paints values in the other
  // theme's ink and they vanish into the ground.
  expect(brightness, Sheet.p == SheetPalette.light ? Brightness.light : Brightness.dark);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildMonshaTheme(brightness),
    home: Scaffold(
      backgroundColor: Sheet.p.ground,
      body: const SingleChildScrollView(child: SlabPanelList()),
    ),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('S1').first);
  await tester.pumpAndSettle();
  await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -300));
  await tester.pumpAndSettle();
  await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/zz_$name.png'));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('slab light', (t) async {
    t.view.physicalSize = const Size(1080, 3400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await _shot(t, 'light', 'slab_light');
  });

  testWidgets('slab dark', (t) async {
    t.view.physicalSize = const Size(1080, 3400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await _shot(t, 'dark', 'slab_dark');
  });
}
