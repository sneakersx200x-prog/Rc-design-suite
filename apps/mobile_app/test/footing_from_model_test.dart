import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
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

  test('every footing covers its own service load, named one by one', () {
    final model = BuildingModel();
    final d = footingsForModel(model, config: sampleFootingsConfig);

    // The derivation, so the numbers are readable a year from now.
    //
    // The footing is sized on the service load: the allowable bearing pressure
    // is a service value and the column's pu is ultimate, so P_service =
    // pu / 1.4 (ColumnsConfig.deadFactor) and A_required = P_service / 250
    // (the sample's qAllow). The pads come out of the app on a 50 mm grid with
    // minimum dimensions, and they carry the column's moments, so A_provided is
    // above A_required on every one of them.
    //
    // The axial is NOT pinned to a literal any more. It was, and the literals
    // went stale the moment a column's own section changed: C4's 450 -> 400 is
    // 23.056 kN of self weight over five storeys, and the pinned 1736.396 was
    // describing the column that existed when it was written. The number a
    // footing must take is the ground group's, and the column design is where
    // it comes from, so the check is that the two agree - and that the footing
    // did not take an upper group's load, which is the defect this test was
    // written for (the last group gives 394 kN where the base gives 2900).
    final columns = modelColumnDesign(
      model,
      ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
        fcu: sampleFootingsConfig.fcu,
        fy: sampleFootingsConfig.fy,
        seismicCaseComputed: false,
      ),
    );
    FootingResult byCode(String code) =>
        d.results.firstWhere((r) => r.code == code);

    // Every footing takes its own column's ground group, one by one, and the
    // ground group is the bottom one - not whichever index came to hand.
    for (var k = 0; k < columns.locations.length; k++) {
      final loc = columns.locations[k];
      if (!loc.active) continue;
      final rows = k < columns.byLocation.length
          ? columns.byLocation[k]
          : const <ColumnGroupResult>[];
      if (rows.isEmpty) continue;
      final code = 'C${loc.id}-G1';
      final r = byCode(code);
      expect(
        r.puKN,
        closeTo(rows.first.puKN, 0.001),
        reason: '$code axial must come from its ground group',
      );
      if (rows.length > 1) {
        expect(
          r.puKN,
          isNot(closeTo(rows.last.puKN, 0.001)),
          reason: '$code took an upper group: the last group is an upper floor',
        );
      }
      // And the pad covers the service load its own axial asks for.
      final required = r.serviceKN / r.netAllowable;
      expect(
        r.sizeBM * r.sizeLM,
        greaterThan(required),
        reason: '$code area against its own requirement',
      );
    }

    // The interior pad is the tightest on the 50 mm grid. A bound, not the
    // exact margin: pinning the margin makes the test go red for a column
    // section it has no opinion about, which is how the axial literals above
    // went stale.
    var worst = double.infinity;
    var worstCode = '';
    for (final r in d.results) {
      final required = (r.puKN / 1.4) / sampleFootingsConfig.qAllow!;
      final ratio = (r.sizeBM * r.sizeLM) / required;
      if (ratio < worst) {
        worst = ratio;
        worstCode = r.code;
      }
    }
    expect(worst, greaterThan(1.0), reason: '$worstCode is under its load');
    expect(worstCode, 'C5-G1', reason: 'the interior pad is the tightest');
    expect(
      worst,
      greaterThan(1.10),
      reason: 'the grid leaves the tightest pad at least a tenth',
    );
  });
}
