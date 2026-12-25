@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/guide_registry.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/guide_steps.dart';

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

  testWidgets('slab guide', (t) async {
    AppState.instance.project = null;
    AppState.instance.setLanguage('en');
    final g = guideForModule('slabs')!;
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.light,
          child: child ?? const SizedBox.shrink(),
        ),
        home: GuideStepsScreen(
          title: g.title,
          subtitle: g.subtitle,
          steps: g.steps(),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/guide_slabs.png'),
    );
  });
}
