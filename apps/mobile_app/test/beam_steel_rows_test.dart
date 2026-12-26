import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

import 'engine_fixtures.dart';

// Every steel row on the card is sized from the moment the card prints beside
// it, and every stirrup row from the shear it prints. This file recomputes
// each of those from the printed number and fails if the area provided is less
// than 96 per cent of what that number requires.
//
// It exists because four separate numbers on this card were once reported one
// way and designed another: the shear was the reaction while the section
// carried the face shear, the load was the slab share while the design load
// included the wall, and the top steel was sized from the pinned end supports
// while the card printed the interior hogging.

double _asRequired(
  double momentKNm,
  double bMm,
  double dMm,
  double fcu,
  double fy,
) {
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  final m = momentKNm * 1e6;
  final disc = dMm * dMm - 2 * m / (fcd * bMm);
  if (disc <= 0) return double.infinity;
  final x = dMm - math.sqrt(disc);
  return fcd * bMm * x / fyd;
}

void main() {
  // The grades are the project's and the app has no fallback for them: without
  // them the beam has no design and the `!` below throws instead of asserting.
  installFixtureProject();
  // Every test, not only the first: tearDown clears the project, so a one-time
  // install at the top of main leaves the second test designing on nothing.
  setUp(installFixtureProject);
  tearDown(clearFixtureProject);

  final model = fixtureModel();
  final x1 = model.beamLines.firstWhere((l) => l.name == 'X1');
  final line = designBeamLineWithLoads(model, x1)!;
  final d = line.design;

  test('the top steel carries the hogging the card prints', () {
    final need = _asRequired(d.hoggingKNm, d.widthMm, d.dTopMm, 25, 400);
    expect(
      d.asNegMm2,
      greaterThanOrEqualTo(0.96 * need),
      reason:
          'hogging ${d.hoggingKNm} kN.m needs $need mm2, card says ${d.asNegMm2}',
    );
    // And the moment it was sized from is the one it prints.
    //
    // Which moment that is depends on the redistribution. The steel is sized
    // from the design moment, and when the beam redistributes the design moment
    // is the redistributed one, not the elastic peak it came from: on this
    // fixture the card prints "Steel, hogging 710 mm2 for M- 89.0 kN.m at d
    // 397 mm", and two rows above it "Redistribution, hogging 89.0 kN.m after,
    // 98.9 kN.m before". This assertion used to demand the design moment equal
    // the elastic peak, which was true only before the beam redistributed, and
    // it is what made a row sized correctly for its own demand read as a beam
    // under it.
    if (line.redistributionApplied) {
      expect(d.hoggingKNm, closeTo(line.redistributedHoggingKNm.abs(), 1e-9));
      expect(
        d.hoggingKNm,
        lessThan(line.elasticHoggingKNm.abs()),
        reason: 'the redistributed hogging sits below the elastic peak',
      );
    } else {
      expect(d.hoggingKNm, closeTo(line.elasticHoggingKNm.abs(), 1e-9));
    }
  });

  test('the bottom steel carries the sagging the card prints, flange included', () {
    final flange = flangeWidthMmFor(model, x1);
    final need = _asRequired(d.saggingKNm, flange, d.dBottomMm, 25, 400);
    expect(
      d.asPosMm2,
      greaterThanOrEqualTo(0.96 * need),
      reason:
          'sagging ${d.saggingKNm} kN.m with his ${flange.toStringAsFixed(0)} mm flange needs '
          '$need mm2, card says ${d.asPosMm2}',
    );
  });

  test('the stirrups carry the shear the card prints', () {
    final q = d.shearKN * 1000 / (d.widthMm * d.dBottomMm);
    final fyds = 240 / 1.15;
    final need = d.widthMm * (q - d.qcuMPa) / fyds;
    if (need <= 0) return;
    final asv = d.stirrupLegs * math.pi * d.stirrupBarMm * d.stirrupBarMm / 4;
    final provided = asv / d.stirrupSpacingMm;
    expect(
      provided,
      greaterThanOrEqualTo(0.96 * need),
      reason:
          'shear ${d.shearKN} kN needs $need mm2/mm, '
          'card provides $provided at ${d.stirrupSpacingMm} mm',
    );
  });

  test('the flange is his AQ8 width, not the half panel', () {
    expect(flangeWidthMmFor(model, x1), closeTo(650, 1));
  });

  test('a section that needs stirrups is detailed with at least T10', () {
    final q = d.shearKN * 1000 / (d.widthMm * d.dBottomMm);
    if (q > d.qcuMPa) {
      expect(d.stirrupBarMm, greaterThanOrEqualTo(10));
    }
  });
}
