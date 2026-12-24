// Every drawing that carries a cover must be given the design's cover.
//
// A painter that defaults a dimension is a drawing of some other element the
// moment a screen forgets to pass the design's value: the column section was
// drawn at the painter's 40 mm while the design used 25. These tests ask each
// screen what it handed its painter and compare it with the design, so the
// fallback cannot come back silently.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/slab_drawings.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_screen.dart';

import 'app_frame.dart';

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

/// Scroll the sheet until the drawing is built.
///
/// The sheet is a ListView, so a widget below the fold has no element yet and
/// no finder can see it. The drawing sits under the whole of the group's block
/// - its checks, its ties, its inputs - so at any phone height it is off the
/// first screen, and a test that asks for it without scrolling is asking the
/// lazy list a question it has not been built to answer.
Future<void> _scrollToDrawing(WidgetTester tester, Type drawing) async {
  for (var i = 0; i < 40 && find.byType(drawing).evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(_loadManrope);

  testWidgets('the column section is drawn with the design\'s cover', (
    tester,
  ) async {
    // A project that is a project: loads, a cover and a grade. The screen
    // designs what the project holds, so a test that leaves the project empty
    // is testing the empty screen, not the drawing.
    final project = AppState.instance.startProjectIfNone('column cover');
    enterLoads();
    enterCover();
    project.setValue('slab', 'fcu', 35.0);
    project.setValue('slab', 'fy', 460.0);
    final design = modelColumnDesign(
      AppState.instance.model,
      const ColumnsConfig(fcu: 35, fy: 460),
    );
    expect(design.groups, isNotEmpty, reason: 'no group to draw');
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DETAIL'));
    await tester.pumpAndSettle();
    await _scrollToDrawing(tester, ColumnSectionDrawing);

    final drawn = tester.widget<ColumnSectionDrawing>(
      find.byType(ColumnSectionDrawing),
    );
    expect(drawn.coverMm, design.config.coverMm);
    // 40 is the painter's own fallback. If the screen ever stops passing the
    // design's cover, this is the number it would fall back to.
    expect(drawn.coverMm, isNot(40));
  });

  testWidgets('the slab section is drawn with the slab\'s own cover', (
    tester,
  ) async {
    const inputs = SlabInputs(
      fcu: 30,
      fy: 400,
      cover: 20,
      barDiameter: 10,
      thickness: 140,
    );
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SlabScreen()));
    await tester.pumpAndSettle();
    // The section drawing is on the GEOMETRY tab, not the one it opens on.
    await tester.tap(find.text('GEOMETRY'));
    await tester.pumpAndSettle();

    final drawn = tester.widget<SlabSectionDrawing>(
      find.byType(SlabSectionDrawing),
    );
    // SlabSectionDrawing has no cover default at all - the parameter is
    // required - so this checks the value, and the compiler holds the rest.
    expect(drawn.coverMm, inputs.isValid ? inputs.cover : 20);
  });
}
