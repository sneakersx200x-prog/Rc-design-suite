import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// The slab load on a line must come out of his Beams sheet's own reduction,
// not a textbook spread. His file prints 49.39 kN/m for Y2 (two 5.0 x 6.0
// panels at 12.853 kN/m2), so that is the number these tests hold the code to.

void main() {
  // The project's grades, set once. The app has no fallback for f_cu and f_y:
  // it was removed on purpose, because a design on grades nobody entered is a
  // design for another building. A test that wants a designed element has to
  // give the project its grades.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);

  final model = BuildingModel();

  test('Y line between two panels matches his 49.39 kN/m', () {
    final y2 = model.beamLines.firstWhere((l) => l.name == 'Y2');
    final loads = computeBeamLineLoads(model, y2, model.designLoadKnm2)!;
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
    final loads = computeBeamLineLoads(model, x1, model.designLoadKnm2)!;
    // One 5.0 x 6.0 panel beside it, beam along the short side: wS/3 = 21.42,
    // which is the P8 value his sheet prints.
    expect(loads.momentKNm.first, closeTo(21.42, 0.05));
    expect(loads.shearKNm.first, closeTo(16.07, 0.05));
  });

  test('the design load on the edge line is his 40.005, not the slab share', () {
    // His Beams row 8: AC8 + AD8 = 40.005 = P8 21.422 + 1.4 x (AB8 2.25 + R8
    // 11.024). The wall is the term the card was missing, and it is worth more
    // than the slab share itself.
    final x1 = model.beamLines.firstWhere((l) => l.name == 'X1');
    final d = designBeamLineWithLoads(model, x1)!;
    expect(d.slabLoadKNm, closeTo(21.42, 0.05));
    expect(d.wallKNm, closeTo(11.024, 0.001));
    // The self weight follows the section it sizes, so it is compared as the
    // part it is rather than fixed: 25 x 0.25 x (depth - 140) / 1000.
    expect(
      d.selfWeightKNm,
      closeTo(25 * 0.25 * (d.design.depthMm - 140) / 1000, 0.01),
    );
    expect(
      d.designLoadKNm,
      closeTo(d.slabLoadKNm + 1.4 * (d.wallKNm + d.selfWeightKNm), 0.01),
    );
    // Against his 40.005, with his adopted 500 deep section carrying 2.25 of
    // self weight. Ours is a step shallower, so slightly lighter.
    expect(d.designLoadKNm, greaterThan(38.5));
    expect(d.designLoadKNm, lessThan(40.2));
    // His Q8 = 95.61. The design is now the envelope over the live-load
    // patterns on Q, so it sits just above or below his single all-loaded
    // case rather than at half of it.
    expect(d.design.shearKN, closeTo(95.61, 2.0));
  });

  test('a one-way panel puts nothing on the beam along its span', () {
    final oneWay = BuildingModel(xSpans: const [2.0], ySpans: const [6.0]);
    final alongX = oneWay.beamLines.firstWhere((l) => l.name == 'X1');
    final loads = computeBeamLineLoads(oneWay, alongX, 10)!;
    expect(loads.momentKNm.first, 0);
    expect(loads.shearKNm.first, 0);
  });
}
