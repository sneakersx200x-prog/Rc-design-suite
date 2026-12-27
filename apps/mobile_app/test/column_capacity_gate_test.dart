import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_engine.dart';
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
      final c = convergeColumns(
        m,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      );
      for (final g in c.design.groups) {
        final passesCapacity =
            g.bendingUtil <= 1.0 + 1e-9 && g.axialUtil <= 1.0 + 1e-9;
        expect(
          g.publishedCarriesDemand,
          passesCapacity,
          reason:
              '${g.code} at ${g.bMm.round()} mm says it carries '
              '${g.publishedCarriesDemand} with bending ${g.bendingUtil} '
              'and axial ${g.axialUtil}',
        );
      }
    }
  });

  test('every published size passes the capacity model', () {
    final c = convergeColumns(
      heavyGrid,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    for (final g in c.design.groups) {
      expect(g.bendingUtil, lessThanOrEqualTo(1.0 + 1e-9), reason: g.code);
      expect(g.axialUtil, lessThanOrEqualTo(1.0 + 1e-9), reason: g.code);
    }
  });
}
