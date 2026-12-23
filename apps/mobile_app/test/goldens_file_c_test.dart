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
