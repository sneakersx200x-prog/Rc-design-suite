@Tags(['golden'])
library;

// The beams shots. Split out of one file so each compiles on its own: the whole set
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

  testWidgets('beam screen reached from home', (tester) async {
    tester.view.physicalSize = const Size(1080, 9600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openFromHome(tester, 'Beams', find.byType(BeamsScreen));
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/beam_screen_full.png'),
    );
  });

testWidgets('beam screen reached from home, empty project', (tester) async {
    tester.view.physicalSize = const Size(1080, 9600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester, design: false);
    await openFromHome(tester, 'Beams', find.byType(BeamsScreen));
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/beam_screen_full_empty_refusal.png'),
    );
  });
}
