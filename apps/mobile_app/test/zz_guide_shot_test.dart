@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/guide_registry.dart';
import 'package:astruct/design/modules_page.dart';
import 'package:astruct/design/tokens.dart' as palette;

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

Widget _frame(Widget home) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: appTheme(Brightness.light),
  builder: (context, child) => palette.SheetScope(
    palette: palette.SheetPalette.light,
    child: child ?? const SizedBox.shrink(),
  ),
  home: home,
);

void main() {
  setUpAll(_loadFonts);
  setUp(() {
    AppState.instance.project = null;
    AppState.instance.setLanguage('en');
  });

  testWidgets('modules page with guide doors', (t) async {
    t.view.physicalSize = const Size(360, 1500);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_frame(const ModulesPage()));
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/guide_modules.png'),
    );
  });

  testWidgets('the hollow block chooser', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_frame(const ModulesPage()));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const ValueKey('module-guide-ribbed')));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/guide_chooser.png'),
    );
  });

  for (final entry in {
    'slabs': 'guide_slabs',
    'walls': 'guide_walls',
    'ribbed': 'guide_hollow_block',
    'panelled': 'guide_panelled',
  }.entries) {
    testWidgets('${entry.key} guide', (t) async {
      t.view.physicalSize = const Size(360, 900);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(_frame(guideForModule(entry.key)!.screen()));
      await t.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${entry.value}.png'),
      );
    });
  }

  testWidgets('waffle guide', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_frame(guideForModule('ribbed')!.also.first.screen()));
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/guide_waffle.png'),
    );
  });

  testWidgets('panelled guide in Arabic', (t) async {
    AppState.instance.setLanguage('ar');
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_frame(guideForModule('panelled')!.screen()));
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/guide_panelled_ar.png'),
    );
  });

  testWidgets('loads usage guide', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_frame(guideForModule('loads')!.screen()));
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/guide_loads.png'),
    );
  });
}
