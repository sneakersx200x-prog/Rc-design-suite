@Tags(['golden'])
library;

// The plan drawing when the site has a setback, rendered so the drawing is
// reviewed as a drawing rather than as numbers.
//   flutter test test/site_plan_setback_test.dart --update-goldens
//
// The plot is 18 x 12 m. A 2 m setback on its 18 m street edge takes 36 m2 off
// it, so the plan is drawn on 180 m2 and the columns on that edge are not in
// the model. The plot is still drawn, faint, so the band has a reason on the
// drawing.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/polygon_plan.dart';
import 'package:astruct/design/site_geometry.dart';

const _plot = [
  SitePoint(0, 0),
  SitePoint(18, 0),
  SitePoint(18, 12),
  SitePoint(0, 12),
];

void main() {
  testWidgets('the plan on a plot with a 2 m street setback', (tester) async {
    final model = BuildingModel(
      xSpans: const [4.5, 4.5, 4.5, 4.5],
      ySpans: const [4, 4, 4],
      site: const SiteModel(outline: _plot, setbacks: [SiteSetback(0, 2)]),
    );
    // 18 x 12 = 216 m2, less the 2 m band on the 18 m edge = 180 m2.
    expect(model.planAreaM2, closeTo(180, 1e-6));
    // The row of columns on y = 0 stands in the band, so it is not in the model.
    expect(model.columns.where((c) => c.yM.abs() < 1e-9), isEmpty);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF06121F),
          body: Center(
            child: SizedBox(
              width: 360,
              height: 300,
              child: PolygonPlan(model: model),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PolygonPlan),
      matchesGoldenFile('goldens/site_plan_setback.png'),
    );
  });
}
