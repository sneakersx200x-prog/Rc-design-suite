// A section he typed is the section the design is made on.
//
// This exists because the charts tab showed 500 under a section he had typed as
// 600, and the first suspect was the engine: the convergence loop holds the
// section it sized so the next pass can check that size, and the held size is
// applied in the same block as the typed one. It was tried the other way (held
// does not outrank typed) and the charts test passed with and without the
// change, so the engine was not where the number was lost. These two cases keep
// that answer where it can be read: the engine and the loop both carry a typed
// section through, so the search belongs in the screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';

void main() {
  const cfg = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400);

  test('the engine designs on the section he typed', () {
    final model = BuildingModel();
    final base = modelColumnDesign(model, cfg).groups.first;
    final typed = modelColumnDesign(model, cfg, {
      '${base.code}:b': 600.0,
      '${base.code}:h': 600.0,
    }).groups.first;
    expect(base.bMm, isNot(600), reason: 'the engine sizes this row itself');
    expect(typed.bMm, 600);
    expect(typed.hMm, 600);
  });

  test('the loop carries the typed section into the design it publishes', () {
    final model = BuildingModel();
    final base = convergeColumns(model, config: cfg).design.groups.first;
    final settled = convergeColumns(
      model,
      config: cfg,
      overrides: {'${base.code}:b': 600.0, '${base.code}:h': 600.0},
    ).design.groups.first;
    expect(settled.bMm, 600);
    expect(settled.hMm, 600);
  });
}
