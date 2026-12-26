@Tags(['golden'])
library;

// The stairs screen in Arabic, as pictures, tab by tab.
//
// The screen prints a label, a note and a value per row, and the notes are
// display parameters: they print as written. Written to /downloads/stairs-ar/.
//   flutter test test/stairs_arabic_shot_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/l10n.dart';
import 'package:astruct/stairs_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final e in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'NotoSansMath': 'assets/fonts/NotoSansMath-Regular.ttf',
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

  Future<void> shoot(WidgetTester t, String name) async {
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(bytes, isNotNull);
      final dir = Directory('/downloads/stairs-ar');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final path = '${dir.path}/$name';
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('stairs render: $path ${image.width}x${image.height}');
      expect(File(path).lengthSync(), greaterThan(20000));
    });
  }

  testWidgets('the stairs sheet in Arabic', (t) async {
    t.view.physicalSize = const Size(1080, 4600);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(const StairsScreen(), language: 'ar'),
      ),
    );
    await t.pumpAndSettle();
    await shoot(t, 'design.png');

    for (final tab in ['DETAILING', 'BARS', 'CHECKS']) {
      final f = find.text(tr(tab));
      if (f.evaluate().isEmpty) continue;
      await t.tap(f.first);
      await t.pumpAndSettle();
      await shoot(t, '${tab.toLowerCase()}.png');
    }
  });
}
