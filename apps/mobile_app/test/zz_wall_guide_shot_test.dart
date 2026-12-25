// The walls guide, shot in both themes, for the before/after of the change that
// put it on the sheet's own palette.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/wall_guide_screen.dart';
import 'package:astruct/walls_engine.dart';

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

const _wallInput = WallInput(
  t: 200,
  hw: 3000,
  lw: 4000,
  lf: 4000,
  braced: true,
  support: Support.multiple,
  n: 1500,
  m: 150,
  rho: 0.5,
  fcu: 30,
  fy: 360,
  qU: 120,
  exposureClass: 2,
  fireMin: 60,
);

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(WidgetTester t, String name, Brightness b) async {
    t.view.physicalSize = const Size(360, 780);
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
        home: const WallGuideScreen(input: _wallInput),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('walls guide, dark', (t) async {
    await shoot(t, 'wall_guide_dark', Brightness.dark);
  });

  testWidgets('walls guide, light', (t) async {
    await shoot(t, 'wall_guide_light', Brightness.light);
  });
}
