@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';

import 'app_frame.dart';

// The add-project picture set: the form as he would fill it, the list with the
// project in it, and the project reopened showing its own numbers.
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
  setUpAll(_loadFonts);

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-add-render');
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

  Future<void> render(WidgetTester tester, Widget home, String path) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.light),
        builder: appSheetScope,
        home: home,
      ),
    );
    // An asset Image had not decoded by the first capture and had by the
    // third: the golden was cut with the wordmark missing and every later run
    // failed by 517 pixels. Three settled turns first, as the theme captures do.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // The wordmark is an asset Image. In a fake-async zone it decodes on a
    // real turn, so pumping frames alone left it out of the capture in a run
    // with other files beside it: 516 pixels, and the golden and the render
    // were each right on their own turn. Decode it, then capture.
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(path));
  }

  testWidgets('the add form, the list, and the project reopened', (
    tester,
  ) async {
    late List<Project> list;
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      final created = await AppState.instance.store.createWithGeometry(
        name: 'فيلا زهراء المعادي',
        xSpans: const [4.00, 6.50, 5.25],
        ySpans: const [7.00, 5.50],
        floors: 6,
        storeyHeightM: 3.20,
        designLoadKnm2: 12.853,
      );
      AppState.instance.touch('app', 'language', 'en');
      AppState.instance.touch('app', 'theme', 'light');
      AppState.instance.project = created;
      list = await AppState.instance.store.list();
    });

    // The row prints when the project was last saved, so the list read off the
    // store is a different picture every run. The times below are the test's
    // own: a golden has to be a function of the code, not of the clock.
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

    await render(
      tester,
      ProjectsScreen(store: AppState.instance.store, initial: frozen),
      'goldens/zz_add_project_list.png',
    );


    await render(
      tester,
      NewProjectScreen(store: AppState.instance.store),
      'goldens/zz_add_project_form.png',
    );

    await render(
      tester,
      const PlanScreen(),
      'goldens/zz_add_project_reopened.png',
    );
  });
}
