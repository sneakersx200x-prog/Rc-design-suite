// One frame solve, called twice: once on the design loads and once on the
// floor's own weight.
//
// The column's puKN is a frame reaction, and the footing's is the load chain's.
// A service load for a column therefore has to be a solve of the same frame, not
// a ratio between two numbers: the beams' own weight and the wall are at 1.0 in
// both, so the ratio between the two results is not a constant and must never be
// assumed to be one.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/frame3_for_model.dart';

import 'app_frame.dart';

void main() {
  setUp(() {
    AppState.instance.project = null;
  });

  test('the service frame is the same frame on the floor before the factors', () {
    final p = AppState.instance.startProjectIfNone('service frame');
    enterLoads();
    enterCover();
    p
      ..setValue('slab', 'fcu', 30.0)
      ..setValue('slab', 'fy', 400.0);
    final m = AppState.instance.model;
    final loads = AppState.instance.loadsResult;
    expect(loads, isNotNull);

    final design = frame3ForModel(m, fcuMpa: 30);
    final service = frame3ForModel(
      m,
      fcuMpa: 30,
      serviceArealKnm2: loads!.service,
      serviceLiveKnm2: loads.liveFloor,
    );

    // The same frame: same nodes, same members, same columns. Only the load on
    // the floor changed.
    expect(service.frame.nodes.length, design.frame.nodes.length);
    expect(service.frame.members.length, design.frame.members.length);
    expect(service.storeys, design.storeys);

    // And it is lighter, by the factors on the floor and nothing else.
    expect(service.totalLoadKN, greaterThan(0));
    expect(service.totalLoadKN, lessThan(design.totalLoadKN));
    final ratio = design.totalLoadKN / service.totalLoadKN;
    expect(ratio, greaterThan(1.0));
    expect(ratio, lessThan(1.5));
  });
}
