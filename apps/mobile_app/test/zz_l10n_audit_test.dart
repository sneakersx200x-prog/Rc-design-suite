// Not a golden. This dumps every visible string on every screen in both
// languages so the language sweep can be driven by what the app actually
// prints, not by reading source. It writes /tmp/l10n-audit.json.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/frame_actions_screen.dart';
import 'package:astruct/frame_loads_screen.dart';
import 'package:astruct/inputs_screen.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';
import 'package:astruct/punching_screen.dart';
import 'package:astruct/reports_screen.dart';
import 'package:astruct/schedule_screen.dart';
import 'package:astruct/settings_screen.dart';
import 'package:astruct/slab_screen.dart';
import 'package:astruct/walls_screen.dart';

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
  final out = <String, Map<String, List<String>>>{};

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-audit');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    // The temp tree is left in place: a debounced write can still be in flight
    // when the test ends, and deleting the folder underneath it turns a clean
    // run into a PathNotFound in teardown.
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  List<String> visible(WidgetTester tester) {
    final seen = <String>{};
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      final d = t.data;
      if (d != null && d.trim().isNotEmpty) seen.add(d);
      final span = t.textSpan;
      if (span != null) {
        final s = span.toPlainText();
        if (s.trim().isNotEmpty) seen.add(s);
      }
    }
    for (final r in tester.widgetList<RichText>(find.byType(RichText))) {
      final s = r.text.toPlainText();
      if (s.trim().isNotEmpty) seen.add(s);
    }
    for (final f in tester.widgetList<TextField>(find.byType(TextField))) {
      final d = f.decoration;
      if (d == null) continue;
      for (final s in [d.labelText, d.hintText, d.helperText, d.errorText]) {
        if (s != null && s.trim().isNotEmpty) seen.add(s);
      }
    }
    for (final t in tester.widgetList<Tooltip>(find.byType(Tooltip))) {
      final s = t.message;
      if (s != null && s.trim().isNotEmpty) seen.add(s);
    }
    return seen.toList()..sort();
  }

  Future<void> sweep(
    WidgetTester tester,
    String name,
    Widget Function() build,
  ) async {
    final per = <String, List<String>>{};
    for (final lang in ['en', 'ar']) {
      try {
        await tester.runAsync(() async {
          await AppState.instance.ensureLoaded();
          if (await AppState.instance.store.list().then((l) => l.isEmpty)) {
            await AppState.instance.createProject(
              name: 'فيلا زهراء المعادي',
              xSpans: const [4.0, 6.5, 5.25],
              ySpans: const [7.0, 5.5],
              floors: 6,
              storeyHeightM: 3.2,
              designLoadKnm2: 12.853,
            );
          }
          AppState.instance.setLanguage(lang);
        });
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildAstructTheme(Brightness.light),
            builder: (context, child) {
              Sheet.follow(Theme.of(context).brightness);
              return Directionality(
                textDirection: lang == 'ar'
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: build(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        per[lang] = visible(tester);
      } catch (e) {
        per[lang] = ['__ERROR__ $e'];
      }
      // Tear the tree down between languages so nothing is kept from the last.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
    out[name] = per;
  }

  testWidgets('dump every screen in both languages', (tester) async {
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

    await sweep(tester, 'home', () => const HomePremium());
    await sweep(
      tester,
      'projects',
      () => ProjectsScreen(store: AppState.instance.store, initial: list),
    );
    await sweep(tester, 'plan', () => const PlanScreen());
    await sweep(tester, 'loads', () => const LoadsScreen());
    await sweep(tester, 'analysis', () => const AnalysisScreen());
    await sweep(tester, 'reports', () => ReportsScreen(root: tmp));
    await sweep(tester, 'settings', () => const SettingsScreen());
    await sweep(tester, 'slab', () => const SlabScreen());
    await sweep(tester, 'beams', () => const BeamsScreen());
    await sweep(tester, 'columns', () => const ColumnScreen());
    await sweep(tester, 'footings', () => const FootingScreen());
    await sweep(tester, 'pilecap', () => const PileCapScreen());
    await sweep(tester, 'punching', () => const PunchingScreen());
    await sweep(tester, 'combined', () => const CombinedFootingScreen());
    await sweep(tester, 'frameloads', () => const FrameLoadsScreen());
    await sweep(tester, 'frameactions', () => const FrameActionsScreen());
    await sweep(tester, 'schedule', () => const ScheduleScreen());
    await sweep(tester, 'walls', () => const WallsScreen());
    await sweep(
      tester,
      'newproject',
      () => NewProjectScreen(store: AppState.instance.store),
    );
    await sweep(tester, 'inputs', () => const InputsScreen());
    await sweep(tester, 'building', () => const BuildingScreen());
    await sweep(tester, 'beamline', () => const SizedBox.shrink());

    File('/tmp/l10n-audit.json')
        .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(out));
  });
}
