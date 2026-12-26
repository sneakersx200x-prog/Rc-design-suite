// The chain with no factors in it, on the same links and the same rows.
//
// A crack width is checked at service load. The chain's links are the floor's
// areal weight (factored), the beams' own weight and the wall (both at 1.0), and
// the column's own weight (1.0) - so the only number that has to change to make
// the whole chain unfactored is the areal one. Handing in the floor's service
// weight gives the service load at every column by the same path: no ratio is
// invented, and nothing is derived by dividing a factored number.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';

import 'app_frame.dart';

void main() {
  setUp(() {
    FootingsProject.resetShared();
    AppState.instance.project = null;
  });

  void enterEverything() {
    final p = AppState.instance.startProjectIfNone('service chain');
    enterSurvey();
    enterCover();
    enterLoads();
    p
      ..setValue('slab', 'fcu', 30.0)
      ..setValue('slab', 'fy', 400.0);
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    AppState.instance.seedFootingsFromModel();
  }

  test('the service chain is the design chain with the floor unfactored', () {
    enterEverything();
    final design = AppState.instance.loadChain;
    final service = AppState.instance.serviceChain;

    expect(design.arealKNm2, isNotNull);
    expect(service.arealKNm2, isNotNull);
    expect(service.arealKNm2!, lessThan(design.arealKNm2!));

    // Every column, not just the one that governs: the service load is the same
    // path with one number changed.
    for (final c in AppState.instance.model.columns) {
      final pu = design.baseLoadOf(c.id);
      final ps = service.baseLoadOf(c.id);
      expect(pu, greaterThan(0), reason: c.id);
      expect(ps, greaterThan(0), reason: c.id);
      expect(ps, lessThan(pu), reason: c.id);
    }
  });

  test('the footing row carries the service load beside the factored one', () {
    enterEverything();
    final service = AppState.instance.serviceChain;
    final design = AppState.instance.loadChain;
    for (final row in FootingsProject.shared.columns) {
      expect(row.serviceKN, greaterThan(0), reason: row.code);
      expect(
        row.serviceKN,
        closeTo(service.baseLoadOf(row.code), 1e-9),
        reason: row.code,
      );
      expect(
        row.puKN,
        closeTo(design.baseLoadOf(row.code), 1e-9),
        reason: row.code,
      );
      expect(row.serviceKN, lessThan(row.puKN), reason: row.code);
    }
  });
}
