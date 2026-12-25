@Tags(['golden'])
library;

// The saw-tooth's side view, drawn: the stepped soffit, the straight T1 above
// the average, and the hangers at the risers. Rendered so the drawing is looked
// at before anything is said about it.
//
//   flutter test --tags golden --update-goldens test/zz_saw_tooth_shot_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/stair_view.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_drawings.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

void main() {
  testWidgets('the saw-tooth side view, from the sheet model', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    const space = StairSpaceInput();
    final detail = StairDetailer.detail(
      spaceInput: space,
      base: const StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        type: StairType.sawTooth,
        toothNoseMm: 150,
        toothRiserMm: 210,
      ),
      space: StairSpaceSolver.solve(space),
    );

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
                color: ground,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StairViewBox(
                      view: StairDrawing.sideView(detail),
                      height: 420,
                    ),
                  ],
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
      matchesGoldenFile('goldens/zz_saw_tooth_side.png'),
    );
  });
}
