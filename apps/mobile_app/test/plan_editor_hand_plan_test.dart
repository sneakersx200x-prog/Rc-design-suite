@Tags(['golden'])
library;

// The plan drawn by hand, and the 3D of it.
//
// Not a form: the walls are put down by hand, one tap at each end, and the
// building beside the sheet is of what those walls close. The floor used to be
// the project's rectangle whatever he drew, so an L stood on a rectangle. The
// test reads the boxes the preview actually paints, and the picture beside it
// is the screen itself.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/building_3d.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/plan_editor/plan_outline.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  const fonts = {
    'Manrope': 'Manrope.ttf',
    'NotoSansArabic': 'NotoSansArabic-Regular.ttf',
  };
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: appSheetScope,
      home: PlanEditorScreen(initial: PlanDoc.empty),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  await tester.pump(const Duration(milliseconds: 40));
}

Offset _screenOf(WidgetTester tester, Offset model) {
  final rect = tester.getRect(find.byType(PlanCanvas));
  final vp = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).viewport;
  return rect.topLeft + vp.toScreen(model);
}

/// One wall, put down the way a hand puts one down: a tap at each end.
Future<void> _wall(WidgetTester tester, Offset a, Offset b) async {
  // The tool goes back to the hand after a wall is drawn, so it is picked up
  // again for the next one - the way a man picks up the pen again.
  await tester.tap(find.text('WALL'));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, a));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, b));
  await tester.pump();
}

List<B3Box> _previewBoxes(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((w) => w.painter)
    .whereType<Building3DPainter>()
    .first
    .boxes;

void main() {
  setUpAll(_loadFonts);

  testWidgets('an L drawn by hand is an L in the 3D', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('WALL'));
    await tester.pump();

    // A 12 x 8 m plan with its top-right quarter taken out: six walls, closed.
    const loop = [
      Offset(0, 0),
      Offset(12, 0),
      Offset(12, 4),
      Offset(6, 4),
      Offset(6, 8),
      Offset(0, 8),
      Offset(0, 0),
    ];
    for (var i = 0; i < loop.length - 1; i++) {
      await _wall(tester, loop[i], loop[i + 1]);
    }

    final doc = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;
    expect(doc.walls, hasLength(6), reason: 'six walls, drawn by hand');

    // The 3D is on the sheet beside the plan, behind its own switch.
    await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    final boxes = _previewBoxes(tester);
    final slabs = boxes.where((b) => b.kind == 'slab').toList();
    expect(slabs, isNotEmpty, reason: 'the drawing stands on a floor');

    // The floor is poured where he drew and nowhere else: read by point, so a
    // plate that spans two bays is read as the floor it is.
    bool floorAt(double x, double y) =>
        slabs.any((s) => x > s.x0 && x < s.x1 && y > s.y0 && y < s.y1);

    expect(floorAt(3, 2), isTrue, reason: 'the bottom strip of the L');
    expect(floorAt(9, 2), isTrue, reason: 'the bottom strip runs to the end');
    expect(floorAt(3, 6), isTrue, reason: 'the arm that turns up');
    expect(
      floorAt(9, 6),
      isFalse,
      reason: 'the corner he did not close is not poured',
    );

    // The walls are the ones he drew, standing on that floor.
    final walls = boxes.where((b) => b.kind == 'wall').toList();
    expect(
      walls.length % doc.walls.length,
      0,
      reason: 'the six walls he drew, once per storey',
    );
    expect(walls.length, greaterThanOrEqualTo(doc.walls.length));

    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/proof_hand_plan_3d.png'),
    );
  });
}
