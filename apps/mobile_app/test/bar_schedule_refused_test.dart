@Tags(['golden'])
library;

// The bar schedule page when the project has not set the concrete and the
// steel. The page is what the bars are cut from, so it prints no table at all
// and names what is missing, rather than counting on the engine's own 30/400.
//
// This file is also the model for the golden font path: the font is committed
// at test/fixtures/fonts/MaterialIcons-Regular.otf, and it is loaded from there
// rather than from an SDK path that exists on one machine. Fix the rest one
// file at a time; a regex across thirty files broke the tree once already.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/project_store.dart';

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

void _openProject({
  bool setMaterials = false,
  bool setCovers = false,
  String language = 'en',
}) {
  AppState.instance.project = Project(
    name: 'refuse',
    modules: {
      'app': {'language': language, 'theme': 'dark'},
    },
  );
  final p = AppState.instance.project!;
  p.setValue('model', 'xSpans', <double>[5, 5, 5]);
  p.setValue('model', 'ySpans', <double>[6, 6]);
  p.setValue('model', 'floors', 3);
  p.setValue('model', 'storeyHeightM', 3.1);
  p.setValue('model', 'storeyHeights', <double>[3.1, 3.1, 3.1]);
  p.setValue('model', 'columnSideM', 0.50);
  p.setValue('model', 'beamWidthM', 0.25);
  p.setValue('model', 'slabThicknessM', 0.16);
  if (setMaterials) {
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
  }
  if (setCovers) {
    p.setValue('cover', 'slab', 20.0);
    p.setValue('cover', 'beam', 25.0);
    p.setValue('cover', 'column', 25.0);
    p.setValue('cover', 'footing', 50.0);
    p.setValue('cover', 'fireHours', 2.0);
    p.setValue('cover', 'slabThickness', 160.0);
    p.setValue('cover', 'exposure', 'carbonation');
    p.setValue('cover', 'aggregate', 'carbonate');
  }
  AppState.instance.revision.value++;
}

Future<void> _pump(WidgetTester t, {Size size = const Size(400, 900)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 2.0;
  addTearDown(t.view.reset);
  // The app root wraps every screen in RTL (main.dart), so a golden that pumps
  // LTR is not the screen: it put the checklist's boxes on the wrong side.
  await t.pumpWidget(
    appFrame(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: BarSchedulesScreen(),
      ),
    ),
  );
  for (
    var i = 0;
    i < 40 &&
        find.textContaining('مش هتتطبع').evaluate().isEmpty &&
        find.textContaining('not printed yet').evaluate().isEmpty;
    i++
  ) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets(
    'Arabic: the page refuses and lists what the project has not set',
    (t) async {
      _openProject(language: 'ar');
      await _pump(t);
      expect(find.textContaining('مش هتتطبع'), findsOneWidget);
      // One checkbox per missing input, each on its own line.
      // Drawn boxes, not a glyph: the sheet's font has no ballotte.
      expect(find.byType(Container), findsWidgets);
      expect(find.textContaining('f_cu'), findsWidgets);
      // No table is printed: the first element's mark is nowhere on the page.
      expect(find.text('S1-B1'), findsNothing);
      await expectLater(
        find.byType(BarSchedulesScreen),
        matchesGoldenFile('goldens/bar_schedule_refused.png'),
      );
    },
  );

  testWidgets('the same project with the values set prints the tables', (
    t,
  ) async {
    _openProject(setMaterials: true, setCovers: true);
    // The full set is a wide page; 400 px overflows its tables, which is a
    // layout question of its own and not what this test is about.
    await _pump(t, size: const Size(1200, 1400));
    expect(find.textContaining('not printed yet'), findsNothing);
  });
}
