// The project-data sheet: every number the project holds, on one page, each
// line a door to the screen that owns it.
//
//   flutter test test/project_data_screen_test.dart --update-goldens
//
// Two things are checked here beyond the render:
//   - an empty field stays empty: a project with no live load entered prints
//     «ناقص» and never 0, because a zero says a number was chosen;
//   - a line with a value carries the value and its unit, read from the project
//     and not typed on the screen.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/design/tokens.dart' as sheet;
import 'package:astruct/design/project_data_screen.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/project_store.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
  final iconFile = File('test/fixtures/fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
      Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
    );
    await loader.load();
  }
}

/// A project with some of the numbers entered and some left empty on purpose.
Project _project() => Project(
  name: 'عمارة سكنية',
  // A fixed stamp: the header prints when the project last changed, and a
  // project built at test time would carry the minute the test ran, which is a
  // different golden every run.
  modified: DateTime(2026, 12, 25, 9, 30),
  modules: {
    'model': {
      'xSpans': <double>[5, 5, 4],
      'ySpans': <double>[6, 6],
      'floors': 6,
      'storeyHeightM': 3.2,
      'columnSideM': 0.4,
      'beamWidthM': 0.25,
      'slabThicknessM': 0.14,
    },
    'levels': {'bmLabel': 'BM1', 'bmLevel': 12.5, 'foundingDepth': 1.8},
    'slab': {'fcu': 30.0, 'fy': 400.0},
    'cover': {
      'slab': 20.0,
      'beam': 25.0,
      'column': 25.0,
      'footing': 50.0,
      'fireHours': 2.0,
      'exposure': 'carbonation',
    },
    'loads': {'live': 2.0, 'finishes': 1.5, 'partitions': 1.0},
  },
);

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    final state = AppState.instance;
    final previousProject = state.project;
    final previousLanguage = state.language;
    addTearDown(() {
      state.project = previousProject;
      state.setLanguage(previousLanguage);
    });
    state.project = _project();
    state.setLanguage('ar');
  });

  Future<void> pump(WidgetTester tester, {double height = 2400}) async {
    tester.view.physicalSize = Size(1080, height);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ProjectDataScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  testWidgets('the sheet at 360 wide', (tester) async {
    await pump(tester);
    await expectLater(
      find.byType(ProjectDataScreen),
      matchesGoldenFile('goldens/project_data_360.png'),
    );
  }, tags: 'golden');

  // The same sheet on paper. He switches the theme and the language on the
  // same screen (Dec 22), so a card that reads on the black sheet and vanishes
  // on the white one is a defect, not a preference.
  testWidgets('the sheet on paper, at 360 wide', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: (context, child) => sheet.SheetScope(
          palette: sheet.SheetPalette.light,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const ProjectDataScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await expectLater(
      find.byType(ProjectDataScreen),
      matchesGoldenFile('goldens/project_data_light_360.png'),
    );
  }, tags: 'golden');

  testWidgets('an empty field is missing, not zero', (tester) async {
    await pump(tester);
    final sections = projectDataSections();
    final loads = sections.firstWhere((s) => s.title == tr('LOADS'));
    final live = loads.lines.firstWhere(
      (l) => l.label == tr('Floor live load'),
    );
    final roofLive = loads.lines.firstWhere(
      (l) => l.label == tr('Roof live load'),
    );
    expect(live.missing, isFalse);
    expect(live.value, '2');
    // The project holds no roof live load: the line says so and prints no
    // number at all.
    expect(roofLive.missing, isTrue);
    expect(roofLive.value, tr('missing'));
    expect(roofLive.unit, isNull);
  });

  testWidgets('every line carries the door that edits it', (tester) async {
    await pump(tester);
    for (final s in projectDataSections()) {
      for (final l in s.lines) {
        expect(
          l.target,
          isNotNull,
          reason: '${s.title} / ${l.label} has no screen to edit it on',
        );
      }
    }
  });

  testWidgets('the sheet is the first row under the inputs', (tester) async {
    final inputs = navEntriesIn(NavGroup.inputs);
    expect(inputs.first.id, 'project-data');
    expect(inputs.first.built, isTrue);
    // And it is not in the modules or the tools: one door, one group.
    expect(kNavCatalogue.where((e) => e.id == 'project-data').length, 1);
  });
}
