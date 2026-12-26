@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/start_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/main.dart';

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

/// The slabs screen as the app draws it: the whole application, opened the way
/// a man opens it, so the page's own padding and the sheet's own palette are in
/// the picture. Rendering the panel list bare drops the padding the page gives
/// it, and a paragraph that sits at the screen edge then reads as cut.
Future<void> _open(WidgetTester t, {String entry = 'Slabs'}) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(const RcDesignSuiteApp());
  await t.pumpAndSettle();
  // The start screen's action, not the words on it: 'Get started' is gone and
  // the label is translated, so a text tap breaks with the language.
  final start = find.byType(StartScreen);
  if (start.evaluate().isNotEmpty) {
    t.widget<StartScreen>(start).onStart!();
    await t.pumpAndSettle();
  }
  // The home opens on the project; the modules are a tab at the foot of it.
  // The tab's label is translated, so try both rather than tap a word that is
  // only right in one language.
  var modules = find.text('Modules');
  if (modules.evaluate().isEmpty) modules = find.text('الوحدات');
  if (modules.evaluate().isNotEmpty) {
    await t.tap(modules.first);
    await t.pumpAndSettle();
  }
  await t.tap(find.text(entry));
  await t.pumpAndSettle();
  await t.tap(find.textContaining('S1').first);
  await t.pumpAndSettle();
}

/// The screen's own settings, set the way the app reads them: the theme and the
/// language live on the project, so a render that wants light has to put light
/// on the project, not on the theme alone.
void _setMode(String mode, {String language = 'en'}) {
  AppState.instance.project = Project(
    name: 'render',
    modules: {
      'app': {'language': language, 'theme': mode},
    },
  );
  // Since 56040ce the project's stored theme is only the session's starting
  // point: the tree paints AppState.themeMode, which is adopted when a project
  // is opened. Writing the module alone left the session on dark, so the light
  // and Arabic renders came out black and compared against light goldens.
  AppState.instance.adoptStoredTheme();
  AppState.instance.revision.value++;
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('slab light', (t) async {
    _setMode('light');
    await _open(t);
    await t.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/zz_slab_light.png'),
    );
  });

  testWidgets('slab dark', (t) async {
    _setMode('dark');
    await _open(t);
    await t.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/zz_slab_dark.png'),
    );
  });

  testWidgets('slab arabic', (t) async {
    // Arabic from the first frame: the language lives on the project, and a
    // switch after the first frame does not reach the tree before the capture.
    _setMode('light', language: 'ar');
    await _open(t, entry: 'البلاطات');
    await t.pumpAndSettle();
    expect(find.textContaining('البلاطات'), findsWidgets);
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/zz_slab_ar.png'),
    );
  });
}
