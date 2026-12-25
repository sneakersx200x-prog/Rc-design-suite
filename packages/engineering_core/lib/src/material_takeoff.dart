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
      jointMm: 10);

  /// Row 147.
  static const BrickType solidCement20x10x6 = BrickType(
      name: 'Solid cement 20x10x6 | طوب أسمنتي مصمت 20x10x6',
      densityKnM3: 20,
      lengthMm: 200,
      widthMm: 100,
      heightMm: 60,
      jointMm: 10);

  /// Row 148.
  static const BrickType hollow40x20x20 = BrickType(
      name: 'Hollow 40x20x20 | طوب أسمنتي مفرغ 40x20x20',
      densityKnM3: 13,
      lengthMm: 400,
      widthMm: 200,
      heightMm: 200,
      jointMm: 10);

  /// Row 149.
  static const BrickType hollow40x10x20 = BrickType(
      name: 'Hollow 40x10x20 | طوب أسمنتي مفرغ 40x10x20',
      densityKnM3: 13,
      lengthMm: 400,
      widthMm: 100,
      heightMm: 200,
      jointMm: 10);

  /// Row 150.
  static const BrickType aac60x20x25 = BrickType(
      name: 'AAC 60x20x25 | طوب خفيف AAC 60x20x25',
      densityKnM3: 7,
      lengthMm: 600,
      widthMm: 250,
      heightMm: 200,
      jointMm: 3);

  /// Row 151. His file's internal wall brick.
  static const BrickType hollowRed25x12x12 = BrickType(
      name: 'Hollow red 25x12x12 | طوب أحمر مفرغ 25x12x12',
      densityKnM3: 12,
      lengthMm: 250,
      widthMm: 120,
      heightMm: 120,
      jointMm: 10);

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
    final cementMasonry =
        i.mortarVolumeM3 * i.masonryMortar.cementKgM3 / 1000;
    final cementPlaster =
        i.plasterVolumeM3 * i.plasterMortar.cementKgM3 / 1000;
    final cementFloor =
        i.floorMortarVolumeM3 * i.masonryMortar.cementKgM3 / 1000;
    final cementTotal =
        cementConcrete + cementMasonry + cementPlaster + cementFloor;

    final sandConcrete = i.concreteVolumeM3 * mix.sandM3PerM3;
    final sandMortars = i.mortarVolumeM3 * i.masonryMortar.sandM3PerM3 +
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
