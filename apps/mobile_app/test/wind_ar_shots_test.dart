@Tags(['golden'])
library;

// The wind screen as the engineer reads it in Arabic: the screen whose fifty-six
// literals printed English before the sweep, recorded at the phone's size so the
// evidence is the picture and not a description of it.
//
// The font is the app's own (Manrope with Noto Sans Arabic behind it), so the
// letters join and the digits inside a sentence stay in their own order.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/wind_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUp(_loadFonts);

  testWidgets('the wind screen in Arabic', (tester) async {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('wind arabic');
    AppState.instance.setLanguage('ar');

    tester.view.physicalSize = const Size(1080, 2232);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pumpAndSettle();

    final dir = Directory('${Directory.current.path}/test/goldens');
    final out = dir.existsSync() ? dir.path : Directory.systemTemp.path;
    await expectLater(
      find.byType(WindScreen),
      matchesGoldenFile('$out/wind_ar_top.png'),
    );

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(WindScreen),
      matchesGoldenFile('$out/wind_ar_site.png'),
    );
    // The screen debounces its save; the timer has to run out before the test
    // ends or the binding reports a pending timer instead of a picture.
    await tester.pump(const Duration(seconds: 2));
  });
}
