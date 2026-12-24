@Tags(['golden'])
library;

// The home shots. Split out of one file so each compiles on its own: the whole set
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

  testWidgets('home screen, full page', (tester) async {
    tester.view.physicalSize = const Size(1080, 4600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/home_screen_full.png'),
    );
  });

  testWidgets('home screen, phone viewport', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/home_screen_default.png'),
    );
  });

  testWidgets('building screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const BuildingScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BuildingScreen),
      matchesGoldenFile('goldens/building_screen.png'),
    );
  });

  testWidgets('splash premium', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      for (final a in ['assets/brand/mark.png', 'assets/brand/hero.jpg']) {
        await precacheImage(
          AssetImage(a),
          tester.element(find.byType(Container).first),
        );
      }
    });
    await tester.pumpWidget(appFrame(const SplashPremium(onStart: noop)));
    // The photograph drifts forever, so this screen never settles: pump past
    // the settle animation instead of waiting for quiet.
    await tester.pump(const Duration(milliseconds: 700));
    await expectLater(
      find.byType(SplashPremium),
      matchesGoldenFile('goldens/splash_premium.png'),
    );
  });

  testWidgets('home premium', (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/brand/mark_small.png'),
        tester.element(find.byType(Container).first),
      );
    });
    await tester.pumpWidget(appFrame(const HomePremium()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(HomePremium),
      matchesGoldenFile('goldens/home_premium.png'),
    );
  });

  testWidgets('projects empty state', (tester) async {
    final parent = Directory.systemTemp.createTempSync('astruct-golden-empty');
    addTearDown(() => parent.deleteSync(recursive: true));
    Directory('${parent.path}/$kProjectsFolder').createSync(recursive: true);
    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectsScreen(
          store: ProjectStore(docsRoot: parent),
          initial: const [],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await expectLater(
      find.byType(ProjectsScreen),
      matchesGoldenFile('goldens/projects_empty.png'),
    );
  });

  // His own file, opened the way the picker opens it: the same call, from a path.

  for (final t in ['PROJECTS', 'WHAT SAVED']) {
    testWidgets('projects tab $t', (tester) async {
      final parent = Directory.systemTemp.createTempSync(
        'astruct-golden-projects',
      );
      addTearDown(() => parent.deleteSync(recursive: true));
      final dir = Directory('${parent.path}/$kProjectsFolder')
        ..createSync(recursive: true);
      File('${dir.path}/tower-a.json').writeAsStringSync(
        jsonEncode({
          // The id is in the file and matches the file's name, so the store
          // reads it as it stands. Without it the store treats the file as one
          // from before the id existed, rewrites it under its own name, and the
          // rewrite stamps `modified` with the clock: the list then printed
          // "last saved today 7:02 pm" and the shot differed on every run.
          'id': 'tower-a',
          'schema': 1,
          'name': 'Tower A',
          'created': '2026-12-18T09:10:00.000',
          'modified': '2026-12-20T07:42:00.000',
          'source': {'build': '334', 'sha': 'bfe79762'},
          'modules': {
            'Beam': {'b': 250.0, 'h': 600.0},
            'Slab': {'t': 160.0},
            'Column': {'b': 300.0, 'h': 700.0},
          },
        }),
      );
      File('${dir.path}/villa-b.json').writeAsStringSync(
        jsonEncode({
          'id': 'villa-b',
          'schema': 1,
          'name': 'Villa B',
          'created': '2026-12-19T11:00:00.000',
          'modified': '2026-12-19T15:20:00.000',
          'source': {'build': '334', 'sha': 'bfe79762'},
          'modules': {
            'Footing': {'b': 2200.0},
          },
        }),
      );
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final seeded =
          await tester.runAsync(() => ProjectStore(docsRoot: parent).list()) ??
          const [];
      await tester.pumpWidget(
        appFrame(
          ProjectsScreen(
            store: ProjectStore(docsRoot: parent),
            initial: seeded,
          ),
        ),
      );
      // The list comes off disk, so let real IO finish, then pump frames.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      if (t == 'WHAT SAVED') {
        await tester.tap(find.text('WHAT IS SAVED'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      }
      await expectLater(
        find.byType(ProjectsScreen),
        matchesGoldenFile(
          'goldens/projects_tab_${t == 'WHAT SAVED' ? 'saved' : 'list'}.png',
        ),
      );
    });
  }
}
