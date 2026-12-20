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
import 'package:monsha/eval/workbook_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monsha/design/design_system_screen.dart';
import 'package:monsha/design/splash_screen.dart';
import 'package:monsha/design/home_premium.dart';
import 'package:monsha/design/splash_premium.dart';
import 'package:monsha/beam_screen.dart';
import 'package:monsha/column_screen.dart';
import 'package:monsha/footing_screen.dart';
import 'package:monsha/pile_cap_screen.dart';
import 'package:monsha/eval/workbook_source.dart';
import 'package:monsha/projects_screen.dart';
import 'package:monsha/project_store.dart';
import 'package:monsha/slab_screen.dart';
import 'package:monsha/design/splash_vector.dart';
import 'package:monsha/main.dart';

Future<void> _loadFonts() async {
  const latin = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';
  const arabic = '/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf';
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

  // Icon font, so the back arrow renders instead of a box.
  const icons = '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  final iconFile = File(icons);
  if (iconFile.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons');
    iconLoader.addFont(Future.value(ByteData.sublistView(iconFile.readAsBytesSync())));
    await iconLoader.load();
  }
}

/// The app opens on the splash; every screen test starts from the home behind
/// its one action.
Future<void> pumpHome(WidgetTester tester) async {
  await tester.pumpWidget(const RcDesignSuiteApp());
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('Get started'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    // The beam screen computes from the workbook, so the goldens need the
    // generated graph. It is a build artifact, not a committed file.
    final graph = Platform.environment['WORKBOOK_GRAPH'] ??
        '../../tools/graph/build334.graph.tsv.gz';
    if (File(graph).existsSync()) {
      WorkbookService.overridePath = graph;
      // Load it here, outside the widget tests' fake clock, so the screen has
      // its numbers on the first frame instead of a loading line.
      await WorkbookService.load();
    }
  });

  // Every test starts from the app as it ships: no file open, no cached
  // workbook. A test that opens his file sets it up itself and the next test
  // does not inherit it.
  setUp(() {
    WorkbookService.clear();
    WorkbookService.filePath = null;
    WorkbookFiles.current = null;
    WorkbookFiles.lastOpenMs = null;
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

  testWidgets('slab screen reached from home', (tester) async {
    tester.view.physicalSize = const Size(1080, 4600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await tester.tap(find.textContaining('Slabs'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/slab_screen_full.png'),
    );
  });

  testWidgets('panel table reached from the slab screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 5200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await tester.tap(find.textContaining('Slabs'));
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

  testWidgets('splash', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await precacheImage(const AssetImage('assets/brand/mark.png'), tester.element(find.byType(Container).first));
    });
    await tester.pumpWidget(MaterialApp(home: SplashScreen(onStart: () {})));
    await tester.pumpAndSettle();
    await expectLater(find.byType(SplashScreen), matchesGoldenFile('goldens/splash_full.png'));
  });

  testWidgets('splash premium', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      for (final a in ['assets/brand/mark.png', 'assets/brand/hero.jpg']) {
        await precacheImage(AssetImage(a), tester.element(find.byType(Container).first));
      }
    });
    await tester.pumpWidget(const MaterialApp(home: SplashPremium(onStart: _noop)));
    // The photograph drifts forever, so this screen never settles: pump past
    // the settle animation instead of waiting for quiet.
    await tester.pump(const Duration(milliseconds: 700));
    await expectLater(find.byType(SplashPremium), matchesGoldenFile('goldens/splash_premium.png'));
  });

  for (final v in [('photo', true), ('pure', false)]) {
    testWidgets('splash vector ${v.$1}', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        for (final a in ['assets/brand/mark.png', 'assets/brand/hero.jpg']) {
          await precacheImage(AssetImage(a), tester.element(find.byType(Container).first));
        }
      });
      await tester.pumpWidget(MaterialApp(home: SplashVector(onStart: _noop, withPhoto: v.$2)));
      await tester.pump(const Duration(milliseconds: 700));
      await expectLater(find.byType(SplashVector), matchesGoldenFile('goldens/splash_vector_${v.$1}.png'));
    });
  }

  testWidgets('home premium', (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await precacheImage(const AssetImage('assets/brand/mark_small.png'),
          tester.element(find.byType(Container).first));
    });
    await tester.pumpWidget(const MaterialApp(home: HomePremium()));
    await tester.pumpAndSettle();
    await expectLater(find.byType(HomePremium), matchesGoldenFile('goldens/home_premium.png'));
  });

  testWidgets('design system', (tester) async {
    tester.view.physicalSize = const Size(1080, 4500);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: DesignSystemScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(DesignSystemScreen),
      matchesGoldenFile('goldens/design_system_full.png'),
    );
  });

  testWidgets('beam screen reached from home', (tester) async {
    tester.view.physicalSize = const Size(1080, 9600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await tester.tap(find.textContaining('Beams'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/beam_screen_full.png'),
    );
  });

  for (final t in ['GEOMETRY', 'LOADS', 'DESIGN', 'RESULTS']) {
    testWidgets('beam tab $t', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: BeamScreen()));
      await tester.pumpAndSettle();
      if (t != 'GEOMETRY') {
        await tester.tap(find.text(t));
        await tester.pumpAndSettle();
      }
      await expectLater(find.byType(BeamScreen),
          matchesGoldenFile('goldens/beam_tab_${t.toLowerCase()}.png'));
    });
  }

  for (final t in ['GEOMETRY', 'MATERIALS', 'RESULTS']) {
    testWidgets('slab tab $t', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: SlabScreen()));
      await tester.pumpAndSettle();
      if (t != 'GEOMETRY') {
        await tester.tap(find.text(t));
        await tester.pumpAndSettle();
      }
      await expectLater(find.byType(SlabScreen),
          matchesGoldenFile('goldens/slab_tab_${t.toLowerCase()}.png'));
    });
  }

  for (final t in ['GROUPS', 'DETAIL']) {
    testWidgets('column tab $t', (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
      await tester.pumpAndSettle();
      if (t != 'GROUPS') {
        await tester.tap(find.text(t));
        await tester.pumpAndSettle();
      }
      await expectLater(find.byType(ColumnScreen),
          matchesGoldenFile('goldens/column_tab_${t.toLowerCase()}.png'));
    });
  }

  for (final t in ['FOOTINGS', 'DETAIL']) {
    testWidgets('footing tab $t', (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
      await tester.pumpAndSettle();
      if (t != 'FOOTINGS') {
        await tester.tap(find.text(t));
        await tester.pumpAndSettle();
      }
      await expectLater(find.byType(FootingScreen),
          matchesGoldenFile('goldens/footing_tab_${t.toLowerCase()}.png'));
    });
  }

  for (final t in ['CHECKS', 'CAP', 'REINFORCEMENT']) {
    testWidgets('pile cap tab $t', (tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: PileCapScreen()));
      await tester.pumpAndSettle();
      if (t != 'CHECKS') {
        await tester.tap(find.text(t));
        await tester.pumpAndSettle();
      }
      await expectLater(find.byType(PileCapScreen),
          matchesGoldenFile('goldens/pilecap_tab_${t.toLowerCase()}.png'));
    });
  }




  testWidgets('projects empty state', (tester) async {
    final dir = Directory.systemTemp.createTempSync('mansha-golden-empty');
    addTearDown(() => dir.deleteSync(recursive: true));
    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: ProjectsScreen(store: ProjectStore(root: dir), initial: const [])));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await expectLater(find.byType(ProjectsScreen),
        matchesGoldenFile('goldens/projects_empty.png'));
  });


  // His own file, opened the way the picker opens it: the same call, from a path.
  testWidgets('home with his workbook open', (tester) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    const path = '/downloads/build334-de7afeb5.xlsx';
    final source = await tester.runAsync(() => WorkbookFiles.open(path));
    expect(source, isNotNull);
    // A measured time changes every run; the golden holds it still.
    WorkbookFiles.lastOpenMs = 4100;
    await tester.pumpWidget(const MaterialApp(home: HomePremium(projectName: 'Tower A')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(find.byType(HomePremium),
        matchesGoldenFile('goldens/home_workbook_open.png'));
  });

  testWidgets('beam results read from his workbook file', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    const path = '/downloads/build334-de7afeb5.xlsx';
    final source = await tester.runAsync(() => WorkbookFiles.open(path));
    expect(source, isNotNull);
    await tester.pumpWidget(const MaterialApp(home: BeamScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('RESULTS'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(BeamScreen),
        matchesGoldenFile('goldens/beam_file_results.png'));
  });


  testWidgets('beam results from the compiled asset, for comparison', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    WorkbookService.clear();
    WorkbookService.filePath = null;
    await tester.pumpWidget(const MaterialApp(home: BeamScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('RESULTS'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(BeamScreen),
        matchesGoldenFile('goldens/beam_asset_results.png'));
  });


  testWidgets('slab results read from his workbook file', (tester) async {
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(() => WorkbookFiles.open('/downloads/build334-de7afeb5.xlsx'));
    expect(source, isNotNull);
    await tester.pumpWidget(const MaterialApp(home: SlabScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('RESULTS'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await expectLater(find.byType(SlabScreen),
        matchesGoldenFile('goldens/slab_file_results.png'));
  });


  testWidgets('SFD/BMD read from his workbook file', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(() => WorkbookFiles.open('/downloads/build334-de7afeb5.xlsx'));
    expect(source, isNotNull);
    await tester.pumpWidget(const MaterialApp(home: BeamScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('SFD / BMD'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(BeamScreen),
        matchesGoldenFile('goldens/beam_file_diagrams.png'));
  });


  testWidgets('pile cap checks read from his workbook file', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(() => WorkbookFiles.open('/downloads/build334-de7afeb5.xlsx'));
    expect(source, isNotNull);
    await tester.pumpWidget(const MaterialApp(home: PileCapScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await expectLater(find.byType(PileCapScreen),
        matchesGoldenFile('goldens/pilecap_file_checks.png'));
  });


  testWidgets('column detail read from his workbook file', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(() => WorkbookFiles.open('/downloads/build334-de7afeb5.xlsx'));
    expect(source, isNotNull);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('DETAIL'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(find.byType(ColumnScreen),
        matchesGoldenFile('goldens/column_file_detail.png'));
  });


  testWidgets('footing detail read from his workbook file', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final source = await tester.runAsync(() => WorkbookFiles.open('/downloads/build334-de7afeb5.xlsx'));
    expect(source, isNotNull);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('DETAIL'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(find.byType(FootingScreen),
        matchesGoldenFile('goldens/footing_file_detail.png'));
  });

  testWidgets('beam diagrams tab', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: BeamScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SFD / BMD'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(BeamScreen),
        matchesGoldenFile('goldens/beam_tab_diagrams.png'));
  });

  for (final t in ['PROJECTS', 'WHAT SAVED']) {
    testWidgets('projects tab $t', (tester) async {
      final dir = Directory.systemTemp.createTempSync('mansha-golden-projects');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}/tower-a.json').writeAsStringSync(jsonEncode({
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
      }));
      File('${dir.path}/villa-b.json').writeAsStringSync(jsonEncode({
        'schema': 1,
        'name': 'Villa B',
        'created': '2026-12-19T11:00:00.000',
        'modified': '2026-12-19T15:20:00.000',
        'source': {'build': '334', 'sha': 'bfe79762'},
        'modules': {
          'Footing': {'b': 2200.0},
        },
      }));
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final seeded = await tester.runAsync(() => ProjectStore(root: dir).list()) ?? const [];
      await tester.pumpWidget(MaterialApp(home: ProjectsScreen(store: ProjectStore(root: dir), initial: seeded)));
      // The list comes off disk, so let real IO finish, then pump frames.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      if (t == 'WHAT SAVED') {
        await tester.tap(find.text('WHAT IS SAVED'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      }
      await expectLater(find.byType(ProjectsScreen),
          matchesGoldenFile('goldens/projects_tab_${t == 'WHAT SAVED' ? 'saved' : 'list'}.png'));
    });
  }

  testWidgets('columns screen reached from home', (tester) async {
    // Phone width, tall enough to hold the whole page: 360 x 2400 logical.
    tester.view.physicalSize = const Size(1080, 9600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await pumpHome(tester);
    await tester.tap(find.textContaining('Columns'));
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
    await tester.tap(find.textContaining('Columns'));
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
    await tester.tap(find.textContaining('Footings'));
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
    await tester.tap(find.textContaining('Footings'));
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
    await tester.tap(find.text('Pile cap').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RcDesignSuiteApp),
      matchesGoldenFile('goldens/pile_cap_phone.png'),
    );
  });
}

void _noop() {}
