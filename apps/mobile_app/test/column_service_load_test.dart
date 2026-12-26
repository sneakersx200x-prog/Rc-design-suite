// The column's axial before the factors, on the same path as the factored one.
//
// A crack width is checked at service load, and the column carried only the
// factored number. The reaction is the same envelope - a continuous line under
// a uniform load, over every pattern case - run on the floor's own weight: the
// panel share at the service areal plus the wall and the beam's own weight,
// which carry no factor in either case. And the group's axial is the same
// expression, with the column's own weight at 1.0, because a dead load is not
// factored at service.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';

import 'app_frame.dart';

void main() {
  setUp(() {
    AppState.instance.project = null;
  });

  test('every column group carries a service axial below its factored one', () {
    final p = AppState.instance.startProjectIfNone('column service');
    enterLoads();
    enterCover();
    p
      ..setValue('slab', 'fcu', 30.0)
      ..setValue('slab', 'fy', 400.0);
    final model = AppState.instance.model;
    expect(serviceArealKnm2(model), isNotNull);
    expect(serviceArealKnm2(model)!, greaterThan(0));

    final design = convergeColumns(
      model,
      config: columnsConfigFromAppState(),
    ).design;
    expect(design.groups, isNotEmpty);

    final ratios = <double>{};
    for (final g in design.groups) {
      expect(g.psKN, isNotNull, reason: g.code);
      final ps = g.psKN!;
      expect(ps, greaterThan(0), reason: g.code);
      expect(ps, lessThan(g.puKN), reason: g.code);
      ratios.add(double.parse((g.puKN / ps).toStringAsFixed(3)));
    }
    // Not a constant: the wall and the beam's own weight are the same in both
    // cases, so a column that carries more beams has a different ratio. A
    // single ratio here would mean the service load was derived from the
    // factored one instead of computed.
    expect(ratios.length, greaterThan(1));
  });
}
