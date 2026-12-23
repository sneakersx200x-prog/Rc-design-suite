import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/building_3d.dart';

// The screen he is on shows the building the numbers describe. The view used to
// capture its model once, so a bay he changed was a bay the picture ignored -
// which is exactly what he reported: the same shape for every dimension.

List<B3Box> _boxesOf(WidgetTester tester) {
  final paint = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
  for (final p in paint) {
    final painter = p.painter;
    if (painter is Building3DPainter) return painter.boxes;
  }
  fail('no 3D painter on screen');
}

void main() {
  testWidgets('a changed model redraws the building', (tester) async {
    final first = BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BuildingModelView(model: first)),
      ),
    );
    await tester.pumpAndSettle();
    final a = _boxesOf(tester);
    final aExtent = outlineExtent(projectedOutline(first));

    // The same screen, rebuilt with a building whose bays and storeys differ.
    final second = BuildingModel(
      xSpans: const [8, 8, 8],
      ySpans: const [6, 6],
      floors: 6,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BuildingModelView(model: second)),
      ),
    );
    await tester.pumpAndSettle();
    final b = _boxesOf(tester);
    final bExtent = outlineExtent(projectedOutline(second));

    // The boxes the painter holds are the second building's, not the first's.
    final aTop = a.map((x) => x.z1).reduce((p, q) => p > q ? p : q);
    final bTop = b.map((x) => x.z1).reduce((p, q) => p > q ? p : q);
    // One more storey at 3.1 m, and the slab it carries.
    expect(
      bTop,
      greaterThan(aTop + 3.0),
      reason: 'six storeys stand higher than five: $bTop vs $aTop',
    );
    expect(bExtent.width - aExtent.width, greaterThan(5.0));
  });
}
