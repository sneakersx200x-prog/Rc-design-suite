@Tags(['golden'])
library;

// The slab section: dimensions only, then with the storey's levels against the
// bench mark.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/design/slab_drawings.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/levels.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Directory _shots() => Directory('${Directory.current.path}/test/goldens');

const _survey = Levels(
  input: LevelsInput(
    benchmarkLabel: 'BM1',
    benchmarkLevelM: 12.5,
    backsightM: 1.234,
    points: [
      SurveyPoint(
        label: 'Natural ground',
        readingM: 1.9,
        role: SurveyRole.naturalGround,
      ),
      SurveyPoint(
        label: 'Ground floor slab',
        readingM: 0.4,
        role: SurveyRole.groundFloor,
      ),
    ],
    foundingDepthM: 1.8,
  ),
  floors: 5,
  heightsM: [3.0, 3.0, 3.0, 3.0, 3.0],
  slabThicknessM: 0.14,
  footingThicknessM: 0.6,
);

void main() {
  setUp(_loadFonts);

  Future<void> shoot(WidgetTester t, String name, Levels? levels) async {
    t.view.physicalSize = const Size(1080, 570);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            backgroundColor: const Color(0xFF0B0E11),
            body: Padding(
              padding: const EdgeInsets.all(6),
              child: Container(
                height: 190,
                decoration: sheetCard(SheetPalette.of(context)),
                padding: const EdgeInsets.all(6),
                child: SlabSectionDrawing(
                  thicknessMm: 200,
                  coverMm: 25,
                  barDiaMm: 12,
                  spacingMm: 150,
                  spanMm: 6000,
                  beamWidthMm: 250,
                  beamDepthMm: 600,
                  levels: levels,
                  storeyLevelM: levels == null ? null : levels.storeyLevelM(2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('${_shots().path}/$name.png'),
    );
  }

  testWidgets('before: dimensions only', (t) async {
    await shoot(t, 'slab_section_before', null);
  });

  testWidgets('after: the storey soffit, against the bench mark', (t) async {
    await shoot(t, 'slab_section_after', _survey);
  });
}
