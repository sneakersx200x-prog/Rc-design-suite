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
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';
import 'schedule_materials_fixture.dart';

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

void _setMode(String mode, {String language = 'en'}) {
  final p = Project(
    name: 'render',
    modules: {
      'app': {'language': language, 'theme': mode},
    },
  );
  // The grades, the geometry and the loads, because a project without them is
  // not a building: every element printed 'NO MATERIALS - the project is missing
  // the concrete grade (fcu) and the steel grade (fy)', and the column screen
  // said nothing was designed. A golden cut on that records a refusal page,
  // which is the one thing this file's history says never to commit.
  p.setValue('slab', 'fcu', 30);
  p.setValue('slab', 'fy', 400);
  p.setValue('model', 'xSpans', <double>[5, 5, 5]);
  p.setValue('model', 'ySpans', <double>[5, 5]);
  p.setValue('model', 'floors', 5);
  p.setValue('model', 'storeyHeightM', 3.0);
  putHisLoads(p);
  // The cover module too. The app does not guess an exposure class or a cover:
  // with the project holding none it names all eight and prints no bar at all
  // ('This page is not printed yet. The project has not set: exposure class,
  // aggregate type, slab cover...'), which is a refusal page, not a schedule.
  p.setValue('cover', 'exposure', 'carbonation');
  p.setValue('cover', 'aggregate', 'carbonate');
  p.setValue('cover', 'slab', 20);
  p.setValue('cover', 'beam', 25);
  p.setValue('cover', 'column', 25);
  p.setValue('cover', 'footing', 50);
  p.setValue('cover', 'fireHours', 2);
  p.setValue('cover', 'slabThickness', 140);
  AppState.instance.project = p;
  AppState.instance.revision.value++;
}

void main() {
  // One shared footing project: a value left behind is a footing
  // the next test did not enter.
  setUp(() {
    PileCapProject.resetShared();
    FootingsProject.resetShared();
  });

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
    // A fixed drag, not an anchor on a mark: the set holds what the project
    // designs, so a mark moves or disappears with it - ST1-1 is not there for a
    // project with no stair, and an anchor that is missing fails the test about
    // the project rather than about the page.
    await t.drag(find.byType(Scrollable).first, const Offset(0, -2600));
    await t.pumpAndSettle();
    await t.pumpAndSettle();
    await expectLater(
      find.byType(BarSchedulesScreen),
      matchesGoldenFile('goldens/zz_schedules_page_bottom.png'),
    );
  });

  testWidgets('the footings section of the set page', (t) async {
    _setMode('dark');
    // The app holds no workbook: the footings element stands as SAMPLE INPUT,
    // which is what this golden shows.
    t.view.physicalSize = const Size(1200, 9000);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const BarSchedulesScreen()));
    for (var i = 0; i < 60 && find.text('S1-B1').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    // A fixed drag, not an anchor on a mark: the set holds what the project
    // designs, so a mark moves or disappears with it - ST1-1 is not there for a
    // project with no stair, and an anchor that is missing fails the test about
    // the project rather than about the page.
    await t.drag(find.byType(Scrollable).first, const Offset(0, -2600));
    await t.pumpAndSettle();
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
    // The cap is a singleton that holds its own input, and PileCapInput has no
    // default grade on purpose: the screen says 'Not computed: f_cu is not set,
    // and 1 more' until the cap is given the project's f_cu and f_y.
    PileCapProject.shared.update(
      PileCapProject.shared.input.copyWith(fcu: 30, fy: 400),
    );
    await t.pumpWidget(appFrame(const PileCapScreen()));
    await t.pumpAndSettle();
    // The pile cap's bar tab is called BARS: the screen's four tabs are
    // CHECKS, CAP, BARS and INPUTS (pile_cap_screen.dart), and REINFORCEMENT was
    // the name it carried before the tabs were shortened. The l10n entry for
    // the old word is still in lib/l10n.dart with nothing using it.
    await t.tap(find.text('BARS'));
    await t.pumpAndSettle();
    // Down to the bar rows, by distance rather than by a mark: the mark is
    // PC1-T only while the project's pile cap is called that, and this test is
    // about the tab and its table, not about the name.
    await t.drag(find.byType(Scrollable).first, const Offset(0, -1200));
    await t.pumpAndSettle();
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
    // The soil report's bearing pressure and the founding depth, and the
    // combined footing's haunch: FootingsConfig has no default for the first two
    // on purpose (cl. 3-5-3-10 refuses the indicative table, and 250 kPa stood
    // in for a soil report), so the screen printed 'Not computed: Allowable
    // bearing pressure - Footings screen is not set, and 1 more' and its golden
    // was a refusal page.
    FootingsProject.shared.config = const FootingsConfig(
      qAllow: 250,
      foundingDepth: 1.5,
    );
    AppState.instance.touch('footings', 'haunchCombined', 300);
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
    // A fixed drag, not an anchor on a mark: the set holds what the project
    // designs, so a mark moves or disappears with it - ST1-1 is not there for a
    // project with no stair, and an anchor that is missing fails the test about
    // the project rather than about the page.
    await t.drag(find.byType(Scrollable).first, const Offset(0, -2600));
    await t.pumpAndSettle();
    await t.pumpAndSettle();
    await expectLater(
      find.byType(BarSchedulesScreen),
      matchesGoldenFile('goldens/zz_stair_row.png'),
    );
  });
}
