@Tags(['golden'])
library;

// The cap shots. Split out of one file so each compiles on its own: the whole set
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

  testWidgets('pile cap screen, full page', (tester) async {
    tester.view.physicalSize = const Size(1080, 5200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openFromHome(tester, 'Pile cap', find.byType(PileCapScreen));
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/pile_cap_full.png'),
    );
  });

testWidgets('pile cap screen, full page, empty project', (tester) async {
    tester.view.physicalSize = const Size(1080, 5200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester, design: false);
    await openFromHome(tester, 'Pile cap', find.byType(PileCapScreen));
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/pile_cap_full_empty_refusal.png'),
    );
  });

  testWidgets('pile cap screen, phone viewport', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await openAtPhoneSize(tester, 'Pile cap', const Size(1080, 2400));
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/pile_cap_phone.png'),
    );
  });
}
