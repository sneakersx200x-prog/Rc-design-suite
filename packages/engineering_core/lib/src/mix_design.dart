/// Concrete mix design by absolute volume, ported from the workbook's
/// `الخلطة Mix` sheet (row 28) and its input block `المدخلات Inputs` C108:C121.
///
/// Every table below was read from `b501t1d4c_gk-fix.xlsx` on 2026-12-25:
/// `جداول Tables` B161:C168 (w/c against mean strength), B172:D175 (water
/// against slump and maximum aggregate), C104 (cement bulk density) and C105
/// (cement bag). Nothing here is a recalled constant.
library;

/// The slump classes the workbook's water table carries, in its own order.
/// Source: `جداول Tables`!B172:B175.
enum SlumpClass {
  /// `25-50` mm, water 185 kg/m3 at 20 mm aggregate, 165 at 40 mm.
  s25to50('25-50', 185, 165),

  /// `50-100` mm, water 195 kg/m3 at 20 mm, 175 at 40 mm. His file's value.
  s50to100('50-100', 195, 175),

  /// `100-150` mm, water 205 kg/m3 at 20 mm, 185 at 40 mm.
  s100to150('100-150', 205, 185),

  /// `150-200` mm, water 215 kg/m3 at 20 mm, 195 at 40 mm.
  s150to200('150-200', 215, 195);

  const SlumpClass(this.label, this.water20Kg, this.water40Kg);

  final String label;
  final double water20Kg;
  final double water40Kg;

  /// The water the table gives for this slump and maximum aggregate size.
  ///
  /// `الخلطة Mix`!E28: `IF(mx_agg=40, INDEX(mx_wat40, MATCH(mx_slump, sl_names, 0)),
  /// INDEX(mx_wat20, MATCH(mx_slump, sl_names, 0)))`. The table only carries
  /// 20 mm and 40 mm, so any other size is refused rather than interpolated.
  double? waterFor(double maxAggregateMm) {
    if (maxAggregateMm == 20) return water20Kg;
    if (maxAggregateMm == 40) return water40Kg;
    return null;
  }

  static SlumpClass? fromLabel(String label) {
    for (final s in SlumpClass.values) {
      if (s.label == label) return s;
    }
    return null;
  }
}

/// The mix inputs, one for one with the workbook's input cells.
///
/// The field names carry the cell each value is read from, so a number on
/// screen can always be traced back to his sheet.
class MixInputs {
  const MixInputs({
    required this.fcuMpa,
    required this.slump,
    required this.maxAggregateMm,
    required this.stdDeviationMpa,
    required this.sandPercent,
    required this.minCementKgM3,
    required this.sgCement,
    required this.sgSand,
    required this.sgGravel,
    required this.sandBulkKgM3,
    required this.gravelBulkKgM3,
    required this.airPercent,
    required this.k,
    required this.maxWaterCement,
    required this.admixturePercent,
  });

  /// Characteristic cube strength, MPa. `المدخلات Inputs`!C27.
  final double fcuMpa;

  /// `المدخلات Inputs`!C108.
  final SlumpClass slump;

  /// `المدخلات Inputs`!C109. The water table carries 20 and 40 only.
  final double maxAggregateMm;

  /// `المدخلات Inputs`!C110, the standard deviation `s`.
  final double stdDeviationMpa;

  /// `المدخلات Inputs`!C111, sand as a percentage of total aggregate.
  final double sandPercent;

  /// `المدخلات Inputs`!C112.
  final double minCementKgM3;

  /// `المدخلات Inputs`!C113.
  final double sgCement;

  /// `المدخلات Inputs`!C114.
  final double sgSand;

  /// `المدخلات Inputs`!C115.
  final double sgGravel;

  /// `المدخلات Inputs`!C116.
  final double sandBulkKgM3;

  /// `المدخلات Inputs`!C117.
  final double gravelBulkKgM3;

  /// `المدخلات Inputs`!C118, entrapped air as a percentage.
  final double airPercent;

  /// `المدخلات Inputs`!C119: `fcm = fcu + k*s`.
  final double k;

  /// `المدخلات Inputs`!C120, the durability ceiling on w/c.
  final double maxWaterCement;

  /// `المدخلات Inputs`!C121, admixture as a percentage of cement mass.
  final double admixturePercent;

  /// The values his file holds today, cell for cell.
  ///
  /// This is his sheet's input block, not a recommended mix: a new project has
  /// to enter its own, and the screen says so. Kept here so the golden test
  /// and the "same as the sheet" default quote one set of numbers.
  ///
  /// Sources: `المدخلات Inputs` C27 = 30, C108 = 50-100, C109 = 20,
  /// C110 = 4.0, C111 = 38.0, C112 = 300, C113 = 3.15, C114 = 2.65,
  /// C115 = 2.65, C116 = 1600, C117 = 1500, C118 = 1.5, C119 = 1.64,
  /// C120 = 0.55, C121 = 0.0.
  static const MixInputs fromWorkbookB501t1d4c = MixInputs(
    fcuMpa: 30,
    slump: SlumpClass.s50to100,
    maxAggregateMm: 20,
    stdDeviationMpa: 4.0,
    sandPercent: 38.0,
    minCementKgM3: 300,
    sgCement: 3.15,
    sgSand: 2.65,
    sgGravel: 2.65,
    sandBulkKgM3: 1600,
    gravelBulkKgM3: 1500,
    airPercent: 1.5,
    k: 1.64,
    maxWaterCement: 0.55,
    admixturePercent: 0.0,
  );
}

/// One computed mix: what a cubic metre of this concrete contains.
class MixDesign {
  const MixDesign({
    required this.inputs,
    required this.meanStrengthMpa,
    required this.waterCementRatioFromStrength,
    required this.waterCementRatio,
    required this.waterKgM3,
    required this.cementKgM3,
    required this.admixtureKgM3,
    required this.aggregateVolumeFraction,
    required this.sandKgM3,
    required this.gravelKgM3,
    required this.densityKgM3,
    required this.bagsPerM3,
    required this.sandM3PerM3,
    required this.gravelM3PerM3,
    required this.notes,
  });

  final MixInputs inputs;

  /// `الخلطة Mix`!B28: `fcu + k*s`.
  final double meanStrengthMpa;

  /// `الخلطة Mix`!C28, interpolated from `جداول Tables` B161:C168.
  final double waterCementRatioFromStrength;

  /// `الخلطة Mix`!D28: `MIN(C28, mx_wcmax)`.
  final double waterCementRatio;

  /// `الخلطة Mix`!E28.
  final double waterKgM3;

  /// `الخلطة Mix`!G28: `MAX(E28/D28, mx_cmin)`.
  final double cementKgM3;

  /// `الخلطة Mix`!I28: `G28*mx_adm/100`.
  final double admixtureKgM3;

  /// `الخلطة Mix`!J28: the absolute volume left for aggregate.
  final double aggregateVolumeFraction;

  /// `الخلطة Mix`!K28.
  final double sandKgM3;

  /// `الخلطة Mix`!L28.
  final double gravelKgM3;

  /// `الخلطة Mix`!M28, the wet density.
  final double densityKgM3;

  /// `الخلطة Mix`!N28: `G28/cem_bag`.
  final double bagsPerM3;

  /// `الخلطة Mix`!O28: `K28/mx_bds`.
  final double sandM3PerM3;

  /// `الخلطة Mix`!P28: `L28/mx_bdg`.
  final double gravelM3PerM3;

  /// What the sheet's own note cell `Q28` would flag, in words, or empty.
  final List<String> notes;

  /// Cement bag mass, kg. `جداول Tables`!C105.
  static const double bagKg = 50;

  /// w/c against mean strength, `جداول Tables` B161:C168, ascending.
  static const List<(double, double)> waterCementTable = [
    (20, 0.68),
    (25, 0.60),
    (30, 0.53),
    (35, 0.48),
    (40, 0.44),
    (45, 0.40),
    (50, 0.37),
    (60, 0.32),
  ];

  /// Linear interpolation over [waterCementTable], clamped at both ends, which
  /// is what `INDEX(wc_v, MATCH(B28, wc_f, 1))` plus the sheet's own two
  /// branches do.
  static double waterCementFor(double meanStrengthMpa) {
    final t = waterCementTable;
    if (meanStrengthMpa <= t.first.$1) return t.first.$2;
    if (meanStrengthMpa >= t.last.$1) return t.last.$2;
    for (var i = 1; i < t.length; i++) {
      if (meanStrengthMpa <= t[i].$1) {
        final f0 = t[i - 1].$1, v0 = t[i - 1].$2;
        final f1 = t[i].$1, v1 = t[i].$2;
        return v0 + (meanStrengthMpa - f0) / (f1 - f0) * (v1 - v0);
      }
    }
    return t.last.$2;
  }

  /// Throws [ArgumentError] when an input is outside what the workbook's own
  /// tables cover, instead of silently extrapolating.
  static MixDesign compute(MixInputs inputs) {
    final water = inputs.slump.waterFor(inputs.maxAggregateMm);
    if (water == null) {
      throw ArgumentError(
        'the workbook water table carries 20 mm and 40 mm aggregate only, '
        'not ${inputs.maxAggregateMm} mm',
      );
    }
    if (inputs.sandPercent <= 0 || inputs.sandPercent >= 100) {
      throw ArgumentError('sand percentage must be between 0 and 100');
    }
    if (inputs.maxWaterCement <= 0) {
      throw ArgumentError('max w/c must be positive');
    }

    final fcm = inputs.fcuMpa + inputs.k * inputs.stdDeviationMpa;
    final wc0 = waterCementFor(fcm);
    final wc = wc0 < inputs.maxWaterCement ? wc0 : inputs.maxWaterCement;
    final cementByWc = water / wc;
    final cement = cementByWc > inputs.minCementKgM3
        ? cementByWc
        : inputs.minCementKgM3;
    final wcUsed = water / cement;
    final admix = cement * inputs.admixturePercent / 100;
    final volAgg =
        1 -
        cement / (inputs.sgCement * 1000) -
        water / 1000 -
        inputs.airPercent / 100 -
        admix / 1100;
    if (volAgg <= 0) {
      throw ArgumentError(
        'the absolute volumes already exceed 1 m3 at these inputs: '
        'aggregate volume ${volAgg.toStringAsFixed(4)} m3',
      );
    }
    final sandKg = volAgg * (inputs.sandPercent / 100) * inputs.sgSand * 1000;
    final gravelKg =
        volAgg * (1 - inputs.sandPercent / 100) * inputs.sgGravel * 1000;
    final density = cement + water + sandKg + gravelKg + admix;

    final notes = <String>[
      if (wc0 > inputs.maxWaterCement) 'w/c held to the durability ceiling',
      if (cementByWc < inputs.minCementKgM3) 'cement held to the minimum',
      if (cement > 450) 'cement above 450 kg/m3',
      if (volAgg < 0.55) 'aggregate volume small',
      if (volAgg > 0.8) 'aggregate volume large',
    ];

    return MixDesign(
      inputs: inputs,
      meanStrengthMpa: fcm,
      waterCementRatioFromStrength: wc0,
      waterCementRatio: wc,
      waterKgM3: water,
      cementKgM3: cement,
      admixtureKgM3: admix,
      aggregateVolumeFraction: volAgg,
      sandKgM3: sandKg,
      gravelKgM3: gravelKg,
      densityKgM3: density,
      bagsPerM3: cement / bagKg,
      sandM3PerM3: sandKg / inputs.sandBulkKgM3,
      gravelM3PerM3: gravelKg / inputs.gravelBulkKgM3,
      notes: notes,
    );
  }
}
