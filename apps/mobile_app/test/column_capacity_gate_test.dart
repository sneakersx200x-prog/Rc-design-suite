import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';

// The gate and the capacity check are one model.
//
// The row used to say it carried when sizeFrom - his sheet's elastic sizing
// rule, area x 13.59 MPa with the moment written as an equivalent axial - was
// satisfied, while bendingUtil measured the same section against mCap, the
// interaction capacity of the steel it actually provides. Two models, and the
// gate used the one that said yes. On a 9 x 9 grid at 30 kN/m2 they disagree by
// 8 per cent at 850 mm, and the app published the section as carrying.

BuildingModel get heavyGrid =>
    BuildingModel(xSpans: [9, 9], ySpans: [9, 9], designLoadKnm2: 30);

void main() {
  test('a section the capacity model fails is never published as carrying', () {
    for (final m in [
      BuildingModel(),
      BuildingModel(designLoadKnm2: 8),
      BuildingModel(designLoadKnm2: 25),
      heavyGrid,
    ]) {
      final c = convergeColumns(m);
      for (final g in c.design.groups) {
        final passesCapacity = g.bendingUtil <= 1.0 + 1e-9 &&
            g.axialUtil <= 1.0 + 1e-9;
        expect(
          g.publishedCarriesDemand,
          passesCapacity,
          reason: '${g.code} at ${g.bMm.round()} mm says it carries '
              '${g.publishedCarriesDemand} with bending ${g.bendingUtil} '
              'and axial ${g.axialUtil}',
        );
      }
    }
  });

  test('the heavy grid is the fixture that reaches the disagreement', () {
    // If this stops being true the test above stops proving anything: the
    // fixture has to keep producing a row its own capacity model fails.
    final c = convergeColumns(heavyGrid);
    final over = c.design.groups.where((g) => !g.publishedCarriesDemand);
    expect(over, isNotEmpty);
    for (final g in over) {
      expect(g.bendingUtil, greaterThan(1.0));
    }
  });

  test(
    'every published size passes the capacity model',
    () {
      // The stronger statement, and the one the app should be able to make.
      // It cannot yet: see the one-axis steel design below.
      final c = convergeColumns(heavyGrid);
      for (final g in c.design.groups) {
        expect(g.bendingUtil, lessThanOrEqualTo(1.0 + 1e-9), reason: g.code);
        expect(g.axialUtil, lessThanOrEqualTo(1.0 + 1e-9), reason: g.code);
      }
    },
    skip: 'open: the steel is designed on the major axis only (asX or asY, '
        'never both), so the other axis is checked against a face carrying the '
        'minimum bars. On this fixture C1-G2 reads 1.08 at 850 mm and grows '
        'worse as the section grows, because the moment grows with it while '
        'that face keeps its minimum. Growing the section cannot fix it; the '
        'steel design has to put bars on both axes, or the check has to be the '
        'designed axis alone. Waiting on that decision.',
  );
}
