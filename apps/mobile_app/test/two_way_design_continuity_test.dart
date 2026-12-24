// The design a sheet is printed from counts the edges the panel actually has.
//
// twoWayDesignFor designs every panel the report, the DXF set and the bar
// schedule print. It passed the literals 1 and 1, which is the workbook's own
// panel: a panel on the edge of the building was designed as a panel in the
// middle of the floor, and the sheet could disagree with the slab screen it was
// exported from. It now reads panelContinuity, the same function the screen
// designs on.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/slab_panel_continuity.dart';

const slab = SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10);

void main() {
  final model = BuildingModel();
  final designed = [
    for (final p in model.panels)
      if (twoWayDesignFor(model, p, slab: slab) case final d?) (p, d),
  ];

  test('there is a two-way panel to test', () {
    expect(designed, isNotEmpty);
  });

  test('each design counts the continuous edges its neighbours give it', () {
    for (final (p, d) in designed) {
      final c = panelContinuity(p, model.panels);
      expect(
        d.continuousEdgeCount,
        c.shortSide + c.longSide,
        reason: '${p.id} continuity',
      );
      expect(
        d.betaP,
        closeTo(
          (c.shortSide * _long(p) + c.longSide * _short(p)) /
              (2 * (_short(p) + _long(p))),
          1e-9,
        ),
        reason: '${p.id} beta_p is the continuous share of the perimeter',
      );
    }
  });

  test('the panels are not all the sheet\'s 1 and 1', () {
    final counts = {for (final (_, d) in designed) d.continuousEdgeCount};
    // The old literals gave every panel 2, on the edge of the building or in
    // the middle of the floor. A set that only ever counts 2 is the defect back.
    expect(counts.length, greaterThan(1));
  });
}

double _long(PanelNode p) {
  final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
  return lx > ly ? lx : ly;
}

double _short(PanelNode p) {
  final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
  return lx > ly ? ly : lx;
}
