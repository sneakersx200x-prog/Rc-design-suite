@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';
import 'package:astruct/reports_screen.dart';

import 'package:astruct/app_version.dart';
>>>>>>> c5ac554 (goldens: the release number is the test's, and eight more files leave /downloads)
import 'app_frame.dart';

// Every main screen in both themes, so a colour that only works in one of them
// shows up as a pair and not as a complaint from his phone.
Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  // The release number is not in the picture: it changes every release, and a
  // golden re-cut every release is a picture nobody reads. zz_release_render
  // is the one guard on the real number.
  setUp(() => setBuildStampForTest('v1.0.0 · 1'));
  tearDown(() => setBuildStampForTest(null));

  setUpAll(_loadFonts);

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-theme');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  Future<void> shot(
    WidgetTester tester,
    Widget home,
    String name,
    Brightness b,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(b),
        builder: appSheetScope,
        home: home,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // The wordmark is an asset Image: it decodes on a real turn, so a capture
    // in the fake-async zone took it on one run and left it out on the next
    // (454 px on projects). Decode the tree's images first.
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/theme-$name-${b.name}.png'),
    );
  }

  testWidgets('the main screens in both themes', (tester) async {
    late List<Project> list;
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'فيلا زهراء المعادي',
        xSpans: const [4.0, 6.5, 5.25],
        ySpans: const [7.0, 5.5],
        floors: 6,
        storeyHeightM: 3.2,
        designLoadKnm2: 12.853,
      );
      list = await AppState.instance.store.list();
    });
    // The row prints when the project was last saved, so a list read off the
    // store makes a different picture every run. The times are the test's own:
    // a golden has to be a function of the code, not of the clock.
    final frozen = [
      for (final p in list)
        Project(
          name: p.name,
          modules: p.modules,
          engineVersion: p.engineVersion,
          created: DateTime.utc(2026, 1, 1, 12),
          modified: DateTime.utc(2026, 1, 1, 12),
        ),
    ];

    for (final b in [Brightness.light, Brightness.dark]) {
      await shot(tester, const HomePremium(), 'home', b);
      await shot(
        tester,
        ProjectsScreen(store: AppState.instance.store, initial: frozen),
        'projects',
        b,
      );
      await shot(tester, const PlanScreen(), 'model', b);
      await shot(tester, const LoadsScreen(), 'loads', b);
      await shot(tester, const AnalysisScreen(), 'analysis', b);
      await shot(tester, ReportsScreen(root: tmp), 'reports', b);
    }
  });
}
