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

  testWidgets('slab results read from his workbook file', (tester) async {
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

}
