@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';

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
        builder: (context, child) {
          Sheet.follow(Theme.of(context).brightness);
          return child ?? const SizedBox.shrink();
        },
        home: home,
      ),
    );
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

    await render(
      tester,
      ProjectsScreen(store: AppState.instance.store, initial: list),
      '/downloads/v1111-projects.png',
    );

    await render(
      tester,
      NewProjectScreen(store: AppState.instance.store),
      '/downloads/v1111-new-project.png',
    );

    await render(
      tester,
      const PlanScreen(),
      '/downloads/v1111-model-reopened.png',
    );
  });
}
