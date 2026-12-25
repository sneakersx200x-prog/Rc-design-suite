/// Material takeoff, ported cell for cell from the workbook's
/// `الكميات BOQ` sheet, section "Materials summary (4)", rows 72 to 86.
///
/// Read from `b501t1d4c_gk-fix.xlsx` on 2026-12-25. The volume cells this takes
/// as input are the sheet's own: D17 (V_conc_w, concrete including waste),
/// D64 (V_mort), D66 (V_plast), D68 (V_tmort), D69 (V_sfill), D56 (V_wext) and
/// D58 (V_wint). The engine does not measure anything itself.
library;

import 'mix_design.dart';

/// A mortar mix from `جداول Tables` B155:D157.
class MortarMix {
  const MortarMix(this.label, this.cementKgM3, this.sandM3PerM3);

  final String label;
  final double cementKgM3;
  final double sandM3PerM3;

  /// 1:3, 445 kg/m3 cement and 0.953 m3 sand. `جداول Tables` row 155.
  static const MortarMix oneToThree = MortarMix('1:3', 445, 0.953);

  /// 1:4, 356 kg/m3 and 1.016 m3. Row 156. His file's masonry mortar.
  static const MortarMix oneToFour = MortarMix('1:4', 356, 1.016);

  /// 1:6, 254 kg/m3 and 1.089 m3. Row 157.
  static const MortarMix oneToSix = MortarMix('1:6', 254, 1.089);

  static const List<MortarMix> all = [oneToThree, oneToFour, oneToSix];

  static MortarMix? fromLabel(String label) {
    for (final m in all) {
      if (m.label == label) return m;
    }
    return null;
  }
}

/// A brick from `جداول Tables` B146:G151.
///
/// The sheet names its three size columns length, width and height and puts
/// them in D, E and F; the module is `(length+joint)*(width+joint)*(height+joint)`
/// whichever order they are multiplied in.
class BrickType {
  const BrickType({
    required this.name,
    required this.densityKnM3,
    required this.lengthMm,
    required this.widthMm,
    required this.heightMm,
    required this.jointMm,
  });

  final String name;
  final double densityKnM3;
  final double lengthMm;
  final double widthMm;
  final double heightMm;
  final double jointMm;

  /// Module volume in mm3, joint included.
  double get moduleMm3 =>
      (lengthMm + jointMm) * (widthMm + jointMm) * (heightMm + jointMm);

  /// Bricks in one cubic metre of wall, joint included, no waste.
  double get bricksPerM3 => 1e9 / moduleMm3;

  /// Row 146. His file's external wall brick.
  static const BrickType red25x12x6 = BrickType(
    name: 'Red brick 25x12x6 | طوب أحمر 25x12x6',
    densityKnM3: 18,
    lengthMm: 250,
    widthMm: 120,
    heightMm: 60,
    jointMm: 10,
  );

  /// Row 147.
  static const BrickType solidCement20x10x6 = BrickType(
    name: 'Solid cement 20x10x6 | طوب أسمنتي مصمت 20x10x6',
    densityKnM3: 20,
    lengthMm: 200,
    widthMm: 100,
    heightMm: 60,
    jointMm: 10,
  );

  /// Row 148.
  static const BrickType hollow40x20x20 = BrickType(
    name: 'Hollow 40x20x20 | طوب أسمنتي مفرغ 40x20x20',
    densityKnM3: 13,
    lengthMm: 400,
    widthMm: 200,
    heightMm: 200,
    jointMm: 10,
  );

  /// Row 149.
  static const BrickType hollow40x10x20 = BrickType(
    name: 'Hollow 40x10x20 | طوب أسمنتي مفرغ 40x10x20',
    densityKnM3: 13,
    lengthMm: 400,
    widthMm: 100,
    heightMm: 200,
    jointMm: 10,
  );

  /// Row 150.
  static const BrickType aac60x20x25 = BrickType(
    name: 'AAC 60x20x25 | طوب خفيف AAC 60x20x25',
    densityKnM3: 7,
    lengthMm: 600,
    widthMm: 250,
    heightMm: 200,
    jointMm: 3,
  );

  /// Row 151. His file's internal wall brick.
  static const BrickType hollowRed25x12x12 = BrickType(
    name: 'Hollow red 25x12x12 | طوب أحمر مفرغ 25x12x12',
    densityKnM3: 12,
    lengthMm: 250,
    widthMm: 120,
    heightMm: 120,
    jointMm: 10,
  );

  static const List<BrickType> all = [
    red25x12x6,
    solidCement20x10x6,
    hollow40x20x20,
    hollow40x10x20,
    aac60x20x25,
    hollowRed25x12x12,
  ];

  static BrickType? fromName(String name) {
    for (final b in all) {
      if (b.name == name) return b;
    }
    return null;
  }
}

/// The volumes and choices the takeoff needs, each named after the sheet cell
/// it comes from.
class MaterialTakeoffInputs {
  const MaterialTakeoffInputs({
    required this.mix,
    required this.concreteVolumeM3,
    required this.mortarVolumeM3,
    required this.plasterVolumeM3,
    required this.floorMortarVolumeM3,
    required this.sandFillVolumeM3,
    required this.externalWallVolumeM3,
    required this.internalWallVolumeM3,
    required this.masonryMortar,
    required this.plasterMortar,
    required this.externalBrick,
    required this.internalBrick,
    this.brickWastePercent = brickWastePercentFromSheet,
    this.bagKg = MixDesign.bagKg,
  });

  /// The mix whose cement, sand, gravel and water rates multiply the concrete.
  final MixDesign mix;

  /// `الكميات BOQ`!D17, V_conc_w: concrete including its own waste.
  final double concreteVolumeM3;

  /// `الكميات BOQ`!D64, V_mort: mortar inside the brickwork.
  final double mortarVolumeM3;

  /// `الكميات BOQ`!D66, V_plast: plaster, wet.
  final double plasterVolumeM3;

  /// `الكميات BOQ`!D68, V_tmort: bedding mortar under the floor tiles.
  final double floorMortarVolumeM3;

  /// `الكميات BOQ`!D69, V_sfill: sand under the floor slabs.
  final double sandFillVolumeM3;

  /// `الكميات BOQ`!D56, V_wext: external walls including the parapet.
  final double externalWallVolumeM3;

  /// `الكميات BOQ`!D58, V_wint: internal walls.
  final double internalWallVolumeM3;

  /// `المدخلات Inputs`!C122.
  final MortarMix masonryMortar;

  /// `المدخلات Inputs`!C123.
  final MortarMix plasterMortar;

  /// `المدخلات Inputs`!C81.
  final BrickType externalBrick;

  /// `المدخلات Inputs`!C85.
  final BrickType internalBrick;

  /// `جداول Tables`!C88 = 5 %.
  final double brickWastePercent;

  /// `جداول Tables`!C105 = 50 kg.
  final double bagKg;

  /// The brick waste the sheet applies. `جداول Tables`!C88.
  static const double brickWastePercentFromSheet = 5;
}

/// The bill's material lines, in the sheet's own units.
class MaterialTakeoff {
  const MaterialTakeoff({
    required this.cementConcreteT,
    required this.cementMasonryT,
    required this.cementPlasterT,
    required this.cementFloorT,
    required this.cementTotalT,
    required this.cementBags,
    required this.sandConcreteM3,
    required this.sandMortarsM3,
    required this.sandFillM3,
    required this.sandTotalM3,
    required this.gravelM3,
    required this.waterM3,
    required this.admixtureKg,
    required this.bricksExternal,
    required this.bricksInternal,
    required this.bricksTotal,
    required this.wastePercentByMaterial,
  });

  /// D72, tonnes.
  final double cementConcreteT;

  /// D73, tonnes.
  final double cementMasonryT;

  /// D74, tonnes.
  final double cementPlasterT;

  /// D75, tonnes.
  final double cementFloorT;

  /// D76, tonnes.
  final double cementTotalT;

  /// D77, bags of [MixInputs]'s bag mass.
  final double cementBags;

  /// D78, m3.
  final double sandConcreteM3;

  /// D79, m3.
  final double sandMortarsM3;

  /// D80, m3.
  final double sandFillM3;

  /// D81, m3.
  final double sandTotalM3;

  /// D82, m3.
  final double gravelM3;

  /// D83, m3.
  final double waterM3;

  /// D84, kg.
  final double admixtureKg;

  /// D59, pieces.
  final double bricksExternal;

  /// D60, pieces.
  final double bricksInternal;

  /// D61 and D86, pieces.
  final double bricksTotal;

  /// The allowance already inside each figure, so the screen can say what it is.
  final Map<String, double> wastePercentByMaterial;

  static MaterialTakeoff compute(MaterialTakeoffInputs i) {
    final mix = i.mix;

    final cementConcrete = i.concreteVolumeM3 * mix.cementKgM3 / 1000;
    final cementMasonry = i.mortarVolumeM3 * i.masonryMortar.cementKgM3 / 1000;
    final cementPlaster = i.plasterVolumeM3 * i.plasterMortar.cementKgM3 / 1000;
    final cementFloor =
        i.floorMortarVolumeM3 * i.masonryMortar.cementKgM3 / 1000;
    final cementTotal =
        cementConcrete + cementMasonry + cementPlaster + cementFloor;

    final sandConcrete = i.concreteVolumeM3 * mix.sandM3PerM3;
    final sandMortars =
        i.mortarVolumeM3 * i.masonryMortar.sandM3PerM3 +
        i.plasterVolumeM3 * i.plasterMortar.sandM3PerM3 +
        i.floorMortarVolumeM3 * i.masonryMortar.sandM3PerM3;
    final sandTotal = sandConcrete + sandMortars + i.sandFillVolumeM3;

    final brickFactor = 1 + i.brickWastePercent / 100;
    final bricksExternal =
        i.externalWallVolumeM3 * i.externalBrick.bricksPerM3 * brickFactor;
    final bricksInternal =
        i.internalWallVolumeM3 * i.internalBrick.bricksPerM3 * brickFactor;

    return MaterialTakeoff(
      cementConcreteT: cementConcrete,
      cementMasonryT: cementMasonry,
      cementPlasterT: cementPlaster,
      cementFloorT: cementFloor,
      cementTotalT: cementTotal,
      cementBags: cementTotal * 1000 / i.bagKg,
      sandConcreteM3: sandConcrete,
      sandMortarsM3: sandMortars,
      sandFillM3: i.sandFillVolumeM3,
      sandTotalM3: sandTotal,
      gravelM3: i.concreteVolumeM3 * mix.gravelM3PerM3,
      waterM3: i.concreteVolumeM3 * mix.waterKgM3 / 1000,
      admixtureKg: i.concreteVolumeM3 * mix.admixtureKgM3,
      bricksExternal: bricksExternal,
      bricksInternal: bricksInternal,
      bricksTotal: bricksExternal + bricksInternal,
      wastePercentByMaterial: {
        'bricks': i.brickWastePercent,
        'concrete': concreteWastePercentFromSheet,
      },
    );
  }

  /// The concrete waste the sheet applies inside V_conc_w. `جداول Tables`!C82.
  static const double concreteWastePercentFromSheet = 3;
}

/// The areas and volumes the takeoff multiplies, built from geometry the way
/// `الكميات BOQ` rows 52 to 68 build them.
///
/// Every line names the cell it ports. Two of the sheet's own habits are kept
/// because they change the numbers: the internal wall area takes the openings
/// at `wl_open/200` (half the rate the external walls use, the sheet's own
/// choice), and the mortar and plaster volumes carry the brick waste of 5 %.
class WallQuantities {
  const WallQuantities({
    required this.perimeterM,
    required this.externalAreaM2,
    required this.parapetAreaM2,
    required this.externalVolumeM3,
    required this.internalAreaM2,
    required this.internalVolumeM3,
    required this.tileAreaM2,
    required this.floorMortarM3,
    required this.sandFillM3,
    required this.plasterAreaM2,
    required this.plasterVolumeM3,
  });

  final double perimeterM;
  final double externalAreaM2;
  final double parapetAreaM2;
  final double externalVolumeM3;
  final double internalAreaM2;
  final double internalVolumeM3;
  final double tileAreaM2;
  final double floorMortarM3;
  final double sandFillM3;
  final double plasterAreaM2;
  final double plasterVolumeM3;
}

/// The geometry and finish inputs the wall rows need.
class WallInputs {
  const WallInputs({
    required this.perimeterM,
    required this.wallHeightM,
    required this.floors,
    required this.openingsPercent,
    required this.externalThicknessMm,
    required this.internalWallLengthPerM2,
    required this.planAreaM2,
    required this.internalThicknessMm,
    required this.plasterThicknessMm,
    required this.floorMortarThicknessMm,
    required this.sandFillThicknessMm,
    this.parapetHeightM = 1.0,
    this.beamSoffitAreaM2 = 0,
    this.brickWastePercent = MaterialTakeoffInputs.brickWastePercentFromSheet,
  });

  /// The building's perimeter, m. `الكميات BOQ`!D52.
  final double perimeterM;

  /// `المدخلات Inputs`!C82.
  final double wallHeightM;

  /// `المدخلات Inputs`!C22.
  final int floors;

  /// `المدخلات Inputs`!C83, per cent.
  final double openingsPercent;

  /// `المدخلات Inputs`!C80, mm.
  final double externalThicknessMm;

  /// `المدخلات Inputs`!C87, m of internal wall per m2 of floor.
  final double internalWallLengthPerM2;

  /// The built-up area of one floor, m2.
  final double planAreaM2;

  /// `المدخلات Inputs`!C86, mm.
  final double internalThicknessMm;

  /// `المدخلات Inputs`!C84, mm per face.
  final double plasterThicknessMm;

  /// `المدخلات Inputs`!C71, mm.
  final double floorMortarThicknessMm;

  /// `المدخلات Inputs`!C73, mm.
  final double sandFillThicknessMm;

  /// The sheet's parapet is one metre high on the perimeter. `الكميات BOQ`!D54.
  final double parapetHeightM;

  /// The beam soffits the sheet adds to the plaster area,
  /// `SUMPRODUCT(bm_act*2*(bm_tb-t_slab)/1000*bm_L)*n_floors`, m2.
  final double beamSoffitAreaM2;

  /// `جداول Tables`!C88, per cent.
  final double brickWastePercent;

  /// The sheet's own geometry, rows 52 to 68.
  ///
  /// Checks against his file: perimeter 54, external area 561.6, parapet 54,
  /// external volume 153.9, internal area 631.8, internal volume 75.816,
  /// plaster area 3,827, plaster 80.4 wet, floor mortar 28.35, sand fill 54.
  WallQuantities compute() {
    if (perimeterM <= 0 || wallHeightM <= 0 || floors <= 0) {
      throw ArgumentError('perimeter, wall height and floors must be positive');
    }
    final waste = 1 + brickWastePercent / 100;
    final externalArea =
        perimeterM * wallHeightM * floors * (1 - openingsPercent / 100);
    final parapetArea = perimeterM * parapetHeightM;
    final externalVolume =
        (externalArea + parapetArea) * externalThicknessMm / 1000;
    // The sheet halves the openings for the internal walls: wl_open/200.
    final internalArea =
        internalWallLengthPerM2 *
        planAreaM2 *
        floors *
        wallHeightM *
        (1 - openingsPercent / 200);
    final internalVolume = internalArea * internalThicknessMm / 1000;
    final tileArea = planAreaM2 * floors;
    final plasterArea =
        (externalArea + parapetArea) * 2 +
        internalArea * 2 +
        tileArea +
        beamSoffitAreaM2;
    return WallQuantities(
      perimeterM: perimeterM,
      externalAreaM2: externalArea,
      parapetAreaM2: parapetArea,
      externalVolumeM3: externalVolume,
      internalAreaM2: internalArea,
      internalVolumeM3: internalVolume,
      tileAreaM2: tileArea,
      floorMortarM3: tileArea * floorMortarThicknessMm / 1000 * waste,
      sandFillM3: tileArea * sandFillThicknessMm / 1000,
      plasterAreaM2: plasterArea,
      plasterVolumeM3: plasterArea * plasterThicknessMm / 1000 * waste,
    );
  }
}

/// Mortar inside the brickwork: the wall volume less the bricks' own solid
/// volume, with the sheet's brick waste on top. `الكميات BOQ`!D63.
double mortarVolumeM3({
  required double externalWallVolumeM3,
  required double internalWallVolumeM3,
  required BrickType externalBrick,
  required BrickType internalBrick,
  double brickWastePercent = MaterialTakeoffInputs.brickWastePercentFromSheet,
}) {
  final extSolid =
      externalBrick.lengthMm *
      externalBrick.widthMm *
      externalBrick.heightMm /
      externalBrick.moduleMm3;
  final intSolid =
      internalBrick.lengthMm *
      internalBrick.widthMm *
      internalBrick.heightMm /
      internalBrick.moduleMm3;
  return (externalWallVolumeM3 * (1 - extSolid) +
          internalWallVolumeM3 * (1 - intSolid)) *
      (1 + brickWastePercent / 100);
}
