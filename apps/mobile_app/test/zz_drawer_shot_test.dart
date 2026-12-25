// The drawer, shot in both themes.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/module_drawer.dart';
import 'package:astruct/design/module_nav.dart';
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

  Future<void> shoot(WidgetTester t, String name, Brightness b) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(b),
        darkTheme: appTheme(b),
        themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) => palette.SheetScope(
          palette: b == Brightness.dark
              ? palette.SheetPalette.dark
              : palette.SheetPalette.light,
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          backgroundColor: b == Brightness.dark
              ? const Color(0xFF111111)
              : const Color(0xFFEAEAE8),
          body: Row(
            children: [
              ModuleDrawerPanel(onPick: (NavEntry e) {}),
              const Expanded(child: SizedBox()),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('drawer dark', (t) async {
    await shoot(t, 'drawer_dark', Brightness.dark);
  });

  testWidgets('drawer light', (t) async {
    await shoot(t, 'drawer_light', Brightness.light);
  });
}
