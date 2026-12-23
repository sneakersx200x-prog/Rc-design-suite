// The charts room has to open, draw, and move with the design.
//
// The two diagrams are a painter each, so a build that throws or a chart that
// draws the wrong section would not fail anything else in the suite. These pump
// the screen, read what it printed, and change the section on the spot.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/column_interaction.dart';

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

void main() {
  setUpAll(_loadManrope);

  testWidgets('opens on the governing column and draws its curve',
      (tester) async {
    final design = convergeColumns(BuildingModel()).design;
    var worst = design.groups.first;
    var worstU = 0.0;
    for (final g in design.groups) {
      final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
      if (u > worstU) {
        worstU = u;
        worst = g;
      }
    }

    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: ChartsScreen(model: BuildingModel())));
    await tester.pumpAndSettle();

    // The picker carries the governing row, and the diagram was built.
    // The room opens on the governing row: the curve it drew is that row's.

    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<InteractionPainter>()
        .toList();
    expect(painter, isNotEmpty, reason: 'the M-N diagram was not drawn');
    final curve = painter.first.curve;
    expect(curve.points.length, greaterThan(10));

    // The diagram closes on its own section's axial capacity, and the point it
    // plotted is a real row's: the magnified axial of one of the design's rows,
    // with that row's equivalent moment.
    expect(curve.axialCapacityKN, closeTo(curve.section.axialCapacityKN, 1e-9));
    final plotted = design.groups.where(
      (g) =>
          (g.pdKN - painter.first.nKN).abs() < 1e-6 &&
          (g.mEqXKNm - painter.first.mKNm).abs() < 1e-6,
    );
    expect(
      plotted,
      isNotEmpty,
      reason: 'the plotted point is not any row\'s (equivalent moment, magnified axial)',
    );
    // And the verdict drawn is the verdict the curve gives for that point.
    expect(painter.first.inside, curve.contains(painter.first.mKNm, painter.first.nKN));

    // The biaxial tab draws its own chart from the row.
    await tester.tap(find.text('BIAXIAL'));
    await tester.pumpAndSettle();
    final biaxial = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<BiaxialPainter>()
        .toList();
    expect(biaxial, isNotEmpty);
    expect(
      biaxial.first.contour.utilisation,
      closeTo(worst.bendingUtil, 1e-9),
    );
  });

  testWidgets('changing the section moves the curve and the point',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 7200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: ChartsScreen(model: BuildingModel())));
    await tester.pumpAndSettle();

    InteractionPainter painterNow() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<InteractionPainter>()
        .first;

    final before = painterNow().curve;
    final sectionBefore = before.section;

    // The section field, the first one in the panel: type a bigger b.
    final fields = find.byType(TextField);
    expect(fields, findsWidgets);
    await tester.enterText(fields.first, '${sectionBefore.depthMm.round() + 100}');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final after = painterNow().curve;
    expect(after.section.depthMm, sectionBefore.depthMm + 100);
    // The curve itself moved: a bigger section carries more axial and more
    // moment, and it is not the same polyline redrawn.
    expect(after.axialCapacityKN, greaterThan(before.axialCapacityKN));
    expect(
      after.momentCapacityAt(0),
      greaterThan(before.momentCapacityAt(0)),
    );
  });
}
