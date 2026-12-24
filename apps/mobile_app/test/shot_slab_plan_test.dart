@Tags(['golden'])
library;

// The slab in plan, rendered so the drawing is reviewed as a drawing: the bars
// of both directions at their own spacing, the top strips at the length the
// schedule carries, the four calls, and the thickness and cover as a note.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;
import 'package:astruct/slab_drawing.dart';
import 'package:astruct/slab_schedule.dart';
import 'package:astruct/slab_two_way.dart';

void main() {
  testWidgets('the slab plan, from the engine numbers', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final design = designTwoWaySolid(
      shortSpan: 5.0,
      longSpan: 6.0,
      wuKnm2: 12.85,
      wDeadKnm2: 6.4,
      wLiveKnm2: 2.0,
      fcu: 30,
      fy: 400,
      coverMm: 20,
      barMm: 10,
      shortContinuity: 1,
      longContinuity: 1,
      thicknessOverrideMm: 140,
    )!;
    final b = design.bars;
    final rows = slabBarSchedule(design);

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
                child: CustomPaint(
                  size: Size.infinite,
                  painter: SlabPlanPainter(
                    longSpan: design.longSpan,
                    shortSpan: design.shortSpan,
                    bottomShort: b[0],
                    topShort: b[1],
                    bottomLong: b[2],
                    topLong: b[3],
                    topShortLengthMm: rows[1].cutMm,
                    topLongLengthMm: rows[3].cutMm,
                    coverMm: 20,
                    thicknessMm: design.thickness,
                    ink: SheetPalette.dark.ink,
                    soft: SheetPalette.dark.muted,
                    bar: SheetPalette.dark.brand,
                    top: SheetPalette.dark.review,
                  ),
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
      matchesGoldenFile('goldens/shot_slab_plan.png'),
    );
  });
}
