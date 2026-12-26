@Tags(['golden'])
library;

// The cap in section, rendered for review: the block in elevation, the piles it
// sits on, the column it carries, the bottom steel on its cover, and the depth.

import 'package:flutter_test/flutter_test.dart';

import 'golden_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/bar_layer.dart';
import 'package:astruct/design/pile_cap_section_drawing.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;
import 'package:astruct/pile_cap_engine.dart';

/// The nominal maximum aggregate, mm - the project's own input, read on the
/// aggregate sheet as "nominalMaxMm" (aggregate_engine.dart:412). 20 mm is the
/// value that sheet carries in its own fixture and the one the cap's clear
/// distance is checked against here; the engine refuses to design without it.
const double _nominalMaxAggregateMm = 20.0;

void main() {
  testWidgets('the pile cap in section, from the engine numbers', (
    tester,
  ) async {
    goldenSurface(
      tester,
      size: const Size(1200, 900),
      devicePixelRatio: 3.0,
    );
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
                height: 230,
                color: ground,
                child: PileCapSectionDrawing(
                  input: input,
                  bottomBar: BarLayer(count: d.barsY, diaMm: input.bottomBarMm),
                  spacingMm: d.spacingY,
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
      matchesGoldenFile('goldens/shot_pile_cap_section.png'),
    );
  });
}
