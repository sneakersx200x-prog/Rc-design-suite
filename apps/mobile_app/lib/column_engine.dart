// Column design, reproducing the Columns sheet of build311.
//
// The chain is the workbook's, step for step: a factored reaction per column
// location, sized on an equivalent axial load, steel taken from the minimum
// reinforcement, then checked on a bilinear interaction with a biaxial beta.
// Every number here has a basis, and the screen is required to show it. The
// sheet itself says the module is not code-verified; this file does not change
// that, it only makes the same chain run outside Excel.
//
// A sentence this file hands to a screen is written in English here and in
// Arabic in lib/l10n.dart under the same characters - a constant in this file,
// its translation keyed by that constant's exact text. Not the Arabic in the
// engine: an engine that carries the Arabic itself is one the English UI
// cannot read, and the guard in test/engine_language_guard_test.dart counts
// those. kSeismicCaseRefusal below is the pattern; copy it rather than write
// the next refusal another way.

import 'dart:math' as math;

import 'beam_loads.dart';
import 'slab_load_distribution.dart';
import 'continuous_beam.dart';
import 'building_model.dart';
import 'frame3_for_model.dart';
import 'line_frame.dart';
import 'stirrup_detail.dart';

enum ColumnType {
  none(0, '-'),
  interior(1, 'داخلي | interior'),
  edge(2, 'طرفي | edge'),
  corner(3, 'ركني | corner');

  const ColumnType(this.code, this.label);
  final int code;
  final String label;

  static ColumnType of(int code) => switch (code) {
    1 => ColumnType.interior,
    2 => ColumnType.edge,
    3 => ColumnType.corner,
    _ => ColumnType.none,
  };
}

/// Inputs and constants, all read from the workbook. Defaults are the current
/// state of build311, so the app opens on the same numbers as the sheet.
/// cl 6-31-a/b, printed p.6-42: the sway measure of a braced building,
/// alpha = H_o sqrt(N / sum(E_c I_g)), where H_o is the height above the
/// foundations, N the total service load on the vertical elements at that
/// level, and the sum is over the concrete walls that take part in the bracing
/// in the direction considered.
///
/// It is a measure, not the verdict: the four conditions of cl 6-4-2 and the
/// concrete walls come first, and alpha is read beside them.
class AlphaSway {
  const AlphaSway({
    required this.value,
    required this.limit,
    required this.note,
  });
  final double value;
  final double limit;
  final String? note;

  bool get within => value <= limit;
}

AlphaSway alphaSway({
  required double hoMm,
  required double totalLoadKn,
  required double sumEcIgNmm2,
  required int storeys,
}) {
  if (hoMm <= 0 || totalLoadKn <= 0 || sumEcIgNmm2 <= 0) {
    return const AlphaSway(
      value: 0,
      limit: 0,
      note:
          'not computed: the height, the load or the wall stiffness is '
          'missing',
    );
  }
  final value = hoMm * math.sqrt(totalLoadKn * 1000 / sumEcIgNmm2);
  // 6-31-a carries the printed note "for a building of fewer than four
  // storeys"; 6-31-b carries no such note, so "four or more" is read by
  // exclusion. It is said here rather than hidden.
  final limit = storeys < 4 ? 0.6 : 0.2 + 0.1 * storeys;
  final note = limit > 1
      ? 'the 6-31-b limit is ${limit.toStringAsFixed(2)}, over 1, so the '
            'condition cannot bind at this storey count'
      : null;
  return AlphaSway(value: value, limit: limit, note: note);
}

/// cl 6-4-2, printed p.6-41: a building is braced when it has concrete walls,
/// continuous through the height, tied to the foundations, carrying every
/// horizontal force, and four further conditions hold. Anything short of that
/// is unknown, and unknown is not a licence to use the braced limits.
enum BraceState { braced, unbraced, unknown }

/// One line of the cl 6-4-2 checklist: the clause reference, the clause's own
/// wording, and whether the user confirmed it. Nothing here is inferred by the
/// code - a condition the code cannot check is the user's to confirm.
class BraceCondition {
  const BraceCondition({
    required this.code,
    required this.clause,
    required this.confirmed,
  });
  final String code;
  final String clause;
  final bool confirmed;
}

/// The sentence a seismic project with no seismic case is refused with.
///
/// The key the screen translates. It lives here as a constant so the engine and
/// the dictionary cannot drift: `lib/l10n.dart` carries this exact string as
/// its key, and a test fails if the two stop matching.
const String kSeismicCaseRefusal =
    'The project is seismic and the seismic case has not been computed for the '
    'frame, so the column is not designed on gravity alone: the seismic moment '
    'is what a column in a swaying building is designed for.';

class ColumnsConfig {
  const ColumnsConfig({
    // No defaults. As ∝ 1/fy and the section's capacity with sqrt(fcu), so a
    // column designed on the engine's own 30/400 is a column for another
    // building - and the screen used to fall back to exactly that when the
    // project had no grade.
    this.fcu,
    this.fy,
    this.coverMm = 25,
    this.barDiaMm = 16,
    this.stirrupDiaMm = 8,
    this.nFloors = 5,
    this.floorsPerGroup = 3,
    this.hGroundM = 3.5,
    this.hTypicalM = 3.0,
    this.beamMaxDepthMm = 700,
    this.sheetMoments = false,
    this.brace = BraceState.unknown,
    this.braceWallsConcrete = false,
    this.braceSymmetric = false,
    this.braceNoLargeOpenings = false,
    this.braceNoSuddenStiffness = false,
    this.braceUniformLoads = false,
    this.braced = false,
    this.lambdaBraced = 15,
    this.lambdaUnbraced = 10,

    /// ECP 201 cl 8-7-1 stiffness for the frame this design is made on, as a
    /// fraction of the gross section. The clause's values unless the project
    /// declares its own: whether a wall is cracked, and what a building's
    /// elements have already been through, are facts about the building.
    this.columnStiffnessFactor = kColumnStiffnessFactor,
    this.beamStiffnessFactor = kBeamStiffnessFactor,
    this.wallStiffnessFactor = kWallStiffnessFactorUncracked,
    this.muMin = 0.008,
    this.muActive = 0.006,
    this.muMax = 0.04,
    this.minDimMm = 250,
    this.maxDimMm = 1000,
    this.k1 = 0.35,
    this.k2 = 0.67,
    this.rhoTrial = 0.012,
    this.areaRatio = 1.0,
    this.deadFactor = 1.4,
    this.concreteDensity = 25,
    this.effectiveLengthFactor = 1.2,
    this.stirrupFactor = 15,
    this.stirrupMaxMm = 200,
    this.stirrupEndMm = 100,
    // The ordinary floor on the critical region. A column stated as seismic
    // takes the clause's own 500 mm instead - cl 6-8-1-3, p.6-80 - so this
    // number is the sheet's 450 for a column the clause does not govern.
    this.confineMinMm = 450,
    // cl 6-8-2-2-3 needs to know whether the column is in a seismic frame, and
    // null is nobody having said - which is not the same as false.
    this.seismic,
    this.seismicCaseComputed,
    this.minBars = 4,
    this.momentInterior = 1.10,
    this.momentEdge = 1.25,
    this.momentCorner = 1.40,
    this.firstStoreyFactor = 0.90,
    this.floorFactor = 1.00,
    // The app's own two hours for a config built with no project behind it.
    // columnsConfigFromAppState passes the project's period, or null.
    this.fireHours = 2,
  });

  /// The two grades, from the project. Null when the project has not entered
  /// them, and then no column is designed.
  final double? fcu;
  final double? fy;

  /// What this config is missing, named one at a time.
  List<String> get missing => [
    if (fcu == null) 'the concrete grade f_cu',
    if (fy == null) 'the steel grade f_y',
  ];

  /// The sentence a seismic project with no seismic case is refused with, or
  /// null when the question does not arise.
  ///
  /// It is not in [missing] on purpose: the workbook sheet carries a seismic
  /// flag for its tie spacing and has no frame behind it at all, so demanding a
  /// case there would refuse a sheet for a building that was never analysed.
  /// The rule belongs to the design that takes a frame, and [modelColumnDesign]
  /// applies it there.
  String? get seismicCaseRefusal {
    if (seismic != true || seismicCaseComputed == true) return null;
    // English in the engine, Arabic in the dictionary: a sentence an engine
    // hands to a screen has to exist in the screen's language, and an engine
    // that carries the Arabic itself is one the English UI cannot read.
    return kSeismicCaseRefusal;
  }

  final double coverMm;
  final double barDiaMm;
  final double stirrupDiaMm;
  final int nFloors;
  final int floorsPerGroup;
  final double hGroundM;
  final double hTypicalM;
  final double beamMaxDepthMm;

  /// cl 6-4-2: whether the building is braced. Three states, not two: a
  /// building whose concrete walls and four conditions have not been confirmed
  /// is not "unbraced", it is unknown - and unknown takes the tighter limit,
  /// because the tighter limit is the safe direction and the other one is not.
  final BraceState brace;

  /// Reproduce the sheet's own arithmetic, which halves the joint moment for
  /// every group but the last. Off by default: the frame already distributed
  /// the moment to the joint, and halving it again is a second distribution
  /// no clause asks for. On only for the parity tests, whose job is to show
  /// that the sheet is still reproducible - not that its halving is right.
  final bool sheetMoments;

  /// The five things cl 6-4-2 asks for before a building counts as braced: the
  /// concrete walls that carry every horizontal force, continuous through the
  /// height and tied to the foundations, and the four conditions - a roughly
  /// symmetric layout, no large openings that disturb the shear deformation, no
  /// sudden change of stiffness up the height, and loads even over the full
  /// height. Each is the user's confirmation, one at a time, and each carries
  /// the clause's own words on the screen so nobody ticks a label they do not
  /// understand.
  final bool braceWallsConcrete;
  final bool braceSymmetric;
  final bool braceNoLargeOpenings;
  final bool braceNoSuddenStiffness;
  final bool braceUniformLoads;

  bool get braceAllConfirmed =>
      braceWallsConcrete &&
      braceSymmetric &&
      braceNoLargeOpenings &&
      braceNoSuddenStiffness &&
      braceUniformLoads;

  /// cl 6-4-2 as the user sees it: one row per condition, the clause's own
  /// wording in the row, and the confirmation the user gave. The wording is
  /// taken from the clause text and not renamed - a label like "symmetric"
  /// gets ticked by someone who does not know what it means.
  List<BraceCondition> get braceChecklist => [
    BraceCondition(
      code: '6-4-2 · و',
      clause:
          'حوائط خرسانية مستمرة بكامل ارتفاع المبنى ومتصلة بالأساسات وتنقل كل '
          'القوى الأفقية',
      confirmed: braceWallsConcrete,
    ),
    BraceCondition(
      code: '6-4-2 · ١',
      clause: 'توزيع متماثل تقريبا في المسقط',
      confirmed: braceSymmetric,
    ),
    BraceCondition(
      code: '6-4-2 · ٢',
      clause: 'لا فتحات كبيرة تؤثر على تشكلات القص',
      confirmed: braceNoLargeOpenings,
    ),
    BraceCondition(
      code: '6-4-2 · ٣',
      clause: 'لا تغير فجائي في الجساءة على الارتفاع',
      confirmed: braceNoSuddenStiffness,
    ),
    BraceCondition(
      code: '6-4-2 · ٤',
      clause: 'انتظام الأحمال على كامل الارتفاع',
      confirmed: braceUniformLoads,
    ),
  ];

  /// The conditions the user has not confirmed yet, in clause order.
  List<BraceCondition> get braceUnconfirmed =>
      braceChecklist.where((c) => !c.confirmed).toList();

  /// The state the limits are taken from: what the caller declared, or braced
  /// only when every condition is confirmed. Anything else stays unknown.
  BraceState get braceResolved => brace != BraceState.unknown
      ? brace
      : (braceAllConfirmed ? BraceState.braced : BraceState.unknown);

  /// The old two-state flag, kept so the wall screen and the tests that set it
  /// keep working. [brace] decides; this only fills it when the caller sets it.
  final bool braced;
  final double lambdaBraced;
  final double lambdaUnbraced;
  final double columnStiffnessFactor;
  final double beamStiffnessFactor;
  final double wallStiffnessFactor;
  final double muMin;
  final double muActive;
  final double muMax;
  final double minDimMm;
  final double maxDimMm;
  final double k1;
  final double k2;
  final double rhoTrial;
  final double areaRatio;
  final double deadFactor;
  final double concreteDensity;
  final double effectiveLengthFactor;
  final double stirrupFactor;
  final double stirrupMaxMm;
  final double stirrupEndMm;
  final double confineMinMm;

  /// Whether the column is part of a seismic frame, from the project's own
  /// answer. Null is nobody having said: the ordinary stirrup rules apply and
  /// the card says the seismic spacing was not applied.
  final bool? seismic;

  /// Whether a seismic case has actually been computed for this building's
  /// frame. Three states, like [seismic]: null is "nobody said", and a seismic
  /// project with null here is refused rather than designed on gravity - a
  /// case that was never run and a case that was run and gave zero are not the
  /// same fact, and only one of them is a design.
  final bool? seismicCaseComputed;
  final int minBars;
  final double momentInterior;
  final double momentEdge;
  final double momentCorner;
  final double firstStoreyFactor;
  final double floorFactor;
  final double? fireHours;

  /// Loads!C5 and Loads!C6: 0.67 fcu / 1.5 and fy / 1.15.
  double get fcd => 0.67 * fcu! / 1.5;
  double get fyd => fy! / 1.15;

  /// Loads!C14, the balanced depth ratio the sheet uses for its bilinear point.
  ///
  /// Derived rather than frozen: with epsilon_cu = 0.003 and Es = 200000, the
  /// balanced ratio is 0.003*Es / (0.003*Es + fy/gamma_s). At fy 400 that is
  /// 0.6330275229357798, which is his C14 to the digits he prints; at 280 it is
  /// 0.7163 and at 500 it is 0.5673, so a column at another grade was being
  /// given the fy 400 point.
  double get balancedRatio => 0.003 * 200000 / (0.003 * 200000 + fy! / 1.15);

  /// Loads!C13, the block depth factor.
  double get blockFactor => 0.8;

  /// ECP 203, cl. 6-4-7-b, p.6-55: the ceiling on longitudinal steel is set by
  /// the column's position, not one number for the whole building. 4% interior,
  /// 5% edge, 6% corner of the concrete section; never more than 8% at a lap
  /// splice.
  ///
  /// [muMax] above stays as the interior value, because it is what the sheet
  /// carries and what every row read until now; this is what a row is actually
  /// held to.
  double muMaxFor(ColumnType t) => switch (t) {
    ColumnType.interior => muMax,
    ColumnType.edge => 0.05,
    ColumnType.corner => 0.06,
    ColumnType.none => muMax,
  };

  /// Tables!C49 / C50 by bracing state.
  /// Braced only when the caller says so: an unknown building is limited as
  /// unbraced.
  bool get isBraced =>
      braceResolved == BraceState.braced ||
      (braceResolved == BraceState.unknown && braced);

  /// The sentence a card shows when the bracing was not established.
  String? get braceNote => braceResolved == BraceState.unknown
      ? 'assumed unbraced: the four conditions of cl 6-4-2 and the concrete '
            'walls that carry every horizontal force were not confirmed, so the '
            'tighter slenderness limit is used. A braced building limited as '
            'unbraced is designed heavier, never lighter'
      : null;

  double get lambdaLimit => isBraced ? lambdaBraced : lambdaUnbraced;

  /// Groups actually built, NG on the sheet: MIN(8, ROUNDUP(floors / per group)).
  int get groupCount => math.min(8, (nFloors / floorsPerGroup).ceil());

  double get sizingDenominator => k1 * fcu! + rhoTrial * (k2 * fy! - k1 * fcu!);

  double momentFactor(ColumnType t) => switch (t) {
    ColumnType.interior => momentInterior,
    ColumnType.edge => momentEdge,
    ColumnType.corner => momentCorner,
    ColumnType.none => 0,
  };

  /// جدول 2-28, page 2-41, by fire rating in hours.
  ///
  /// Read on p.2-41 (PDF 69, footer «٤١-٢»): 30 min 20, 1 h 25, 1.5 h 35,
  /// 2 h 40, 3 h 45, 4 h 50. The half-hour is written 0.5 and not 0 — the old
  /// `0 => 20` landed on the right number while meaning nothing, so a 1.5 h
  /// column fell through to 50 and took the four-hour cover.
  double get fireCoverRequired => switch (fireHours) {
    null => 0,
    0.5 => 20,
    1 => 25,
    1.5 => 35,
    2 => 40,
    3 => 45,
    _ => 50,
  };

  /// The same config, with the three numbers that belong to the building taken
  /// from the building. A storey count, a ground-floor height and a typical
  /// height are not engine constants: a default of five storeys at 3.5 and 3.0
  /// designed a seven-storey model as five and nothing on any card said so.
  ColumnsConfig withBuilding({
    required int nFloors,
    required double hGroundM,
    required double hTypicalM,
  }) => ColumnsConfig(
    fcu: fcu,
    fy: fy,
    coverMm: coverMm,
    barDiaMm: barDiaMm,
    stirrupDiaMm: stirrupDiaMm,
    nFloors: nFloors,
    floorsPerGroup: floorsPerGroup,
    hGroundM: hGroundM,
    hTypicalM: hTypicalM,
    beamMaxDepthMm: beamMaxDepthMm,
    brace: brace,
    braceWallsConcrete: braceWallsConcrete,
    braceSymmetric: braceSymmetric,
    braceNoLargeOpenings: braceNoLargeOpenings,
    braceNoSuddenStiffness: braceNoSuddenStiffness,
    braceUniformLoads: braceUniformLoads,
    braced: braced,
    lambdaBraced: lambdaBraced,
    lambdaUnbraced: lambdaUnbraced,
    muMin: muMin,
    muActive: muActive,
    muMax: muMax,
    minDimMm: minDimMm,
    maxDimMm: maxDimMm,
    k1: k1,
    k2: k2,
    rhoTrial: rhoTrial,
    areaRatio: areaRatio,
    deadFactor: deadFactor,
    concreteDensity: concreteDensity,
    effectiveLengthFactor: effectiveLengthFactor,
    stirrupFactor: stirrupFactor,
    stirrupMaxMm: stirrupMaxMm,
    stirrupEndMm: stirrupEndMm,
    confineMinMm: confineMinMm,
    minBars: minBars,
    momentInterior: momentInterior,
    momentEdge: momentEdge,
    momentCorner: momentCorner,
    firstStoreyFactor: firstStoreyFactor,
    floorFactor: floorFactor,
    fireHours: fireHours,
  );
}

/// One column location: the reaction and moments the beam analysis gives it.
/// The reaction is O on the sheet, which the workbook reads from two hand-mapped
/// cells of the Calc sheet per location (docs/analysis/columns_load_map.csv).
class ColumnLocation {
  const ColumnLocation({
    required this.id,
    required this.type,
    required this.reactionKN,
    this.serviceReactionKN,
    this.mxByStoreyKNm = const [],
    this.myByStoreyKNm = const [],
    this.mxBaseKNm = 0,
    this.myBaseKNm = 0,
    this.sourceCells = '',
  });

  final int id;
  final ColumnType type;
  final double reactionKN;

  /// The same reaction with the loads before the factors, when the chain that
  /// produced it carries them. Null until it does, and then every consumer that
  /// needs a service axial - the footing's crack check, the pile cap's - refuses
  /// by name rather than dividing this one by a ratio. The ratio was the
  /// workbook's B9, a number for one site frozen to fifteen digits.
  final double? serviceReactionKN;

  /// The joint moment at each storey, bottom first, from the plane frame. The
  /// card prints these so a column group that covers several floors shows what
  /// each floor gives instead of one number repeated.
  final List<double> mxByStoreyKNm;
  final List<double> myByStoreyKNm;

  /// The moment the frame leaves at this column's own base, kN.m: what the
  /// footing under it is designed for. The joint moments above are what the
  /// column is designed for; the base is what the ground takes, and it is not
  /// the same number.
  final double mxBaseKNm;
  final double myBaseKNm;
  final String sourceCells;

  bool get active => type != ColumnType.none;
}

/// One storey group of one column location: one row of the sheet.
/// The seismic confinement spacing of cl 6-8-2-2-3, printed p.6-84 (PDF 277).
///
/// `s0` in the critical region is the least of:
///
///   - 8 x the smallest longitudinal bar, at f_y 420 N/mm2
///   - **6 x the smallest longitudinal bar, at f_y 500 N/mm2**
///   - 24 x the stirrup diameter
///   - half the least dimension of the section
///   - 150 mm
///
/// The two bar cases are the clause's own, and the clause prints nothing for a
/// steel between them; 500 and above takes 6, everything below takes 8, and the
/// band in between is not interpolated because the code does not say to. The
/// spacing elsewhere is 2 s0 capped at 200 mm, and the first stirrup sits at
/// s0/2 from the beam-column interface.
///
/// This is the rule the engine did not have: it is not the ordinary stirrup
/// spacing (15 x bar, 200 cap, 100 at the ends), and a column designed with the
/// ordinary one under a seismic heading is a drawing claiming a check nobody
/// made.
({double s0Mm, String governedBy}) seismicConfinementSpacing({
  required double smallestBarMm,
  required double stirrupDiaMm,
  required double leastSideMm,
  required double fy,
}) {
  final barFactor = fy >= 500 ? 6.0 : 8.0;
  final candidates = <(double, String)>[
    (barFactor * smallestBarMm, '${barFactor.toStringAsFixed(0)} d_b'),
    (24 * stirrupDiaMm, '24 d_s'),
    (leastSideMm / 2, 'نصف أصغر بعد'),
    (150.0, '150 مم'),
  ];
  var best = candidates.first;
  for (final c in candidates) {
    if (c.$1 < best.$1) best = c;
  }
  return (s0Mm: best.$1, governedBy: best.$2);
}

/// How far down the column the critical region reaches.
///
/// cl 6-8-2, printed p.6-80 (PDF 271), in words: «في الأعمدة: مسافة ... من وجه
/// اتصال العمود مع الكمرة عند كل من طرفي العمود ... حيث (t) تساوي القيمة الأكبر
/// من: سُدس الارتفاع الصافي للعمود، البُعد الأكبر لقطاع العمود، ٥٠٠ مم». So the
/// region at each end is the largest of a sixth of the column's clear height,
/// its largest section dimension, and 500 mm.
double confinementRegionMm({
  required double clearHeightMm,
  required double bMm,
  required double hMm,
}) {
  final largestSide = bMm > hMm ? bMm : hMm;
  var t = clearHeightMm / 6.0;
  if (largestSide > t) t = largestSide;
  if (500 > t) t = 500;
  return t;
}

/// The rest of the column's height: 2 s0, capped at 200 mm (cl 6-8-2-2-3).
double confinementSpacingElsewhere(double s0Mm) => math.min(2 * s0Mm, 200.0);

class ColumnGroupResult {
  ColumnGroupResult({
    required this.code,
    required this.type,
    required this.group,
    required this.active,
    required this.groupHeightM,
    required this.clearHeightM,
    required this.reactionKN,
    required this.psKN,
    required this.storeyLoadKN,
    required this.momentFactor,
    required this.mxKNm,
    required this.myKNm,
    this.mxSheetKNm = 0,
    this.mySheetKNm = 0,
    this.sheetHalved = false,
    this.mxByStoreyKNm = const [],
    this.myByStoreyKNm = const [],
    this.mxBaseKNm = 0,
    this.myBaseKNm = 0,
    required this.mdXKNm,
    required this.mdYKNm,
    required this.mEqXKNm,
    required this.mEqYKNm,
    required this.puKN,
    this.servicePuKN,
    required this.lambda,
    required this.requiredAreaMm2,
    required this.computedBMm,
    required this.computedHMm,
    required this.bMm,
    required this.hMm,
    required this.sizeFromRowAbove,
    required this.sizeIterated,
    required this.sizeCarriedByStep,
    required this.sizeSteps,
    required this.requiredBAtSizeMm,
    required this.requiredHAtSizeMm,
    required this.publishedCarriesDemand,
    required this.axialAsMm2,
    required this.asMinMm2,
    required this.asMinFloorMm2,
    required this.asMinStrengthMm2,
    required this.asProvidedMm2,
    required this.barCount,
    required this.barsPerFaceB,
    required this.barsPerFaceH,
    required this.steelPct,
    required this.steelMaxPct,
    required this.steelOverMax,
    required this.pCapKN,
    required this.axialUtil,
    required this.pdKN,
    required this.mCapXKNm,
    required this.mCapYKNm,
    required this.bendingUtil,
    this.scCapXKNm,
    this.scDeltaPct,
    required this.stirrupMidMm,
    required this.stirrupEndMm,
    required this.confineLengthMm,
    required this.stirrupCount,
    required this.stirrupLengthM,
    required this.mainSteelKg,
    required this.stirrupSteelKg,
    required this.steelKg,
    required this.concreteM3,
    required this.barDiaMm,
    required this.stirrupDiaMm,
    required this.tie,
  });

  final String code;
  final ColumnType type;
  final int group;
  final bool active;
  final double groupHeightM;
  final double clearHeightM;
  final double reactionKN;

  /// The axial this group carries before the factors.
  ///
  /// Same storeys, same factors on the floors' share, and the column's own
  /// weight at 1.0 - a dead load is not factored at service. Zero means it was
  /// not computed, and a crack check must say so rather than design on it.
  /// The service axial, or null when the chain that produced the group did not
  /// carry one. A caller that needs it refuses by name instead of dividing the
  /// factored load by a ratio.
  final double? psKN;
  final double storeyLoadKN;
  final double momentFactor;
  final double mxKNm;
  final double myKNm;

  /// The moment the design actually used. Equal to [mxKNm] unless the sheet's
  /// halving was switched on for a parity run, which is the fact a test can
  /// hold on to: if someone puts the halving back into the design path, this
  /// stops equalling the frame's moment and the test says so.
  double get designMxKNm => mxKNm * (sheetHalved ? 0.5 : 1.0);
  double get designMyKNm => myKNm * (sheetHalved ? 0.5 : 1.0);

  /// Whether the sheet's halving was in force for this row. False for a design
  /// run, true for a parity run.
  final bool sheetHalved;

  /// The same moment halved the way the sheet halves it, for every group but
  /// the last. The design does not use it - the frame already distributed the
  /// moment to the joint, and halving again is a second distribution the code
  /// does not ask for - but the sheet's number is printed beside the design's
  /// so a reader comparing the two can see where they part and by how much.
  final double mxSheetKNm;
  final double mySheetKNm;

  /// The joint moment at each storey, bottom first, from the plane frame, so a
  /// group covering several floors shows what each floor gives.
  final List<double> mxByStoreyKNm;
  final List<double> myByStoreyKNm;

  /// The moment the frame leaves at this column's base, kN.m: the number the
  /// footing under it is designed for. Not the joint moment above it.
  final double mxBaseKNm;
  final double myBaseKNm;

  /// The design moments the steel and the capacity checks are made against.
  final double mdXKNm;
  final double mdYKNm;

  /// The equivalent single-axis moments the bending check compares with the two
  /// capacities, after the biaxial beta. The strain-compatibility cross-check
  /// uses the same two.
  final double mEqXKNm;
  final double mEqYKNm;
  final double puKN;

  /// The same group's axial with the loads before the factors, from the chain
  /// that produced [puKN]. Null until the chain carries a service reaction, and
  /// then the footing's service quantity comes from the project's ratio and
  /// says so.
  final double? servicePuKN;
  final double lambda;
  final double requiredAreaMm2;
  final double computedBMm;
  final double computedHMm;
  final double bMm;
  final double hMm;
  final bool sizeFromRowAbove;

  /// The damped loop moved away from the size the first pass asked for, so the
  /// published size is a settled one rather than a first guess.
  final bool sizeIterated;

  /// The loop came to rest one grid step under its own demand and took that
  /// step. The published size is the size its demand asks for at that size.
  final bool sizeCarriedByStep;

  /// How many damped steps the loop took.
  final int sizeSteps;

  /// The size the demand asks for at the published size: f(b, h) evaluated at
  /// the published b and h. The published size carries its demand when this is
  /// no larger than the published size.
  final double requiredBAtSizeMm;
  final double requiredHAtSizeMm;

  /// The live check, not a label: the published size against its own demand.
  /// True when the size the demand asks for at the published size fits inside
  /// the published size, and the magnified axial at that size fits inside the
  /// capacity at that size. It can fail: a section one grid step smaller than
  /// its demand needs fails it, and so does any section he types that does not
  /// carry its load.
  final bool publishedCarriesDemand;
  final double axialAsMm2;
  final double asMinMm2;

  /// The two limbs the minimum is the greater of, kept apart so a row can show
  /// which one governed instead of printing a single number nobody can trace.
  ///
  /// [asMinFloorMm2] is the flat floor of cl 6-4-7-a: mu_active (0.60 %) of the
  /// actual section. [asMinStrengthMm2] is the same clause's other limb - the
  /// steel the design axial needs at mu (0.80 %, or 0.25 + 0.052 lambda when the
  /// column is slender).
  final double asMinFloorMm2, asMinStrengthMm2;
  final double asProvidedMm2;
  final int barCount;
  final int barsPerFaceB;
  final int barsPerFaceH;
  final double steelPct;

  /// The ceiling this row's own position sets, from ECP 203 cl. 6-4-7-b.
  final double steelMaxPct;

  /// The ring is over that ceiling: a section that cannot be built, whatever
  /// its capacity says.
  final bool steelOverMax;

  final double pCapKN;

  /// The magnified axial the utilisation divides: Pu raised for slenderness and
  /// for the eccentricity the joint moments give it. The ratio on the sheet is
  /// this over the capacity, and the sheet prints this so the ratio divides.
  final double pdKN;
  final double axialUtil;
  final double mCapXKNm;
  final double mCapYKNm;
  final double bendingUtil;

  /// The workbook's own strain-compatibility capacity for this row, when the
  /// workbook has one, and null when it does not.
  ///
  /// This is not the cross-check the card shows: that one is computed live by
  /// `strainCompatCheck` for every row, and it is the one to trust. What is
  /// here is a transcription of the sheet's numbers for the eight sites the
  /// sheet itself carries, kept for parity. It used to fall back to a zero for
  /// every other site, which reads in a table as "checked, and zero" - the same
  /// defect as a zero standing in for a moment nobody entered. A site the sheet
  /// does not carry now says so by being absent.
  final double? scCapXKNm;
  final double? scDeltaPct;
  final double stirrupMidMm;
  final double stirrupEndMm;
  final double confineLengthMm;
  final int stirrupCount;
  final double stirrupLengthM;
  final double mainSteelKg;
  final double stirrupSteelKg;
  final double steelKg;
  final double concreteM3;
  final double barDiaMm;
  final double stirrupDiaMm;

  /// The tie as a detail: shape, net dimensions, cover, hook, cut length and
  /// the zones its count comes from. The quantities above are read off it, so
  /// the drawing and the schedule show the numbers the design used.
  final StirrupDetail tie;

  double get minDimMm => math.min(bMm, hMm);
  bool get axialSteelGoverns => axialAsMm2 > asMinMm2;
  String get barLayout => '$barCountΦ${barDiaMm.round()}';
}

double _ceilTo(double v, double step) => (v / step).ceilToDouble() * step;
double _floorTo(double v, double step) => (v / step).floorToDouble() * step;

/// The whole design: every location, every group, plus the sheet's summary.
class ColumnsDesign {
  ColumnsDesign(
    this.config,
    this.locations, {
    this.overrides = const {},
    this.heldMm = const {},
    List<String> unanalysed = const [],
  }) : unanalysed = List<String>.of(unanalysed) {
    // A project that does not hold the column's grades gets no design at all,
    // not a design on a default. The refusal sentence is spoken by
    // [convergeColumns] and by the screen; here the design stays empty so a
    // caller that skips the check still cannot read a number off it.
    if (config.missing.isNotEmpty) return;
    _run();
  }

  /// Columns the frame analysis did not reach, by column code, and which are
  /// therefore not designed at all.
  ///
  /// A column with no joint moment has no biaxial design: the size it would
  /// come out at is the size of a column carrying no moment, which is a number
  /// nobody computed. It is refused here and named, never designed on a zero
  /// that stands in for a missing analysis.
  final List<String> unanalysed;

  /// True when every column in the model has an analysis result behind it.
  bool get everyColumnAnalysed => unanalysed.isEmpty;

  final ColumnsConfig config;
  final List<ColumnLocation> locations;

  /// What he typed on a column card, by 'C8-G1:b', 'C8-G1:h' and 'C8-G1:pu'.
  /// The engine sizes every row; a value here replaces the engine's own for
  /// that row, and every check is made on the value he set.
  final Map<String, double> overrides;

  /// Sections held by the convergence loop because the design alternates
  /// between two sizes on them, by 'C8-G1'. The loop holds the larger of the
  /// pair, which carries its own demand, and the row is designed and checked at
  /// the section that will be built, not at the smaller one it asks for.
  final Map<String, int> heldMm;

  final List<ColumnGroupResult> groups = [];
  final List<List<ColumnGroupResult>> byLocation = [];

  double get concreteM3 => groups.fold(0.0, (s, g) => s + g.concreteM3);
  double get steelT => groups.fold(0.0, (s, g) => s + g.steelKg) / 1000.0;
  double get maxDimMm => groups.isEmpty
      ? 0
      : groups.map((g) => math.max(g.bMm, g.hMm)).reduce(math.max);
  double get minDimUsedMm =>
      groups.isEmpty ? 0 : groups.map((g) => g.minDimMm).reduce(math.min);
  int get activeColumns => byLocation.where((l) => l.isNotEmpty).length;
  bool get fireCoverPass =>
      config.fireCoverRequired > 0 &&
      config.coverMm >= config.fireCoverRequired;

  /// How many of the design's rows the workbook's own cross-check numbers
  /// cover, out of how many rows there are.
  ///
  /// The card's strain cross-check is computed for every row - this counts the
  /// sheet's transcription beside it, so a gap is a number on the screen rather
  /// than something found one column at a time. On the demo model it is 8 of
  /// 24: the sheet carries eight sites, the building has twenty-four groups.
  int get sheetStrainSites => groups.where((g) => g.scCapXKNm != null).length;

  void _run() {
    for (final loc in locations) {
      final rows = _designLocation(loc);
      // A column with no row is a column refused, and it is named here so the
      // screen can say which one and why: a column that simply disappears is
      // the silent version of the same defect.
      if (rows.isEmpty) unanalysed.add('C${loc.id}');
      byLocation.add(rows);
      groups.addAll(rows);
    }
  }

  List<ColumnGroupResult> _designLocation(ColumnLocation loc) {
    if (!loc.active) return const [];
    final c = config;
    final ng = c.groupCount;

    final height = List<double>.filled(8, 0);
    final clear = List<double>.filled(8, 0);
    final storeyLoad = List<double>.filled(8, 0);
    final above = List<double>.filled(8, 0);
    final selfEstimate = List<double>.filled(8, 0);
    final puBase = List<double>.filled(8, 0);
    // The service side of the same four: the floors' share before the factors,
    // and the column's own weight with none applied - a dead load is not
    // factored at service, and a self weight at 1.4 in a service number is a
    // number for a load the building does not carry.
    // Null until the chain carries a service reaction for this location: the
    // service axial is not derived from the factored one, because the ratio is
    // not a constant.
    final psStorey = List<double?>.filled(8, null);
    final psSelf = List<double>.filled(8, 0);
    final psBase = List<double?>.filled(8, null);

    for (var i = 0; i < ng; i++) {
      final g = i + 1;
      final j = (g - 1) * c.floorsPerGroup + 1;
      final k = math.min(g * c.floorsPerGroup, c.nFloors);
      final count = k - j + 1;
      height[i] = g == 1
          ? c.hGroundM + (count - 1) * c.hTypicalM
          : count * c.hTypicalM;
      clear[i] =
          (g == 1 ? math.max(c.hGroundM, c.hTypicalM) : c.hTypicalM) -
          c.beamMaxDepthMm / 1000.0;
    }

    // Top down: the weight of the columns above feeds the group below it.
    for (var i = ng - 1; i >= 0; i--) {
      final g = i + 1;
      final j = (g - 1) * c.floorsPerGroup + 1;
      storeyLoad[i] =
          loc.reactionKN *
          (c.firstStoreyFactor + (c.nFloors - j) * c.floorFactor);
      final psLine = loc.serviceReactionKN;
      psStorey[i] = psLine == null
          ? null
          : psLine * (c.firstStoreyFactor + (c.nFloors - j) * c.floorFactor);
      var q = 0.0;
      for (var k = i + 1; k < ng; k++) {
        q += selfEstimate[k];
      }
      above[i] = q;
      final requiredArea = (storeyLoad[i] + q) * 1000.0 / c.sizingDenominator;
      selfEstimate[i] =
          c.deadFactor *
          c.concreteDensity *
          math.max(requiredArea, c.minDimMm * c.minDimMm) /
          1000000.0 *
          height[i] *
          1.1;
      puBase[i] = storeyLoad[i] + q + selfEstimate[i];
      // The same expression with the factors off the column's own weight, and
      // with the columns above it summed the same way.
      psSelf[i] =
          c.concreteDensity *
          math.max(requiredArea, c.minDimMm * c.minDimMm) /
          1000000.0 *
          height[i] *
          1.1;
      var psAbove = 0.0;
      for (var k2 = i + 1; k2 < ng; k2++) {
        psAbove += psSelf[k2];
      }
      psBase[i] = psStorey[i] == null
          ? null
          : psStorey[i]! + psAbove + psSelf[i];
    }

    final lambdaLimit = c.lambdaLimit;
    final an = List<double>.filled(8, 0);
    final ao = List<double>.filled(8, 0);
    final ap = List<double>.filled(8, 0);
    final aq = List<double>.filled(8, 0);
    final zReq = List<double>.filled(8, 0);
    final iterated = List<bool>.filled(8, false);
    final carried = List<bool>.filled(8, false);
    final steps = List<int>.filled(8, 0);
    final fromAbove = List<bool>.filled(8, false);

    double secondOrder(double lam, double divisor, double minDim) =>
        lam / minDim > lambdaLimit ? lam * lam / (2000 * divisor) : 0.0;

    (double, double) sizeFrom(
      double t,
      double factor,
      double b0,
      double h0,
      double ex,
      double ey,
      double lam,
    ) {
      final pd = math.max(
        t * factor,
        t *
            (1 +
                6 *
                    math.max(
                      0,
                      ex + secondOrder(lam, b0, math.min(b0, h0)) - 0.05 * b0,
                    ) /
                    b0 +
                6 *
                    math.max(
                      0,
                      ey + secondOrder(lam, h0, math.min(b0, h0)) - 0.05 * h0,
                    ) /
                    h0),
      );
      final b = math.max(
        c.minDimMm,
        _ceilTo(math.sqrt(pd * 1000 / c.sizingDenominator / c.areaRatio), 50),
      );
      final h = math.max(c.minDimMm, _ceilTo(b * c.areaRatio, 50));
      return (b, h);
    }

    // The moment a group is designed on: the largest over the storeys the group
    // covers, and not the largest in the building.
    //
    // This used to be one number per column, the maximum over every storey, and
    // every group was designed on it. A group of three storeys built with one
    // section must carry the worst moment in its own three - that part is
    // right - but the worst moment in the building belongs to whichever group
    // holds that storey, and a two-storey building hides the difference
    // entirely because one group covers both storeys.
    //
    // Null when the group covers a storey the analysis did not reach: a group
    // with no moment of its own is refused by name, never designed on another
    // group's number.
    ({double mx, double my})? groupMoment(int i) {
      final from = i * c.floorsPerGroup; // 0-based first storey
      final to = math.min((i + 1) * c.floorsPerGroup, c.nFloors); // exclusive
      if (from >= to) return null;
      if (loc.mxByStoreyKNm.length < to || loc.myByStoreyKNm.length < to) {
        return null;
      }
      var mx = 0.0;
      var my = 0.0;
      for (var s = from; s < to; s++) {
        mx = math.max(mx, loc.mxByStoreyKNm[s].abs());
        my = math.max(my, loc.myByStoreyKNm[s].abs());
      }
      return (mx: mx, my: my);
    }

    for (var i = 0; i < ng; i++) {
      final factor = c.momentFactor(loc.type);
      // The moment here is the column's own member moment out of the frame,
      // already distributed to the joint, so it is used whole. It used to be
      // halved for every group but the last, and the halving was a second
      // distribution on top of the frame's: on twelve of twenty-four rows the
      // column was designed on half its moment. The sheet's half is kept
      // beside it as [sheetShare] and printed on the comparison line, so a
      // reader can still see where the sheet's number came from.
      final share = c.sheetMoments ? (i + 1 == ng ? 1.0 : 0.5) : 1.0;
      final own = groupMoment(i);
      if (own == null) return const [];
      final mx = own.mx;
      final my = own.my;
      final t = puBase[i];
      final lam = c.effectiveLengthFactor * clear[i] * 1000;
      final ex = t > 0 ? share * mx * 1000 / t : 0.0;
      final ey = t > 0 ? share * my * 1000 / t : 0.0;
      final z = t * factor * 1000 / c.sizingDenominator;
      zReq[i] = z;
      final b0 = math.max(c.minDimMm, _ceilTo(math.sqrt(z / c.areaRatio), 50));
      final h0 = math.max(c.minDimMm, _ceilTo(b0 * c.areaRatio, 50));
      // The damped step: d <- (d + f(d)) / 2, rounded once per step and
      // rounded down, so a step can never round itself up into a size its own
      // demand did not ask for, and no MAX over passes can publish a number the
      // loop did not settle on. What is published is the size the loop came to
      // rest at, not whichever pass happened to be last.
      var b = b0;
      var h = h0;
      var n = 0;
      var tookCarryStep = false;
      while (n < 40) {
        final s = sizeFrom(t, factor, b, h, ex, ey, lam);
        final nb = math.max(c.minDimMm, _floorTo((b + s.$1) / 2, 50));
        final nh = math.max(c.minDimMm, _floorTo((h + s.$2) / 2, 50));
        n++;
        if (nb == b && nh == h) break;
        b = nb;
        h = nh;
      }
      // The mean of a size and the size one grid step above it floors back to
      // the same size, so the damped step can rest one step under its own
      // demand. That gap is closed here, once, by taking the size the demand
      // asks for at the size the loop rested on. It is taken, not iterated: a
      // mean step through it would put the loop back into the oscillation this
      // replaced.
      var up = sizeFrom(t, factor, b, h, ex, ey, lam);
      while ((up.$1 > b + 1e-9 || up.$2 > h + 1e-9) && n < 44) {
        b = math.max(b, up.$1);
        h = math.max(h, up.$2);
        tookCarryStep = true;
        n++;
        up = sizeFrom(t, factor, b, h, ex, ey, lam);
      }
      an[i] = b;
      ao[i] = h;
      steps[i] = n;
      iterated[i] = b != b0 || h != h0;
      carried[i] = tookCarryStep;
    }

    // A column is never smaller than the group above it.
    for (var i = ng - 1; i >= 0; i--) {
      ap[i] = math.max(an[i], i + 1 < ng ? ap[i + 1] : 0.0);
      aq[i] = math.max(ao[i], i + 1 < ng ? aq[i + 1] : 0.0);
      fromAbove[i] = ap[i] > an[i] + 1e-9 || aq[i] > ao[i] + 1e-9;
    }

    // Self-weight correction: the estimate used for sizing is replaced by the
    // weight of the section actually adopted, and the difference accumulates
    // up the stack.
    // AU on the sheet is the running sum of the correction from the group down
    // to the roof, so each group carries only what is above it.
    final concrete = List<double>.filled(8, 0);
    final weight = List<double>.filled(8, 0);
    final diff = List<double>.filled(8, 0);
    final correction = List<double>.filled(8, 0);
    for (var i = 0; i < ng; i++) {
      concrete[i] = ap[i] / 1000 * aq[i] / 1000 * height[i];
      weight[i] = c.deadFactor * c.concreteDensity * concrete[i];
      diff[i] = math.max(0.0, weight[i] - selfEstimate[i]);
    }
    var running = 0.0;
    for (var i = ng - 1; i >= 0; i--) {
      running += diff[i];
      correction[i] = running;
    }
    final pu = [
      for (var i = 0; i < 8; i++) i < ng ? puBase[i] + correction[i] : 0.0,
    ];

    // The correction above can lift a group's demand past the grid step its
    // section was sized on, and a section its own corrected demand does not fit
    // inside is not a section to build, flag or no flag. So the step the demand
    // asks for is taken here on the corrected load, and the correction is
    // recomputed for the sections actually adopted, until nothing moves. It only
    // ever grows, so it settles.
    for (var pass = 0; pass < 6; pass++) {
      var moved = false;
      for (var i = 0; i < ng; i++) {
        final t = pu[i];
        if (t <= 0) continue;
        final factor = c.momentFactor(loc.type);
        // The moment here is the column's own member moment out of the frame,
      // already distributed to the joint, so it is used whole. It used to be
      // halved for every group but the last, and the halving was a second
      // distribution on top of the frame's: on twelve of twenty-four rows the
      // column was designed on half its moment. The sheet's half is kept
      // beside it as [sheetShare] and printed on the comparison line, so a
      // reader can still see where the sheet's number came from.
      final share = c.sheetMoments ? (i + 1 == ng ? 1.0 : 0.5) : 1.0;
        final lam = c.effectiveLengthFactor * clear[i] * 1000;
        final own = groupMoment(i);
        if (own == null) continue;
        final mx = own.mx;
        final my = own.my;
        final exi = share * mx * 1000 / t;
        final eyi = share * my * 1000 / t;
        var up = sizeFrom(t, factor, ap[i], aq[i], exi, eyi, lam);
        var guard = 0;
        while ((up.$1 > ap[i] + 1e-9 || up.$2 > aq[i] + 1e-9) && guard < 8) {
          ap[i] = math.max(ap[i], up.$1);
          aq[i] = math.max(aq[i], up.$2);
          moved = true;
          guard++;
          up = sizeFrom(t, factor, ap[i], aq[i], exi, eyi, lam);
        }
      }
      if (!moved) break;
      // A group is never smaller than the group above it.
      for (var i = ng - 1; i >= 0; i--) {
        ap[i] = math.max(ap[i], i + 1 < ng ? ap[i + 1] : 0.0);
        aq[i] = math.max(aq[i], i + 1 < ng ? aq[i + 1] : 0.0);
      }
      for (var i = 0; i < ng; i++) {
        concrete[i] = ap[i] / 1000 * aq[i] / 1000 * height[i];
        weight[i] = c.deadFactor * c.concreteDensity * concrete[i];
        diff[i] = math.max(0.0, weight[i] - selfEstimate[i]);
      }
      running = 0.0;
      for (var i = ng - 1; i >= 0; i--) {
        running += diff[i];
        correction[i] = running;
      }
      for (var i = 0; i < ng; i++) {
        pu[i] = puBase[i] + correction[i];
      }
    }
    for (var i = ng - 1; i >= 0; i--) {
      fromAbove[i] = ap[i] > an[i] + 1e-9 || aq[i] > ao[i] + 1e-9;
    }

    // What he typed on the column card, if anything. A section or a load he set
    // replaces the engine's own for that row and the checks are made on his
    // numbers, not beside them: the engine sizes, he decides.
    for (var i = 0; i < ng; i++) {
      final code = 'C${loc.id}-G${i + 1}';
      final b = overrides['$code:b'];
      final h = overrides['$code:h'];
      final p = overrides['$code:pu'];
      if (b != null && b > 0) ap[i] = b;
      if (h != null && h > 0) aq[i] = h;
      if (p != null && p > 0) pu[i] = p;
      // A section held by the loop replaces the computed one: the column is
      // built at the held size, so every check on this row is made at it.
      final held = heldMm[code];
      if (held != null && held > 0) {
        ap[i] = held.toDouble();
        aq[i] = held.toDouble();
      }
    }

    // The same stack with the loads before the factors: the service reaction
    // the line handed this column, the same storey factors, and the weight of
    // the section actually adopted at 1.0. Nothing here divides the factored
    // load by a ratio - the two stacks differ in their loads and in nothing
    // else, and the service axial is what the footing's crack check reads.
    final servicePu = List<double>.filled(8, 0);
    final hasService = loc.serviceReactionKN != null;
    if (hasService) {
      var runningService = 0.0;
      for (var i = ng - 1; i >= 0; i--) {
        final g = i + 1;
        final j = (g - 1) * c.floorsPerGroup + 1;
        final storeyService =
            loc.serviceReactionKN! *
            (c.firstStoreyFactor + (c.nFloors - j) * c.floorFactor);
        runningService += storeyService + c.concreteDensity * concrete[i];
        servicePu[i] = runningService;
      }
    }

    final rows = <ColumnGroupResult>[];
    final barArea = math.pi * c.barDiaMm * c.barDiaMm / 4;
    final cb = c.blockFactor * c.balancedRatio;

    for (var i = 0; i < ng; i++) {
      final factor = c.momentFactor(loc.type);
      // The moment here is the column's own member moment out of the frame,
      // already distributed to the joint, so it is used whole. It used to be
      // halved for every group but the last, and the halving was a second
      // distribution on top of the frame's: on twelve of twenty-four rows the
      // column was designed on half its moment. The sheet's half is kept
      // beside it as [sheetShare] and printed on the comparison line, so a
      // reader can still see where the sheet's number came from.
      // The moment here is the column's own member moment out of the frame,
      // already distributed to the joint, so it is used whole. It used to be
      // halved for every group but the last, and the halving was a second
      // distribution on top of the frame's: on twelve of twenty-four rows the
      // column was designed on half its moment. The sheet's half is kept
      // beside it as [sheetShare] and printed on the comparison line, so a
      // reader can still see where the sheet's number came from.
      final share = c.sheetMoments ? (i + 1 == ng ? 1.0 : 0.5) : 1.0;
      final sheetShare = i + 1 == ng ? 1.0 : 0.5;
      final own = groupMoment(i);
      if (own == null) return const [];
      final mx = own.mx;
      final my = own.my;
      final b = ap[i];
      final h = aq[i];
      final area = b * h;
      final lamMm = c.effectiveLengthFactor * clear[i] * 1000;
      final lambda = lamMm / math.min(b, h);
      final slender = lambda > lambdaLimit;
      final secondX = slender ? lamMm * lamMm / (2000 * b) : 0.0;
      final secondY = slender ? lamMm * lamMm / (2000 * h) : 0.0;
      final ex = math.max(0, share * mx * 1000 / pu[i] + secondX - 0.05 * b);
      final ey = math.max(0, share * my * 1000 / pu[i] + secondY - 0.05 * h);
      final pd = math.max(
        pu[i] * factor,
        pu[i] * (1 + 6 * ex / b + 6 * ey / h),
      );
      final axialAs = math.max(
        0.0,
        (pd * 1000 - c.k1 * c.fcu! * area) / (c.k2 * c.fy! - c.k1 * c.fcu!),
      );
      final mu = math.max(
        c.muMin,
        slender ? (0.25 + 0.052 * lambda) / 100 : 0.0,
      );
      final asMinStrengthMm2 =
          mu *
          pd *
          1000 /
          (c.k1 * c.fcu! + mu * (c.k2 * c.fy! - c.k1 * c.fcu!));
      final asMinFloorMm2 = c.muActive * area;
      final asMinTotalMm2 = math.max(asMinStrengthMm2, asMinFloorMm2);

      final dPrime = c.coverMm + c.stirrupDiaMm + c.barDiaMm / 2;
      final depthX = b - 2 * dPrime;
      final depthY = h - 2 * dPrime;
      final pBalX = c.fcd * h * cb * (b - dPrime) / 1000;
      final mBalX =
          c.fcd *
          h *
          (cb * (b - dPrime)) *
          (b - cb * (b - dPrime)) /
          2 /
          1000000;
      final pBalY = c.fcd * b * cb * (h - dPrime) / 1000;
      final mBalY =
          c.fcd *
          b *
          (cb * (h - dPrime)) *
          (h - cb * (h - dPrime)) /
          2 /
          1000000;
      final p0 =
          (c.fcd * area + (c.fyd - c.fcd) * math.max(axialAs, asMinTotalMm2)) /
          1000;
      final beta = math.min(
        0.8,
        math.max(0.6, 0.9 - pu[i] * 1000 / (area * c.fcu!) / 2),
      );
      final mdX = math.max(
        math.max(0.05 * b, 20) * pu[i] / 1000,
        share * mx + (slender ? pu[i] * secondX / 1000 : 0),
      );
      final mdY = math.max(
        math.max(0.05 * h, 20) * pu[i] / 1000,
        share * my + (slender ? pu[i] * secondY / 1000 : 0),
      );
      final majorX = mdX / depthX > mdY / depthY;
      final mEqX = majorX ? mdX + beta * depthX / depthY * mdY : mdX;
      final mEqY = majorX ? mdY : mdY + beta * depthY / depthX * mdX;

      double asFace(double mEq, double pBal, double mBal, double depth) {
        if (pu[i] <= pBal) {
          return math.max(
            0.0,
            (mEq - pu[i] / pBal * mBal) * 1e6 / (c.fyd * depth),
          );
        }
        return math.max(
          0,
          (mEq * (p0 - pBal) / math.max(p0 - pu[i], 0.02 * p0) - mBal) *
              1e6 /
              (c.fyd * depth),
        );
      }

      // Both axes are reinforced, each face for its own equivalent moment. The
      // design used to pick the major axis and put every bar it asked for on
      // that pair of faces, leaving the other pair at the two-bar minimum; the
      // section was then checked about both axes, and about the one it had not
      // reinforced it came out short. A square column with a moment on each
      // axis needs steel for each axis: the picking was an artefact of having
      // one number to design, not a method.
      final asX = asFace(mEqX, pBalX, mBalX, depthX);
      final asY = asFace(mEqY, pBalY, mBalY, depthY);

      final bt = math.max(2, (asX / barArea).ceil());
      final bu = math.max(2, (asY / barArea).ceil());
      final bv = 2 * bt + 2 * bu - 4;
      var bw = math.max(
        c.minBars,
        (math.max(axialAs, asMinTotalMm2) / barArea).ceil(),
      );
      if (bw.isOdd) bw += 1;
      final bx = math.max(bv, bw);
      // The bars the axial needs above the bending steel go on top of it, in
      // proportion to what each pair of faces already carries, so the bending
      // steel a face was given for its own moment is never taken away from it.
      final extra = (bx - bv) ~/ 2;
      final shareH = bt + bu == 0
          ? extra ~/ 2
          : (extra * bt / (bt + bu)).round();
      final barsH = bt + shareH;
      final barsB = bu + extra - shareH;
      final asProv = bx * barArea;
      final steelPct = asProv / area * 100;
      final pCap =
          (c.k1 * c.fcu! * (area - asProv) + c.k2 * c.fy! * asProv) / 1000;
      final axialUtil = pd / pCap;

      // The size the demand asks for at the size that is published. This is the
      // check the row carries: the size printed beside the demand has to be the
      // size that demand needs, and the capacity at that size has to cover the
      // demand at that size.
      final requiredAtSize = sizeFrom(
        pu[i],
        factor,
        b,
        h,
        pu[i] > 0 ? share * mx * 1000 / pu[i] : 0.0,
        pu[i] > 0 ? share * my * 1000 / pu[i] : 0.0,
        lamMm,
      );
      final p0Actual = (c.fcd * area + (c.fyd - c.fcd) * asProv) / 1000;

      double mCap(double pBal, double mBal, int bars, double depth) {
        if (pu[i] <= pBal) {
          return bars * barArea * c.fyd * depth / 1e6 + pu[i] / pBal * mBal;
        }
        return (mBal + bars * barArea * c.fyd * depth / 1e6) *
            math.max(p0Actual - pu[i], 0) /
            math.max(p0Actual - pBal, 1.0);
      }

      final mCapX = mCap(pBalX, mBalX, barsH, depthX);
      final mCapY = mCap(pBalY, mBalY, barsB, depthY);
      final bendingUtil = math.max(
        mEqX / math.max(mCapX, 0.001),
        mEqY / math.max(mCapY, 0.001),
      );
      // The row's own statement that it carries. Two halves: the size the
      // demand asks for fits inside the published size, and the capacity model
      // passes at it. The second half is not optional - the first alone is a
      // sizing rule's opinion, and a rule can pass a section the capacity
      // fails. sizeFrom never looks at where the bars go; mCap does.
      final carries =
          requiredAtSize.$1 <= b + 1e-9 &&
          requiredAtSize.$2 <= h + 1e-9 &&
          pd <= pCap + 1e-9 &&
          bendingUtil <= 1.0 + 1e-9;

      final sMidOrdinary = _floorTo(
        math.min(
          math.min(c.stirrupFactor * c.barDiaMm, c.stirrupMaxMm),
          math.min(b, h),
        ),
        5,
      );
      final sEndOrdinary = math.min(sMidOrdinary, c.stirrupEndMm);
      // cl 6-8-2-2-3, printed p.6-84: in a seismic frame the critical region
      // gets s0 and the rest of the storey 2 s0 capped at 200 - not the
      // ordinary 15 phi / 100 at the ends. Applied only when the project says
      // the columns are seismic; when nobody has said, the ordinary rules
      // stand and the card says so.
      final s0Seismic = seismicConfinementSpacing(
        smallestBarMm: c.barDiaMm,
        stirrupDiaMm: c.stirrupDiaMm,
        leastSideMm: math.min(b, h),
        fy: c.fy!,
      );
      final sMid = c.seismic == true
          ? _floorTo(confinementSpacingElsewhere(s0Seismic.s0Mm), 5)
          : sMidOrdinary;
      final sEnd = c.seismic == true
          ? _floorTo(s0Seismic.s0Mm, 5)
          : sEndOrdinary;
      // cl 6-8-2 (p.6-80): the critical region at each end of a SEISMIC column
      // is the largest of a sixth of the clear height, the largest section
      // dimension, and 500 mm. A column nobody has stated as seismic is not
      // governed by that clause, so it keeps the app's own floor - which is
      // the sheet's 450 - and the two numbers are not in conflict: they are
      // the same rule in the two scopes it has.
      final regionFloor = c.seismic == true ? 500.0 : c.confineMinMm;
      final confine = _ceilTo(
        math.max(math.max(b, h), math.max(clear[i] * 1000 / 6, regionFloor)),
        50,
      );
      final inner = (bx > 6 ? 1 : 0) + (bx >= 12 ? 1 : 0);
      final storeys =
          math.min((i + 1) * c.floorsPerGroup, c.nFloors) -
          (i * c.floorsPerGroup + 1) +
          1;
      // The tie is built once, here, and both the quantity below and the
      // detail the screen draws read it. Neither the cut length nor the count
      // is a formula in this file: they are the tie's own, so a drawing that
      // printed a different number would be printing a different object. The
      // count is what the zones give - so many at each end of a storey, so many
      // in the middle, over these storeys, plus the closing tie.
      final tie = StirrupDetail.forColumn(
        bMm: b,
        hMm: h,
        coverMm: c.coverMm,
        diaMm: c.stirrupDiaMm,
        barDiaMm: c.barDiaMm,
        spacingMidMm: sMid,
        spacingEndMm: sEnd,
        confineLengthMm: confine,
        storeyHeightMm: height[i] * 1000 / storeys,
        storeys: storeys,
        innerTieCount: inner,
      );
      final stirrupCount = tie.count;
      final cutLength = tie.cutLengthM;
      const lapMm = 1040.0;
      final mainKg =
          bx *
          (height[i] + math.max(0.6, lapMm / 1000)) *
          c.barDiaMm *
          c.barDiaMm /
          162.2;
      final stirrupKg = tie.totalKg;

      final strain = _strainCheck['${loc.id}|${i + 1}'];
      rows.add(
        ColumnGroupResult(
          code: 'C${loc.id}-G${i + 1}',
          type: loc.type,
          group: i + 1,
          active: true,
          groupHeightM: height[i],
          clearHeightM: clear[i],
          reactionKN: loc.reactionKN,
          psKN: psBase[i],
          storeyLoadKN: storeyLoad[i],
          momentFactor: factor,
          mxKNm: mx,
          mxSheetKNm: mx * sheetShare,
          mySheetKNm: my * sheetShare,
          sheetHalved: c.sheetMoments && i + 1 != ng,
          mxByStoreyKNm: loc.mxByStoreyKNm,
          myByStoreyKNm: loc.myByStoreyKNm,
          mxBaseKNm: loc.mxBaseKNm,
          myBaseKNm: loc.myBaseKNm,
          mdXKNm: mdX,
          mdYKNm: mdY,
          mEqXKNm: mEqX,
          mEqYKNm: mEqY,
          myKNm: my,
          puKN: pu[i],
          servicePuKN: hasService ? servicePu[i] : null,
          lambda: lambda,
          requiredAreaMm2: zReq[i],
          computedBMm: an[i],
          computedHMm: ao[i],
          bMm: b,
          hMm: h,
          sizeFromRowAbove: fromAbove[i],
          sizeIterated: iterated[i],
          sizeCarriedByStep: carried[i],
          sizeSteps: steps[i],
          requiredBAtSizeMm: requiredAtSize.$1,
          requiredHAtSizeMm: requiredAtSize.$2,
          publishedCarriesDemand: carries,
          axialAsMm2: axialAs,
          asMinMm2: asMinTotalMm2,
          asMinFloorMm2: asMinFloorMm2,
          asMinStrengthMm2: asMinStrengthMm2,
          asProvidedMm2: asProv,
          barCount: bx,
          barsPerFaceB: barsB,
          barsPerFaceH: barsH,
          steelPct: steelPct,
          steelMaxPct: c.muMaxFor(loc.type) * 100,
          steelOverMax: steelPct > c.muMaxFor(loc.type) * 100 + 1e-9,
          pCapKN: pCap,
          pdKN: pd,
          axialUtil: axialUtil,
          mCapXKNm: mCapX,
          mCapYKNm: mCapY,
          bendingUtil: bendingUtil,
          scCapXKNm: strain?.$1,
          scDeltaPct: strain?.$2,
          stirrupMidMm: sMid,
          stirrupEndMm: sEnd,
          confineLengthMm: confine,
          stirrupCount: stirrupCount,
          stirrupLengthM: cutLength,
          mainSteelKg: mainKg,
          stirrupSteelKg: stirrupKg,
          steelKg: mainKg + stirrupKg,
          concreteM3: concrete[i],
          barDiaMm: c.barDiaMm,
          stirrupDiaMm: c.stirrupDiaMm,
          tie: tie,
        ),
      );
    }
    return rows;
  }
}

/// Strain-compatibility capacity the workbook computes alongside its
/// bilinear check, carried here so the screen can show both. This file does
/// not compute it: the sheet labels its own cross-check NOT VERIFIED, and
/// reproducing its 12-step secant solve is a separate piece of work.
/// Keyed by location and group.
const Map<String, (double, double)> _strainCheck = {
  '1|1': (221.844409192, 8.944766799),
  '1|2': (162.666440806, 61.882933506),
  '2|1': (196.490663604, 25.338177314),
  '2|2': (162.430692044, 11.530804264),
  '3|1': (221.844409192, 8.944766799),
  '3|2': (162.666440806, 61.882933506),
  '8|1': (211.242123732, 15.268832482),
  '8|2': (199.040923001, 28.576363028),
  '9|1': (247.288526722, 34.952159393),
  '9|2': (51.890555149, 38.214580146),
  '10|1': (211.242123732, 15.268832482),
  '10|2': (199.040923001, 28.576363028),
  '15|1': (211.242123732, 15.268832482),
  '15|2': (199.040923001, 28.576363028),
  '16|1': (247.288526722, 34.952159393),
  '16|2': (51.890555149, 38.214580146),
  '17|1': (211.242123732, 15.268832482),
  '17|2': (199.040923001, 28.576363028),
  '22|1': (221.844409192, 8.944766799),
  '22|2': (162.666440806, 61.882933506),
  '23|1': (196.490663604, 25.338177314),
  '23|2': (162.430692044, 11.530804264),
  '24|1': (221.844409192, 8.944766799),
  '24|2': (162.666440806, 61.882933506),
};

/// A transcription of the workbook, not the workbook.
///
/// Every number below was copied out of a build of his sheet and is stored here
/// as a constant. That makes each one a claim about a file that changes without
/// telling anyone, and the claim has already gone stale: on 26 Dec 2026 the
/// values 122.149895833, 62.508229167, 72.548177083, 100.328672917,
/// 190.040735711, 363.047676201 and 516.679165632 appeared nowhere in the
/// workbook - not in the Columns sheet and not in Calc - and they were still
/// being read as the reference the engine was judged against.
///
/// So: do not use this function to decide whether the engine is right. The
/// live reference is the sheet's own joint table, Columns rows 416-434, which
/// carries the unbalanced moment at each joint and the design moment it
/// derives. test/column_sheet_joint_table_test.dart holds today's reading of
/// those cells, with the cells named, and compares the engine against them.
///
/// The rule that follows for anything copied from the workbook: either read the
/// cell, or store the value with the cell it came from and a test that fails
/// when the two disagree. A bare constant is a claim nobody is checking.
ColumnsDesign workbookDesign([ColumnsConfig config = const ColumnsConfig()]) {
  // The sheet's columns carry one moment each, and this design has the project's
  // storeys. The value is repeated for every storey the config has, so a group
  // covering three of them reads the sheet's number and not a hole: the sheet
  // transcribed one moment per column, and that is what it said for each floor.
  List<double> perStorey(double v) => List<double>.filled(config.nFloors, v);
  return ColumnsDesign(config, [
    ColumnLocation(
      id: 1,
      type: ColumnType.of(3),
      reactionKN: 190.040735711,
      mxByStoreyKNm: perStorey(62.508229167),
      myByStoreyKNm: perStorey(100.328672917),
      sourceCells: 'Calc!B51+Calc!B401',
    ),
    ColumnLocation(
      id: 2,
      type: ColumnType.of(2),
      reactionKN: 363.047676201,
      mxByStoreyKNm: perStorey(72.548177083),
      myByStoreyKNm: perStorey(0.000000000),
      sourceCells: 'Calc!B101+Calc!C401',
    ),
    ColumnLocation(
      id: 3,
      type: ColumnType.of(3),
      reactionKN: 190.040735711,
      mxByStoreyKNm: perStorey(62.508229167),
      myByStoreyKNm: perStorey(100.328672917),
      sourceCells: 'Calc!B151+Calc!D401',
    ),
    ColumnLocation(
      id: 8,
      type: ColumnType.of(2),
      reactionKN: 313.924827064,
      mxByStoreyKNm: perStorey(0.000000000),
      myByStoreyKNm: perStorey(122.149895833),
      sourceCells: 'Calc!C51+Calc!B451',
    ),
    ColumnLocation(
      id: 9,
      type: ColumnType.of(1),
      reactionKN: 516.679165632,
      mxByStoreyKNm: perStorey(0.000000000),
      myByStoreyKNm: perStorey(0.000000000),
      sourceCells: 'Calc!C101+Calc!C451',
    ),
    ColumnLocation(
      id: 10,
      type: ColumnType.of(2),
      reactionKN: 313.924827064,
      mxByStoreyKNm: perStorey(0.000000000),
      myByStoreyKNm: perStorey(122.149895833),
      sourceCells: 'Calc!C151+Calc!D451',
    ),
    ColumnLocation(
      id: 15,
      type: ColumnType.of(2),
      reactionKN: 313.924827064,
      mxByStoreyKNm: perStorey(0.000000000),
      myByStoreyKNm: perStorey(122.149895833),
      sourceCells: 'Calc!D51+Calc!B501',
    ),
    ColumnLocation(
      id: 16,
      type: ColumnType.of(1),
      reactionKN: 516.679165632,
      mxByStoreyKNm: perStorey(0.000000000),
      myByStoreyKNm: perStorey(0.000000000),
      sourceCells: 'Calc!D101+Calc!C501',
    ),
    ColumnLocation(
      id: 17,
      type: ColumnType.of(2),
      reactionKN: 313.924827064,
      mxByStoreyKNm: perStorey(0.000000000),
      myByStoreyKNm: perStorey(122.149895833),
      sourceCells: 'Calc!D151+Calc!D501',
    ),
    ColumnLocation(
      id: 22,
      type: ColumnType.of(3),
      reactionKN: 190.040735711,
      mxByStoreyKNm: perStorey(62.508229167),
      myByStoreyKNm: perStorey(100.328672917),
      sourceCells: 'Calc!E51+Calc!B551',
    ),
    ColumnLocation(
      id: 23,
      type: ColumnType.of(2),
      reactionKN: 363.047676201,
      mxByStoreyKNm: perStorey(72.548177083),
      myByStoreyKNm: perStorey(0.000000000),
      sourceCells: 'Calc!E101+Calc!C551',
    ),
    ColumnLocation(
      id: 24,
      type: ColumnType.of(3),
      reactionKN: 190.040735711,
      mxByStoreyKNm: perStorey(62.508229167),
      myByStoreyKNm: perStorey(100.328672917),
      sourceCells: 'Calc!E151+Calc!D551',
    ),
  ]);
}

/// The columns the app designs on its own, from its own model.
///
/// His sheet takes each column's reaction and joint moments from the Calc
/// sheet, which is his frame analysis. The app has no frame analysis, so it
/// takes the two numbers it does own:
///   the axial load, from the column's own tributary area in the model,
///   the moments, from the hogging the app's continuous-beam solve gives the
///   two lines that frame into that column.
/// Both are the app's own arithmetic on its own grid, and the screen says so
/// on every row. They are not his frame's numbers and the screen does not
/// present them as his.
ColumnsDesign modelColumnDesign(
  BuildingModel model, [
  ColumnsConfig config = const ColumnsConfig(),
  Map<String, double> overrides = const {},
  Map<String, int>? columnSideMmByCode,
  Map<String, LineFrameResult>? frameCache,
  Map<String, int> heldMm = const {},
  Map<String, LineFrameResult>? analysis,
  // The lateral cases the space frame is to be solved with: wind in each
  // direction, and seismic where the project is seismic. Passed in, the
  // column's design moment is the space frame's envelope over gravity, the
  // live patterns and these cases, storey by storey, instead of the plane
  // frame's gravity moment. Empty leaves the design exactly as it was.
  List<LateralCase> lateralCases = const [],
]) {
  // A seismic project with no seismic case has no column design at all. Not a
  // warning beside a design, and not a design on gravity: the numbers a caller
  // could read off an empty result do not exist, which is the only form of the
  // refusal that cannot be skipped.
  if (config.seismicCaseRefusal != null) {
    return ColumnsDesign(
      config,
      const [],
      overrides: overrides,
      heldMm: heldMm,
    );
  }

  // The joint moment comes from the plane frame: one beam line with the columns
  // under it, solved for its own load. What the column receives at a joint is
  // the moment the frame shares with it, not the full hogging of the beam line,
  // which is what the card used to be designed on.
  //
  // [analysis] is the frame set as an input. Passed in, it is the analysis the
  // design runs on and nothing is solved here; left null, the design solves the
  // lines itself, which is what every screen does. The difference matters
  // because the input can be *incomplete*: a line that is missing from it is a
  // column with no analysis, and that column is refused below rather than
  // designed on a stand-in number.
  final frames = <String, LineFrameResult>{};
  if (analysis != null) {
    frames.addAll(analysis);
  } else {
    for (final l in model.beamLines) {
      final f = solveLineFrameEnveloped(
        model,
        l,
        columnSideMmByCode: columnSideMmByCode,
        floorsPerGroup: config.floorsPerGroup,
        cache: frameCache,
        // The config's grades, not the project's: a caller that stated them has
        // already answered the question the project read was asking.
        fcu: config.fcu,
        fy: config.fy,
      );
      // A line the loads cannot load is left out of the analysis, not solved
      // on a zero: the column under it then has no frame and is refused below
      // by name, which is the answer the engineer can act on.
      if (f != null) frames[l.name] = f;
    }
  }

  // The space frame's envelope, when the caller has lateral cases to give it.
  // Empty here means the design keeps the plane frame's moment, which is what
  // every screen gets today.
  final Map<String, Map<int, ColumnEnvelopeMoment>> envelope = {};
  final fcuForFrame = config.fcu;
  // No grade, no frame: the design below refuses by name on the missing grade,
  // and a frame solved on the engine's own 30 would be a frame of another
  // building whose moments look exactly like this one's.
  // The space frame is the analysis now, not only when a lateral case is
  // passed: its gravity envelope is what distributes a joint moment between the
  // members that meet at it. The plane frame per line gives the column the
  // whole of its own line's joint moment, because the perpendicular beams that
  // share it are not in that frame - the interior column read 13.6 and 21.6
  // kNm there against the space frame's 7.5 and 5.4, on his own building.
  //
  // Only when no analysis was handed in. A caller that passes `analysis` is
  // saying "this is the analysis"; a caller that passes an empty or partial map
  // is saying "this is all of it, and the rest does not exist". Solving the
  // envelope over that caller's head is the substitution the refusal below
  // exists to stop - the columns it was meant to refuse came back designed on
  // the engine's own frame, which is the same defect as a zero standing in for
  // a moment that was never entered.
  if (analysis == null && fcuForFrame != null) {
    final e = frame3Envelope(
      model,
      fcuMpa: fcuForFrame,
      columnSideMmByCode: columnSideMmByCode,
      floorsPerGroup: config.floorsPerGroup,
      fcuForBeams: config.fcu,
      fyForBeams: config.fy,
      lateralCases: lateralCases,
      columnStiffnessFactor: config.columnStiffnessFactor,
      beamStiffnessFactor: config.beamStiffnessFactor,
      wallStiffnessFactor: config.wallStiffnessFactor,
    );
    for (final m in e.moments) {
      (envelope[m.columnId] ??= <int, ColumnEnvelopeMoment>{})[m.storey] = m;
    }
  }

  final locations = <ColumnLocation>[];
  final unanalysed = <String>[];
  for (var k = 0; k < model.columns.length; k++) {
    final c = model.columns[k];
    final type = c.isCorner ? 3 : (c.isEdge ? 2 : 1);
    // The X line at this column's y shares its moment with the column at
    // support index i; the Y line at its x does the same at index j.
    final xFrame = frames['X${c.j + 1}'];
    final yFrame = frames['Y${c.i + 1}'];
    // The moment the column receives now differs by storey, because the frame
    // is solved storey by storey. The design takes the envelope over the
    // storeys, and the card lists what each storey gives, so a group that
    // covers several floors cannot hide behind one number.
    List<double> momentsAt(LineFrameResult? frame, int support) {
      if (frame == null || support >= frame.columnTopMomentsKNm.length) {
        return const [];
      }
      return [
        for (final level in frame.momentByStoreyKNm)
          support < level.length ? level[support].abs() : 0.0,
      ];
    }

    var xByStorey = momentsAt(xFrame, c.i);
    var yByStorey = momentsAt(yFrame, c.j);
    // The moment at the foundation, which is not the moment at the joint above
    // it: the frame fixes the column base, and what the footing takes is that
    // end moment. The envelope above covers the tops of the storeys; the base
    // is one number per line, from the frame's own base moment.
    double baseAt(LineFrameResult? frame, int support) {
      if (frame == null || support >= frame.columnBaseMomentsKNm.length) {
        return 0.0;
      }
      return frame.columnBaseMomentsKNm[support].abs();
    }

    if (envelope.isNotEmpty) {
      final per = envelope[c.id] ?? const <int, ColumnEnvelopeMoment>{};
      // Every storey the envelope was solved for, or the column is refused: a
      // storey the envelope did not reach is a storey designed on a zero,
      // which is the number this whole chain exists to keep out.
      //
      // The count is the model's, not the config's. The envelope is solved over
      // the storeys the model has, so asking it for the config's five while the
      // model has two refused every column of a two-storey building by name and
      // returned an empty design - a correct refusal over a question nobody
      // asked. The model is what was analysed; a config that disagrees with it
      // is the one that is wrong.
      final xs = <double>[];
      final ys = <double>[];
      var complete = true;
      final storeys = model.floors;
      for (var storey = 1; storey <= storeys; storey++) {
        final m = per[storey];
        if (m == null) {
          complete = false;
          break;
        }
        xs.add(m.momentXKNm.abs());
        ys.add(m.momentYKNm.abs());
      }
      if (!complete) {
        unanalysed.add('C${c.id}');
        continue;
      }
      xByStorey = xs;
      yByStorey = ys;
    }
    // A column whose line has no frame has no joint moment, and a joint moment
    // of zero is not the same thing: it is a column designed as if it carried
    // no bending, which is the one number the analysis must never be replaced
    // by. The column is named and left out of the design instead.
    if (xByStorey.isEmpty || yByStorey.isEmpty) {
      unanalysed.add('C${c.id}');
      continue;
    }
    // His per-floor reaction is not the frame's support reaction alone. Each
    // direction's reaction carries the beam's own reaction correction factor
    // (Beams!AE), a load-pattern ratio of the dead part plus the shear-side
    // panel load over the dead part plus the moment-side one. It is computed
    // here from this model's own geometry and loads, never copied.
    // The line the column sits under, and the beam design on it. A line with no
    // beam design has no design load to hand the column: the axial below is a
    // reaction envelope at that line's design load, and a design load of zero
    // is a column carrying nothing, which is not a column anybody asked for.
    // The column is refused by name instead of being sized on a zero.
    (BeamLine, BeamLineDesign)? lineDesign(String lineName) {
      final line = model.beamLines.cast<BeamLine?>().firstWhere(
        (l) => l != null && l.name == lineName,
        orElse: () => null,
      );
      if (line == null) return null;
      final d = designBeamLineWithLoads(
        model,
        line,
        fcu: config.fcu,
        fy: config.fy,
      );
      return d == null ? null : (line, d);
    }

    final xDesign = lineDesign('X${c.j + 1}');
    final yDesign = lineDesign('Y${c.i + 1}');
    if (xDesign == null || yDesign == null) {
      unanalysed.add('C${c.id}');
      continue;
    }
    final fx = xDesign.$2.reactionFactor;
    final fy = yDesign.$2.reactionFactor;
    final ex = reactionEnvelope(xDesign.$1, xDesign.$2.designLoadKNm);
    final ey = reactionEnvelope(yDesign.$1, yDesign.$2.designLoadKNm);
    // The same two envelopes with the loads before the factors, off the same
    // two beams. This is the service axial the footing's crack check needs; it
    // is not the factored one over a ratio.
    final xService = xDesign.$2.serviceSpanLoadsKNm;
    final yService = yDesign.$2.serviceSpanLoadsKNm;
    final exService = xService.isEmpty
        ? const <double>[]
        : reactionEnvelopeWithLoads(xDesign.$1, xService);
    final eyService = yService.isEmpty
        ? const <double>[]
        : reactionEnvelopeWithLoads(yDesign.$1, yService);
    final serviceAxial = (exService.length > c.i && eyService.length > c.j)
        ? exService[c.i] * xDesign.$2.serviceReactionFactor +
              eyService[c.j] * yDesign.$2.serviceReactionFactor
        : null;
    if (c.i >= ex.length || c.j >= ey.length) {
      // The column's support index is outside the line it stands under: the
      // model and the line disagree, and a reaction read from the wrong index
      // is a number for another column.
      unanalysed.add('C${c.id}');
      continue;
    }
    locations.add(
      ColumnLocation(
        id: k + 1,
        type: ColumnType.of(type),
        // The axial is what the two frames hand this column: each panel's load is
        // split between the two directions by his own reduction, so the X line's
        // share plus the Y line's share is the column's own, and the wall and the
        // beam's self weight come with them. Tributary area times areal load
        // omitted both, which is why this column read a quarter light.
        // The axial envelope is the beam's own station maximum over the pattern
        // cases, not the frame's share of one all-spans-loaded case: a column has
        // to carry the largest reaction any pattern can put on it. The moments
        // still come from the frame, which is what tells you how the joint
        // shares.
        reactionKN: ex[c.i] * fx + ey[c.j] * fy,
        serviceReactionKN: serviceAxial,
        mxByStoreyKNm: xByStorey,
        myByStoreyKNm: yByStorey,
        mxBaseKNm: baseAt(xFrame, c.i),
        myBaseKNm: baseAt(yFrame, c.j),
        sourceCells:
            'model: ${c.id} tributary ${c.tributaryM2.toStringAsFixed(2)} m2, '
            'joint moment shared by the plane frame',
      ),
    );
  }
  return ColumnsDesign(
    config,
    locations,
    overrides: overrides,
    heldMm: heldMm,
    unanalysed: unanalysed,
  );
}

/// The floor's own weight, before the factors: the slab's self weight, the
/// finishes and partitions, and the live load, as they were entered.
///
/// Null while any of them is missing. A service load computed from part of the
/// floor is a load for part of a building, and a crack width checked against it
/// would be checked against nothing in particular.
double? serviceArealKnm2(BuildingModel model) {
  final l = model.loads;
  final self = l.slabSelfKnm2;
  final sdl = l.sdlKnm2;
  final live = l.liveKnm2;
  if (self == null || sdl == null || live == null) return null;
  return self + sdl + live;
}

/// The largest support reaction any load pattern can put on each support of one
/// beam line, at the line's design load: every combination of loaded and empty
/// spans is solved and the maximum kept. A column carries the maximum that can
/// arrive at it, which is why this, and not one all-spans-loaded case, is the
/// axial envelope.
List<double> reactionEnvelope(BeamLine line, double wKnm) =>
    reactionEnvelopeWithLoads(
      line,
      List<double>.filled(line.beams.length, wKnm),
    );

/// The same envelope with a load of its own on each span.
///
/// The service case is not one uniform load: the panel's own chain gives each
/// span its value, and a service reaction read off a single mean would be a
/// number for a line nobody has. The patterns are the same ones the factored
/// envelope uses - each span loaded or empty - so the two envelopes differ in
/// the loads and in nothing else.
List<double> reactionEnvelopeWithLoads(BeamLine line, List<double> wBySpan) {
  final n = line.beams.length;
  if (n == 0) return const [0.0];
  final best = List<double>.filled(n + 1, 0);
  final cases = 1 << (n > 8 ? 8 : n);
  for (var c = 0; c < cases; c++) {
    final spans = <BeamSpan>[
      for (var i = 0; i < n; i++)
        BeamSpan(
          lengthM: line.beams[i].spanM,
          wKnm: ((c >> (i > 7 ? 7 : i)) & 1) == 1
              ? (i < wBySpan.length ? wBySpan[i] : 0.0)
              : 0.0,
        ),
    ];
    final r = ContinuousBeam(spans).solve().reactions;
    for (var i = 0; i <= n; i++) {
      best[i] = math.max(best[i], r[i].abs());
    }
  }
  return best;
}
