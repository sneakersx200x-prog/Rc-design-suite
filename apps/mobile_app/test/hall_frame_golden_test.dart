@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/app_state.dart';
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

/// The project the screen reads. Without it the hall view returns its
/// `_MissingGrades` panel - "the detail needs fcu and fy from the project" -
/// so the first golden here was a picture of that panel, not of the frame, and
/// the second test's taps found no soil chip to press.
void _seedProject() {
  AppState.instance.project = null;
  final p = AppState.instance.startProjectIfNone('hall frame golden');
  p.setValue('slab', 'fcu', 35.0);
  p.setValue('slab', 'fy', 420.0);
  p.setValue('loads', 'finishes', 1.5);
  p.setValue('loads', 'plaster', 0.5);
  p.setValue('loads', 'partitions', 1.0);
  p.setValue('loads', 'extra', 0.5);
  p.setValue('loads', 'live', 3.0);
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('hall frame tab: two hinged, no soil data', (tester) async {
    _seedProject();
    tester.view.physicalSize = const Size(1080, 2700);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 4)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_hall_frame.png'),
    );
  });

  testWidgets('hall frame tab: weak soil, three hinged, inclined', (
    tester,
  ) async {
    _seedProject();
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 4)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('weak (clay)')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('three-hinged')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('sloping')).first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_hall_frame_weak.png'),
    );
  });

  testWidgets('hall frame tab: rigid monolithic portal', (tester) async {
    tester.view.physicalSize = const Size(1080, 5600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const InfluenceScreen(initialTab: 4)));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(tr('independent rigid frame (monolithic)')).first,
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(InfluenceScreen),
      matchesGoldenFile('goldens/influence_hall_frame_monolithic.png'),
    );
  });
}
