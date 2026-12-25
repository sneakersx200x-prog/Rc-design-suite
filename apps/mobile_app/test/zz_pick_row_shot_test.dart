@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/influence/pick_chip.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

/// The load row as the influence view draws it, pumped on its own: the three
/// chips, the first one chosen. No screen, no navigation.
Widget _row(Palette p) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildAstructTheme(p.brightness),
  home: Scaffold(
    backgroundColor: p.surface,
    body: Center(
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          PickChip(label: 'no load', on: true, onTap: () {}, palette: p),
          PickChip(
            label: 'distributed -10',
            on: false,
            onTap: () {},
            palette: p,
          ),
          PickChip(label: 'point -20', on: false, onTap: () {}, palette: p),
        ],
      ),
    ),
  ),
);

void main() {
  setUpAll(_loadFonts);

  for (final p in [Palette.dark, Palette.light]) {
    testWidgets('the load row in ${p.brightness.name}', (t) async {
      t.view.physicalSize = const Size(1080, 480);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(_row(p));
      await t.pump(const Duration(milliseconds: 200));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/pick_row_${p.brightness.name}.png'),
      );
    });
  }
}
