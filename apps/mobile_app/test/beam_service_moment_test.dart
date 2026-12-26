// The beam's moment before the factors, for the crack width.
//
// The beam is designed at ultimate, so it carried only a factored moment and a
// crack check had nothing to be checked against. The service moment is the same
// solve - the same spans, the same pattern cases, the same shape - with the
// panel's share at the service areal and the wall and the beam's own weight at
// 1.0, because a dead load is not factored at service.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

import 'app_frame.dart';

void main() {
  setUp(() {
    AppState.instance.project = null;
  });

  test('every beam line carries a service moment below its design one', () {
    final p = AppState.instance.startProjectIfNone('beam service');
    enterLoads();
    enterCover();
    p
      ..setValue('slab', 'fcu', 30.0)
      ..setValue('slab', 'fy', 400.0);
    final model = AppState.instance.model;
    final lines = model.beamLines;
    expect(lines, isNotEmpty);

    var designed = 0;
    for (final line in lines) {
      final d = designBeamLineWithLoads(model, line);
      if (d == null) continue;
      designed++;
      expect(d.serviceMomentKNm, greaterThan(0), reason: line.name);
      expect(d.serviceMomentKNm, lessThan(d.designLoadKNm), reason: line.name);
      // The wall and the beam's own weight are the same in both, so the ratio
      // is not the areal ratio and not one number across the lines.
      expect(
        d.designLoadKNm / d.serviceMomentKNm,
        greaterThan(1.0),
        reason: line.name,
      );
    }
    expect(designed, greaterThan(0));
  });
}
