@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/module_drawer.dart';
import 'package:astruct/design/module_nav.dart';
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

void main() {
  setUpAll(_loadFonts);

  testWidgets('modules page, arabic', (t) async {
    AppState.instance.project = null;
    AppState.instance.setLanguage('ar');
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.light,
          child: Localizations.override(
            context: context,
            locale: const Locale('ar'),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
        home: const ModulesPage(),
      ),
    );
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/modules_ar.png'),
    );
  });

  testWidgets('drawer, arabic', (t) async {
    AppState.instance.project = null;
    AppState.instance.setLanguage('ar');
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.light,
          child: Localizations.override(
            context: context,
            locale: const Locale('ar'),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
        home: Scaffold(
          backgroundColor: palette.SheetPalette.light.ground,
          body: Row(
            children: [
              ModuleDrawerPanel(onPick: (NavEntry e) {}),
              const Expanded(child: SizedBox()),
            ],
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/drawer_ar.png'),
    );
  });
}
