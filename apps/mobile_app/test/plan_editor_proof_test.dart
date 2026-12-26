@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_geometry.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';

import 'app_frame.dart';

// The four things that were said to be done and had never been seen: a column
// in one tap, the snap on a wall's middle and on the grid, the dimension on the
// sheet while a wall is being drawn, and undo and redo. Each one is a render of
// the real screen with the real hand on it - a finger tap, a mouse hover - so
// the picture is the proof and not the test name.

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

/// A 12 x 8 m room with a spine wall: something to snap to and something to
/// hang a dimension on.
PlanDoc _room() => PlanDoc.empty
    .addWall(const Offset(0, 0), const Offset(12, 0), thicknessM: 0.25)
    .addWall(const Offset(12, 0), const Offset(12, 8), thicknessM: 0.25)
    .addWall(const Offset(12, 8), const Offset(0, 8), thicknessM: 0.25)
    .addWall(const Offset(0, 8), const Offset(0, 0), thicknessM: 0.25)
    .addWall(const Offset(0, 4), const Offset(12, 4), thicknessM: 0.20);

Future<void> _pump(WidgetTester tester, PlanDoc doc) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      // The app root publishes the sheet's palette above the navigator; a
      // harness that does not is a screen no user ever sees.
      builder: appSheetScope,
      home: PlanEditorScreen(initial: doc),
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

Future<void> _shot(WidgetTester tester, String name) => expectLater(
  find.byType(PlanEditorScreen),
  matchesGoldenFile('goldens/$name.png'),
);

void main() {
  setUpAll(_loadFonts);

  testWidgets('a column is one tap', (tester) async {
    await _pump(tester, _room());
    await tester.tap(find.text('COLUMN'));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, const Offset(3, 2)));
    await tester.pump();
    // The column is on the sheet and counted in the chip beside the title.
    expect(
      tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc.columns,
      hasLength(1),
    );
    await _shot(tester, 'proof_column_one_tap');
  });

  testWidgets('the middle of a wall catches the point', (tester) async {
    await _pump(tester, _room());
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    // On the spine wall, half way along it: 6.00 m of the 12.00 m wall.
    await mouse.moveTo(_screenOf(tester, const Offset(6.05, 4.05)));
    await tester.pump();
    expect(
      tester.widget<PlanCanvas>(find.byType(PlanCanvas)).snap?.kind,
      SnapKind.midpoint,
    );
    await _shot(tester, 'proof_snap_midpoint');
  });

  testWidgets('the grid catches a point with nothing near it', (tester) async {
    await _pump(tester, _room());
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(_screenOf(tester, const Offset(9.13, 6.12)));
    await tester.pump();
    expect(
      tester.widget<PlanCanvas>(find.byType(PlanCanvas)).snap?.kind,
      SnapKind.grid,
    );
    await _shot(tester, 'proof_snap_grid');
  });

  testWidgets('the dimension is on the sheet while the wall is drawn', (
    tester,
  ) async {
    await _pump(tester, _room());
    // The wall starts on the corner and runs right; the dimension follows it.
    await tester.tapAt(_screenOf(tester, const Offset(0, 8)));
    await tester.pump();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(_screenOf(tester, const Offset(5.4, 9.1)));
    await tester.pump();
    await _shot(tester, 'proof_dimension_drawing');
  });

  testWidgets('undo takes the wall back and redo puts it back', (tester) async {
    await _pump(tester, _room());
    await tester.tapAt(_screenOf(tester, const Offset(6, 6)));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, const Offset(6, 2)));
    await tester.pump();
    final drawn = tester
        .widget<PlanCanvas>(find.byType(PlanCanvas))
        .doc
        .walls
        .length;
    expect(drawn, 6);
    await _shot(tester, 'proof_undo_before');

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(
      tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc.walls,
      hasLength(5),
    );
    await _shot(tester, 'proof_undo_after');

    await tester.tap(find.byIcon(Icons.redo));
    await tester.pump();
    expect(
      tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc.walls,
      hasLength(6),
    );
    await _shot(tester, 'proof_redo_after');
  });
}
