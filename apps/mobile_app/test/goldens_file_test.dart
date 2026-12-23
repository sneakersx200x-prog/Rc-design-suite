@Tags(['golden'])
library;

// Golden renders of screens that read his workbook file, kept apart from the
// asset suite: opening the file takes seconds, and every one of these in the
// same run as the rest did not finish. Run this file on its own after
// regenerating any of its PNGs:
//   flutter test test/goldens_file_test.dart --update-goldens
//
// Every number on these screens is a stored value read from the file, shown
// with the cell it came from; nothing here is computed from the file.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/design/continuous_beam_diagrams.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/eval/workbook_service.dart';
import 'package:astruct/eval/workbook_source.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/slab_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  // The faces live in the repo so a golden renders the same on any machine,
  // including a CI runner with no system fonts installed. The system paths stay
  // as a fallback for a checkout that predates the bundled copies.
  String pick(String bundled, String system) =>
      File(bundled).existsSync() ? bundled : system;
  final latin = pick(
    'test/fixtures/fonts/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  );
  final arabic = pick(
    'test/fixtures/fonts/NotoNaskhArabic-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf',
  );
  final loader = FontLoader('Roboto');
  for (final path in [latin, arabic]) {
    final file = File(path);
    if (!file.existsSync()) {
      throw StateError('font not found: $path');
    }
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();

  final manrope = File('assets/fonts/Manrope.ttf');
  if (manrope.existsSync()) {
    final l = FontLoader('Manrope');
    l.addFont(Future.value(ByteData.sublistView(manrope.readAsBytesSync())));
    await l.load();
  }

  // The app's Arabic fallback, under the family name the styles ask for.
  final arabicUi = File('assets/fonts/NotoSansArabic-Regular.ttf');
  if (arabicUi.existsSync()) {
    final l = FontLoader('NotoSansArabic');
    l.addFont(Future.value(ByteData.sublistView(arabicUi.readAsBytesSync())));
    await l.load();
  }

  final icons = pick(
    'test/fixtures/fonts/MaterialIcons-Regular.otf',
    '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  final iconFile = File(icons);
  if (iconFile.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons');
    iconLoader.addFont(
      Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
    );
    await iconLoader.load();
  }
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    final graph =
        Platform.environment['WORKBOOK_GRAPH'] ??
        '../../tools/graph/build334.graph.tsv.gz';
    if (File(graph).existsSync()) {
      WorkbookService.overridePath = graph;
      await WorkbookService.load();
    }
  });

  // No test inherits the previous one's open file.
  setUp(() {
    WorkbookService.clear();
    WorkbookService.filePath = null;
    WorkbookFiles.current = null;
    WorkbookFiles.lastOpenMs = null;
  });

  testWidgets('home with his workbook open', (tester) async {
    // His workbook is 15 MB of his own work and it changes daily: in the repo
    // it would be a conflict on every edit and CI would run against a stale
    // copy. The four reads below and the home capture need it, so they are
    // skipped here and the gap is recorded in doc/code-gaps.md.
    if (!File('/downloads/b498-153735a0-353aeb56.xlsx').existsSync()) {
      markTestSkipped(
        "requires the user's workbook (not in the repo) - this path is not "
        'covered by CI',
      );
      return;
    }

    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    const path = '/downloads/b498-153735a0-353aeb56.xlsx';
    final source = await tester.runAsync(() => WorkbookFiles.open(path));
    expect(source, isNotNull);
    // A measured time changes every run; the golden holds it still.
    WorkbookFiles.lastOpenMs = 4100;
    await tester.pumpWidget(
      appFrame(const HomePremium(projectName: 'Tower A')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(
      find.byType(HomePremium),
      matchesGoldenFile('goldens/home_workbook_open.png'),
    );
  });

  testWidgets('the model in plan, with no workbook open', (tester) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const PlanScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(
      find.byType(PlanScreen),
      matchesGoldenFile('goldens/plan_model.png'),
    );
  });

  testWidgets('the elements the model derives from the grid', (tester) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const PlanScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('ELEMENTS'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PlanScreen),
      matchesGoldenFile('goldens/plan_elements.png'),
    );
  });

  testWidgets('the building in 3D, from the model', (tester) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const PlanScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PlanScreen),
      matchesGoldenFile('goldens/plan_3d.png'),
    );
  });

  testWidgets(
    'the model opens on his rectangle, columns by tap, the stair marked',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(appFrame(const PlanScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      // Mark the middle bay as the stair.
      await tester.tap(find.text('MARK THE STAIR'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(180, 232));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(PlanScreen),
        matchesGoldenFile('goldens/plan_rectangle.png'),
      );
    },
  );

  testWidgets('tapping a beam line in the model opens its diagrams', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const PlanScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('ELEMENTS'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('along X, on grid line').first);
    await tester.pumpAndSettle();
    expect(find.byType(BeamLineScreen), findsOneWidget);
    await expectLater(
      find.byType(BeamLineScreen),
      matchesGoldenFile('goldens/beam_line_tapped.png'),
    );
  });

  testWidgets('the beam diagrams from the engine, continuity included', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final result = ContinuousBeam([
      const BeamSpan(lengthM: 6.0, wKnm: 22.4),
      const BeamSpan(lengthM: 4.5, wKnm: 22.4),
      const BeamSpan(lengthM: 6.0, wKnm: 22.4),
    ]).solve();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          backgroundColor: const Color(0xFF071019),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: Alignment.topCenter,
                child: BeamDiagramCard(
                  name: 'B1',
                  result: result,
                  widthMm: 250,
                  depthMm: 700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(
      find.byType(BeamDiagramCard),
      matchesGoldenFile('goldens/beam_diagrams.png'),
    );
  });

  testWidgets('slabs, panel by panel from the model', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const SlabScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(SlabScreen),
      matchesGoldenFile('goldens/slabs.png'),
    );
  });

  testWidgets('two floors from an angle, to prove the occlusion', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const PlanScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
    // The camera patch replaced the old TOP 2 / F1..F5 strip with one floor
    // chip per floor and an All floors chip; the test follows the control that
    // is there now.
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PlanScreen),
      matchesGoldenFile('goldens/plan_3d_two_floors.png'),
    );
  });

  // The old ORBIT / WALK switch is gone: the camera patch replaced it with a
  // free camera, so there is no eye-height walk to record. What is still worth
  // a golden is the view the walk was there for, the building seen from below,
  // which is now the Under chip.
  testWidgets('the model from below, looking up at the underside', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const PlanScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Under'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PlanScreen),
      matchesGoldenFile('goldens/plan_3d_under.png'),
    );
  });

  testWidgets('slab results read from his workbook file', (tester) async {
    // His workbook is 15 MB of his own work and it changes daily: in the repo
    // it would be a conflict on every edit and CI would run against a stale
    // copy. The four reads below and the home capture need it, so they are
    // skipped here and the gap is recorded in doc/code-gaps.md.
    if (!File('/downloads/b498-153735a0-353aeb56.xlsx').existsSync()) {
      markTestSkipped(
        "requires the user's workbook (not in the repo) - this path is not "
        'covered by CI',
      );
      return;
    }

    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(
      () => WorkbookFiles.open('/downloads/b498-153735a0-353aeb56.xlsx'),
    );
    expect(source, isNotNull);
    await tester.pumpWidget(appFrame(const SlabScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('RESULTS'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 900)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await expectLater(
      find.byType(SlabScreen),
      matchesGoldenFile('goldens/slab_file_results.png'),
    );
  });

  testWidgets('pile cap checks read from his workbook file', (tester) async {
    // His workbook is 15 MB of his own work and it changes daily: in the repo
    // it would be a conflict on every edit and CI would run against a stale
    // copy. The four reads below and the home capture need it, so they are
    // skipped here and the gap is recorded in doc/code-gaps.md.
    if (!File('/downloads/b498-153735a0-353aeb56.xlsx').existsSync()) {
      markTestSkipped(
        "requires the user's workbook (not in the repo) - this path is not "
        'covered by CI',
      );
      return;
    }

    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(
      () => WorkbookFiles.open('/downloads/b498-153735a0-353aeb56.xlsx'),
    );
    expect(source, isNotNull);
    await tester.pumpWidget(appFrame(const PileCapScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await expectLater(
      find.byType(PileCapScreen),
      matchesGoldenFile('goldens/pilecap_file_checks.png'),
    );
  });

  testWidgets('column detail read from his workbook file', (tester) async {
    // His workbook is 15 MB of his own work and it changes daily: in the repo
    // it would be a conflict on every edit and CI would run against a stale
    // copy. The four reads below and the home capture need it, so they are
    // skipped here and the gap is recorded in doc/code-gaps.md.
    if (!File('/downloads/b498-153735a0-353aeb56.xlsx').existsSync()) {
      markTestSkipped(
        "requires the user's workbook (not in the repo) - this path is not "
        'covered by CI',
      );
      return;
    }

    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(
      () => WorkbookFiles.open('/downloads/b498-153735a0-353aeb56.xlsx'),
    );
    expect(source, isNotNull);
    await tester.pumpWidget(appFrame(const ColumnScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('DETAIL'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(
      find.byType(ColumnScreen),
      matchesGoldenFile('goldens/column_file_detail.png'),
    );
  });

  testWidgets('combined footing read from his workbook file', (tester) async {
    // His workbook is 15 MB of his own work and it changes daily: in the repo
    // it would be a conflict on every edit and CI would run against a stale
    // copy. The four reads below and the home capture need it, so they are
    // skipped here and the gap is recorded in doc/code-gaps.md.
    if (!File('/downloads/b498-153735a0-353aeb56.xlsx').existsSync()) {
      markTestSkipped(
        "requires the user's workbook (not in the repo) - this path is not "
        'covered by CI',
      );
      return;
    }

    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(
      () => WorkbookFiles.open('/downloads/b498-153735a0-353aeb56.xlsx'),
    );
    expect(source, isNotNull);
    await tester.pumpWidget(appFrame(const CombinedFootingScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 80));
    await expectLater(
      find.byType(CombinedFootingScreen),
      matchesGoldenFile('goldens/combined_footing_file.png'),
    );
  });

  testWidgets('loads, with no workbook open anywhere', (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const LoadsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(
      find.byType(LoadsScreen),
      matchesGoldenFile('goldens/loads_file.png'),
    );
  });

  testWidgets('loads after an edit: his value and ours side by side', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const LoadsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // Change the live load from 2.00 to 3.00, the way he would.
    final field = find.byType(TextField).at(7);
    await tester.enterText(field, '3');
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(
      find.byType(LoadsScreen),
      matchesGoldenFile('goldens/loads_edited.png'),
    );
  });

  testWidgets('footing detail read from his workbook file', (tester) async {
    // His workbook is 15 MB of his own work and it changes daily: in the repo
    // it would be a conflict on every edit and CI would run against a stale
    // copy. This read needs it, so it is skipped here and the gap is recorded
    // in doc/code-gaps.md.
    if (!File('/downloads/b498-153735a0-353aeb56.xlsx').existsSync()) {
      markTestSkipped(
        "requires the user's workbook (not in the repo) - this path is not "
        'covered by CI',
      );
      return;
    }

    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(
      () => WorkbookFiles.open('/downloads/b498-153735a0-353aeb56.xlsx'),
    );
    expect(source, isNotNull);
    await tester.pumpWidget(appFrame(const FootingScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('DETAIL'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(
      find.byType(FootingScreen),
      matchesGoldenFile('goldens/footing_file_detail.png'),
    );
  });

  // The tab renders live here, not in the asset suite: with no file open these
  // screens show the no-file state and have no tabs to tap.
  for (final t in ['FOOTINGS', 'DETAIL']) {
    testWidgets('footing tab $t, from his file', (tester) async {
      // His workbook is 15 MB of his own work and it changes daily: in the
      // repo it would be a conflict on every edit and CI would run against a
      // stale copy. This tab needs it, so it is skipped and the gap is in
      // doc/code-gaps.md.
      if (!File('/downloads/b498-153735a0-353aeb56.xlsx').existsSync()) {
        markTestSkipped(
          "requires the user's workbook (not in the repo) - this path is not "
          'covered by CI',
        );
        return;
      }

      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final source = await tester.runAsync(
        () => WorkbookFiles.open('/downloads/b498-153735a0-353aeb56.xlsx'),
      );
      expect(source, isNotNull);
      await tester.pumpWidget(appFrame(const FootingScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      if (t != 'FOOTINGS') {
        await tester.tap(find.text(t));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
      }
      await expectLater(
        find.byType(FootingScreen),
        matchesGoldenFile('goldens/footing_tab_${t.toLowerCase()}.png'),
      );
    });
  }

  // The third tab is REINFORCEMENT on the current tree (it was renamed from
  // BARS in 65e4953, which is on the app branch ahead of the commit this clone
  // was taken at). The tap finds nothing at 28b7487 only because that commit is
  // behind; it is not a gap in the screen and this test is not stale.
  for (final t in ['CHECKS', 'CAP', 'REINFORCEMENT']) {
    testWidgets('pile cap tab $t, from his file', (tester) async {
    if (!File('/downloads/b498-153735a0-353aeb56.xlsx').existsSync()) {
      markTestSkipped(
        "requires the user's workbook (not in the repo) - this path is not "
        'covered by CI',
      );
      return;
    }

      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final source = await tester.runAsync(
        () => WorkbookFiles.open('/downloads/b498-153735a0-353aeb56.xlsx'),
      );
      expect(source, isNotNull);
      await tester.pumpWidget(appFrame(const PileCapScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      if (t != 'CHECKS') {
        await tester.tap(find.text(t));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
      }
      await expectLater(
        find.byType(PileCapScreen),
        matchesGoldenFile('goldens/pilecap_tab_${t.toLowerCase()}.png'),
      );
    });
  }
}
