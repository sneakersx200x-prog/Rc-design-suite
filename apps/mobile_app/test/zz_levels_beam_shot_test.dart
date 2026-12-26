@Tags(['golden'])
library;

// The beam section: dimensions only, then with the storey's levels against the
// bench mark.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/bar_schedule.dart';
import 'package:astruct/design/beam_drawings.dart';
import 'package:astruct/design/sheet_scaffold.dart';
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

const _bottom = BeamBarLayout(
  count: 4,
  diameterMm: 16,
  perRow: 4,
  rows: 1,
  stirrupMm: 8,
  requiredClearMm: 25,
  actualClearMm: 46,
  nominalMaxAggMm: 20,
);

void main() {
  setUp(_loadFonts);

  Future<void> shoot(WidgetTester t, String name, Levels? levels) async {
    t.view.physicalSize = const Size(1080, 900);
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
                height: 300,
                decoration: sheetCard(SheetPalette.of(context)),
                padding: const EdgeInsets.all(6),
                child: BeamSectionDrawing(
                  widthMm: 250,
                  depthMm: 600,
                  coverMm: 25,
                  stirrupDiaMm: 8,
                  stirrupSpacingMm: 150,
                  bottom: _bottom,
                  top: null,
                  levels: levels,
                  // The beam's soffit on storey 2: the storey level less the
                  // 0.600 depth. Its top is flush with the slab's top.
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
    await shoot(t, 'beam_section_before', null);
  });

  testWidgets('after: the storey soffit, against the bench mark', (t) async {
    await shoot(t, 'beam_section_after', _survey);
  });
}
