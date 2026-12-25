// «النتائج» in the four states it ships in: dark Arabic, light Arabic, light
// English, and the review state. Run with --update-goldens to write
// test/goldens/results_*.png.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/results_board.dart';
import 'package:astruct/design/results_screen.dart';

import 'results_project_fixture.dart';

Future<void> _loadFonts() async {
  final manrope = [
    'assets/fonts/Manrope-w400.ttf',
    'assets/fonts/Manrope-w600.ttf',
    'assets/fonts/Manrope-w700.ttf',
  ].where((p) => File(p).existsSync()).toList();
  if (manrope.isNotEmpty) {
    final l = FontLoader('Manrope');
    for (final p in manrope) {
      l.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
    }
    await l.load();
  }
  for (final e in {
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

  Future<void> shoot(
    WidgetTester t,
    String name,
    Brightness b, {
    required bool arabic,
    String? tab,
  }) async {
    AppState.instance.setLanguage(arabic ? 'ar' : 'en');
    t.view.physicalSize = const Size(360, 2600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final base = ResultsData.fromEngine();
    final data = name.endsWith('review')
        ? ResultsData(
            projectName: base.projectName,
            kpis: base.kpis,
            // Harness only: the sample building's checks all pass, so the review
            // state would never be photographed.
            checks: [
              const BoardCheck(
                label: 'C1-G1',
                note: '1022 kN',
                value: '1.12',
                maxLimit: '1.00',
                utilisation: 1.12,
              ),
              ...base.checks.skip(1),
            ],
            plan: base.plan,
            rings: base.rings,
          )
        : base;
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(b),
        home: Directionality(
          textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
          child: ResultsScreen(data: data),
        ),
      ),
    );
    await t.pumpAndSettle();
    if (tab != null) {
      await t.tap(find.byKey(ValueKey('qtab-$tab')));
      await t.pumpAndSettle();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await t.pump(const Duration(seconds: 2));
  }

  testWidgets('results, dark arabic', (t) async {
    villaWithInputs();
    await shoot(t, 'results_dark_ar', Brightness.dark, arabic: true);
  });

  testWidgets('results, light arabic', (t) async {
    villaWithInputs();
    await shoot(t, 'results_light_ar', Brightness.light, arabic: true);
  });

  testWidgets('results, light english', (t) async {
    villaWithInputs();
    await shoot(t, 'results_light_en', Brightness.light, arabic: false);
  });

  testWidgets('results, light english, steel by bar diameter', (t) async {
    villaWithInputs();
    await shoot(t, 'results_light_en_steel', Brightness.light,
        arabic: false, tab: 'Steel');
  });

  testWidgets('results, light english, cement by use', (t) async {
    villaWithInputs();
    await shoot(t, 'results_light_en_cement', Brightness.light,
        arabic: false, tab: 'Cement');
  });

  testWidgets('results, dark arabic, one check in review', (t) async {
    villaWithInputs();
    await shoot(t, 'results_dark_ar_review', Brightness.dark, arabic: true);
  });
}
