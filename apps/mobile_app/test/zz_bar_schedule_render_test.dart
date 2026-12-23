@Tags(['golden'])
library;

// Renders of the bar schedule set, produced headlessly by `flutter test`:
// the combined page at its top and at its bottom, and one element's schedule
// on its own (the pile cap, which carries both a counted row and a row that
// says in words why it has no count).
//
// HELD, DO NOT RE-CUT ON YOUR OWN. The goldens in this file are stale from
// 6c2541f onward: the footings section of the set page went from a single
// "not designed - no file open" row to the four footings the app designs, so
// the page, the Arabic page, the stair row and the pile cap render all differ
// (0.21% to 1.06%). Main's decision on 23 Dec is to cut them once, after the
// pile cap and the combined footing have left the workbook too - not once per
// screen. Re-cutting them before that point would bake in an intermediate set
// and hide the next change. Ask main, then cut all of them in one commit.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void _setMode(String mode, {String language = 'en'}) {
  AppState.instance.project = Project(
    name: 'render',
    modules: {
      'app': {'language': language, 'theme': mode},
    },
  );
  AppState.instance.revision.value++;
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('the combined page, top', (t) async {
    _setMode('dark');
    t.view.physicalSize = const Size(1200, 3900);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const BarSchedulesScreen()));
    // The set is built off the first frame: the column design solves the frame.
    for (var i = 0; i < 40 && find.text('S1-B1').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    await expectLater(
      find.byType(BarSchedulesScreen),
      matchesGoldenFile('goldens/zz_schedules_page_top.png'),
    );
  });

  testWidgets('the combined page, bottom', (t) async {
    _setMode('dark');
    t.view.physicalSize = const Size(1200, 3900);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const BarSchedulesScreen()));
    for (var i = 0; i < 40 && find.text('S1-B1').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    await t.dragUntilVisible(
      find.text('ST1-1'),
      find.byType(Scrollable).first,
      const Offset(0, -600),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(BarSchedulesScreen),
      matchesGoldenFile('goldens/zz_schedules_page_bottom.png'),
    );
  });

  testWidgets('the footings section of the set page', (t) async {
    _setMode('dark');
    // The footings section says whether an open workbook gave it the rows, and
    // the golden records the answer. It does not open one: a golden that
    // depends on a file some machines have and others do not is a snapshot of
    // the machine, not of the screen. The workbook path is exercised by
    // footings_from_his_file_test, which reads the file when it is there.
    WorkbookService.clear();
    WorkbookService.filePath = null;
    addTearDown(() {
      WorkbookService.clear();
      WorkbookService.filePath = null;
    });
>>>>>>> 9a0c048 (3D: the block is one page, and the line under the picture stays on it)
    t.view.physicalSize = const Size(1200, 9000);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const BarSchedulesScreen()));
    for (var i = 0; i < 60 && find.text('S1-B1').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    await t.dragUntilVisible(
      find.text('Footings'),
      find.byType(Scrollable).first,
      const Offset(0, -600),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(BarSchedulesScreen),
      matchesGoldenFile('goldens/zz_footings_section.png'),
    );
  });

  testWidgets('one element: the pile cap schedule', (t) async {
    _setMode('dark');
    t.view.physicalSize = const Size(1080, 2600);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const PileCapScreen()));
    await t.pumpAndSettle();
    // The pile cap screen's tabs are CHECKS / CAP / BARS / INPUTS since the
    // footing rework; the reinforcement table is behind BARS.
    await t.tap(find.text('BARS'));
    await t.pumpAndSettle();
    await t.dragUntilVisible(
      find.text('PC1-T'),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(PileCapScreen),
      matchesGoldenFile('goldens/zz_pilecap_schedule.png'),
    );
  });

  testWidgets('one element: a beam line', (t) async {
    _setMode('dark');
    // 420 logical points wide: the beam card's own header row overflows at 360
    // in this renderer, before any schedule is drawn, and that is not this
    // change's to fix.
    t.view.physicalSize = const Size(1440, 3600);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final model = BuildingModel();
    await t.pumpWidget(
      MaterialApp(
        home: BeamLineScreen(line: model.beamLines.first, model: model),
      ),
    );
    await t.pumpAndSettle();
    await t.dragUntilVisible(
      find.text('BAR SCHEDULE'),
      find.byType(Scrollable).first,
      const Offset(0, -400),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(BeamLineScreen),
      matchesGoldenFile('goldens/zz_beam_schedule.png'),
    );
  });

  testWidgets('one element: a column group', (t) async {
    _setMode('dark');
    t.view.physicalSize = const Size(1080, 3400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const ColumnScreen()));
    for (var i = 0; i < 40 && find.text('DETAIL').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    await t.tap(find.text('DETAIL'));
    await t.pumpAndSettle();
    // The schedule is the last block on the detail page: go to the end.
    for (var i = 0; i < 14; i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await t.pump();
    }
    await t.pumpAndSettle();
    await expectLater(
      find.byType(ColumnScreen),
      matchesGoldenFile('goldens/zz_column_schedule.png'),
    );
  });

  testWidgets('the combined page, Arabic', (t) async {
    _setMode('dark', language: 'ar');
    t.view.physicalSize = const Size(1200, 3900);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const BarSchedulesScreen()));
    for (var i = 0; i < 40 && find.text('S1-B1').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    await expectLater(
      find.byType(BarSchedulesScreen),
      matchesGoldenFile('goldens/zz_schedules_page_ar.png'),
    );
  });

  testWidgets('one element: the combined footing', (t) async {
    _setMode('dark');
    t.view.physicalSize = const Size(1080, 4200);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: CombinedFootingScreen()));
    await t.pumpAndSettle();
    for (var i = 0; i < 16; i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await t.pump();
    }
    await t.pumpAndSettle();
    await expectLater(
      find.byType(CombinedFootingScreen),
      matchesGoldenFile('goldens/zz_combined_footing_schedule.png'),
    );
  });

  testWidgets('the stair row, on the set page', (t) async {
    _setMode('dark');
    t.view.physicalSize = const Size(1200, 3900);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: BarSchedulesScreen()));
    for (var i = 0; i < 40 && find.text('S1-B1').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    await t.dragUntilVisible(
      find.text('ST1-1'),
      find.byType(Scrollable).first,
      const Offset(0, -600),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(BarSchedulesScreen),
      matchesGoldenFile('goldens/zz_stair_row.png'),
    );
  });
}
