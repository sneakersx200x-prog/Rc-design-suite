@Tags(['golden'])
library;

// The pile cap in plan, rendered so the drawing is reviewed as a drawing: the
// piles on their grid, the bottom mesh at the spacing the design computed, the
// cover, and one call per direction.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/bar_layer.dart';
import 'package:astruct/design/pile_cap_drawing.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;
import 'package:astruct/pile_cap_engine.dart';

/// The project's nominal maximum aggregate, mm: the aggregate module's own
/// input, not a number this test chose.
final double _projectAggregateMm = () {
  final p = AppState.instance.startProjectIfNone('pile cap shot');
  p.setValue('aggregate', 'nominalMaxMm', 20.0);
  return p.value('aggregate', 'nominalMaxMm') as double;
}();

void main() {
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
      maxAggregateMm: _projectAggregateMm,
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
