// The home deck, drawn the way it ships: the app's theme, the app's own fonts
// and the reader's direction, at 360 dp. Run with --update-goldens to write
// test/goldens/home_deck_*.png.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/design/home_deck.dart';

import 'fixtures/his_project.dart';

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

HomeDeckData _dataFor(BuildingModel m) {
  final design = footingsForModel(m, config: sampleFootingsConfig).results;
  final w = m.xSpans.fold<double>(0, (a, s) => a + s);
  final d = m.ySpans.fold<double>(0, (a, s) => a + s);
  double? worst;
  for (final r in design) {
    final u = r.utilisation;
    if (u.isFinite && (worst == null || u > worst)) worst = u;
  }
  return HomeDeckData(
    projectName: AppState.instance.project?.name ?? 'Untitled project',
    subtitle: 'ECP 203-2025',
    utilisation: worst,
    checks: design.length,
    review: 0,
    floors: m.floors,
    bays: m.xSpans.length * m.ySpans.length,
    columns: (m.xSpans.length + 1) * (m.ySpans.length + 1),
    footings: design.length,
    widthM: w,
    depthM: d,
  );
}

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(
    WidgetTester t,
    String name,
    HomeDeckData data,
    Brightness b, {
    required bool arabic,
  }) async {
    AppState.instance.setLanguage(arabic ? 'ar' : 'en');
    t.view.physicalSize = const Size(360, 2400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(b),
        home: Directionality(
          textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
          child: HomeDeck(data: data),
        ),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(HomeDeck),
      matchesGoldenFile('goldens/$name.png'),
    );
    // The settings write the screen's own start queues a debounced save; let it
    // land so the test leaves no timer behind.
    await t.pump(const Duration(seconds: 2));
  }

  testWidgets('home deck, dark arabic', (t) async {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('Villa 04');
    await shoot(t, 'home_deck_dark_ar', _dataFor(hisProject().model),
        Brightness.dark, arabic: true);
  });

  testWidgets('home deck, light arabic', (t) async {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('Villa 04');
    await shoot(t, 'home_deck_light_ar', _dataFor(hisProject().model),
        Brightness.light, arabic: true);
  });

  testWidgets('home deck, dark arabic, one check incomplete', (t) async {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('Villa 04');
    // Harness only: the sample project's checks all finish, so the REVIEW state
    // would never be photographed. One incomplete check is forced here and
    // nowhere in the app.
    final base = _dataFor(hisProject().model);
    final forced = HomeDeckData(
      projectName: base.projectName,
      subtitle: base.subtitle,
      utilisation: base.utilisation,
      checks: base.checks,
      review: 1,
      floors: base.floors,
      bays: base.bays,
      columns: base.columns,
      footings: base.footings,
      widthM: base.widthM,
      depthM: base.depthM,
    );
    await shoot(t, 'home_deck_dark_ar_review', forced, Brightness.dark,
        arabic: true);
  });

  testWidgets('home deck, light english', (t) async {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('Villa 04');
    await shoot(t, 'home_deck_light_en', _dataFor(hisProject().model),
        Brightness.light, arabic: false);
  });
}
