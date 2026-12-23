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


import 'goldens_file_harness.dart';

// One part of the workbook goldens. See goldens_file_harness.dart for why
// they are split: the isolate could not hold the whole set on a 2 GB machine.
void main() {
  installWorkbookGoldenHooks();

  testWidgets('home with his workbook open', (tester) async {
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

}
