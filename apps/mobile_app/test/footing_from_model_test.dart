import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/footing_engine.dart';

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

  test('the footings land 3.07 per cent over his total, and the axial says why', () {
    final d = footingsForModel(BuildingModel(), config: sampleFootingsConfig);
    var area = 0.0;
    var pu = 0.0;
    for (final r in d.results) {
      area += r.sizeBM * r.sizeLM;
      pu += r.puKN;
    }
    // His Footings sheet, row 6: twelve footings, 79.56 m2. His twelve ground
    // axial loads (E11:E34) sum to 20,268.7 kN; the app's sum to 21,032.9, which
    // is +3.77 per cent. That is not one number applied everywhere: the corners
    // carry 1026.6 against his 954.0 (+7.6 per cent), the edges 1754.9 against
    // 1673.2 (+4.9), the interiors 2935.7 against 2899.3 (+1.3). The app
    // envelopes the beam's pattern cases at the beam's design load; his sheet
    // takes one case, and the corners are where a pattern differs most.
    //
    // So the area is right for the axial the app designs the columns on, and it
    // is over his because the axial is over his. The pads sit on a 100 mm grid,
    // which is why an area tracking a 3.77 per cent load rise lands at +3.07:
    // 82.00 m2 against 79.56, and one pad step is 1.9 m2 on this building.
    expect(area, closeTo(82.00, 0.005));
    expect(pu, closeTo(21032.9, 0.5));
    expect(area / 79.56 - 1, closeTo(0.0307, 0.0005));
    expect(pu / 20268.7 - 1, closeTo(0.0377, 0.0005));
  });
}
