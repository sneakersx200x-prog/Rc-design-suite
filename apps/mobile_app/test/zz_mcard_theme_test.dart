@Tags(['golden'])
library;

// One card, both themes.
//
// MCard painted the content palette's white in every theme, and had no callers,
// so nothing showed it. This draws the same card on a dark page and on a light
// one: the dark page must show a dark card with a dark border, not a white
// panel, and the light page keeps the white card it always had.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_theme.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/design/widgets.dart';

Future<void> _loadFonts() async {
  const fonts = {
    'Manrope': 'Manrope.ttf',
    'NotoSansArabic': 'NotoSansArabic-Regular.ttf',
  };
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Widget _page(Brightness b) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: appTheme(b),
  // The sheet palette comes from a SheetScope, not from the Material theme:
  // SheetPalette.of falls back to the dark palette when there is no scope, so a
  // page without one draws dark ink whatever theme it is in. The first version
  // of this test pumped no scope and the light card came out white on white.
  home: SheetScope(
    palette: b == Brightness.dark ? SheetPalette.dark : SheetPalette.light,
    child: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: SizedBox(
            width: 240,
            child: MCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('BASE LOAD', style: MTypeSheet.of(context).eyebrow),
                  const SizedBox(height: MSpace.sm),
                  Text('1 240 kN', style: MTypeSheet.of(context).value),
                  const SizedBox(height: MSpace.xs),
                  Text(
                    'column C5 · ground',
                    style: MTypeSheet.of(context).unit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(_loadFonts);

  testWidgets('a card is the theme it is drawn in', (tester) async {
    tester.view.physicalSize = const Size(360, 260);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_page(Brightness.dark));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/zz_mcard_dark.png'),
    );

    await tester.pumpWidget(_page(Brightness.light));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/zz_mcard_light.png'),
    );
  });
}
