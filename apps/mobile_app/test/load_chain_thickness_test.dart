import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/load_model.dart';

import 'fixtures/his_project.dart';

// The chain from the slab to the footing, followed by changing one input.
//
// The slab thickness is 140 mm in his workbook and the whole chain is built on
// it. This test changes it to 160 and asks every link to move: the areal design
// load, the beam's line load, the beam's own weight, and the column load the
// footing is designed on. A link that does not move is a link that reads a
// number from somewhere else, and that is the defect this file exists to catch.
//
// The numbers below are the ones the engine produced when this was written, and
// they are here so a change of behaviour is a visible diff and not a shrug.

/// The same building with a different slab thickness: the model's own field and
/// the loads' copy of it, because the areal load is computed from the thickness
/// the loads hold, not from the one the model draws.
BuildingModel _withSlab(BuildingModel base, double t) {
  final old = base.loads;
  return base.copyWith(
    slabThicknessM: t,
    loads: LoadModel(
      slabThicknessM: t,
      concreteKnm3: old.concreteKnm3,
      sdlKnm2: old.sdlKnm2,
      liveKnm2: old.liveKnm2,
      deadFactor: old.deadFactor,
      liveFactor: old.liveFactor,
      wallKnm2: old.wallKnm2,
      wallHeightM: old.wallHeightM,
    ),
  );
}

void main() {
  final base = hisProject().model;
  final thin = _withSlab(base, 0.14);
  final thick = _withSlab(base, 0.16);

  test('the areal design load carries the slab at the project thickness', () {
    // 1.4 x (25 x 0.140 + SDL) + 1.6 x live = 12.853, his Loads C32.
    expect(thin.designLoadKnm2, closeTo(12.853, 0.001));
    // 20 mm of concrete is 0.500 kN/m2 of dead, and 1.4 of it is 0.700.
    expect(thick.designLoadKnm2, closeTo(13.553, 0.001));
    expect(
      thick.designLoadKnm2! - thin.designLoadKnm2!,
      closeTo(1.4 * 25 * 0.020, 1e-9),
      reason:
          'the difference is the extra concrete and its load factor, '
          'nothing else',
    );
  });

  test('the beam line load moves with it', () {
    final a = designBeamLineWithLoads(
      thin,
      thin.beamLines.first,
      fcu: 30,
      fy: 400,
    )!;
    final b = designBeamLineWithLoads(
      thick,
      thick.beamLines.first,
      fcu: 30,
      fy: 400,
    )!;
    expect(a.designLoadKNm, closeTo(39.56776666666667, 0.001));
    expect(b.designLoadKNm, closeTo(40.559433333333324, 0.001));
    expect(
      b.designLoadKNm,
      greaterThan(a.designLoadKNm),
      reason: 'a thicker slab is more load on the beam, not less',
    );
    // The beam's own weight falls, because the slab took 20 mm of the depth it
    // was using. Both directions are checked: the slab share rises and the
    // beam share falls, so the total is a computed result and not one number
    // moving everything the same way.
    expect(a.selfWeightKNm, closeTo(1.9375, 0.001));
    expect(b.selfWeightKNm, closeTo(1.8124999999999998, 0.001));
    expect(b.selfWeightKNm, lessThan(a.selfWeightKNm));
  });

  test('the column load the footing is designed on moves with it', () {
    final a = footingsForModel(thin, config: sampleFootingsConfig).inputs.first;
    final b = footingsForModel(
      thick,
      config: sampleFootingsConfig,
    ).inputs.first;
    expect(a.puKN, closeTo(1021.7961581962522, 0.01));
    expect(b.puKN, closeTo(1042.4486394885475, 0.01));
    expect(
      b.puKN,
      greaterThan(a.puKN),
      reason:
          'the footing is designed on the column, and the column carries '
          'the beam, and the beam carries the slab',
    );
  });

  test(
    'no link in the chain reads a design load that is not the loads own',
    () {
      // A model handed a design load its loads do not produce is refused rather
      // than stored beside them, which is what keeps the chain from splitting
      // into a number and a composition that disagree.
      final split = BuildingModel(
        xSpans: base.xSpans,
        ySpans: base.ySpans,
        loads: thin.loads,
        designLoadKnm2: 99.0,
      );
      expect(split.designLoadKnm2, isNull);
      expect(split.designLoadMissing, contains('disagree'));
    },
  );
}
