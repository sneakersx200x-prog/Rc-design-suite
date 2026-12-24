import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

// The load the model puts on its lines, against the load the floor holds.
//
// This is arithmetic done outside the solver: the floor's area times its areal
// load, against the sum of every line's design load times its length. It is the
// check a frame's own gravity balance can never make, because a frame that
// carries twice the load balances perfectly against twice the load. The balance
// compares the model to itself; this compares it to the building.

double _lineLoadTotal(BuildingModel model) {
  var total = 0.0;
  for (final l in model.beamLines) {
    final d = designBeamLineWithLoads(model, l);
    if (d == null) continue;
    total += d.designLoadKNm * l.totalSpanM;
  }
  return total;
}

double _floorArea(BuildingModel model) =>
    model.xSpans.fold(0.0, (a, b) => a + b) *
    model.ySpans.fold(0.0, (a, b) => a + b);

void main() {
  test('the lines carry 1.85 times the floor, and the number is held here', () {
    final model = BuildingModel();
    final q = model.designLoadKnm2;
    expect(q, isNotNull, reason: 'the fixture needs its own areal load');
    final lines = _lineLoadTotal(model);
    final floor = _floorArea(model) * q!;

    // Measured on the demo building: 4,273.7 kN of line load against 2,313.5
    // kN of floor load, 1.847. Held as a number so that whoever changes the
    // distribution sees it move here rather than on a job.
    expect(lines, closeTo(4273.7, 1.0), reason: 'line load per floor');
    expect(floor, closeTo(2313.5, 1.0), reason: 'floor load per floor');
    expect(lines / floor, closeTo(1.847, 0.01));
  });

  test(
    'the lines carry the floor once, not once per direction',
    () {
      final model = BuildingModel();
      final q = model.designLoadKnm2!;
      final lines = _lineLoadTotal(model);
      final floor = _floorArea(model) * q;
      expect(
        lines,
        closeTo(floor, 0.01 * floor),
        reason: 'the line loads sum to more than the floor holds: both '
            'directions are carrying nearly the whole panel',
      );
    },
    skip: 'open: the demo building puts 4,273.7 kN on its lines against '
        '2,313.5 kN of floor, 1.847 times. The X lines carry tributaries '
        'summing to 9.80 m of a 12 m width and the Y lines 15.46 m of 15 m, so '
        'each direction carries nearly the whole panel. Whether that is a '
        'defect or a deliberate two-way conservative choice is a question for '
        'the workbook: his Loads tab distributes live load by coefficient, '
        'which is a share, not a full tributary each way. Changing it moves '
        'every beam, column and footing on the job, so it waits on the sheet.',
  );
}
