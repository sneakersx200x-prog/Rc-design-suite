// The room's own pixels, written to disk so they can be looked at.
//
// Tagged diagnostic: the default run skips it. It renders the screen at a
// phone's shape with the app's real fonts and writes a PNG per state, so a
// change in the diagram is checked by looking at it rather than by trusting the
// painter's arithmetic.

@Tags(['diagnostic'])
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

Future<void> _load(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final loader = FontLoader(family);
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

Future<void> _shoot(WidgetTester tester, String path) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('shot')),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  Directory('/downloads').createSync(recursive: true);
  File(path).writeAsBytesSync(bytes!);
}

void main() {
  setUpAll(() async {
    await _load('Manrope', 'assets/fonts/Manrope.ttf');
    await _load('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
    await _load('NotoSansMath', 'assets/fonts/NotoSansMath-Regular.ttf');
  });

  setUp(() async {
    final tmp = await Directory.systemTemp.createTemp('charts-shot');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = await AppState.instance.store.create('charts');
  });

  testWidgets('the room, photographed', (tester) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: const MaterialApp(home: ChartsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-mn.png');

    // A section too small for the column it is carrying: the edit goes into the
    // project, so the row, the curve and the verdict move together.
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '250');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-mn-outside.png');

    // The what-if ring, on the row's own section: the curve moves to a ring he
    // picked, and every number it prints says WHAT-IF.
    await tester.enterText(fields.at(0), '500');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('WHAT-IF'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WHAT-IF'));
    await tester.pumpAndSettle();
    final minus = find.text('−');
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(minus);
      await tester.pumpAndSettle();
      await tester.tap(minus);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-whatif.png');

    // Back to the row's own ring, so the rest of the run and the equation
    // rows are the row's and not the ring he was trying on.
    await tester.ensureVisible(find.text('Back to the row'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to the row'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('BIAXIAL'));
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-biaxial.png');

    await tester.tap(find.text('BEAMS'));
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-beams.png');

    await tester.tap(find.text('HOGGING'));
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-beams-hog.png');

    // A wall in the project, in the shape the store writes: the wall diagram
    // is the wall's, so a project with no walls has nothing to draw.
    AppState.instance.touch(
      'walls',
      'list',
      '[{"id":"W1","t":250,"L":4000,"H":3000,"Lf":4000,'
          '"bracing":1,"support":1,"k":1,"rho":0.6,"Pu":900,"M2":320}]',
    );
    await tester.tap(find.text('WALLS'));
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-walls.png');

    // The arithmetic under the charts, on a viewport tall enough to hold the
    // whole page, so the rows can be read in one image.
    tester.view.physicalSize = const Size(1080, 9600);
    await tester.pumpAndSettle();
    // A fresh screen, so the rows are the row's own section and not a ring he
    // was trying on.
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        // A new key, so the screen's own state is built again: without it the
        // what-if ring he was trying on is still on the section.
        child: MaterialApp(key: UniqueKey(), home: const ChartsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('COLUMN M–N'));
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-mn-equations.png');
    await tester.tap(find.text('BEAMS'));
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-beams-equations.png');
    await tester.tap(find.text('WALLS'));
    await tester.pumpAndSettle();
    await _shoot(tester, '/downloads/charts-walls-equations.png');
  });
}
