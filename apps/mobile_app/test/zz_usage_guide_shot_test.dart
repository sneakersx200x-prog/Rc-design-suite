@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/combined_footing_guide.dart';
import 'package:astruct/design/usage_guide_screen.dart';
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

Widget _frame(Widget home, Brightness b) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: appTheme(Brightness.light),
  darkTheme: appTheme(Brightness.dark),
  themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
  builder: (context, child) => palette.SheetScope(
    palette: b == Brightness.dark
        ? palette.SheetPalette.dark
        : palette.SheetPalette.light,
    child: child ?? const SizedBox.shrink(),
  ),
  home: home,
);

void main() {
  setUpAll(_loadFonts);
  setUp(() {
    AppState.instance.project = null;
    AppState.instance.setLanguage('ar');
  });

  testWidgets('the usage guide wears the same chrome', (t) async {
    t.view.physicalSize = const Size(1080, 2700);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      _frame(UsageGuideScreen(guide: combinedFootingGuide), Brightness.dark),
    );
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/guide_usage_combined.png'),
    );
  });
}
