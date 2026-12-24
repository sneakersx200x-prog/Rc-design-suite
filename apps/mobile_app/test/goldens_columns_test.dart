@Tags(['golden'])
library;

// The columns shots. Split out of one file so each compiles on its own: the whole set
// in one file was enough to take the Dart compiler down on a loaded machine, and
// the split is in the files, not in the scenes - same shots, same names, same
// numbers.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/splash_premium.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/projects_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/slab_screen.dart';
import 'package:astruct/design/splash_vector.dart';
import 'package:astruct/main.dart';

import 'app_frame.dart';
import 'golden_fonts.dart';
import 'schedule_materials_fixture.dart';


import 'app_frame.dart';
import 'full_project_fixture.dart';
import 'golden_fonts.dart';
import 'golden_nav.dart';

void main() {
  setUpAll(() async {
    await loadGoldenFonts();
  });

  setUp(() {
    AppState.instance.project = null;
    FootingsProject.resetShared();
    PileCapProject.resetShared();
  });

  for (final t in ['GROUPS', 'DETAIL']) {
    testWidgets('column tab $t', (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      // The detail tab designs nothing for a project that does not hold its
      // grades, and this tab is here to record the design it draws.
      enterDesignProject();
      addTearDown(() => AppState.instance.project = null);
      await tester.pumpWidget(appFrame(const ColumnScreen()));
      await tester.pumpAndSettle();
      if (t != 'GROUPS') {
        await tester.tap(find.text(t));
        await tester.pumpAndSettle();
      }
      await expectLater(
        find.byType(ColumnScreen),
        matchesGoldenFile('goldens/column_tab_${t.toLowerCase()}.png'),
      );
    });
  }

  // The footing and pile cap tab renders moved to goldens_file_test.dart:
  // with no workbook open those screens show the no-file state and have no
  // tabs to tap.

  testWidgets('columns screen reached from home', (tester) async {
    // Phone width, tall enough to hold the whole page: 360 x 2400 logical.
    tester.view.physicalSize = const Size(1080, 9600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openFromHome(tester, 'Columns', find.byType(ColumnScreen));
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/column_screen_full.png'),
    );
  });

testWidgets('columns screen reached from home, empty project', (tester) async {
    // Phone width, tall enough to hold the whole page: 360 x 2400 logical.
    tester.view.physicalSize = const Size(1080, 9600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester, design: false);
    await openFromHome(tester, 'Columns', find.byType(ColumnScreen));
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/column_screen_full_empty_refusal.png'),
    );
  });

  testWidgets('columns screen, phone viewport', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await openAtPhoneSize(tester, 'Columns', const Size(1080, 2400));
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/column_screen_phone.png'),
    );
  });

  testWidgets('column tab detail, empty project', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    AppState.instance.project = null;
    await tester.pumpWidget(appFrame(const ColumnScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DETAIL'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ColumnScreen),
      matchesGoldenFile('goldens/column_tab_detail_empty_refusal.png'),
    );
  });

}
