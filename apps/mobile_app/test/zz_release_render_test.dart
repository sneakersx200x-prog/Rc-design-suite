@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';

// The three pictures for the v1.11.0 release report: the home screen with the
// version on it, and the Model and Loads screens opened on a project whose
// numbers are deliberately not the demo grid, so the picture itself shows that
// saved values come back.
Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons':
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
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
    tmp = await Directory.systemTemp.createTemp('astruct-render');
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

  Future<void> hisProject(WidgetTester tester) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'فيلا المعادي',
        xSpans: const [4.00, 6.50, 5.25],
        ySpans: const [7.00, 5.50],
        floors: 6,
        storeyHeightM: 3.20,
        designLoadKnm2: 12.853,
      );
      AppState.instance.touch('slab', 'thickness', 175.0);
      AppState.instance.setLoad('tSlab', 175);
      AppState.instance.setLoad('live', 3.5);
      await AppState.instance.flush();
      AppState.instance.touch('app', 'language', 'en');
      AppState.instance.touch('app', 'theme', 'light');
    });
  }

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

  testWidgets('home carries the version', (tester) async {
    await hisProject(tester);
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/brand/mark_small.png'),
        tester.element(find.byType(Container).first),
      );
    });
    await render(tester, const HomePremium(), '/downloads/v1110-home.png');
  });

  testWidgets('the Model screen opens on his grid', (tester) async {
    await hisProject(tester);
    await render(tester, const PlanScreen(), '/downloads/v1110-model.png');
  });

  testWidgets('the Loads screen opens on his loads', (tester) async {
    await hisProject(tester);
    await render(tester, const LoadsScreen(), '/downloads/v1110-loads.png');
  });
}
