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

  test('every footing covers its own service load, named one by one', () {
    final d = footingsForModel(BuildingModel(), config: sampleFootingsConfig);

    // The derivation, so the numbers below are readable a year from now.
    //
    // The footing is sized on the service load: the allowable bearing pressure
    // is a service value and the column's pu is ultimate, so P_service =
    // pu / 1.4 (ColumnsConfig.deadFactor) and A_required = P_service / 250
    // (the sample's qAllow). The pads come out of the app on a 100 mm grid with
    // minimum dimensions, and they carry the column's moments, so A_provided is
    // above A_required on every one of them.
    //
    // This used to assert two totals, 79.79 m2 and 20,924.9 kN. Neither was
    // ever what the code produced: run against 25980df, the commit that wrote
    // them, and against its parent, the same code gives 80.82 m2 and 20,962.5
    // kN. A total is also the wrong shape of assertion - one pad growing while
    // another shrinks leaves the total where it was and the test green - so the
    // five distinct pads are pinned one by one and the weakest ratio is named.
    FootingResult byCode(String code) =>
        d.results.firstWhere((r) => r.code == code);

    void row(String code, double pu, double b, double l, String what) {
      final r = byCode(code);
      expect(r.puKN, closeTo(pu, 0.1), reason: '$code ($what) axial');
      expect(r.sizeBM, closeTo(b, 0.001), reason: '$code ($what) B');
      expect(r.sizeLM, closeTo(l, 0.001), reason: '$code ($what) L');
    }

    // These four moved on 25 December, and the move is 58955eea: the beam
    // moment overrides were a `double` whose zero meant "not set" and were read
    // with a `> 0` guard, so the redistributed hogging - negative on every
    // member - was silently dropped and the top steel was sized on the elastic
    // one. With the overrides nullable, X1 designs at 250 x 450 at d 397 where
    // it was 250 x 500 at d 447, the beams are lighter, the column base load
    // falls with them, and the pads follow: C4 goes 2.60 to 2.55 m. C2 and C5
    // did not move at all, which is what a cause inside one line's section looks
    // like rather than a change to the engine.
    //
    // Bisected, not guessed: the values are the old ones at 439732f1 and these
    // at 58955eea, and 58955eea is the only commit between them that touches the
    // beam design.
    row('C1-G1', 1021.796, 2.25, 2.25, 'corner');
    row('C2-G1', 2009.9, 2.65, 2.70, 'edge');
    row('C4-G1', 1736.396, 2.55, 2.55, 'edge');
    row('C5-G1', 2919.6, 3.10, 3.10, 'interior');

    // And the one that matters: no pad may be smaller than its own service
    // requirement. A total cannot say this; a ratio per pad can.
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
    expect(
      worst,
      greaterThan(1.0),
      reason: '$worstCode is under its service load',
    );
    expect(worstCode, 'C5-G1', reason: 'the interior pad is the tightest');
    expect(worst, closeTo(1.15, 0.01), reason: 'the margin the grid leaves');
  });
}
