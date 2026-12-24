import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';

// The load the model puts on its lines, against the load the floor holds.
//
// This is arithmetic done outside the solver: the floor's area times its areal
// load, against the sum of every line's share times its length. It is the check
// a frame's own gravity balance can never make, because a frame that carries
// twice the load balances perfectly against twice the load. The balance
// compares the model to itself; this compares it to the building.
//
// The lines no longer carry their full tributary width. His Beams sheet gives
// each line a share of the panel, and the sheet's own share is what is summed
// here. What the sum shows is not 1.000, and the two numbers below are the
// reason: P is a moment envelope inflated by 4/3, and Q overshoots the panel
// once its r^4 branch governs on the long edges.

double _total(BuildingModel model, double? Function(BeamNode) of) {
  var total = 0.0;
  for (final l in model.beamLines) {
    for (final b in l.beams) {
      final v = of(b);
      if (v != null) total += v * b.spanM;
    }
  }
  return total;
}

double _floorArea(BuildingModel model) =>
    model.xSpans.fold(0.0, (a, b) => a + b) *
    model.ySpans.fold(0.0, (a, b) => a + b);

void main() {
  test('the lines carry the floor once, not once per direction', () {
    final model = BuildingModel();
    final q = model.designLoadKnm2;
    expect(q, isNotNull, reason: 'the fixture needs its own areal load');
    final shear = _total(model, (b) => b.slabShearKNm);
    final floor = _floorArea(model) * q!;

    // The number this test was written to watch: the tributary widths summed
    // to 4,273.7 kN of line load against 2,313.5 kN of floor, 1.847 times,
    // because each direction carried nearly the whole panel. On his share the
    // lines carry 2,524.8 kN, and the 1.847 is gone.
    expect(floor, closeTo(2313.5, 1.0), reason: 'floor load per floor');
    expect(shear, closeTo(2524.8, 1.0), reason: 'shear share per floor');
    expect(shear / floor, closeTo(1.0913, 0.001));
    expect(shear / floor, lessThan(1.2), reason: 'not the double count');
  });

  test('his Q is not the floor divided out, and the sheet says why', () {
    final model = BuildingModel();
    final q = model.designLoadKnm2!;
    final shear = _total(model, (b) => b.slabShearKNm);
    final floor = _floorArea(model) * q;

    // 5.0 x 6.0 panels, r = 1.2. On the long edges the r^4 branch
    // w S/2 r^4/(1+r^4) = 21.678 beats the trapezoid w S/4 (2 - S/L) = 18.744,
    // and the MAX takes the larger. So four edges carry 1.091 times the panel.
    // The trapezoid branch alone divides the panel exactly; the test in
    // slab_load_distribution_test.dart proves that against the geometry.
    expect(shear / floor, closeTo(1.0913, 0.001));

    // And P, the moment side the beams are sized on, is 4/3 of it: 1.324.
    final moment = _total(model, (b) => b.slabMomentKNm);
    expect(moment, closeTo(3063.3, 1.0));
    expect(moment / floor, closeTo(1.324, 0.002));
    // Which is why the frame is not loaded with P: a column loaded with a
    // moment envelope carries a load the building does not weigh.
    expect(moment, greaterThan(shear));
  });
}
