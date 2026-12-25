@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/l10n.dart';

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

  testWidgets('free truss: editable joints and members, determinate', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 1)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('free')).first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_truss_free.png'),
    );
  });

  testWidgets('free truss: mechanism is refused with a reason', (tester) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 1)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('free')).first);
    await tester.pumpAndSettle();
    // عضو ناقص: نفس العقد بتمان أعضاء → ميكانيزم.
    //
    // The members are rows now, not a text area: a member is removed by its own
    // delete button, which is the sixth close icon on the screen (the six node
    // rows come first).
    await tester.tap(find.byIcon(Icons.close).at(6));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_truss_free_mechanism.png'),
    );
  });
}
