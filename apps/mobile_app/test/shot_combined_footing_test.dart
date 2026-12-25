@Tags(['golden'])
library;

// The combined footing, rendered so the drawing is reviewed as a drawing: the
// steel the engine designed, the cover, the thickness, and the three calls.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/bar_layer.dart';
import 'package:astruct/design/combined_footing_drawing.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;

void main() {
  testWidgets('the combined footing, from the engine numbers', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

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
                child: const CombinedFootingDrawing(
                  lengthMm: 6000,
                  widthMm: 2400,
                  thicknessMm: 900,
                  c1xMm: 500,
                  c1yMm: 400,
                  c2xMm: 500,
                  c2yMm: 400,
                  a1Mm: 1200,
                  a2Mm: 1200,
                  spacingMm: 5000,
                  resultantFromC1Mm: 2400,
                  qMaxKnm2: 220,
                  qMinKnm2: 140,
                  coverMm: 75,
                  bottomBar: BarLayer(count: 12, diaMm: 16),
                  bottomSpacingMm: 150,
                  topBar: BarLayer(count: 5, diaMm: 12),
                  topSpacingMm: 200,
                  transverseAsPerM2: 1200,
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
      matchesGoldenFile('goldens/shot_combined_footing.png'),
    );
  });
}
