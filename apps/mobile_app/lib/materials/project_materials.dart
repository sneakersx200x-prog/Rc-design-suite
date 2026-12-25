// The project's material takeoff, from the project's own numbers.
//
// The arithmetic is in `engineering_core` (mix design and takeoff, ported from
// `الخلطة Mix` row 28 and `الكميات BOQ` rows 52 to 86 of b501t1d4c_gk-fix).
// This file only supplies the volumes and says, in words, which input is
// missing when one is.
//
// The concrete volume is the sheet's D17, `(V_rc + V_pc) * (1 + 3 %)`: the RC
// concrete plus the pile cap, with the concrete waste on top. The plain
// concrete under the footings is a separate row (D16) and is not inside D17, so
// it is not counted here either - the card shows what his sheet shows.

import 'package:engineering_core/engineering_core.dart';

import '../project_store.dart';
import 'material_inputs.dart';

/// What the project's material cards have to show: the numbers, or the reason
/// there are none.
class ProjectMaterials {
  const ProjectMaterials({
    required this.inputs,
    required this.concreteVolumeM3,
    required this.walls,
    required this.takeoff,
    required this.missingReason,
  });

  final MaterialInputs inputs;

  /// The sheet's D17 volume, or null when the project has no concrete yet.
  final double? concreteVolumeM3;

  /// The wall, plaster and floor areas the takeoff multiplies.
  final WallQuantities? walls;

  /// Null when an input the arithmetic needs is missing.
  final MaterialTakeoff? takeoff;

  /// The input that is missing, in words, or null when the takeoff ran. It
  /// names the thing he has to enter, because "not computed" on its own is a
  /// dead end.
  final String? missingReason;

  bool get computed => takeoff != null;
}

/// Builds the takeoff for one project.
///
/// [rcConcreteM3] and [pileCapM3] are the engine's own volumes; [perimeterM],
/// [planAreaM2] (one floor) and [floors] come from the plan and the model;
/// [beamSoffitAreaM2] is the soffit the sheet adds to the plaster area.
ProjectMaterials projectMaterialsFor({
  required Project? project,
  required double rcConcreteM3,
  required double pileCapM3,
  required double perimeterM,
  required double planAreaM2,
  required int floors,
  required double beamSoffitAreaM2,
  MaterialInputs? inputs,
}) {
  final i = inputs ?? MaterialInputs.of(project);
  final concrete = (rcConcreteM3 + pileCapM3) * 1.03;

  String? missing;
  if (floors < 1) {
    missing = 'the project has no floors yet';
  } else if (planAreaM2 <= 0) {
    missing = 'the plan has no area yet';
  } else if (perimeterM <= 0) {
    missing = 'the plan has no perimeter yet';
  } else if (concrete <= 0) {
    missing = 'no concrete has been designed yet';
  }
  if (missing != null) {
    return ProjectMaterials(
      inputs: i,
      concreteVolumeM3: concrete > 0 ? concrete : null,
      walls: null,
      takeoff: null,
      missingReason: missing,
    );
  }

  final walls = WallInputs(
    perimeterM: perimeterM,
    wallHeightM: i.wallHeightM,
    floors: floors,
    openingsPercent: i.openingsPercent,
    externalThicknessMm: i.externalThicknessMm,
    internalWallLengthPerM2: i.internalWallLengthPerM2,
    planAreaM2: planAreaM2,
    internalThicknessMm: i.internalThicknessMm,
    plasterThicknessMm: i.plasterThicknessMm,
    floorMortarThicknessMm: i.floorMortarThicknessMm,
    sandFillThicknessMm: i.sandFillThicknessMm,
    beamSoffitAreaM2: beamSoffitAreaM2,
    brickWastePercent: i.brickWastePercent,
  ).compute();

  final MixDesign mix;
  try {
    mix = MixDesign.compute(i.mix);
  } on ArgumentError catch (e) {
    return ProjectMaterials(
      inputs: i,
      concreteVolumeM3: concrete,
      walls: walls,
      takeoff: null,
      missingReason: 'the mix inputs cannot make a cubic metre: ${e.message}',
    );
  }

  final takeoff = MaterialTakeoff.compute(
    MaterialTakeoffInputs(
      mix: mix,
      concreteVolumeM3: concrete,
      mortarVolumeM3: mortarVolumeM3(
        externalWallVolumeM3: walls.externalVolumeM3,
        internalWallVolumeM3: walls.internalVolumeM3,
        externalBrick: i.externalBrick,
        internalBrick: i.internalBrick,
        brickWastePercent: i.brickWastePercent,
      ),
      plasterVolumeM3: walls.plasterVolumeM3,
      floorMortarVolumeM3: walls.floorMortarM3,
      sandFillVolumeM3: walls.sandFillM3,
      externalWallVolumeM3: walls.externalVolumeM3,
      internalWallVolumeM3: walls.internalVolumeM3,
      masonryMortar: i.masonryMortar,
      plasterMortar: i.plasterMortar,
      externalBrick: i.externalBrick,
      internalBrick: i.internalBrick,
      brickWastePercent: i.brickWastePercent,
    ),
  );

  return ProjectMaterials(
    inputs: i,
    concreteVolumeM3: concrete,
    walls: walls,
    takeoff: takeoff,
    missingReason: null,
  );
}
