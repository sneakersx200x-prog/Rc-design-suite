// The material cards' numbers, from a project that carries the sheet's inputs.
//
// His file b501t1d4c_gk-fix.xlsx, `الكميات BOQ` rows 63 to 86, as displayed on
// 2026-12-25: 216.0 t cement in 4,320 bags, 363.4 m3 sand, 261.3 m3 gravel,
// 86,416 bricks, with V_mort 53.0, A_plast 3,827 and V_plast 80.4.
//
// The project here is the same building the sheet holds: perimeter 54 m, 180 m2
// per floor over 5 floors, RC concrete 289.5 m3 plus the pile cap 62.7 m3
// (D17 = (289.5 + 62.7) x 1.03 = 362.8), beam soffits 432.2 m2.

import 'package:astruct/materials/material_inputs.dart';
import 'package:astruct/materials/project_materials.dart';
import 'package:astruct/project_store.dart';
import 'package:engineering_core/engineering_core.dart';
import 'package:flutter_test/flutter_test.dart';

Project sheetBuilding() => Project(name: 'sheet building');

ProjectMaterials sheetTakeoff({Project? project}) => projectMaterialsFor(
  project: project ?? sheetBuilding(),
  rcConcreteM3: 289.5,
  pileCapM3: 62.7,
  perimeterM: 54,
  planAreaM2: 180,
  floors: 5,
  beamSoffitAreaM2: 432.2,
);

void main() {
  test('a project with nothing stored reads his file\'s inputs', () {
    final i = MaterialInputs.of(sheetBuilding());
    expect(i.openingsPercent, 20);
    expect(i.externalBrick.name, BrickType.red25x12x6.name);
    expect(i.internalBrick.name, BrickType.hollowRed25x12x12.name);
    expect(i.brickWastePercent, 5);
    expect(i.externalThicknessMm, 250);
    expect(i.internalThicknessMm, 120);
    expect(i.wallHeightM, 2.6);
    expect(i.internalWallLengthPerM2, 0.3);
    expect(i.masonryMortar.label, '1:4');
    expect(i.plasterMortar.label, '1:3');
  });

  test('the sheet inputs give the sheet numbers', () {
    final m = sheetTakeoff();
    expect(m.computed, isTrue, reason: m.missingReason ?? '');
    final t = m.takeoff!;
    expect(m.concreteVolumeM3!, closeTo(362.8, 0.05));
    expect(m.walls!.externalVolumeM3, closeTo(153.9, 0.1));
    expect(m.walls!.internalVolumeM3, closeTo(75.816, 0.01));
    expect(m.walls!.plasterAreaM2, closeTo(3827, 1));
    expect(m.walls!.plasterVolumeM3, closeTo(80.4, 0.1));
    expect(t.cementConcreteT, closeTo(151.3, 0.1));
    expect(t.cementMasonryT, closeTo(18.9, 0.1));
    expect(t.cementPlasterT, closeTo(35.7, 0.1));
    expect(t.cementFloorT, closeTo(10.1, 0.1));
    expect(t.cementTotalT, closeTo(216.0, 0.1));
    expect(t.cementBags, closeTo(4320, 1));
    expect(t.sandConcreteM3, closeTo(150.1, 0.1));
    expect(t.sandMortarsM3, closeTo(159.2, 0.1));
    expect(t.sandFillM3, closeTo(54.0, 0.1));
    expect(t.sandTotalM3, closeTo(363.4, 0.1));
    expect(t.gravelM3, closeTo(261.3, 0.1));
    expect(t.waterM3, closeTo(70.7, 0.1));
    expect(t.admixtureKg, closeTo(0, 1e-9));
    expect(t.bricksTotal, closeTo(86416, 1));
  });

  test('an edited input moves the number, and the restore brings it back', () {
    final p = sheetBuilding();
    final base = sheetTakeoff(project: p).takeoff!.bricksTotal;

    MaterialInputs.of(p).copyWith(openingsPercent: 10).saveTo(p);
    final edited = sheetTakeoff(project: p).takeoff!.bricksTotal;
    expect(edited, greaterThan(base));

    MaterialInputs.restoreSheetValues(p);
    expect(MaterialInputs.of(p).openingsPercent, 20);
    expect(sheetTakeoff(project: p).takeoff!.bricksTotal, closeTo(base, 1e-6));
  });

  test('a missing input is named, not printed as zero', () {
    final m = projectMaterialsFor(
      project: sheetBuilding(),
      rcConcreteM3: 289.5,
      pileCapM3: 62.7,
      perimeterM: 0,
      planAreaM2: 180,
      floors: 5,
      beamSoffitAreaM2: 432.2,
    );
    expect(m.computed, isFalse);
    expect(m.takeoff, isNull);
    expect(m.missingReason, contains('perimeter'));
  });
}
