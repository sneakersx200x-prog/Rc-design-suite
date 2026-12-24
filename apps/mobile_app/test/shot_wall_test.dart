@Tags(['golden'])
library;

// The wall, rendered so the drawing is reviewed as a drawing: the elevation and
// the cut, the cover on both faces, and the bar the engine chose in code form.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;
import 'package:astruct/design/wall_drawings.dart';

void main() {
  testWidgets('the wall, from the engine numbers', (tester) async {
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
                height: 200,
                color: ground,
                child: const WallDrawing(
                  thicknessMm: 250,
                  lengthMm: 4000,
                  heightMm: 3000,
                  coverMm: 25,
                  asPerFaceMm2: 1200,
                  barDiaMm: 12,
                  barSpacingMm: 200,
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
      matchesGoldenFile('goldens/shot_wall.png'),
    );
  });
}
