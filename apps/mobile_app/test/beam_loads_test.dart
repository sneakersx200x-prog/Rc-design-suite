import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/beam_loads.dart';
import 'package:monsha/building_model.dart';

// The slab load on a line must come out of his Beams sheet's own reduction,
// not a textbook spread. His file prints 49.39 kN/m for Y2 (two 5.0 x 6.0
// panels at 12.853 kN/m2), so that is the number these tests hold the code to.

void main() {
  final model = BuildingModel();

  test('Y line between two panels matches his 49.39 kN/m', () {
    final y2 = model.beamLines.firstWhere((l) => l.name == 'Y2');
    final loads = computeBeamLineLoads(model, y2, model.designLoadKnm2);
    // His sheet: 2 x 24.69 = 49.39 for the moment-equivalent load.
    expect(loads.momentKNm.first, closeTo(49.39, 0.05));
    // The shear-equivalent load is lower, 2 x 21.68 = 43.36: his formula's
    // second term wS/2 r^4/(1+r^4) governs at r = L/S = 1.2, and it is the
    // term that tends to wS/2 as the panel becomes one-way.
    expect(loads.shearKNm.first, closeTo(43.36, 0.05));
    expect(loads.shearKNm.first, lessThan(loads.momentKNm.first));
  });

  test('the edge line X1 carries one panel only', () {
    final x1 = model.beamLines.firstWhere((l) => l.name == 'X1');
    final loads = computeBeamLineLoads(model, x1, model.designLoadKnm2);
    // One 5.0 x 6.0 panel beside it, beam along the short side: wS/3 = 21.42,
    // which is the P8 value his sheet prints.
    expect(loads.momentKNm.first, closeTo(21.42, 0.05));
    expect(loads.shearKNm.first, closeTo(16.07, 0.05));
  });

  test('a one-way panel puts nothing on the beam along its span', () {
    final oneWay = BuildingModel(xSpans: const [2.0], ySpans: const [6.0]);
    final alongX = oneWay.beamLines.firstWhere((l) => l.name == 'X1');
    final loads = computeBeamLineLoads(oneWay, alongX, 10);
    expect(loads.momentKNm.first, 0);
    expect(loads.shearKNm.first, 0);
  });
}
