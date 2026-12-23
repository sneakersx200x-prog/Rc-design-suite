@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/influence/influence_screen.dart';

Future<void> _loadFonts() async {
  const files = {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  };
  for (final entry in files.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Widget _wrap(Widget child) {
  final p = Palette.dark;
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.brand,
        brightness: Brightness.dark,
        surface: p.surface,
      ),
    ),
    home: Directionality(textDirection: TextDirection.rtl, child: child),
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('beam tab: حمل مركّز + حمل موزّع مع بعض، BMD و SFD', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 5600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 0)));
    await tester.pumpAndSettle();

    // الحمل المركّز الافتراضي (P = 10 عند منتصف البحر) بيتضاف للكمرة
    await tester.tap(find.text('أضف الحمل ده للكمرة'));
    await tester.pumpAndSettle();

    // نحول نوع الحمل لموزّع ونضيفه كمان
    await tester.tap(find.text('موزّع').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('أضف الحمل ده للكمرة'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_beam_two_loads.png'),
    );
  });
}
