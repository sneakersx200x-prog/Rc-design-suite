import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/footing_engine.dart';

import 'footing_fixture.dart';

// The footings of the model, sized from the model's own columns.
//
// The axial a footing takes is the ground-floor group's, which is the load
// accumulated down to the base, not one storey's reaction: taking the last group
// instead of the first fed the footings an upper-floor load and sized them at
// about half the area his sheet gives. This holds the two ends of that chain.

void main() {
  test(
    'every column of the model gets a footing, sized off its ground group',
    () {
      final model = BuildingModel();
      // The sample's config, named as the sample's: the soil pressure, the two
      // grades and the ratio the design refuses without. None of the three is a
      // number the app may invent for a project.
      final d = footingsForModel(model, config: sampleFootingsConfig);
      expect(d.results.length, model.columns.length);

      // The interior columns carry the most: their ground group is the whole
      // column, near 2900 kN, not the upper group's 394.
      final biggest = d.results
          .map((r) => r.puKN)
          .reduce((a, b) => a > b ? a : b);
      expect(biggest, greaterThan(2500));
      expect(biggest, lessThan(3200));

      // And no footing is smaller than its own column.
      for (final r in d.results) {
        expect(r.sizeBM, greaterThanOrEqualTo(r.columnBMm / 1000));
        expect(r.sizeLM, greaterThanOrEqualTo(r.columnHMm / 1000));
        expect(r.thicknessMm, greaterThan(0));
      }
    },
  );

  test('the footings land 0.29 per cent over his total, and the axial says why', () {
    final d = footingsForModel(BuildingModel(), config: sampleFootingsConfig);
    var area = 0.0;
    var pu = 0.0;
    for (final r in d.results) {
      area += r.sizeBM * r.sizeLM;
      pu += r.puKN;
    }
    // His Footings sheet, row 6: twelve footings, 79.56 m2, and his twelve
    // ground axial loads (E11:E34) sum to 20,268.7 kN.
    //
    // These were 82.00 m2 and 21,032.9 kN - +3.07 and +3.77 per cent - while
    // the frame was loaded on the full tributary width, which carried the floor
    // twice and put 1.847 times its load into the columns. On his Beams!Q the
    // axial comes down to 20,924.9 (+3.24) and the pads land at 79.79 m2, +0.29
    // per cent on his total. The residual is the pattern envelope the app runs
    // and his sheet does not: the corners carry the most of it, and the pads
    // sit on a 100 mm grid, which is why 3.24 per cent of axial lands as 0.29
    // per cent of area.
    expect(area, closeTo(79.79, 0.005));
    expect(pu, closeTo(20924.9, 0.5));
    expect(area / 79.56 - 1, closeTo(0.0029, 0.0005));
    expect(pu / 20268.7 - 1, closeTo(0.0324, 0.0005));
  });
}
