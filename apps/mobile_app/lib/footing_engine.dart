import 'building_model.dart';
import 'column_engine.dart';
import 'cover_inputs.dart';
import 'frame3_for_model.dart';
import 'development_length.dart';
// Isolated footings, reproducing the Footings sheet of build311.
//
// The chain is the workbook's: the column's factored load and moment come in,
// the footing is sized on the allowable soil pressure, then punching, one-way
// shear and flexure give the depth, and the steel is the larger of the bending
// requirement and the minimum. On this model the depth is set by column-bar
// anchorage, not by any of those three, and the steel is the minimum on most
// footings. Both facts are carried in the result so the screen can say them.

import 'dart:math' as math;

import 'k_limits.dart';
import 'crack_width.dart';

enum FootingType {
  interior(1),
  edge(2),
  corner(3);

  const FootingType(this.code);
  final int code;

  static FootingType of(int code) => switch (code) {
    1 => FootingType.interior,
    2 => FootingType.edge,
    _ => FootingType.corner,
  };

  String get labelAr => switch (this) {
    FootingType.interior => 'داخلي',
    FootingType.edge => 'طرفي',
    FootingType.corner => 'ركني',
  };
}

/// Inputs and constants, all from the workbook's Inputs, Loads and Tables
/// sheets. Defaults are the current state of build311.
/// A quarter of the other direction, on each direction. 6-7-1 item 3 on p.6-69
/// asks the shrinkage steel to be 0.10 % of the concrete section and not less
/// than 20 % of the main steel; a quarter is stricter than that 20 %, so
/// nothing here is unsafe, but this clamp is the APP's figure and not the
/// clause's - the clause says a fifth. The clause's own two limbs are computed
/// beside it (`asSecondaryRequiredMm2`) and the verification row reports them,
/// so the difference is visible rather than buried in a comment.
///
/// It is a clamp on the two computed areas, and it is unreachable through the
/// engine as it stands: measured over eight footings from a 150 mm column to a
/// 10000 mm one, the ratio of the two directions converges on about 3.5 and
/// never reaches 4, because both areas grow with the footing at the same rate
/// for the bar diameters and spacings the engine offers. It stays because it is
/// a code rule and not an optimisation - a larger bar or a different spacing
/// changes that ratio - and it is tested directly on this function rather than
/// through a design that cannot reach it.
(double, double) quarterOfEachOther(double asB, double asL) {
  final main = math.max(asB, asL);
  final floor = main / 4;
  return (math.max(asB, floor), math.max(asL, floor));
}

class FootingsConfig {
  const FootingsConfig({
    // No default, and no number assumed: the allowable bearing pressure is
    // read from the soil report, and an indicative table is not a substitute
    // for it. The 250 kPa every footing here used to be designed on came from
    // such a table. Null until the project enters the value; the screen
    // refuses without it.
    this.qAllow,
    this.soilDensity = 18,
    // No default. The founding depth sets the overburden the net pressure is
    // taken with and the excavation the quantities are counted on; 1.5 m stood
    // in for it and made both look like this project's numbers.
    this.foundingDepth,
    this.assumedThicknessM = 0.6,
    this.minThicknessMm = 400,
    this.leanThicknessMm = 100,
    this.workingSpaceM = 0.3,
    this.concreteDensity = 25,
    this.exposureClass = 2,
    this.coverOverrideMm,
    this.correctedCover = false,
    this.columnBarMm = 16,
    this.footingBarMm = 16,
    // 40 phi, cl. 4-2-5-1-ج p 4-51: the code floor for a ribbed bar in
    // compression. Not a tunable: it is the clause.
    this.dowelCompressionFactor = 40,
    this.dowelTensionFactor = 50,
    this.slabK = 0.6,
    this.muMinPlain = 0.25,
    this.muMinDeformed = 0.15,
    this.maxSizeM = 4,
    // No default, and for a reason the audit gave a number to: As ∝ 1/fy, so a
    // C30/400 footing carrying a 500-grade bar got 25 % more steel than its
    // grade asks for, and punching and one-way shear go with sqrt(fcu), so a
    // 40 MPa footing was designed 13 % weaker than it is. The project's grades
    // or no design: the screen sets them from the project's materials and this
    // config refuses while they are absent.
    this.fcu,
    this.fy,
    this.betaInterior = 1.15,
    this.betaEdge = 1.30,
    this.betaCorner = 1.50,
    this.gammaC = 1.5,
    // The sheet computes this: Footings!B9 = MIN(Tables!C101, Loads!C32 /
    // Loads!C35). It used to be the number that division gave on one project,
    // 1.44496908375492, carried as a constant - right until the dead/live split
    // changes and then silently wrong. A screen now sets it from the project's
    // own loads through FootingsProject.setServiceRatio; the value here is only
    // the starting point, and serviceRatioCapped says whether the 1.5 ceiling
    // is what decided it.
    // No default. 1.44496908375492 was the division Loads!C32 / Loads!C35 gave
    // on one project, frozen to fifteen digits and carried as if it were a
    // property of footings. It is the dead/live split of the loads the footing
    // is under, so it is read from this project's loads, and a project that has
    // not got them has no service load to size on.
    this.serviceRatio,
    this.serviceRatioCapped = false,
    this.crackSection,
    this.ecMpa,
    this.minThicknessStep = 50,
    this.iterateSizing = true,
  });

  /// The allowable bearing pressure, kN/m². Null when the project has not
  /// entered one: there is no default, because the only default available is a
  /// table the register refuses.
  final double? qAllow;
  final double soilDensity;

  /// The founding depth below ground, m. Null until the project enters it from
  /// its own drawings or its engineer's decision: there is no default, because
  /// the overburden and the excavation both scale with it.
  final double? foundingDepth;
  final double assumedThicknessM;
  final double minThicknessMm;
  final double leanThicknessMm;
  final double workingSpaceM;
  final double concreteDensity;

  /// The exposure class he picks from the geotechnical report: Table 4-11,
  /// p 4-68 (PDF 148). It is an input and it stays visible on the screen,
  /// because a cover is not a setting to bury.
  final int exposureClass;

  /// A cover typed over the table. Null means the table governs, which is the
  /// normal case.
  final double? coverOverrideMm;

  /// Which of the two rules sets the cover and the depth to the steel.
  ///
  /// Off - the default - is his own workbook's rule: a 50 mm cover and 1.5 bar
  /// diameters to the steel. His sheets are the reference every number on this
  /// screen is checked against, so the app reproduces them.
  ///
  /// On is the corrected reading: the cover comes off Table 4-13 (never less
  /// than the largest bar) and the depth to the steel is one bar diameter, not
  /// one and a half. It is the more accurate reading of the code and it comes
  /// out thinner - 33 mm on F1, 681 against his 714 - so it is an option he
  /// turns on, never something the app decides for him.
  final bool correctedCover;

  /// The cover his workbook designs with.
  static const double sheetCoverMm = 50;

  /// The depth from the top of the footing to the steel: his sheet adds one and
  /// a half bar diameters, the corrected rule adds one.
  double get barDepthMm => correctedCover ? footingBarMm : 1.5 * footingBarMm;

  /// Table 4-13, p 4-72 (PDF 152), the **general** column: beams, columns and
  /// footings. The table has a second pair of columns for walls and solid
  /// slabs, which is smaller; a footing does not read that pair.
  /// Weaker concrete takes the larger cover, which is the direction the table
  /// runs: f_cu <= 25 is one step more than f_cu > 25 in every class.
  /// A grade the project has not entered takes the larger cover of each pair:
  /// the table's own direction (weaker concrete, more cover), and the design is
  /// refused before this number is used for anything.
  double get coverFromTableMm => switch (exposureClass) {
    1 => _strongerThan25 ? 20 : 25,
    2 => _strongerThan25 ? 25 : 30,
    3 => _strongerThan25 ? 30 : 35,
    _ => _strongerThan25 ? 40 : 45,
  };

  bool get _strongerThan25 => (fcu ?? 0) > 25;

  /// The cover the section is designed with: the exposure table's value, and
  /// never less than the largest bar in it (Table 4-13's second sentence).
  ///
  /// The fire table is not read here. A footing is buried: it is not an element
  /// exposed to a fire, and a fire rating would add 15 mm of concrete to every
  /// pad in the building for a condition it never sees. Fire cover belongs to
  /// the beams, columns, slabs and walls, where it already is.
  double get coverMm {
    final override = coverOverrideMm;
    if (override != null) return override;
    if (!correctedCover) return sheetCoverMm;
    return coverFromTableMm > footingBarMm ? coverFromTableMm : footingBarMm;
  }

  /// Which of the three governs, in the words the screen prints.
  String get coverGoverns {
    if (coverOverrideMm != null) return 'the cover typed over the table';
    if (!correctedCover) return 'his sheet\'s cover, 50 mm';
    final c = coverMm;
    if (c == coverFromTableMm) {
      return 'Table 4-13, p 4-72, general column (class $exposureClass)';
    }
    return 'the largest bar, ${footingBarMm.toStringAsFixed(0)} mm';
  }

  final double columnBarMm;
  final double footingBarMm;
  final double dowelCompressionFactor;
  final double dowelTensionFactor;

  /// K_lim, from the grade rather than frozen at the fy 400 value. See
  /// k_limits.dart for the chain it comes from.
  double get kLimit => kKlimFor(fy!);
  final double slabK;
  final double muMinPlain;
  final double muMinDeformed;
  final double maxSizeM;

  /// The concrete and steel grades the design runs on. Null when the project
  /// has not entered them: a footing is not designed on the engine's own.
  final double? fcu;
  final double? fy;
  final double betaInterior;
  final double betaEdge;
  final double betaCorner;

  /// The concrete partial factor, the gamma_c of the resistance equations. It
  /// was 1.5 hard-wired into two literals before, so the resistance could not
  /// follow the concrete.
  final double gammaC;

  /// The sheet's factored-over-service ratio, Loads!C6 territory: a ratio of
  /// the project's loads, not a code number, so it is not derived from fcu or
  /// from any factor.
  final double? serviceRatio;

  /// The exposure section of these footings, Table 4-11 of cl. 4-3-2-2, and Ec
  /// in N/mm2. Both null until the project holds them, and then the crack check
  /// refuses by name: a footing under ground has its own exposure, and the
  /// mildest section is not assumed for it.
  final ExposureSection? crackSection;
  final double? ecMpa;

  /// True when `Tables!C101`'s 1.5 is what set [serviceRatio] rather than the
  /// project's loads. A ratio that hit its ceiling is a different statement from
  /// one that came out of a division, and the sheet prints which.
  final bool serviceRatioCapped;
  final double minThicknessStep;

  /// Whether the sizing is iterated on the thickness the design adopts. On by
  /// default, because the net allowable depends on that thickness. Off gives
  /// the sheet's own single pass on the 600 mm assumption, which is what the
  /// before/after table and the card's comparison line need.
  final bool iterateSizing;

  double get fcd => 0.67 * fcu! / 1.5;
  double get fyd => fy! / 1.15;
  double get leanThicknessM => leanThicknessMm / 1000;

  double beta(FootingType t) => switch (t) {
    FootingType.interior => betaInterior,
    FootingType.edge => betaEdge,
    FootingType.corner => betaCorner,
  };

  /// Tables!C84: 40 phi in compression for deformed bars at fy 400.
  double get dowelCompressionMm => dowelCompressionFactor * columnBarMm;

  /// The tension multiple from the same table, used by the sheet's own check.
  double get dowelTensionMm => dowelTensionFactor * columnBarMm;

  /// A copy with the haunch thickness replaced, and nothing else touched.
  ///
  /// Only the one field: this class is a workbook's constants, and a general
  /// copyWith would invite a caller to change a constant that is a clause.
  FootingsConfig withMinThickness(double mm) => FootingsConfig(
    qAllow: qAllow,
    soilDensity: soilDensity,
    foundingDepth: foundingDepth,
    assumedThicknessM: assumedThicknessM,
    minThicknessMm: mm,
    leanThicknessMm: leanThicknessMm,
    workingSpaceM: workingSpaceM,
    concreteDensity: concreteDensity,
    exposureClass: exposureClass,
    coverOverrideMm: coverOverrideMm,
    correctedCover: correctedCover,
    columnBarMm: columnBarMm,
    footingBarMm: footingBarMm,
    dowelCompressionFactor: dowelCompressionFactor,
    dowelTensionFactor: dowelTensionFactor,
    slabK: slabK,
    muMinPlain: muMinPlain,
    muMinDeformed: muMinDeformed,
  );
}

/// One footing: the column it carries, from the columns module.
class FootingInput {
  const FootingInput({
    required this.code,
    required this.type,
    required this.puKN,
    required this.columnBMm,
    required this.columnHMm,
    required this.mxKNm,
    required this.myKNm,
    this.dowelCount = 8,
    this.psKN,
    this.frameMxKNm,
    this.frameMyKNm,
  });

  final String code;
  final FootingType type;
  final double puKN;

  /// The service axial load on this footing, from the chain that produced it
  /// with the loads before the factors. Null until that chain carries it, and
  /// then the service quantity comes from the project's ratio instead - which
  /// is an approximation for one site, and every line that rests on it says so.
  final double? psKN;

  final double columnBMm;
  final double columnHMm;

  final double mxKNm;
  final double myKNm;
  final int dowelCount;

  /// The frame analysis's first-storey moment for this column, or null when no
  /// analysis ran. The design is made on [mxKNm] - his number - and carries
  /// this one beside it so the report can say where the design moment came
  /// from, which is a question a man checking the footing on paper asks.
  final double? frameMxKNm;
  final double? frameMyKNm;
}

/// One designed footing: the row of the sheet.
/// Eq [6-59], printed p.6-70 (PDF 261): the short-direction steel of a footing
/// is not spread evenly. The central band carries
///
///   A_sm / A_s = 2 / ((A / B') + 1) = 2B' / (A + B')
///
/// of the total short-direction steel, and the remainder is spread over the two
/// outer bands.
///
/// **B' is not the footing's short side.** The clause defines the band's width
/// as the short side of the footing **or** the dimension of the column parallel
/// to the long direction plus the footing's thickness, **whichever is greater**.
/// Taking B' = B is right only while the column is small against the footing;
/// a 600 mm column on a 1.5 m footing with a 700 mm thickness gives a 1300 mm
/// band on a 1750 mm short side, and the share is 2×1300/(3500+1300) = 54%,
/// not 67%. The 67% at A/B = 2 is what the formula gives when the short side
/// governs - a result, not a constant.
///
/// **The direction of the error matters and it is not conservative.** Steel
/// spread evenly puts B/A of the total in a band of width B. The clause asks
/// 2B/(A+B), and 2/(A+B) is above 1/A whenever A > B - so a uniform mesh
/// **under-provides in the central band** and over-provides at the edges. At
/// A/B = 2 the band is 50 per cent of the steel where the clause asks 67, a
/// third short; the ratio grows with A/B. On a square footing the two agree and
/// nothing moves.
({
  double share,
  double bandMm2,
  double uniformBandMm2,
  double ratio,
  bool under,
})
footingBandSteel({
  required double asTotalMm2,
  required double longMm,
  required double bandWidthMm,
}) {
  if (asTotalMm2 <= 0 || longMm <= 0 || bandWidthMm <= 0) {
    return (share: 0, bandMm2: 0, uniformBandMm2: 0, ratio: 1, under: false);
  }
  final long = longMm;
  // A band as wide as the footing is the whole footing: nothing is left to
  // redistribute, and the share is 1 rather than a number above it.
  final band = math.min(bandWidthMm, long);
  final share = 2 * band / (long + band);
  final bandMm2 = asTotalMm2 * share;
  final uniform = asTotalMm2 * band / long;
  return (
    share: share,
    bandMm2: bandMm2,
    uniformBandMm2: uniform,
    ratio: long / band,
    under: uniform < bandMm2,
  );
}

class FootingResult {
  FootingResult({
    required this.code,
    this.crackLine = '',
    this.serviceFromChain = false,
    required this.type,
    required this.puKN,
    required this.serviceKN,
    required this.exM,
    required this.eyM,
    required this.netAllowable,
    required this.netAllowableSheet,
    required this.sizeBM,
    required this.sizeLM,
    required this.maxPressure,
    required this.cantileverBM,
    required this.cantileverLM,
    required this.momentB,
    required this.momentL,
    required this.dPunching,
    required this.dShear,
    required this.dFlexure,
    required this.dRequired,
    required this.thicknessMm,
    required this.dActualMm,
    required this.asMinTotalMm2,
    required this.asB,
    required this.asL,
    required this.asMainProvidedMm2,
    required this.asSecondaryProvidedMm2,
    required this.asSecondaryPercentMm2,
    required this.asShrinkageFloorMm2,
    required this.spacingB,
    required this.spacingL,
    required this.barsB,
    required this.barsL,
    required this.barLengthB,
    required this.barLengthL,
    required this.dowelCount,
    required this.kgMesh,
    required this.kgDowels,
    required this.kgTotal,
    required this.concreteM3,
    required this.leanM3,
    required this.formworkM2,
    required this.excavationM3,
    required this.backfillM3,
    this.punchQaNmm2 = 0,
    this.punchQbNmm2 = 0,
    this.punchQcupNmm2 = 0,
    this.punchGovernedBy = '',
    required this.maxGrossPressure,
    required this.minGrossPressure,
    required this.grossAllowableKPa,
    required this.utilisation,
    required this.availableEmbedmentMm,
    required this.dowelCompressionMm,
    required this.dowelTensionMm,
    required this.dowelInTension,
    required this.anchorageRoute,
    required this.anchorageRouteAr,
    required this.thicknessGoverns,
    required this.depthPunchMm,
    required this.depthShearMm,
    required this.depthFlexureMm,
    required this.anchorageMm,
    required this.dowelEmbedAvailableDepthMm,
    required this.steelGovernsB,
    required this.steelGovernsL,
    required this.columnBMm,
    required this.columnHMm,
    this.mxKNm = 0,
    this.myKNm = 0,
    this.frameMxKNm,
    this.frameMyKNm,
    this.bandShareB = 0,
    this.bandSteelBMm2 = 0,
    this.bandWidthBMm = 0,
    this.bandWidthLMm = 0,
    this.bandShareL = 0,
    this.bandSteelLMm2 = 0,

    required this.kernMm,
    required this.eccentricityRatio,
  });

  final String code;
  final FootingType type;
  final double puKN;
  final double serviceKN;

  /// True when the service load came from the chain rather than from the
  /// project's ratio.
  final bool serviceFromChain;

  /// The crack check of cl. 4-3-2-2 on this footing, or the reason it did not
  /// run. Never a number taken from the ratio without saying so.
  final String crackLine;
  final double exM;
  final double eyM;
  final double netAllowable;

  /// The net allowable the sheet's own single pass uses, on the 600 mm
  /// assumed thickness. Kept so the card can print both.
  final double netAllowableSheet;

  /// How many sizing passes the iteration took. 1 means the adopted thickness
  /// was the assumption and nothing moved.
  int sizingPasses = 1;
  final double sizeBM;
  final double sizeLM;
  final double maxPressure;
  final double cantileverBM;
  final double cantileverLM;
  final double momentB;
  final double momentL;
  final double dPunching;
  final double dShear;
  final double dFlexure;
  final double dRequired;
  final double thicknessMm;
  final double dActualMm;
  final double asMinTotalMm2;
  final double asB;

  /// Eq [6-59] p.6-70: the share of the short-direction steel that belongs to
  /// the central band, and the steel that share means - in mm2, the whole
  /// direction's total and the whole strip's total, not a per-metre rate. The
  /// per-metre rate and the spacing built on it are [bandSpacingBMm] and
  /// [bandBarsB]. Zero when the band was not computed for this footing.
  final double bandShareB;
  final double bandSteelBMm2;
  final double bandShareL;
  final double bandSteelLMm2;
  final double asL;

  /// 6-7-1 item 3, printed p.6-69: the shrinkage and temperature steel sits on
  /// the steel perpendicular to the tension steel and in its plane. These carry
  /// that: the provided area in the direction carrying the bending, the
  /// provided area in the other direction, and the clause's second limb - not
  /// less than 20 % of the main steel.
  ///
  /// The clause's FIRST limb - 0.10 % of the concrete section - is not here on
  /// purpose. Whether «مساحة القطاع الخرسانى» is the one-metre strip at the
  /// footing's thickness or the footing's plan area is a reading of the printed
  /// page nobody has confirmed, and the two differ by orders of magnitude. A
  /// field built on the wrong one would be a number nobody could sanity-check,
  /// so the limb waits for the page and the row says it is waiting.
  final double asMainProvidedMm2, asSecondaryProvidedMm2, asSecondaryPercentMm2;

  /// The clause's first limb: 0.10 % of the concrete section, on a one-metre
  /// strip at the footing's thickness, in mm2/m.
  ///
  /// The clause does not itself print «per linear metre». The unit comes from
  /// two things around it on the page: the line directly above counts «بحد
  /// أدنى عدد ٥ اسياخ قطر ١٢ مم في المتر», and the ratio is of a STEEL section
  /// to a concrete section in the same plane, so the concrete section has to be
  /// the strip that steel sits in - a metre by the thickness. The whole plan
  /// area is horizontal, and a percentage of it is not a steel area at all.
  /// That reading was settled on printed p.6-69 by the citation owner, and the
  /// row says where the unit comes from rather than presenting it as the
  /// clause's own sentence.
  final double asShrinkageFloorMm2;

  /// The greater of the clause's two limbs, which is what governs.
  double get asSecondaryRequiredMm2 =>
      asSecondaryPercentMm2 > asShrinkageFloorMm2
      ? asSecondaryPercentMm2
      : asShrinkageFloorMm2;

  final double spacingB;
  final double spacingL;
  final int barsB;
  final int barsL;

  /// Eq [6-59]'s band as a fixer sets it out: the central strip, of the short
  /// side's width, at its own spacing. The uniform [spacingB]/[spacingL] is
  /// what the rest of the mat gets; these are what the strip gets.
  ///
  /// Kept on the result rather than in the schedule so the schedule, the
  /// drawing and the report cannot print three different spacings for one
  /// strip.
  double get bandSpacingBMm =>
      _bandSpacing(bandSteelBMm2, sizeBM * 1000, spacingB);
  double get bandSpacingLMm =>
      _bandSpacing(bandSteelLMm2, sizeLM * 1000, spacingL);
  // The band's bars are counted over the band's own width, not the whole
  // footing: counting the full width at the band's tighter spacing asked for
  // 18 bars out of the 17 the direction has, and the edge rows fell to zero.
  // The band redistributes the direction's steel; it cannot add to it, so the
  // count is also capped at the direction's own.
  int get bandBarsB =>
      math.min(barsB, _bandCount(bandSteelBMm2, bandWidthBMm * 1000, spacingB));
  int get bandBarsL =>
      math.min(barsL, _bandCount(bandSteelLMm2, bandWidthLMm * 1000, spacingL));

  /// The band's width as cl 6-7-2-2-5 defines it: the short side, or the
  /// column's dimension along the long side plus the footing's thickness,
  /// whichever is greater. Set by the engine, never re-derived here.
  final double bandWidthBMm;
  final double bandWidthLMm;

  /// Whether the band is worth printing as its own row.
  ///
  /// The clause applies at every ratio, but a footing 50 mm out of square gets
  /// a 99% band, and a "band" that takes 15 of the 15 bars leaves a zero-count
  /// edge row - a row that says nothing and cannot be built. The test is the
  /// one the sheet can express: a spacing at least 5 mm tighter than the
  /// uniform one, 5 mm being the step the schedule rounds to. Below that the
  /// two are the same number and the row would be noise.
  bool get hasBandB =>
      bandShareB > 0 && bandShareB < 0.999 && bandSpacingBMm <= spacingB - 5;
  bool get hasBandL =>
      bandShareL > 0 && bandShareL < 0.999 && bandSpacingLMm <= spacingL - 5;

  /// What the two edge zones get once the band has taken its share. The clause
  /// moves steel from the edges to the middle; it does not add steel, so the
  /// edges are left with the remainder at a wider spacing than the uniform
  /// mesh. Drawing the edges at the uniform spacing as well put 23 bars on a
  /// footing that needs 19 and made the band an addition rather than a
  /// redistribution.
  int get bandEdgeBarsB => hasBandB ? math.max(0, barsB - bandBarsB) : barsB;
  int get bandEdgeBarsL => hasBandL ? math.max(0, barsL - bandBarsL) : barsL;

  /// The pitch the edge bars sit at, over the two zones together.
  double get bandEdgeSpacingBMm => _edgeSpacing(
    hasBandB,
    bandEdgeBarsB,
    sizeLM * 1000 - bandWidthBMm,
    spacingB,
  );
  double get bandEdgeSpacingLMm => _edgeSpacing(
    hasBandL,
    bandEdgeBarsL,
    sizeBM * 1000 - bandWidthLMm,
    spacingL,
  );

  double _edgeSpacing(bool banded, int bars, double widthMm, double fallback) {
    if (!banded || bars <= 0 || widthMm <= 0) return fallback;
    return widthMm / bars;
  }

  double _bandSpacing(double steelMm2, double widthMm, double fallback) {
    if (steelMm2 <= 0 || widthMm <= 0) return fallback;
    final perM = steelMm2 / (widthMm / 1000);
    final area = math.pi * footingBarMm * footingBarMm / 4;
    if (perM <= 0) return fallback;
    return math.max(25, (area * 1000 / perM / 5).floor() * 5).toDouble();
  }

  int _bandCount(double steelMm2, double widthMm, double fallback) {
    final spacing = _bandSpacing(steelMm2, widthMm, fallback);
    if (spacing <= 0) return 0;
    return (widthMm / spacing).floor() + 1;
  }

  final double barLengthB;
  final double barLengthL;
  final int dowelCount;
  final double kgMesh;
  final double kgDowels;
  final double kgTotal;
  final double concreteM3;
  final double leanM3;
  final double formworkM2;
  final double excavationM3;
  final double backfillM3;

  /// The punching resistance of 4-2-2-3: both printed equations, the value
  /// that governed after the 1.70 cap, and which of the three it was.
  final double punchQaNmm2;
  final double punchQbNmm2;
  final double punchQcupNmm2;
  final String punchGovernedBy;

  final double maxGrossPressure;
  final double minGrossPressure;

  /// The gross allowable the configuration holds, kN/m2. [utilisation] is the
  /// service gross pressure over this number, so it is the other half of that
  /// comparison: the tab prints these two and nothing else, because a net
  /// allowable against a factored pressure is two different quantities wearing
  /// one heading.
  final double grossAllowableKPa;

  final double utilisation;
  final double availableEmbedmentMm;
  final double dowelCompressionMm;
  final double dowelTensionMm;

  /// Whether the dowel's anchorage was computed in tension. True also when the
  /// state could not be established, because an unknown state takes the longer
  /// route - see [anchorageRoute] for which of the two it was.
  final bool dowelInTension;

  /// Why the dowel's length is what it is, in the clause's own terms. Never
  /// empty: a footing that assumed a state says so here rather than leaving a
  /// number that looks measured.
  final String anchorageRoute;

  /// The same route in Arabic. An engine that hands a screen one sentence and
  /// leaves it to the screen to translate is an engine that hands an Arabic
  /// page an English sentence: the screen has the number, not the rule.
  final String anchorageRouteAr;

  /// Which of the four requirements set the thickness.
  final String thicknessGoverns;

  /// The three depths the design demanded, and the dowel anchorage, so a report
  /// can say which requirement set the thickness instead of claiming a depth
  /// check did when the anchorage is what governed.
  final double depthPunchMm, depthShearMm, depthFlexureMm, anchorageMm;

  /// The thickness less the cover and the bar: what a dowel has below the
  /// column face to be anchored in.
  final double dowelEmbedAvailableDepthMm;

  /// True when the bending requirement exceeded the minimum in that direction.
  final bool steelGovernsB;
  final bool steelGovernsL;
  final double columnBMm;
  final double columnHMm;

  /// The moment the design was made on, as the input carried it.
  final double mxKNm;
  final double myKNm;

  /// The frame analysis's first-storey moment for this column, or null when
  /// no analysis ran. Held beside the design moment, never instead of it.
  final double? frameMxKNm;
  final double? frameMyKNm;

  /// B/6 of the footing: the eccentricity at which one edge reaches zero
  /// stress. This is a GEOMETRIC KERN LIMIT and not cl. 3/6: the clause that
  /// would make it a code limit has not been read yet (the number register
  /// records it as still unread), and a wrong citation is worse than none
  /// because it looks sourced. The arithmetic is statics: on a rectangle the
  /// kern is B/6 in each direction.
  final double kernMm;

  /// Largest applied eccentricity over the kern. Above 1 there is a tension
  /// face, and that face needs the tension anchorage route.
  final double eccentricityRatio;

  /// The applied eccentricity, mm: the ratio above times the kern it is a
  /// ratio of. The tab prints the two numbers of the contact check - this one
  /// and [kernMm] - rather than a ratio a reader has to take on trust.
  double get eccentricityMm => eccentricityRatio * kernMm;

  bool get tensionFace => eccentricityRatio > 1.0;

  /// Required embedment for this footing: the compression route unless a face
  /// is in tension, in which case that face needs the tension route.
  double get requiredEmbedmentMm =>
      tensionFace ? dowelTensionMm : dowelCompressionMm;
  bool get anchorageSatisfied => availableEmbedmentMm >= requiredEmbedmentMm;

  /// What the dowel still needs below the column face when the footing is
  /// thinner than its anchorage: the tail a bent dowel has to state, mm.
  /// Zero means the bar is straight and the footing is deep enough.
  ///
  /// Measured against [dowelEmbedAvailableMm] - the thickness less the cover
  /// and the bar - not against the cantilever: a dowel goes DOWN into the
  /// footing, and the cantilever is how far the bottom bars run out.
  double get dowelTailMm => math.max(0, anchorageMm - dowelEmbedAvailableMm);

  /// The depth the footing gives the dowel below the column face, mm.
  double get dowelEmbedAvailableMm => dowelEmbedAvailableDepthMm;

  bool get dowelBent => dowelTailMm > 0;

  double get footingBarMm => 16;

  bool get fullContact => minGrossPressure >= -1e-6;
  bool get pressureWithinAllowable => utilisation <= 1.0001;

  /// The item ج floor of cl. 4-2-5-1, p 4-51: 40 phi of the bar, or 300 mm,
  /// whichever is greater, for a ribbed bar in compression as well as in
  /// tension. Nothing shortens it - a hook takes no reduction in compression
  /// (Table 4-7, alpha 1.00) and the Eq 4-66 route comes out shorter at the
  /// diameters used here, so the floor governs.
  double get embedmentFloorMm => math.max(40 * footingBarMm, 300);
  bool get embedmentFloorMet => availableEmbedmentMm >= embedmentFloorMm;
  bool get tensionRouteMet => availableEmbedmentMm >= dowelTensionMm;

  String get sizeText =>
      '${sizeBM.toStringAsFixed(2)}×${sizeLM.toStringAsFixed(2)}×'
      '${(thicknessMm / 1000).toStringAsFixed(2)}';
}

/// The whole set, plus the sheet's summary numbers.
/// Whether a footing's dowels anchor in tension.
///
/// Three states, not two. A load outside the kern puts a face in tension, and
/// that face's dowels need the tension length. A load inside the kern does not.
/// A footing with no axial load has no eccentricity to measure - [puKN] of zero
/// makes the moment arms zero, which is not the same as a concentric footing -
/// and an unknown state takes the tension route, because a length that is too
/// long is visible in the detail while a length that is too short is not.
bool dowelAnchorsInTension({
  required double puKN,
  required double eccentricityMm,
  required double halfKernMm,
}) {
  if (puKN == 0) return true;
  return eccentricityMm > halfKernMm;
}

class FootingsDesign {
  FootingsDesign(this.config, this.inputs) {
    // No allowable bearing pressure, no design. Not a design on a zero and not
    // a design on a typical value: the footing's size comes from this number,
    // so without it there is nothing to size.
    if (missing.isNotEmpty) return;
    for (final i in inputs) {
      results.add(_design(i));
    }
  }

  /// What the project has not given the design, named one at a time.
  ///
  /// Every one of these was a literal in this engine until the audit: 250 kPa
  /// from a preliminary table, 30 and 400 from one project's grades, and
  /// 1.44496908375492 from one project's dead/live division. A footing sized on
  /// any of them is a footing for another building, and the numbers come out
  /// plausible - which is why nothing caught it.
  List<String> get missing => [
    if (config.qAllow == null)
      'the allowable bearing pressure from the soil report',
    if (config.foundingDepth == null) 'the founding depth below ground',
    if (config.fcu == null) 'the concrete grade f_cu',
    if (config.fy == null) 'the steel grade f_y',
    if (config.serviceRatio == null)
      'the dead-to-live split the service load is taken with',
  ];

  /// Why there is no design, or null when there is one.
  String? get refusal {
    if (missing.isEmpty) return null;
    final reasons = [
      if (config.qAllow == null)
        'the allowable bearing pressure is not entered: it is read from the '
            'soil report, and no indicative table is filled in for it',
      if (config.foundingDepth == null)
        'the founding depth is not entered: it is the overburden the net '
            'pressure is taken with, and the excavation the quantities are '
            'counted on',
      if (config.fcu == null) 'the concrete grade f_cu is not entered',
      if (config.fy == null) 'the steel grade f_y is not entered',
      if (config.serviceRatio == null)
        'the dead-to-live split is not entered: it comes from the loads, and '
            'this project has not got them',
    ];
    return reasons.join('; ');
  }

  final FootingsConfig config;
  final List<FootingInput> inputs;
  final List<FootingResult> results = [];

  double get totalSteelKg => results.fold(0.0, (s, r) => s + r.kgTotal);
  double get totalConcreteM3 => results.fold(0.0, (s, r) => s + r.concreteM3);
  double get totalExcavationM3 =>
      results.fold(0.0, (s, r) => s + r.excavationM3);
  double get maxThicknessMm =>
      results.isEmpty ? 0 : results.map((r) => r.thicknessMm).reduce(math.max);
  double get worstUtilisation =>
      results.isEmpty ? 0 : results.map((r) => r.utilisation).reduce(math.max);

  /// The design, iterated until the thickness it adopts stops moving.
  ///
  /// The net allowable pressure is the allowable less the weight of the
  /// backfill and of the footing itself, so it depends on the footing's own
  /// thickness: size the footing on a 600 mm assumption, adopt 750, and the
  /// allowable that sized it was too high. The sheet takes the 600 mm value once
  /// and never goes back, which under-sizes any footing that comes out thicker
  /// than the assumption. Here the sizing is repeated on the thickness the last
  /// pass adopted until two passes agree, and [FootingResult.netAllowableSheet]
  /// keeps the sheet's own single-pass number beside it for the comparison.
  FootingResult _design(FootingInput f) {
    if (!config.iterateSizing) return _designAt(f, config.assumedThicknessM);
    var thicknessM = config.assumedThicknessM;
    var result = _designAt(f, thicknessM);
    var passes = 1;
    while (passes < 8) {
      final adopted = result.thicknessMm / 1000;
      if ((adopted - thicknessM).abs() < 0.0005) break;
      thicknessM = adopted;
      result = _designAt(f, thicknessM);
      passes++;
    }
    result.sizingPasses = passes;
    return result;
  }

  FootingResult _designAt(FootingInput f, double thicknessM) {
    final c = config;
    final bM = f.columnBMm / 1000;
    final hM = f.columnHMm / 1000;

    // The service load, from the chain when the chain carries it. The fallback
    // is the sheet's global ratio, kept because it is what sizes every footing
    // today; it is a ratio for one site, so [serviceFromChain] travels with the
    // result and every line that rests on it says which one it used.
    final serviceFromChain = f.psKN != null;
    final service = f.psKN ?? (f.puKN / c.serviceRatio!);
    final ex = f.puKN == 0 ? 0.0 : f.mxKNm / f.puKN;
    final ey = f.puKN == 0 ? 0.0 : f.myKNm / f.puKN;

    final netAllowable =
        c.qAllow! -
        c.soilDensity * c.foundingDepth! -
        (c.concreteDensity - c.soilDensity) * thicknessM;

    final netAllowableSheet =
        c.qAllow! -
        c.soilDensity * c.foundingDepth! -
        (c.concreteDensity - c.soilDensity) * c.assumedThicknessM;

    final ratio = hM == 0 ? 1.0 : hM / bM;
    // A footing is never smaller than the column standing on it, and with no
    // load that floor is the whole size: dividing by a zero area is how this
    // engine used to answer a footing with no load, with a NaN that travelled
    // as far as the bar count.
    final area = math.max(service / math.max(1, netAllowable), bM * hM);
    final preliminaryB = math.sqrt(area / ratio);
    final eccentricityFactor = preliminaryB <= 0
        ? 1.0
        : 1 +
              6 * ex.abs() / preliminaryB +
              6 * ey.abs() / (preliminaryB * ratio);
    final sizeB = _ceilTo(math.sqrt(area * eccentricityFactor / ratio), 0.05);
    final sizeL = _ceilTo(sizeB * ratio, 0.05);

    final maxPressure =
        f.puKN /
        (sizeB * sizeL) *
        (1 + 6 * ex.abs() / sizeB + 6 * ey.abs() / sizeL);
    final cantB = (sizeB - bM) / 2;
    final cantL = (sizeL - hM) / 2;
    final momentB = maxPressure * cantB * cantB / 2;
    final momentL = maxPressure * cantL * cantL / 2;

    // The same cantilevers under the service pressure. The moment is linear in
    // the pressure and the geometry does not move between the two, so this is
    // the same footing under its own service load rather than the ultimate
    // moment scaled by a chosen factor: the pressure itself comes from the
    // service load, and the arm is the same arm the section is built on.
    final servicePressure = f.puKN == 0
        ? 0.0
        : maxPressure * (service / f.puKN);
    final serviceMomentB = servicePressure * cantB * cantB / 2;
    final serviceMomentL = servicePressure * cantL * cantL / 2;

    // Punching resistance, 4-2-2-3, both equations as printed on p.4-28, with
    // the clause's own column-position factor:
    //   4-46-a  qcup = 0.8 lambda_s (alpha d / b0 + 0.2) sqrt(fcu / gamma_c)
    //   4-46-b  qcup = 0.316 lambda_s (0.5 + a/b) sqrt(fcu / gamma_c)
    //   4-46-c  qcup <= 1.70 N/mm2
    // The page prints both equations and never says which governs, so both are
    // computed and the smaller is taken, and the result names which one it was.
    //
    // What was here before: 4-46-b with the fcu and gamma_c term frozen into a
    // literal (so a C25 footing was given a C30 resistance), an extra cap of 1.0
    // on (0.5 + a/b) that the page does not have and that is unsafe above a 3:1
    // column, and a division by beta 1.15/1.30/1.50, which is the flat slab's
    // 6-2-5-7-3 factor and does not belong in a chapter-4 check.
    final alpha = switch (f.type) {
      FootingType.interior => 4.0,
      FootingType.edge => 3.0,
      FootingType.corner => 2.0,
    };
    final aOverB =
        math.min(f.columnBMm, f.columnHMm) / math.max(f.columnBMm, f.columnHMm);
    final root = math.sqrt(c.fcu! / c.gammaC);

    // Punching depth: the size-effect factor is iterated three times, as the
    // sheet does, because qcup depends on d through lambda_s and through
    // alpha*d/b0.
    var dPunch = 0.0;
    var qa = 0.0, qb = 0.0, qcupPunch = 0.0;
    var governedBy = '4-46-a';
    for (var i = 0; i < 3; i++) {
      final lambdaS = math.min(
        1,
        math.pow(1000 / math.max(dPunch, 0.001), 0.25),
      );
      final b0 = 2 * (f.columnBMm + f.columnHMm) + 4 * dPunch;
      qa = 0.8 * lambdaS * (alpha * dPunch / math.max(b0, 1) + 0.2) * root;
      // 4-46-c's first half: the printed inequality qcup <= 0.316 lambda_s
      // sqrt(fcu/gamma_c) is the code's own ceiling on this bracket, and divided
      // through it says [0.5 + a/b] <= 1.0. The cap was dropped as a defect and
      // restored: it is the code.
      qb = 0.316 * lambdaS * math.min(1, 0.5 + aOverB) * root;
      // 4-46-c's second half: the absolute ceiling of 1.70 N/mm2, applied to
      // whichever of 4-46-a and 4-46-b wins.
      const qcupCap = 1.70;
      qcupPunch = math.min(math.min(qa, qb), qcupCap);
      governedBy = qcupPunch == qcupCap
          ? '4-46-c'
          : (qa <= qb ? '4-46-a' : '4-46-b');
      dPunch = _punchDepth(
        maxPressure / 1000,
        qcupPunch,
        f.columnBMm,
        f.columnHMm,
        sizeB * sizeL * 1000000,
      );
    }
    final dShear =
        maxPressure *
        math.max(cantB, cantL) /
        (0.16 * math.sqrt(c.fcu! / c.gammaC) + maxPressure / 1000);
    final dFlexure = math.sqrt(
      math.max(momentB, momentL) * 1000000 / (c.kLimit * c.fcd * 1000),
    );
    final dRequired = [dPunch, dShear, dFlexure].reduce(math.max);

    // The dowel's anchorage, in the state its bar is actually in.
    //
    // cl 4-2-5-1, Eq [4-66] on printed p.4-50, computes the length from the
    // bar's state: beta is 0.75 for a deformed bar in tension and 0.45 in
    // compression (Table 4-8, printed p.4-53). At fy 420 and fcu 30 that is
    // 51 phi against 30.6 phi - a difference of 20 phi, 320 mm on a 16 mm bar.
    //
    // This used to read "cl 4-2-5-1". The clause prints its parts as letters,
    // not numbers - the footnote under table 4-9 on p.4-53 says "مع مراعاة ما جاء
    // بالبند (4-2-5-1-c)" - so 4-2-5-1 is not a number the print contains, and
    // the citation is 4-2-5-1 with the item named in words where it matters.
    //
    // The 40 phi of table 4-9's compression column (p.4-53) sits above the
    // compression number at every normal grade - 40 at fcu 20 to 45 for fy 400
    // and 420 - which is why that column prints a flat 40: it IS the floor of
    // cl 4-2-5-1-ج (p.4-51), not a bond calculation. So the compression answer
    // for a deformed bar at fy 420 is 40 phi, and the floor is the value.
    //
    // The state comes from the footing, not from an assumption: a footing whose
    // load falls outside the kern has a tension face, and its dowels are in
    // tension. Two things are not known here and both take the tension route:
    // an eccentricity that cannot be computed because there is no axial load to
    // divide by (puKN == 0 makes ex and ey zero, which is not the same as a
    // concentric footing), and a ratio that lands exactly on the kern. A length
    // that is too long is visible in the detail; a length that is too short is
    // not, and it fails in the direction nobody inspects.
    final eccentricityKnown = f.puKN != 0;
    final dowelInTension = dowelAnchorsInTension(
      puKN: f.puKN,
      eccentricityMm: math.max(ex.abs(), ey.abs()),
      halfKernMm: math.min(sizeB, sizeL) / 6,
    );
    final anchorageRoute = !eccentricityKnown
        ? 'tension, assumed: there is no axial load to measure an eccentricity '
              'from, so the footing has no known compression face (cl 4-2-5-1, '
              'Eq 4-66, p.4-50; beta 0.75 in tension, Table 4-8, p.4-53)'
        : dowelInTension
        ? 'tension: the load falls outside the kern, so the dowel is in '
              'tension (cl 4-2-5-1, Eq 4-66, p.4-50; beta 0.75, Table 4-8, '
              'p.4-53)'
        : 'compression: the load falls inside the kern, so the dowel is in '
              'compression and the 40 phi floor of cl 4-2-5-1-ج, p.4-51, '
              'governs';
    final anchorageRouteAr = !eccentricityKnown
        ? 'شد، افتراضاً: مفيش حمل محوري تتقاس منه اللامركزية، فمفيش وش ضغط '
              'معروف للقاعدة (البند ٤-٢-٥-١، معادلة ٤-٦٦، ص.٤-٥٠؛ β = ٠٫٧٥ في '
              'الشد، جدول ٤-٨، ص.٤-٥٣)'
        : dowelInTension
        ? 'شد: الحمل واقع برّه نواة المقطع، فوتد العمود في شد (البند ٤-٢-٥-١، '
              'معادلة ٤-٦٦، ص.٤-٥٠؛ β = ٠٫٧٥، جدول ٤-٨، ص.٤-٥٣)'
        : 'ضغط: الحمل واقع جوّه نواة المقطع، فوتد العمود في ضغط، وأرضية 40φ من '
              'البند ٤-٢-٥-١-ج، ص.٤-٥١، هي الحاكمة';
    final anchorage = math.max(
      c.dowelCompressionMm,
      developmentLengthMm(
        phiMm: c.columnBarMm,
        fy: c.fy!,
        fcu: c.fcu!,
        surface: BarSurface.deformed,
        tension: dowelInTension,
      ),
    );

    // The thickness is NOT sized by an anchorage length. cl 6-7-1, printed
    // p.6-69, says a reinforced footing is at least 300 mm, not less than the
    // smaller column dimension, and enough for punching and shear - and it
    // says nothing about anchoring a dowel. The 40 phi of cl 4-2-5-1-ج, p.4-51
    // is a floor on the BAR's anchorage, not on the concrete, and it used to
    // be a term in this list: it put the sample footings at 714 mm, where the
    // clause gives 400.
    //
    // The dowel's 40 phi does not disappear - it becomes a detailing output.
    // [FootingResult.dowelEmbedRequiredMm] is what the bar needs below the
    // column face, [FootingResult.dowelEmbedAvailableMm] is what the footing
    // gives it, and [FootingResult.dowelTailMm] is the tail the detail has to
    // state when the footing is thinner. A thicker footing is not the answer to
    // a bar that needs a bend.
    final thickness = [
      300.0,
      math.min(f.columnBMm, f.columnHMm),
      c.minThicknessMm,
      _ceilTo(dRequired + c.coverMm + c.barDepthMm, c.minThicknessStep),
    ].reduce(math.max);
    final dActual = thickness - c.coverMm - c.barDepthMm;

    // cl. 6-7-1 item 2, p.6-69: the clause divides on the STEEL TYPE and on f_cu, and
    // it does not divide on f_y. Mild steel: 0.25% of the gross concrete area.
    // High-strength (ribbed) steel: 0.15% at f_cu <= 30 rising to 0.18% at
    // f_cu >= 40, linear between. Plus 5 bars of 12 mm per metre, 565 mm2.
    //
    // This screen has no steel-type input, so f_y <= 280 stands in for mild
    // steel. That is the app's assumption, not the clause's wording, and it is
    // named here rather than left silent.
    //
    // A term `max(0.0025 * 240 / f_y, 0.0015)` used to sit first in this list.
    // It is in no clause: 0.0025 * 240 is the mild-steel percentage times the
    // mild-steel yield, and dividing it by f_y reproduces 0.25% only at f_y 240
    // and 0.15% at f_y 400, i.e. it hid the f_cu ramp behind a formula that
    // looked like a clause. It never governed outside 280 < f_y < 400, where it
    // asked up to a third more steel than the clause (0.200% against 0.150% at
    // f_y 300, f_cu 25). Removed; the clause term below is the whole of it.
    final asMinTotalMm2 = [
      // k * 1000 * d / f_y, kept because the workbook's Inputs block carries
      // it. It is NOT a footing clause and it is not the slab clause either:
      // printed p.6-6 (PDF 200) gives the slab minimum as percentages
      // (0.15% / 0.18% of the effective section, 0.25% for plain steel, and
      // five 12 mm bars per metre) under 6-2-1-3-2, and 6-3-1-6 - the number
      // this term used to be cited to - carries analysis assumptions on p.6-2.
      // So the term stands here as an app assumption with no clause behind it,
      // and it does not govern at any config in the sheet's range.
      c.slabK * 1000 * dActual / c.fy!,
      (c.fy! <= 280
              ? c.muMinPlain
              : c.muMinDeformed +
                    0.003 * math.min(10, math.max(0, c.fcu! - 30))) /
          100 *
          1000 *
          thickness,
      5 * math.pi * 12 * 12 / 4,
    ].reduce(math.max);

    double flexuralSteel(double moment) {
      if (moment <= 0) return 0;
      final disc = dActual * dActual - 2 * moment * 1000000 / (c.fcd * 1000);
      return c.fcd * 1000 * (dActual - math.sqrt(math.max(0, disc))) / c.fyd;
    }

    final asB = math.max(flexuralSteel(momentB), asMinTotalMm2);
    final asL = math.max(flexuralSteel(momentL), asMinTotalMm2);
    // Eq [6-59] p.6-70 bands the SHORT direction's steel, and only that one:
    // the central band is a strip of the short side's width, and the bars in
    // it are the ones running parallel to the short side. Banding both
    // directions put a "band" of width 3500 on a 3500-long footing - the whole
    // footing, drawn as a densified column down its middle, which is not what
    // the clause says and not what a fixer would build.
    final bandIsB = sizeB <= sizeL;
    const noBand = (
      share: 0.0,
      bandMm2: 0.0,
      uniformBandMm2: 0.0,
      ratio: 1.0,
      under: false,
    );
    // asB and asL are mm2 PER METRE - the spacing comes from them directly.
    // [footingBandSteel] takes the total steel in the direction, so the
    // per-metre figure is multiplied by the length of the side the bars are
    // distributed along first. Passing the per-metre figure was a real error:
    // it made the band's steel a share of one metre instead of a share of the
    // whole direction, and the strip came out at 490 mm spacing against a
    // uniform 185 - a band looser than the mesh it was supposed to densify.
    // The band's width, cl 6-7-2-2-5: the short side, or the column dimension
    // parallel to the long direction plus the footing's thickness, whichever is
    // greater. The column's dimension along the long side is h when the footing
    // is sized 1:h/b, which is the engine's own ratio.
    final bandWidthB = math.max(sizeB * 1000, f.columnHMm + thickness);
    final bandWidthL = math.max(sizeL * 1000, f.columnBMm + thickness);
    final bandB = bandIsB
        ? footingBandSteel(
            asTotalMm2: asB * sizeL,
            longMm: sizeL * 1000,
            bandWidthMm: bandWidthB,
          )
        : noBand;
    final bandL = bandIsB
        ? noBand
        : footingBandSteel(
            asTotalMm2: asL * sizeB,
            longMm: sizeB * 1000,
            bandWidthMm: bandWidthL,
          );
    final barArea = math.pi * c.footingBarMm * c.footingBarMm / 4;
    // The 200 mm cap is PRACTICE, not a clause. It was cited to 6-2-1-3-4-a
    // p.6-9, which is a slab clause, and no footing clause prints a spacing cap:
    // a footing sheet that cites one is borrowing a number from another chapter.
    // It stays because it is a good practice and stricter than the code, and it
    // is labelled here as what it is: PRACTICE - no footing clause caps bar
    // spacing in section 6-7, and this number is the app's own.
    //
    // 6-7-1 «اعتبارات عامة» p.6-69 DOES have numbered items 1 to 5 - the comment
    // here used to say it had none, which was wrong and was the reason the rule
    // below went unapplied. Item 3 is the shrinkage and temperature steel:
    // 0.10% and not less than 20 % of the main steel. Item 2 is the five bars
    // of 12 mm per metre, which asMinTotalMm2 already carries.
    //
    // So the secondary direction is held to a quarter of the main one below,
    // instead of being given the same minimum and left there.
    final (asBFinal, asLFinal) = quarterOfEachOther(asB, asL);
    // The tension steel is the one carrying the larger area, and the clause puts
    // the shrinkage steel perpendicular to it, so the other direction is the
    // secondary one. Read off the two areas after the quarter clamp, so the row
    // reports the steel the schedule actually carries.
    final mainIsB = asBFinal >= asLFinal;
    final asMain = mainIsB ? asBFinal : asLFinal;
    final asSecondary = mainIsB ? asLFinal : asBFinal;
    final spacingB = _floorTo(math.min(200, barArea * 1000 / asBFinal), 5);
    final spacingL = _floorTo(math.min(200, barArea * 1000 / asLFinal), 5);
    final barsB = ((sizeL * 1000 - 2 * c.coverMm) / spacingB).floor() + 1;
    final barsL = ((sizeB * 1000 - 2 * c.coverMm) / spacingL).floor() + 1;
    final barLengthB =
        sizeB - 2 * c.coverMm / 1000 + 2 * 12 * c.footingBarMm / 1000;
    final barLengthL =
        sizeL - 2 * c.coverMm / 1000 + 2 * 12 * c.footingBarMm / 1000;

    final kgMesh =
        (barsB * barLengthB + barsL * barLengthL) *
        c.footingBarMm *
        c.footingBarMm /
        162.2;
    final kgDowels =
        f.dowelCount *
        ((thickness - c.coverMm - 2 * c.footingBarMm) / 1000 +
            12 * c.columnBarMm / 1000) *
        c.columnBarMm *
        c.columnBarMm /
        162.2;

    final concrete = sizeB * sizeL * thickness / 1000;
    final lean = (sizeB + 0.2) * (sizeL + 0.2) * c.leanThicknessM;
    final formwork = 2 * (sizeB + sizeL) * thickness / 1000;
    final excavation =
        (sizeB + 2 * c.workingSpaceM) *
        (sizeL + 2 * c.workingSpaceM) *
        c.foundingDepth!;
    final backfill = math.max(
      0.0,
      excavation -
          concrete -
          lean -
          bM *
              hM *
              math.max(
                0,
                c.foundingDepth! - thickness / 1000 - c.leanThicknessM,
              ),
    );

    final selfWeight =
        c.concreteDensity * thickness / 1000 +
        c.soilDensity * (c.foundingDepth! - thickness / 1000);
    final pressureFactor = 6 * ex.abs() / sizeB + 6 * ey.abs() / sizeL;
    final minGross =
        service / (sizeB * sizeL) * (1 - pressureFactor) + selfWeight;
    final maxGross =
        service / (sizeB * sizeL) * (1 + pressureFactor) + selfWeight;

    // The crack check, on the worst of the two cantilever moments under the
    // service pressure. It refuses by name for each missing input, and when the
    // service load itself came from the project's ratio it says that too: a
    // crack width computed on an approximated service load is a review, not a
    // pass.
    var crackText = '';
    if (c.crackSection == null) {
      crackText =
          'REVIEW | footing ${f.code}: crack width not checked. Exposure '
          'section is not set (Table 4-11 of cl. 4-3-2-2); the mildest section is '
          'not assumed for a footing under ground';
    } else if (c.ecMpa == null) {
      crackText =
          'REVIEW | footing ${f.code}: crack width not checked. Ec '
          '(N/mm2) has no source in the app yet, and it is not defaulted';
    } else if (f.psKN == null) {
      crackText =
          'REVIEW | footing ${f.code}: crack width not checked. The '
          'service axial load of this footing is not in the chain, and it is not '
          'taken from the project\'s ratio here';
    } else {
      final serviceMoment = math.max(serviceMomentB, serviceMomentL);
      if (serviceMoment <= 0) {
        crackText =
            'REVIEW | footing ${f.code}: crack width not checked. There '
            'is no service moment on this footing';
      } else {
        final barCount = asB <= 0
            ? 0
            : (asB / (3.141592653589793 * c.footingBarMm * c.footingBarMm / 4))
                  .round();
        if (barCount <= 0) {
          crackText =
              'REVIEW | footing ${f.code}: crack width not checked. The '
              'steel is zero, so there is no section to check';
        } else {
          final r = crackCheckForRectangularSection(
            section: c.crackSection!,
            bMm: 1000,
            hMm: thicknessM * 1000,
            coverMm: c.coverMm,
            barDiaMm: c.footingBarMm,
            barCount: barCount,
            fcu: c.fcu!,
            fy: c.fy!,
            serviceMomentKnm: serviceMoment,
            ecMpa: c.ecMpa!,
          );
          crackText = crackLine(r);
        }
      }
    }

    return FootingResult(
      code: f.code,
      crackLine: crackText,
      serviceFromChain: serviceFromChain,
      type: f.type,
      puKN: f.puKN,
      serviceKN: service,
      exM: ex,
      eyM: ey,
      netAllowable: netAllowable,
      netAllowableSheet: netAllowableSheet,
      sizeBM: sizeB,
      sizeLM: sizeL,
      maxPressure: maxPressure,
      cantileverBM: cantB,
      cantileverLM: cantL,
      momentB: momentB,
      momentL: momentL,
      dPunching: dPunch,
      dShear: dShear,
      dFlexure: dFlexure,
      dRequired: dRequired,
      thicknessMm: thickness,
      dActualMm: dActual,
      asMinTotalMm2: asMinTotalMm2,
      // train's quarter-of-each-other rule runs on the base areas, and the
      // banded steel is a separate quantity printed beside them, so the two
      // meet here: the final areas as train computes them, the band fields as
      // this commit adds them.
      asB: asBFinal,
      asL: asLFinal,
      asMainProvidedMm2: asMain,
      asSecondaryProvidedMm2: asSecondary,
      asSecondaryPercentMm2: 0.20 * asMain,
      asShrinkageFloorMm2: 0.0010 * 1000 * thickness,
      bandShareB: bandB.share,
      bandSteelBMm2: bandB.bandMm2,
      bandWidthBMm: bandWidthB,
      bandWidthLMm: bandWidthL,
      bandShareL: bandL.share,
      bandSteelLMm2: bandL.bandMm2,
      spacingB: spacingB,
      spacingL: spacingL,
      barsB: barsB,
      barsL: barsL,
      barLengthB: barLengthB,
      barLengthL: barLengthL,
      dowelCount: f.dowelCount,
      kgMesh: kgMesh,
      kgDowels: kgDowels,
      kgTotal: kgMesh + kgDowels,
      concreteM3: concrete,
      leanM3: lean,
      formworkM2: formwork,
      excavationM3: excavation,
      backfillM3: backfill,
      punchQaNmm2: qa,
      punchQbNmm2: qb,
      punchQcupNmm2: qcupPunch,
      punchGovernedBy: governedBy,
      maxGrossPressure: maxGross,
      minGrossPressure: minGross,
      grossAllowableKPa: c.qAllow!,
      utilisation: maxGross / c.qAllow!,
      availableEmbedmentMm: math.min(cantB, cantL) * 1000 - c.coverMm,
      dowelCompressionMm: c.dowelCompressionMm,
      dowelTensionMm: c.dowelTensionMm,
      dowelInTension: dowelInTension,
      anchorageRoute: anchorageRoute,
      anchorageRouteAr: anchorageRouteAr,
      depthPunchMm: dPunch,
      depthShearMm: dShear,
      depthFlexureMm: dFlexure,
      // The dowel's own length, kept on the result as a DETAIL: what the bar
      // needs below the column face. It is not a thickness candidate - cl
      // 6-7-1 sets the thickness and says nothing about anchorage.
      anchorageMm: anchorage,
      dowelEmbedAvailableDepthMm: thickness - c.coverMm - c.barDepthMm,
      thicknessGoverns: _thicknessGoverns(
        dPunch,
        dShear,
        dFlexure,
        thickness,
        f,
        c,
      ),
      steelGovernsB: asB > asMinTotalMm2 + 1e-9,
      steelGovernsL: asL > asMinTotalMm2 + 1e-9,
      columnBMm: f.columnBMm,
      columnHMm: f.columnHMm,
      mxKNm: f.mxKNm,
      myKNm: f.myKNm,
      frameMxKNm: f.frameMxKNm,
      frameMyKNm: f.frameMyKNm,
      kernMm: math.min(sizeB, sizeL) * 1000 / 6,
      eccentricityRatio:
          (math.max(ex.abs(), ey.abs()) / (math.min(sizeB, sizeL) / 6)),
    );
  }

  static String _thicknessGoverns(
    double punch,
    double shear,
    double flex,
    double thickness,
    FootingInput f,
    FootingsConfig c,
  ) {
    // Anchorage is not a candidate: cl 6-7-1 (p.6-69) sizes the footing on
    // 300 mm, the column section, punching and shear, and cl 4-2-5-1-ج sizes
    // the BAR. A footing made thicker to satisfy a bar's anchorage is the rule
    // of one clause applied to the subject of another.
    final terms = <String, double>{
      'punching': punch,
      'shear': shear,
      'flexure': flex,
      'minimum': math.max(
        300,
        math.max(c.minThicknessMm, math.min(f.columnBMm, f.columnHMm)),
      ),
    };
    final win = terms.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return win.key;
  }
}

double _ceilTo(double v, double step) => (v / step).ceilToDouble() * step;
double _floorTo(double v, double step) => (v / step).floorToDouble() * step;

/// The punching depth from one iteration of the sheet's equation:
/// q (Area - (b+d)(h+d)) = q_cup (2(b+h) + 4d) d, solved for d.
double _punchDepth(
  double pressure,
  double qCup,
  double b,
  double h,
  double area,
) {
  final perimeter = b + h;
  final columnArea = b * h;
  final a = pressure + 4 * qCup;
  final bb = perimeter * (pressure + 2 * qCup);
  final cc = pressure * (area - columnArea);
  final disc = bb * bb + 4 * a * cc;
  if (disc <= 0 || a == 0) return 0;
  return (-bb + math.sqrt(disc)) / (2 * a);
}

/// A sample project: twelve footings with his build334 numbers.
///
/// This is not a design of anybody's file. It exists for the engine's own
/// parity tests and for a screen that has nothing else to show, and it is named
/// a sample so that nothing can mistake it for the user's footings - which is
/// exactly what happened while it was called the workbook's state.
/// The reference case's own config, named so nothing can mistake it for a
/// default: 250 kPa and 30/400 are what his workbook's project carried, and the
/// ratio is the division its loads gave. A project reads its own; this is the
/// parity sample's, and it says so.
const FootingsConfig sampleFootingsConfig = FootingsConfig(
  qAllow: 250,
  // The sheet's own founding depth, named here as the sample's: the parity
  // numbers (F1 at 714) are computed at it, and it is not a default the app
  // falls back to.
  foundingDepth: 1.5,
  fcu: 30,
  fy: 400,
  serviceRatio: 1.44496908375492,
);

FootingsDesign sampleFootings([FootingsConfig config = sampleFootingsConfig]) =>
    FootingsDesign(config, [
      FootingInput(
        code: 'F1',
        type: FootingType.of(3),
        puKN: 1041.055854985,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 31.254114583,
        myKNm: 50.164336458,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F2',
        type: FootingType.of(2),
        puKN: 1879.864863386,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 42.296959426,
        myKNm: 42.296959426,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F3',
        type: FootingType.of(3),
        puKN: 1041.055854985,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 31.254114583,
        myKNm: 50.164336458,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F4',
        type: FootingType.of(2),
        puKN: 1648.087902612,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 37.081977809,
        myKNm: 61.074947917,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F5',
        type: FootingType.of(1),
        puKN: 2633.752911597,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 65.843822790,
        myKNm: 65.843822790,
        dowelCount: 10,
      ),
      FootingInput(
        code: 'F6',
        type: FootingType.of(2),
        puKN: 1648.087902612,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 37.081977809,
        myKNm: 61.074947917,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F7',
        type: FootingType.of(2),
        puKN: 1648.087902612,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 37.081977809,
        myKNm: 61.074947917,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F8',
        type: FootingType.of(1),
        puKN: 2633.752911597,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 65.843822790,
        myKNm: 65.843822790,
        dowelCount: 10,
      ),
      FootingInput(
        code: 'F9',
        type: FootingType.of(2),
        puKN: 1648.087902612,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 37.081977809,
        myKNm: 61.074947917,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F10',
        type: FootingType.of(3),
        puKN: 1041.055854985,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 31.254114583,
        myKNm: 50.164336458,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F11',
        type: FootingType.of(2),
        puKN: 1879.864863386,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 42.296959426,
        myKNm: 42.296959426,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F12',
        type: FootingType.of(3),
        puKN: 1041.055854985,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 31.254114583,
        myKNm: 50.164336458,
        dowelCount: 8,
      ),
    ]);

/// The non-square footing the sample sets are missing.
///
/// Every footing in [sampleFootings] and [hisFootings] is square, because every
/// column in them is square and the footing's size ratio is the column's
/// h/b. So Eq [6-59], the banded short-direction steel, was never exercised by
/// the app's own data: a 33% shortfall in the middle strip survived in the code
/// with nothing in the project to show it. This set is the case that shows it,
/// and it stays in the fixtures so the next person cannot miss it.
///
/// 300 x 600 column, 1200 kN: the footing comes out 1.75 x 3.50, the strip
/// carries 2B/(A+B) = 67% of the B steel at its own spacing.
/// The two banded footings this file's fixture is built on.
///
/// The config used to be `const FootingsConfig(qAllow: 200)`, which carries no
/// grades, no founding depth and no dead-to-live split. The engine refuses a
/// design without them, and it has said so since those inputs were made
/// required - so the fixture returned a design with no results at all, and
/// every test that read a banded footing out of it threw `Bad state: No
/// element`. The config below is the sample's own, with the same bearing
/// pressure the fixture was built at, so the numbers the fixture was designed
/// to exercise are the numbers it still produces.
const FootingsConfig bandFootingsConfig = FootingsConfig(
  qAllow: 200,
  foundingDepth: 1.5,
  fcu: 30,
  fy: 400,
  serviceRatio: 1.44496908375492,
);

FootingsDesign bandFootings([
  FootingsConfig config = bandFootingsConfig,
]) => FootingsDesign(config, [
  // FB1: the band when the SHORT SIDE governs its width. 2500 kN on a 300 x
  // 600 column at 200 kPa gives 2.45 x 4.90 x 650, with flexure in charge of
  // the steel - which is what makes the band bite: at the minimum steel the
  // 200 mm cap governs the uniform spacing and the clause's share of it comes
  // out looser than the cap, so there is no band to print. The first version of
  // this fixture was 1200 kN, and it stopped banding the moment the thickness
  // became the clause's instead of the anchorage's.
  FootingInput(
    code: 'FB1',
    type: FootingType.interior,
    puKN: 2500,
    columnBMm: 300,
    columnHMm: 600,
    mxKNm: 125,
    myKNm: 50,
  ),
  // FB2 is the other side of the band's width rule: a 900 x 1800 column with a
  // footing thick enough that the column's dimension plus the thickness is
  // wider than the footing's short side. There the band is not B, the share is
  // not 67%, and a code that printed 2B/(A+B) as a constant would be wrong on
  // the drawing.
  FootingInput(
    code: 'FB2',
    type: FootingType.interior,
    puKN: 2000,
    columnBMm: 900,
    columnHMm: 1800,
    mxKNm: 60,
    myKNm: 20,
  ),
]);

/// His twelve footings, exactly as his Footings sheet carries them (rows 11 to
/// 34 of build b432: columns E, F, G, H, I and AP).
///
/// These are the reference case, not the model's footings. The axial the app
/// hands a column today is not his axial, so a footing sized from the model
/// comes out at about half his area, and a sheet of those would be worse than no
/// sheet. This set is what the engine reproduces his summary from: 79.56 m2,
/// 56.806 m3 reinforced, 9.228 m3 plain, 1.749 t, 180.9 m3 excavation,
/// 112.873 m3 backfill, 87.394 m2 formwork, 0.442 of the plan.
FootingsDesign hisFootings([FootingsConfig config = sampleFootingsConfig]) =>
    FootingsDesign(config, [
      FootingInput(
        code: 'F1',
        type: FootingType.of(3),
        puKN: 949.7414,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 54.2347,
        myKNm: 80.3542,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F2',
        type: FootingType.of(2),
        puKN: 1997.8182,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 63.1329,
        myKNm: 44.9509,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F3',
        type: FootingType.of(3),
        puKN: 949.7414,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 53.8278,
        myKNm: 80.3542,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F4',
        type: FootingType.of(2),
        puKN: 1632.8653,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 40.8216,
        myKNm: 100.683,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F5',
        type: FootingType.of(1),
        puKN: 2872.9026,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 71.8226,
        myKNm: 71.8226,
        dowelCount: 12,
      ),
      FootingInput(
        code: 'F6',
        type: FootingType.of(2),
        puKN: 1632.8653,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 40.8216,
        myKNm: 100.683,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F7',
        type: FootingType.of(2),
        puKN: 1632.8653,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 40.8216,
        myKNm: 100.496,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F8',
        type: FootingType.of(1),
        puKN: 2865.0276,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 71.6257,
        myKNm: 71.6257,
        dowelCount: 12,
      ),
      FootingInput(
        code: 'F9',
        type: FootingType.of(2),
        puKN: 1632.8653,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 40.8216,
        myKNm: 100.496,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F10',
        type: FootingType.of(3),
        puKN: 949.7414,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 54.2347,
        myKNm: 80.3274,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F11',
        type: FootingType.of(2),
        puKN: 1988.8932,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 64.0633,
        myKNm: 44.7501,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F12',
        type: FootingType.of(3),
        puKN: 949.7414,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 53.8278,
        myKNm: 80.3274,
        dowelCount: 8,
      ),
    ]);

/// The footings of a building, from the model's own columns.
///
/// Each footing takes its column's numbers at the base: the ground-floor group's
/// axial (the accumulated load down to the base, not one storey's reaction), its
/// two moments, its section and its bar count, because the dowels continue the
/// column's bars. The groups run from the ground up, so the ground group is the
/// first one, not the last.
FootingsDesign footingsForModel(
  BuildingModel model, {
  FootingsConfig config = const FootingsConfig(),
  // The cover the columns inside this are designed at. The footings stand on
  // those columns, and a column designed on the engine's own 25 mm is a column
  // for another building: the caller hands in the project's, the way it hands
  // in the grades and the lateral cases.
  CoverInputs covers = const CoverInputs(),
  // The lateral cases the column design inside this takes. Empty keeps the
  // design on gravity, which is what a project with no seismic case gets; a
  // project that has one gets the same sections here as on the column screen,
  // because the two are one design and not two.
  List<LateralCase> lateralCases = const [],
}) {
  // The footings stand on the columns, and the columns are designed on the
  // project's grades. This used to call modelColumnDesign with its default
  // config, which now refuses - a column with no grade has no design - and the
  // footing set came back empty without saying why. The grades come from the
  // footings' own config, which is the same project.
  final design = modelColumnDesign(
    model,
    ColumnsConfig(
      fcu: config.fcu,
      fy: config.fy,
      coverMm: covers.columnMm,
      fireHours: covers.fireHours,
      seismicCaseComputed: lateralCases.any((c) => c.isSeismic),
    ),
    const {},
    null,
    null,
    const {},
    null,
    lateralCases,
  );
  final inputs = <FootingInput>[];
  for (var k = 0; k < design.locations.length; k++) {
    final loc = design.locations[k];
    if (!loc.active) continue;
    final rows = k < design.byLocation.length ? design.byLocation[k] : const [];
    if (rows.isEmpty) continue;
    final ground = rows.first;
    inputs.add(
      FootingInput(
        code: 'C${loc.id}-G1',
        type: FootingType.of(loc.type.code),
        puKN: ground.puKN,
        columnBMm: ground.bMm,
        columnHMm: ground.hMm,
        mxKNm: ground.mxKNm,
        myKNm: ground.myKNm,
        dowelCount: ground.barCount,
      ),
    );
  }
  return FootingsDesign(config, inputs);
}
