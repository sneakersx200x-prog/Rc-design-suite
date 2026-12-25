@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/tools_screen.dart';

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

  Future<void> shoot(
    WidgetTester t,
    String name,
    Brightness b,
    String lang,
  ) async {
    AppState.instance.setLanguage(lang);
    final ar = lang == 'ar';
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
          // No Locale override here: the page carries a BackButton, and a
          // locale with no MaterialLocalizations delegates under it throws.
          // The words come from AppState's language; only the direction is
          // forced.
          child: Directionality(
            textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        home: const ToolsScreen(),
      ),
    );
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('tools light ar', (t) async {
    await shoot(t, 'tools_light_ar', Brightness.light, 'ar');
  });
  testWidgets('tools dark en', (t) async {
    await shoot(t, 'tools_dark_en', Brightness.dark, 'en');
  });
}
