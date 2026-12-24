@Tags(['golden'])
library;

// A single footing, rendered for review: the plan with its mesh in both
// directions, and the section with its thickness, cover and the mesh call.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/footing_drawings.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;

void main() {
  testWidgets('the single footing, plan and section', (tester) async {
    tester.view.physicalSize = const Size(1200, 1500);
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
                height: 460,
                color: ground,
                child: const FootingDrawing(
                  sizeBM: 2.0,
                  sizeLM: 2.5,
                  thicknessMm: 500,
                  columnBMm: 400,
                  columnHMm: 600,
                  barDiaMm: 16,
                  spacingBMm: 150,
                  spacingLMm: 150,
                  coverMm: 50,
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
      matchesGoldenFile('goldens/shot_single_footing.png'),
    );
  });
}
