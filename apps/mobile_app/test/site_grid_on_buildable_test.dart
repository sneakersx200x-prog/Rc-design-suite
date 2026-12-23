@Tags(['golden'])
library;

// The case where the setback drives the grid: the engine is given the buildable
// polygon, not the plot, so the bays are sized for the land he can build on.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/polygon_plan.dart';
import 'package:astruct/design/site_geometry.dart';
import 'package:astruct/layout_engine.dart';

void main() {
  testWidgets('the grid the engine makes on an 18 x 12 plot with a 2 m setback', (
    tester,
  ) async {
    const outline = [
      SitePoint(0, 0),
      SitePoint(18, 0),
      SitePoint(18, 12),
      SitePoint(0, 12),
    ];
    const site = SiteModel(outline: outline, setbacks: [SiteSetback(0, 2)]);
    final g = SiteGeometry.of(site)!;
    final s = suggestColumnLayout(
      SiteInput(
        boundary: g.buildable,
        floors: 5,
        liveLoadKnm2: 2,
        slabThicknessMm: 140,
        fyMpa: 400,
        fcuMpa: 30,
        use: 'residential',
      ),
    );
    // ignore: avoid_print
    print(
      'buildable ${g.buildableAreaM2} m2 -> ${s.columnCount} columns, bays U=${s.baysU} V=${s.baysV}, worst slab ${s.worstThicknessRequiredMm.toStringAsFixed(1)} mm',
    );
    final model = BuildingModel(
      xSpans: s.baysU,
      ySpans: s.baysV,
      site: site,
      explicitColumns: [
        for (final c in s.columns)
          ColumnNode(
            id: c.id,
            i: 0,
            j: 0,
            xM: c.at.x,
            yM: c.at.y,
            tributaryM2: c.tributaryM2,
            kind: c.kind,
          ),
      ],
    );
    expect(model.planAreaM2, closeTo(180, 1e-6));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF06121F),
          body: Center(
            child: SizedBox(
              width: 380,
              height: 320,
              child: PolygonPlan(model: model),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PolygonPlan),
      matchesGoldenFile('goldens/site_grid_on_buildable.png'),
    );
  });
}
