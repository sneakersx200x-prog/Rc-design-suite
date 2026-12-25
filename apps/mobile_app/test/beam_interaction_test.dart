// The beam charts, held to the beam engine.
//
// The curve reads a moment back from a steel area and the engine reads a steel
// area from a moment; the two are the same relation solved opposite ways, and
// these tests make that explicit. A curve drawn from one model with a point from
// another is a failure here, not a rounding difference.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';
import 'package:astruct/beam_interaction.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/beam_design.dart';
import 'package:astruct/building_model.dart';

import 'schedule_materials_fixture.dart';

late BuildingModel model;
late BeamLine line;
late BeamLineDesign designed;
late BeamDesign design;
late BeamDesignInputs inputs;

void main() {
  // A beam is designed on the project's grades, and a project with none designs
  // nothing: the design is built after the fixture, not before it.
  setUpAll(() {
    projectWithMaterials();
    model = BuildingModel();
    line = model.beamLines.first;
    designed = designBeamLineWithLoads(model, line)!;
    design = designed.design;
    inputs = designed.inputs;
  });

  test('the curve and the engine are one relation, solved both ways', () {
    final curve = BeamFlexureCurve.of(design, inputs);
    // The engine sized this steel for the sagging moment; the curve must give
    // the same steel back for that moment, and the same moment for that steel.
    final back = curve.steelMm2(design.saggingKNm);
    expect(back, closeTo(design.asPosMm2, 0.02 * design.asPosMm2));
    expect(
      curve.momentKNm(design.asPosMm2),
      closeTo(design.saggingKNm, 0.03 * design.saggingKNm),
    );
    // And the section's own numbers are the engine's, not a second set.
    expect(curve.widthMm, design.widthMm);
    expect(curve.depthMm, design.dBottomMm);
    expect(curve.asMinMm2, design.asMinMm2);
  });

  test('the minimum steel is drawn where the engine puts it', () {
    final curve = BeamFlexureCurve.of(design, inputs);
    // Eq [4-9] alone, max(0.225 sqrt(fcu)/fy, 1.1/fy) b d, gives 351.997 here.
    // It is only the first of the clause's three parts, so it is kept as a
    // number to compare against and not as the assertion.
    final byHand =
        (0.225 * (inputs.fcu > 0 ? _sqrt(inputs.fcu) : 0) / inputs.fy >
                1.1 / inputs.fy
            ? 0.225 * _sqrt(inputs.fcu) / inputs.fy
            : 1.1 / inputs.fy) *
        design.widthMm *
        design.dBottomMm;
    // The section this fixture designs to, stated so a design change fails
    // here with its cause instead of in three unrelated literals below. It was
    // 250 x 500 at d 457 until redistribution lowered the moment the depth
    // search is sized on; 250 x 450 at d 407 is what the engine chooses now.
    expect(design.widthMm, 250);
    expect(design.depthMm, 450);
    expect(design.dBottomMm, 407);
    // 0.225 sqrt(30)/400 x 250 x 407. The old section gave 351.997.
    expect(byHand, closeTo(313.48558252209745, 1e-6));
    final clause = beamAsMinMm2(
      widthMm: design.widthMm,
      effectiveDepthMm: design.dBottomMm,
      depthMm: design.depthMm,
      fcu: inputs.fcu,
      fy: inputs.fy,
      asFlexMm2: design.asPosMm2,
      flangeWidthMm: inputs.flangeWidthMm,
      flangeThicknessMm: inputs.flangeThicknessMm,
      mildSteel: inputs.mildSteel,
    );
    // A_c = 250*450 + (650-250)*140 = 168500 mm2. The project states fy 400,
    // so the percentage floor is the deformed 0.15 per cent: 252.75, under
    // Eq [4-9] at 313.486, which therefore governs. With the mild stand-in the
    // floor was 421.25 and it governed instead; the difference is the steel
    // type, and the project states one.
    expect(clause.acMm2, closeTo(168500, 1e-9));
    expect(clause.percent, 0.15);
    expect(clause.governing, 'mu_min b d');
    expect(clause.percentFloorMm2, closeTo(252.75, 1e-9));
    expect(clause.mm2, closeTo(byHand, 1e-6));
    expect(curve.asMinMm2, closeTo(clause.mm2, 1e-6));
    expect(design.asMinMm2, closeTo(clause.mm2, 1e-6));
    expect(curve.momentAtMinSteelKNm, greaterThan(0));
    // Below the minimum is out of range; the minimum itself is in.
    expect(curve.steelInRange(curve.asMinMm2 * 0.9), isFalse);
    expect(curve.steelInRange(curve.asMinMm2), isTrue);
  });

  test('past the point the section is full, more steel buys no moment', () {
    final curve = BeamFlexureCurve.of(design, inputs);
    final full = curve.fullSteelMm2;
    expect(curve.steelInRange(full * 1.5), isFalse);
    // x is held at d, so the moment is flat past the turnover.
    expect(curve.momentKNm(full * 1.5), closeTo(curve.momentKNm(full), 1e-9));
    expect(curve.maxMomentKNm, closeTo(curve.momentKNm(full), 1e-9));
    // And the curve rises before it: a real curve, not a line at a ceiling.
    expect(curve.momentKNm(full / 2), lessThan(curve.maxMomentKNm));
    expect(
      curve.momentKNm(full / 2),
      greaterThan(curve.momentKNm(curve.asMinMm2)),
    );
  });

  test('the shear curve carries the demand at the spacing the engine chose', () {
    final curve = BeamShearCurve.of(design, inputs);
    final demandKN = design.qMPa * design.widthMm * design.dBottomMm / 1000;
    expect(curve.qcuMPa, design.qcuMPa);
    expect(curve.qUmaxMPa, design.qUmaxMPa);

    // At the spacing the engine printed, the section carries the demand.
    final atEngine = curve.capacityKN(design.stirrupSpacingMm);
    expect(atEngine, greaterThanOrEqualTo(demandKN - 1e-6));
    // The spacing strength alone would allow is wider than the engine's, which
    // is the code's maximum spacing doing its job: strength is not the only
    // limit on how far apart stirrups may be.
    final needed = curve.spacingFor(demandKN);
    expect(needed, isNotNull);
    expect(needed!, greaterThanOrEqualTo(design.stirrupSpacingMm));

    // Closer stirrups carry more, up to the ceiling Eq 4-27 puts on the stress.
    expect(curve.capacityKN(100), greaterThanOrEqualTo(curve.capacityKN(200)));
    expect(curve.capacityKN(50), lessThanOrEqualTo(curve.ceilingKN + 1e-9));
    // Above the ceiling no spacing helps, and the curve says so rather than
    // printing a spacing.
    expect(curve.spacingFor(curve.ceilingKN * 1.2), isNull);
  });

  test('a designed beam sits on its own curve, inside the steel limits', () {
    final curve = BeamFlexureCurve.of(design, inputs);
    final point = curve.pointFor(design);
    expect(point.asMm2, design.asPosMm2);
    expect(point.inRange, isTrue);
    expect(point.carries, isTrue);
    expect(point.utilisation, lessThanOrEqualTo(1 + 1e-9));
  });
}

double _sqrt(double v) {
  var x = v;
  for (var i = 0; i < 40; i++) {
    x = 0.5 * (x + v / x);
  }
  return x;
}
