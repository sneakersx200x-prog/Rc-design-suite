@Tags(['golden'])
library;

// The footing section as the footing screen's card draws it, at the card's own
// size: dimensions only, then with the levels, then with no survey at all.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/footing_drawings.dart';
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

/// The survey the levels come from: a mark at +12.500, read with a 1.234
/// backsight, a 0.400 reading at the floor and a 1.800 founding depth. The
/// floor is +13.334 and the pad's bottom +11.534; its top is that bottom plus
/// the 0.600 the section draws, so the two levels are 0.600 apart - the same as
/// t, not a second number from somewhere else.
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
  floors: 2,
  heightsM: [3.0, 3.0],
  slabThicknessM: 0.14,
  footingThicknessM: 0.6,
);

Widget _card(Widget child, BuildContext context) => Container(
  height: 320,
  decoration: sheetCard(SheetPalette.of(context)),
  padding: const EdgeInsets.all(6),
  child: child,
);

void main() {
  setUp(_loadFonts);

  Future<void> shoot(
    WidgetTester t,
    String name,
    FootingSectionDrawing section,
  ) async {
    // The card's own box: 360 wide, the height the footing screen gives the
    // section inside its 320 card.
    t.view.physicalSize = const Size(1080, 460);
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
              child: _card(section, context),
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

  const base = FootingSectionDrawing(
    sizeBM: 2.0,
    sizeLM: 2.0,
    thicknessMm: 600,
    columnBMm: 400,
    columnHMm: 400,
    barDiaMm: 16,
    spacingBMm: 150,
    coverMm: 50,
  );

  testWidgets('before: dimensions only', (t) async {
    await shoot(t, 'footing_section_before', base);
  });

  testWidgets('after: the levels, against the bench mark', (t) async {
    await shoot(
      t,
      'footing_section_after',
      const FootingSectionDrawing(
        sizeBM: 2.0,
        sizeLM: 2.0,
        thicknessMm: 600,
        columnBMm: 400,
        columnHMm: 400,
        barDiaMm: 16,
        spacingBMm: 150,
        coverMm: 50,
        levels: _survey,
      ),
    );
  });

  testWidgets('no survey: the level says so', (t) async {
    await shoot(
      t,
      'footing_section_no_survey',
      const FootingSectionDrawing(
        sizeBM: 2.0,
        sizeLM: 2.0,
        thicknessMm: 600,
        columnBMm: 400,
        columnHMm: 400,
        barDiaMm: 16,
        spacingBMm: 150,
        coverMm: 50,
        levels: Levels(
          input: LevelsInput(benchmarkLabel: 'BM1'),
          floors: 2,
          heightsM: [3.0, 3.0],
          slabThicknessM: 0.14,
          footingThicknessM: 0.6,
        ),
      ),
    );
  });
}
