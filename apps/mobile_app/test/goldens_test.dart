@Tags(['golden'])
library;

// Golden renders of the slab screen, produced headlessly by `flutter test`.
//
// The test environment has no display and, by default, no real fonts: text
// would render as boxes. Both a Latin and an Arabic face are loaded here so the
// PNGs show what the phone shows. Surface is a phone: 360 x 800 logical pixels
// at device pixel ratio 3 (1080 x 2400 physical).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/splash_premium.dart';
import 'package:astruct/design/start_screen.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/projects_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/slab_screen.dart';
import 'package:astruct/design/hero_asset.dart';
import 'package:astruct/design/splash_vector.dart';
import 'package:astruct/main.dart';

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

  // The app's display face, so a golden shows what the phone shows.
  final manrope = File('assets/fonts/Manrope.ttf');
  if (manrope.existsSync()) {
    final l = FontLoader('Manrope');
    l.addFont(Future.value(ByteData.sublistView(manrope.readAsBytesSync())));
    await l.load();
  }

  // The app's Arabic fallback, under the family name the styles ask for. Without
  // it an Arabic line in a golden renders as a row of boxes, which is exactly
  // the defect the goldens exist to show.
  final arabicUi = File('assets/fonts/NotoSansArabic-Regular.ttf');
  if (arabicUi.existsSync()) {
    final l = FontLoader('NotoSansArabic');
    l.addFont(Future.value(ByteData.sublistView(arabicUi.readAsBytesSync())));
    await l.load();
  }

  // Icon font, so the back arrow renders instead of a box.
  final icons = pick(
    'test/fixtures/fonts/MaterialIcons-Regular.otf',
    'test/fixtures/fonts/MaterialIcons-Regular.otf',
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

/// The app opens on the dashboard: it is the home screen now
/// (`DashboardScreen.enabled`, default on), and the splash's one action is
/// gone. The tests used to tap "Get started" and stopped at the first frame -
/// the tag kept them from ever running, so nobody saw it.
Future<void> pumpHome(WidgetTester tester) async {
  await tester.pumpWidget(const RcDesignSuiteApp());
  await tester.pumpAndSettle();
  // The home used to sit behind a splash whose action read 'Get started'. The
  // app opens on StartScreen now, and its action reads 'Start a design'
  // (Arabic: a different word again), so a text tap is a trap in both
  // languages. Take the action the button carries, not the words on it.
  // A test that has already put a project on the app opens straight on the
  // dashboard, with no start screen in the tree; one that has not still comes
  // through it.
  // And the app's own two-second warm-up, which starts on the first frame:
  // left pending, the test ends with a live timer and fails on the timer rather
  // than on its picture. Pumped here, once, for every test that opens the app.
  await tester.pump(const Duration(seconds: 2, milliseconds: 100));
  final start = find.byType(StartScreen);
  if (start.evaluate().isNotEmpty) {
    tester.widget<StartScreen>(start).onStart!();
    await tester.pumpAndSettle();
  }
}

/// The home opens on the project now, and the modules are a tab at the foot of
/// it, not a grid on the first page. A test that wants a module taps through
/// this first; a test that wants the home itself does not.
Future<void> openModules(WidgetTester tester) async {
  final modules = find.text('Modules');
  if (modules.evaluate().isNotEmpty) {
    await tester.tap(modules.first);
    await tester.pumpAndSettle();
  }
}

void main() {
  // The store holds a debounce timer: a test that ends with one
  // pending fails on its own timer, not on what it tested.
  tearDown(() {
    AppState.instance.store.dispose();
  });

  setUpAll(() async {
    await _loadFonts();
  });

  // The home is 1402.9 logical pixels tall and its viewport is 679, so it is
  // three slices, the last one short. The count is the record - see
  // expectGoldenSlices.
  testWidgets('home screen, full page', (tester) async {
    sliceViewport(tester);
    await pumpHome(tester);
    await expectGoldenSlices(
      tester,
      find.byType(RcDesignSuiteApp),
      goldenBase: 'goldens/home_screen_full',
      expectedSlices: 3,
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

  testWidgets('slab screen reached from home', (tester) async {
    sliceViewport(tester);
    await pumpHome(tester);
    await openModules(tester);
    enterDesignInputs();
    await tester.tap(find.text('Slabs'));
    await tester.pumpAndSettle();
    await expectGoldenSlices(
      tester,
      find.byType(RcDesignSuiteApp),
      goldenBase: 'goldens/slab_screen_full',
      expectedSlices: 5,
    );
  });

  testWidgets('panel table reached from the slab screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 5200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openModules(tester);
    enterDesignInputs();
    await tester.tap(find.text('Slabs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RESULTS'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Panel table'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/panel_table_full.png'),
    );
  });

  testWidgets('building screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // The building draws the footings it is given. With no project there are
    // none, and the picture is a frame standing on nothing - which is what the
    // master showed only because the run before it had left a project behind.
    AppState.instance.startProjectIfNone('design');
    enterDesignInputs();
    enterFootingsFromModel();
    // The store saves on a debounce: pumped here so the timer is spent inside
    // the test instead of being reported as pending after it.
    await tester.pump(const Duration(seconds: 1));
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
    // Pumped before the images are precached: precacheImage hangs the load on
    // an element, and before the first pump there is no Container in the tree,
    // so the precache threw Bad state and the comparison was never reached.
    await tester.pumpWidget(appFrame(const SplashPremium(onStart: _noop)));
    await tester.runAsync(() async {
      for (final a in ['assets/brand/mark.png', 'assets/brand/hero.jpg']) {
        await precacheImage(
          AssetImage(a),
          tester.element(find.byType(Container).first),
        );
      }
    });
    // The photograph drifts forever, so this screen never settles: pump past
    // the settle animation instead of waiting for quiet.
    await tester.pump(const Duration(milliseconds: 700));
    await expectLater(
      find.byType(SplashPremium),
      matchesGoldenFile('goldens/splash_premium.png'),
    );
  });

  for (final v in [('photo', true), ('pure', false)]) {
    testWidgets('splash vector ${v.$1}', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      // Pumped first, then decoded: precacheImage hangs the load on an
      // element, and before the first pump there is no Container in the tree -
      // the same defect the premium splash above was fixed for, still here.
      await tester.pumpWidget(
        appFrame(SplashVector(onStart: _noop, withPhoto: v.$2)),
      );
      // And the plates the rotator actually shows, which are the three webp
      // files, not the mark.png/hero.jpg pair the premium splash uses: the
      // picture was never decoded, so the splash recorded as a black screen
      // with its type on it.
      await tester.runAsync(() async {
        for (final p in HeroPlates.all) {
          await precacheImage(
            AssetImage(p.asset),
            tester.element(find.byType(SplashVector)),
          );
        }
      });
      await tester.pump(const Duration(milliseconds: 700));
      await expectLater(
        find.byType(SplashVector),
        matchesGoldenFile('goldens/splash_vector_${v.$1}.png'),
      );
    });
  }

  testWidgets('home premium', (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // The screen names the project it is showing. With none, it says "No
    // project yet" - a real state, but not the one this master is of: it was
    // taken while the run before it had left a project open. Created here, with
    // a fixed date, so the picture does not change when the clock does.
    final project = AppState.instance.startProjectIfNone('design');
    project
      ..created = DateTime(2026, 12, 18, 9, 10)
      ..modified = DateTime(2026, 12, 20, 7, 42);
    // The store saves on a debounce: pumped here so the timer is spent inside
    // the test instead of being reported as pending after it.
    await tester.pump(const Duration(seconds: 1));
    // Pumped first: precacheImage hangs the load on an element, and before the
    // first pump there is no Container in the tree to hang it on.
    await tester.pumpWidget(appFrame(const HomePremium()));
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/brand/mark_small.png'),
        tester.element(find.byType(HomePremium)),
      );
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(HomePremium),
      matchesGoldenFile('goldens/home_premium.png'),
    );
  });

  testWidgets('beam screen reached from home', (tester) async {
    tester.view.physicalSize = const Size(1080, 9600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openModules(tester);
    enterDesignInputs();
    await tester.tap(find.text('Beams'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/beam_screen_full.png'),
    );
  });

  for (final t in ['GEOMETRY', 'MATERIALS', 'RESULTS']) {
    testWidgets('slab tab $t', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      enterDesignInputs();
      await tester.pumpWidget(appFrame(const SlabScreen()));
      await tester.pumpAndSettle();
      if (t != 'GEOMETRY') {
        await tester.tap(find.text(t));
        await tester.pumpAndSettle();
      }
      await expectLater(
        find.byType(SlabScreen),
        matchesGoldenFile('goldens/slab_tab_${t.toLowerCase()}.png'),
      );
    });
  }

  for (final t in ['GROUPS', 'DETAIL']) {
    testWidgets('column tab $t', (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      enterDesignInputs();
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

  testWidgets('columns screen reached from home', (tester) async {
    // Phone width, tall enough to hold the whole page: 360 x 2400 logical.
    tester.view.physicalSize = const Size(1080, 9600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openModules(tester);
    enterDesignInputs();
    await tester.tap(find.text('Columns'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/column_screen_full.png'),
    );
  });

  testWidgets('columns screen, phone viewport', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openModules(tester);
    enterDesignInputs();
    await tester.tap(find.text('Columns'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/column_screen_phone.png'),
    );
  });

  testWidgets('footings screen reached from home', (tester) async {
    tester.view.physicalSize = const Size(1080, 8400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openModules(tester);
    enterDesignInputs();
    await tester.tap(find.text('Footings'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/footing_screen_full.png'),
    );
  });

  testWidgets('footings screen, phone viewport', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openModules(tester);
    enterDesignInputs();
    await tester.tap(find.text('Footings'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/footing_screen_phone.png'),
    );
  });

  testWidgets('pile cap screen, full page', (tester) async {
    tester.view.physicalSize = const Size(1080, 5200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openModules(tester);
    enterDesignInputs();
    await tester.tap(find.text('Pile cap').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/pile_cap_full.png'),
    );
  });

  testWidgets('pile cap screen, phone viewport', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await openModules(tester);
    enterDesignInputs();
    // The tile list grew past the phone viewport, so a tile below the fold has
    // to be scrolled to before it can be tapped.
    await tester.scrollUntilVisible(
      find.text('Pile cap'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pile cap').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/pile_cap_phone.png'),
    );
  });
}

void _noop() {}
