@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';

// The drawing sheet at the width it will be held at: 360 dp, the phone this is
// built for. Three states are worth a render: the empty sheet he lands on, a
// plan drawn with walls, columns and dimensions, and the moment a wall is being
// drawn, where the dimension has to be legible before the wall exists.

Future<void> _loadFonts() async {
  const fonts = {'Manrope': 'Manrope.ttf', 'NotoSansArabic': 'NotoSansArabic-Regular.ttf'};
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

/// A plan as he would draw it: a 12 x 8 m outline, a spine wall down the middle
/// and one across the left bay, nine columns on a 6 x 4 m grid.
PlanDoc _plan() {
  var d = PlanDoc.empty
      .addWall(const Offset(0, 0), const Offset(12, 0), thicknessM: 0.25)
      .addWall(const Offset(12, 0), const Offset(12, 8), thicknessM: 0.25)
      .addWall(const Offset(12, 8), const Offset(0, 8), thicknessM: 0.25)
      .addWall(const Offset(0, 8), const Offset(0, 0), thicknessM: 0.25)
      .addWall(const Offset(6, 0), const Offset(6, 8), thicknessM: 0.20)
      .addWall(const Offset(0, 4), const Offset(6, 4), thicknessM: 0.20);
  for (final p in const [
    Offset(0, 0),
    Offset(6, 0),
    Offset(12, 0),
    Offset(0, 4),
    Offset(6, 4),
    Offset(12, 4),
    Offset(0, 8),
    Offset(6, 8),
    Offset(12, 8),
  ]) {
    d = d.addColumn(p, sizeM: 0.5);
  }
  return d;
}

Future<void> _pump(WidgetTester tester, PlanDoc doc) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: PlanEditorScreen(initial: doc)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  await tester.pump(const Duration(milliseconds: 40));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('the drawing sheet, empty', (tester) async {
    await _pump(tester, PlanDoc.empty);
    await expectLater(find.byType(PlanEditorScreen),
        matchesGoldenFile('goldens/plan_editor_empty.png'));
  });

  testWidgets('a plan drawn with walls, columns and dimensions', (tester) async {
    await _pump(tester, _plan());
    await expectLater(find.byType(PlanEditorScreen),
        matchesGoldenFile('goldens/plan_editor_drawn.png'));
  });

  testWidgets('a wall being drawn, with its dimension on the sheet', (tester) async {
    await _pump(tester, _plan());
    final rect = tester.getRect(find.byType(PlanCanvas));
    final vp = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).viewport;
    Offset at(Offset model) => rect.topLeft + vp.toScreen(model);

    // Start on the corner column: the endpoint catches it, so the wall begins
    // exactly on the column and not a quarter metre away.
    await tester.tapAt(at(const Offset(12, 8)));
    await tester.pump();

    // The finger moves up, off square: ortho holds the wall vertical and the
    // grid keeps it on the quarter metre, so the dimension reads 4.00 m · 90°.
    final g = await tester.startGesture(at(const Offset(13.4, 12.6)));
    await g.moveTo(at(const Offset(12.4, 12.6)));
    await tester.pump();

    await expectLater(find.byType(PlanEditorScreen),
        matchesGoldenFile('goldens/plan_editor_drawing.png'));
    await g.up();
  });

  testWidgets('mirrored for a right-to-left layout, the drawing stays left to right', (tester) async {
    // Arabic runs the interface right to left. A drawing does not: X still
    // grows to the right, so the sheet is the one thing on the screen that
    // keeps its direction while the chrome around it turns around.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: PlanEditorScreen(initial: _plan()),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump(const Duration(milliseconds: 40));
    await expectLater(find.byType(PlanEditorScreen),
        matchesGoldenFile('goldens/plan_editor_rtl.png'));
  });
}
