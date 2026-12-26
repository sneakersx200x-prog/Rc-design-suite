@Tags(['golden'])
library;

// The pile cap in plan, rendered so the drawing is reviewed as a drawing: the
// piles on their grid, the bottom mesh at the spacing the design computed, the
// cover, and one call per direction.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/bar_layer.dart';
import 'package:astruct/design/pile_cap_drawing.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;
import 'package:astruct/pile_cap_engine.dart';

/// The nominal maximum aggregate, mm - the project's own input, read on the
/// aggregate sheet as "nominalMaxMm" (aggregate_engine.dart:412). 20 mm is the
/// value that sheet carries in its own fixture and the one the cap's clear
/// distance is checked against here; the engine refuses to design without it.
const double _nominalMaxAggregateMm = 20.0;


/// The fonts the repository actually ships. The family is declared once and
/// every weight the drawing can ask for is loaded from the file beside it: a
/// golden that renders in the test binding's default font measures the SDK,
/// not the drawing, and goes red the day the SDK changes its default.
Future<void> loadSheetFonts() async {
  final loader = FontLoader('Manrope');
  for (final w in ['w400', 'w500', 'w600', 'w700']) {
    final f = File('assets/fonts/Manrope-$w.ttf');
    if (f.existsSync()) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await loader.load();
  for (final e in {
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'NotoNaskhArabic': 'test/fixtures/fonts/NotoNaskhArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final l = FontLoader(e.key);
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await l.load();
  }
}

void main() {
  setUp(loadSheetFonts);

  testWidgets('the pile cap, from the engine numbers', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final input = PileCapInput(
      fcu: 30,
      fy: 400,
      // cl 7-3-3-1 ب checks the clear distance between bars against 1.5 x the
      // largest aggregate, so the cap needs the project's aggregate size. It
      // is the project's own input, entered here the way the aggregate sheet
      // enters it (aggregate_engine's nominalMaxMm); the engine refuses
      // without it rather than assume one.
      maxAggregateMm: _nominalMaxAggregateMm,
      lengthMm: 6000,
      widthMm: 2400,
      thicknessMm: 1400,
      coverMm: 75,
      puKn: 4000,
      mxKnm: 0,
      myKnm: 0,
    );
    final d = PileCapDesign.tryFrom(input)!;

    final ground = SheetPalette.dark.ground;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: ground,
          body: Center(
            child: RepaintBoundary(
              key: const ValueKey('shot'),
              child: Container(
                width: 360,
                height: 300,
                color: ground,
                child: PileCapPlanDrawing(
                  input: input,
                  bottomX: BarLayer(count: d.barsX, diaMm: input.bottomBarMm),
                  bottomY: BarLayer(count: d.barsY, diaMm: input.bottomBarMm),
                  spacingXMm: d.spacingX,
                  spacingYMm: d.spacingY,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('shot')),
      matchesGoldenFile('goldens/shot_pile_cap.png'),
    );
  });
}
