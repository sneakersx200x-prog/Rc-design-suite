// Seismic actions - ECP 201 (2012), chapter 8, from the zone to the base shear,
// then the P-Delta stability coefficient, the foundation's response factor, the
// two global stability checks and the per-element actions.
//
// 203 has no seismic load chapter: clause 6-8-1 p.6-78 sends the loads to 201
// and keeps the detailing for itself. So every number here is 201 chapter 8,
// and the one thing taken from 203 is the load combination (3-2-1-1 branch b,
// p.3-2 to 3-4) and the 0.85 discount on R for a frame detailed below the
// limited-ductility rules (6-8-2-1 p.6-81).
//
// The module returns nothing when a gate fails. A missing input is not zero and
// not a default: it is named, and the run stops where the number would have
// been invented. The gates are the ones the chapter states, in the order of
// their effect, and the worst of them is a building that is not permitted.
//
// Pure Dart: no Flutter import, so it runs and is tested on its own.

import 'dart:math' as math;

import 'seismic_zones.dart';
import 'seismic_detailing.dart';
import 'frame3_for_model.dart';

/// Table (8-3) p.123: the soil class. The type (1) and type (2) rows of the
/// same class are different numbers - class C has T_C 0.25 in type (1) and 0.6
/// in type (2) - so the type is a key, not a detail.
enum SoilClass { a, b, c, d, e }

/// Clause 8-4-2-1-3 p.120: type (1) for the whole country, type (2) for the
/// Mediterranean coast within 40 km. The print says "both" for the coast and
/// the figure's title gives type (2) to the coast alone; a coastal site is run
/// on both and the worse one is reported.
enum SpectralType { type1, type2 }

/// Table (8-9) p.149. It sets the importance factor and, from table (8-10)
/// p.154, the drift multiplier - one answer, two numbers.
enum ImportanceGroup { i, ii, iii, iv }

/// The building's use. It sets psi_EI for the seismic mass (table 8-7 p.134)
/// and alpha for the combination (203 p.3-3). The two lists split the same way,
/// so one answer feeds both - and neither has a default: alpha 0.25 on a
/// hospital halves the live load in the seismic combination.
enum BuildingUse { residential, general, longTerm }

/// Table (8-8) p.155, one value per row of the table. Only the moment frames
/// row has two levels, and only that row asks the ductility question.
enum StructuralSystem {
  bearingWallsRcShearWalls(4.5, 'حوائط حاملة — حوائط قص خرسانة مسلحة'),
  bearingWallsReinforcedMasonry(3.5, 'حوائط حاملة — مباني مسلحة'),
  bearingWallsUnreinforcedMasonry(2.0, 'حوائط حاملة — مباني غير مسلحة'),
  simpleFramesRcShearFrames(5.0, 'إطارات بسيطة — إطارات قص خرسانة مسلحة'),
  simpleFramesReinforcedMasonryWalls(4.5, 'إطارات بسيطة — حوائط مباني مسلحة'),
  simpleFramesBracedFrames(4.5, 'إطارات بسيطة — إطارات بشكالات'),
  momentFrames(null, 'إطارات فراغية مقاومة للعزوم'),
  dualSystemRigidityShare(6.0, 'نظام مركب — حالة 1 (مشاركة بالجساءة)'),
  dualSystemWallsAloneOrFramesQuarter(5.0, 'نظام مركب — حالتا 2 و3'),
  latticeTowers(3.0, 'أبراج شبكية'),
  minaretsChimneysSilos(3.5, 'مآذن ومداخن وصوامع');

  const StructuralSystem(this.r, this.label);

  /// R from table (8-8) p.155, or null where the row has two levels and the
  /// ductility decides between them.
  final double? r;
  final String label;

  bool get hasDuctilityLevels => this == StructuralSystem.momentFrames;
}

/// The three states of a frame's detailing. 201's table (8-8) prints two
/// (adequate 7.0, limited 5.0); 203 6-8-2-1 p.6-81 adds the third, a frame
/// that meets neither set of rules, at 0.85 of the limited value.
enum DuctilityLevel { adequate, limited, belowLimited }

/// Where the fundamental period came from. A code formula (annex 8-b) carries
/// no modal mass; a period out of an analysis is only admissible with the
/// participating mass of clause 8-4-2-6 p.126.
enum PeriodSource { codeFormula, analysis }

/// Table (8-4) p.123: the spectrum's damping correction. It enters the elastic
/// spectrum only - the design spectrum divides by R and carries no eta.
///
/// The run in this file never calls the elastic or the vertical spectrum, so
/// this correction has no path into any number here. [SeismicInput] carried a
/// `material` field for it until this build; a field that changes nothing is a
/// field the next screen will offer and a reader will trust, so it was removed
/// rather than wired to nothing. The enum stays for the elastic spectrum when
/// it is built.
enum StructuralMaterial {
  steelWelded(1.20, 1.00),
  steelBolted(1.05, 0.75),
  reinforcedConcrete(1.00, 0.70),
  prestressedConcrete(1.05, 0.75),
  reinforcedMasonryWalls(0.95, 0.65);

  const StructuralMaterial(this.eta, this.etaV);
  final double eta;
  final double etaV;
}

/// Table (8-3) p.123, one row.
class SoilFactors {
  const SoilFactors(this.s, this.tb, this.tc, this.td);
  final double s;
  final double tb;
  final double tc;
  final double td;

  @override
  String toString() => 'S = $s · T_B = $tb · T_C = $tc · T_D = $td';
}

/// One storey: its height, its permanent and live loads, and the elastic drift
/// the analysis gave it. The drift is nullable because the module does not run
/// an analysis: without it theta is not computed, and a run without theta is
/// not a seismic design (8-8-2-2 p.150-151).
class SeismicStorey {
  const SeismicStorey({
    required this.heightM,
    required this.deadKN,
    required this.liveKN,
    this.elasticDriftM,
  });

  final double heightM;
  final double deadKN;
  final double liveKN;

  /// d_e at this storey from the design spectrum analysis, clause 8-7-4
  /// p.146. The design displacement is 0.7 R d_e - eq (8-25).
  final double? elasticDriftM;
}

/// Everything the module reads. Every field the user must answer is nullable:
/// a null is a question the screen still has to ask, and the run stops on it
/// with the clause that asked it. Nothing here defaults to zero or false.
class SeismicInput {
  const SeismicInput({
    this.place,
    this.agG,
    this.spectralType,
    this.nearMediterraneanCoast = false,
    this.southOfSafagaWithin40Km = false,
    this.soil,
    this.importance,
    this.use,
    this.system,
    this.ductility,
    this.flatSlabInSystem = false,
    this.storeys = const [],
    this.planLengthM,
    this.planWidthM,
    this.regularInPlan,
    this.regularInElevation,
    this.periodSource = PeriodSource.codeFormula,
    this.analysisPeriodS,
    this.participatingMassRatio,
    this.baseIsolated = false,
    this.frictionCoefficient,
    this.requiredOverturningFactor,
    this.requiredSlidingFactor,
    this.separateModels = false,
    this.driftLimitFixedElements = false,
  });

  /// A place the table (8-2-b) p.119 names. Null with [agG] null is a stop.
  final String? place;

  /// a_g in g, when the place is not in the table and the user read the map
  /// (figure 8-1 p.118). The table's value wins when [place] is found.
  final double? agG;

  final SpectralType? spectralType;
  final bool nearMediterraneanCoast;
  final bool southOfSafagaWithin40Km;
  final SoilClass? soil;
  final ImportanceGroup? importance;
  final BuildingUse? use;
  final StructuralSystem? system;
  final DuctilityLevel? ductility;

  /// A flat slab inside a frame of adequate ductility is refused by 6-8-2-3
  /// p.6-86: "not permitted", not "less preferred".
  final bool flatSlabInSystem;

  final List<SeismicStorey> storeys;

  /// L in the direction of the analysis, for the accidental eccentricity
  /// e_ai = 0.05 L (eq 8-15 p.135).
  final double? planLengthM;

  /// B in the direction of the force, the lever arm of the resisting moment in
  /// the overturning check.
  final double? planWidthM;

  /// Clause 8-6-3-2 and 8-6-3-3 pp.129-131. Unknown is not "regular": the
  /// simplified method is forbidden on an irregular building (8-7-3-2-1 p.136).
  final bool? regularInPlan;
  final bool? regularInElevation;

  final PeriodSource periodSource;
  final double? analysisPeriodS;

  /// Clause 8-4-2-6 p.126: the period used in the design spectrum must carry
  /// more than 90% of the mass. Required when the period comes from an
  /// analysis, because that is the only case where the number can be checked.
  final double? participatingMassRatio;

  /// Clause 8-4-2-5 item 3 p.126: the design spectrum is not sufficient for a
  /// base-isolated or damped structure.
  final bool baseIsolated;

  /// Sliding: the friction coefficient between the base and the soil. The code
  /// asks for the check (8-8-2-4 p.151) and does not print a value.
  final double? frictionCoefficient;

  /// The acceptance factors. The code requires equilibrium under the 8-5
  /// combinations and prints no factor in the pages read, so a factor is the
  /// user's, and a check without one is not a pass.
  final double? requiredOverturningFactor;
  final double? requiredSlidingFactor;

  /// Clause 8-7-3-2-4 item 4 p.139: 1.2 instead of 0.6 in the torsional
  /// amplification when the two directions are modelled separately.
  final bool separateModels;

  /// Clause 8-8-3-2 p.154: 0.010 h for structures whose non-structural
  /// elements are fixed so they cannot interact, 0.0075 h otherwise.
  final bool driftLimitFixedElements;
}

/// A gate: a limit the chapter states, the clause and page that state it, and
/// what the screen says. A gate stops the run; it is not a warning.
class SeismicGate {
  const SeismicGate({
    required this.clause,
    required this.page,
    required this.printed,
    required this.message,
    this.codeRefusal = true,
  });

  /// The clause as the print numbers it.
  final String clause;
  final String page;

  /// The clause and the page as one line, and nothing at all when there is no
  /// clause to point at. A gate may refuse without a number - an unread citation
  /// is worse than none - and a bare ' · ' is not a source.
  String get source {
    final parts = clause.split(' ');
    final hasCode = parts.length > 1 && int.tryParse(parts.first) != null;
    final code = hasCode ? 'ECP ${parts.first}' : '';
    final number = hasCode ? parts.sublist(1).join(' ') : clause;
    return [
      if (code.isNotEmpty) code,
      if (number.isNotEmpty) 'cl. $number',
      if (page.isNotEmpty) page,
    ].join(' · ');
  }

  /// What the clause says, in one line.
  final String printed;

  /// What the screen says, with the numbers of this run.
  final String message;

  /// True when the code forbids the building or the method; false when this
  /// module has not implemented what the code requires instead.
  final bool codeRefusal;

  @override
  String toString() => '[$clause $page] $message';
}

/// One step of the trace, so a report can show how a number was made.
class SeismicStep {
  const SeismicStep(
    this.key,
    this.text, {
    this.clause,
    this.page,
    this.computed = true,
  });

  final String key;
  final String text;
  final String? clause;
  final String? page;
  final bool computed;

  @override
  String toString() => text;
}

enum SeismicStatus { computed, incomplete, refused, failed }

/// The four bands of clause 8-8-2-2 items 2 to 5 pp.150-151.
enum ThetaBand {
  /// theta <= 0.10 - second-order effects are neglected.
  neglected,

  /// 0.10 <= theta <= 0.20 - the seismic forces are multiplied by 1/(1-theta).
  amplify,

  /// 0.20 < theta <= 0.30 - a P-Delta analysis is required.
  pDeltaAnalysis,

  /// theta > 0.30 - not permitted.
  notPermitted,
}

/// One storey's share of the base shear, with its torsional moment and its
/// stability coefficient.
class SeismicStoreyForce {
  const SeismicStoreyForce({
    required this.level,
    required this.heightM,
    required this.zM,
    required this.weightKN,
    required this.forceKN,
    required this.shearKN,
    required this.overturningKNm,
    required this.eccentricityM,
    required this.torsionKNm,
    this.theta,
  });

  /// 1 for the first storey above the foundation.
  final int level;
  final double heightM;

  /// Height above the foundation level, z_i in eq (8-18) p.138.
  final double zM;
  final double weightKN;
  final double forceKN;

  /// The shear at this storey: the sum of the forces at and above it.
  final double shearKN;

  /// The overturning moment at the base from this storey's force.
  final double overturningKNm;

  /// e_ai = 0.05 L (eq 8-15 p.135), or null when L was not entered. Null, not
  /// zero: an eccentricity of zero is a symmetric building, and a building
  /// whose plan dimension nobody entered is not symmetric - it is unasked.
  final double? eccentricityM;

  /// M_ti = e_ai F_i (eq 8-19 p.138), null with [eccentricityM].
  final double? torsionKNm;

  /// The stability coefficient of this storey, or null when the drift was not
  /// entered.
  final double? theta;
}

/// The two global checks of clause 8-8-2-4 p.151, under the 8-5 combinations.
class StabilityCheck {
  const StabilityCheck({
    required this.overturningKNm,
    required this.resistingKNm,
    required this.overturningFactor,
    required this.requiredOverturning,
    required this.slidingKN,
    required this.frictionKN,
    required this.slidingFactor,
    required this.requiredSliding,
  });

  final double overturningKNm;

  /// N B/2 with N = 0.90 D, the stability combination (203 eq 3-9 p.3-4).
  final double resistingKNm;
  final double overturningFactor;
  final double? requiredOverturning;
  final double slidingKN;

  /// mu N, with N = 0.90 D.
  final double frictionKN;
  final double slidingFactor;
  final double? requiredSliding;

  bool? get overturningPass => requiredOverturning == null
      ? null
      : overturningFactor >= requiredOverturning!;

  bool? get slidingPass =>
      requiredSliding == null ? null : slidingFactor >= requiredSliding!;
}

/// The numbers a completed run produces. Every one of them is a double the
/// caller can use; the text for the screen is in [SeismicReport.steps].
class SeismicValues {
  const SeismicValues({
    required this.zone,
    required this.agG,
    required this.agFloored,
    required this.type,
    required this.altTypeSdG,
    required this.soil,
    required this.factors,
    required this.gammaI,
    required this.nu,
    required this.r,
    required this.ct,
    required this.periodS,
    required this.periodIsCodeFormula,
    required this.sdG,
    required this.spectrumBranch,
    required this.floorApplied,
    required this.lambda,
    required this.weightKN,
    required this.baseShearKN,
    required this.forces,
    required this.thetaMax,
    required this.thetaLevel,
    required this.thetaBand,
    required this.amplification,
    required this.designBaseShearKN,
    required this.designForces,
    required this.foundationR,
    required this.pileR,
    required this.stability,
    required this.topDesignDriftM,
    required this.driftLimitM,
  });

  final String zone;

  /// a_g in g, after the Red Sea floor when it applies.
  final double agG;
  final bool agFloored;
  final SpectralType type;

  /// The other type's S_d at T1 when the site is on the Mediterranean coast,
  /// where the print asks for both. Null inland.
  final double? altTypeSdG;
  final SoilClass soil;
  final SoilFactors factors;
  final double gammaI;
  final double nu;
  final double r;
  final double ct;
  final double periodS;
  final bool periodIsCodeFormula;
  final double sdG;
  final String spectrumBranch;
  final bool floorApplied;
  final double lambda;
  final double weightKN;
  final double baseShearKN;
  final List<SeismicStoreyForce> forces;

  /// The governing stability coefficient, 8-8-2-2 p.150. It is on the result
  /// beside its band and its factor, because a design multiplied by 1.25 has
  /// to say so.
  final double thetaMax;

  /// The storey theta belongs to, 1 for the first above the foundation. The
  /// worst storey is the one the user has to do something about, and it is not
  /// always the roof.
  final int thetaLevel;
  final ThetaBand thetaBand;

  /// 1/(1-theta) in the amplify band, 1.0 when the effects are neglected, and
  /// null where the code stops the design.
  final double? amplification;

  /// The base shear after the P-Delta amplification, which is what the design
  /// uses. Equal to [baseShearKN] when the effects are neglected.
  final double designBaseShearKN;
  final List<SeismicStoreyForce> designForces;
  final double foundationR;
  final double pileR;
  final StabilityCheck? stability;
  final double? topDesignDriftM;
  final double? driftLimitM;
}

/// What one run returns: the status, the gates that stopped it, the trace, the
/// declared assumptions, and the numbers when there are any.
class SeismicReport {
  const SeismicReport({
    required this.status,
    required this.gates,
    required this.steps,
    required this.notes,
    this.checks = const [],
    this.values,
  });

  final SeismicStatus status;
  final List<SeismicGate> gates;
  final List<SeismicStep> steps;
  final List<String> notes;

  /// The checks whose limit the code states: drift, overturning, sliding. A
  /// failed check is why [status] is [SeismicStatus.failed].
  final List<SeismicCheck> checks;
  final SeismicValues? values;

  bool get refused => status != SeismicStatus.computed;
}

/// One point of the design spectrum.
class SdPoint {
  const SdPoint(this.sd, this.branch, this.beforeFloor, this.floorApplied);
  final double sd;
  final String branch;

  /// The equation's own value, before the 0.20 a_g gamma_I floor.
  final double beforeFloor;
  final bool floorApplied;
}

/// The chapter's numbers and the path from the zone to the base shear.
/// 8-7-3-5-2 p.145 item 1: the six cases in which the vertical component of the
/// earthquake is applied at all. Five are properties of the element and one is
/// the size of the vertical acceleration itself.
enum VerticalCase {
  /// a_vg, the vertical design ground acceleration, above 0.25g.
  acceleration,

  /// Horizontal and near-horizontal elements with spans of 20.0 m or more.
  longSpan,

  /// Horizontal and near-horizontal cantilevers over 50.0 m, as printed.
  cantilever,

  /// Prestressed horizontal and near-horizontal beams.
  prestressed,

  /// Beams carrying columns, for existing buildings.
  beamCarryingColumn,

  /// Base-isolated structures.
  baseIsolated,
}

/// What 8-7-3-5-2 says about one building, and why.
///
/// `applies` is three-valued on purpose: true, false, and null where nothing
/// the page names has been stated. A case nobody entered is not a «no», and a
/// row that reads null as false has answered a question with silence.
class VerticalGate {
  const VerticalGate({
    required this.applies,
    required this.caseName,
    required this.reason,
    this.reviewNumber = false,
  });

  final bool? applies;
  final VerticalCase? caseName;
  final String reason;

  /// True where the case turns on a printed number that looks like a
  /// typographical error - the cantilever's 50.0 m. The row says the number and
  /// asks the reader to check it; it does not choose a smaller one.
  final bool reviewNumber;
}

class SeismicActions {
  const SeismicActions._();

  /// Table (8-3) p.123, type (1).
  static const Map<SoilClass, SoilFactors> kType1 = {
    SoilClass.a: SoilFactors(1.0, 0.05, 0.25, 1.2),
    SoilClass.b: SoilFactors(1.35, 0.05, 0.25, 1.2),
    SoilClass.c: SoilFactors(1.5, 0.10, 0.25, 1.2),
    SoilClass.d: SoilFactors(1.8, 0.10, 0.30, 1.2),
    SoilClass.e: SoilFactors(1.6, 0.05, 0.25, 1.2),
  };

  /// Table (8-3) p.123, type (2). Class C: S 1.15 against 1.5, T_C 0.6
  /// against 0.25 - the type is a key, not a parameter.
  static const Map<SoilClass, SoilFactors> kType2 = {
    SoilClass.a: SoilFactors(1.0, 0.15, 0.4, 2.0),
    SoilClass.b: SoilFactors(1.2, 0.15, 0.5, 2.0),
    SoilClass.c: SoilFactors(1.15, 0.20, 0.6, 2.0),
    SoilClass.d: SoilFactors(1.35, 0.20, 0.8, 2.0),
    SoilClass.e: SoilFactors(1.4, 0.15, 0.5, 2.0),
  };

  /// Table (8-5) p.124, the vertical spectrum. Its own table: T_B 0.05,
  /// T_C 0.15 and T_D 1.0 for every class and every type, and a_vg is a printed
  /// ratio of a_g that does not depend on the soil.
  static const double verticalTb = 0.05;
  static const double verticalTc = 0.15;
  static const double verticalTd = 1.0;
  static const double verticalAmplification = 3.0;

  // Table (8-5) p.124 also prints a_vg / a_g: 0.45 for type (1) and 0.90 for
  // type (2). The two functions that read it are gone: `verticalAgRatio` and
  // `verticalElastic` had no caller but their own test, and a vertical spectrum
  // with no load case to enter is a number with no consumer. They come back
  // with the clause that consumes them - 8-7-3-5-2 p.145, the vertical component
  // in the six cases - which is read as a heading and not as text.

  /// 8-7-3-5-2 p.145, item 1: the six cases in which the vertical component of
  /// the earthquake is applied at all. Five are properties of the element and
  /// one is the size of the vertical acceleration itself.
  ///
  /// The page reads: «يجب أن تؤخذ المركبة الرأسية ... في الحالات الآتية: جميع
  /// المنشآت في حالة ما إذا كانت المركبة الرأسية للعجلة الأرضية التصميمية
  /// (a_vg) أكبر من 0.25g · العناصر الأفقية وشبه الأفقية ذات بحور (٢٠.٠) متر
  /// أو أكثر · الكوابيل ... التي تزيد على ٥٠.٠ أمتار · الكمرات سابقة الإجهاد ·
  /// الكمرات الحاملة للأعمدة (للمباني القائمة) · المنشآت المعزولة زلزالياً».
  ///
  /// The gate is not the size of the vertical acceleration, it is whether the
  /// acceleration is applied at all: a build that multiplies by 0.45 and stops
  /// has answered this question with table (8-5)'s number.
  static VerticalGate verticalGate({
    bool nonLinearStatic = false,
    double? avgOverG,
    double? longestSpanM,
    double? longestCantileverM,
    bool? prestressedBeams,
    bool? beamsCarryingColumns,
    bool? baseIsolated,
  }) {
    if (nonLinearStatic) {
      // Item 5: «في حالة عمل تحليل غير إستاتيكي خطى للمنشأ non-linear static
      // analysis فإنه يمكن إهمال المركبة الرأسية». The Arabic is printed with
      // two words swapped («غير إستاتيكي خطى» reads non-static linear); the
      // English gloss on the same line says non-linear static, and the English
      // decides: a non-linear static analysis may drop the vertical component.
      return const VerticalGate(
        applies: false,
        caseName: null,
        reason:
            'البند (٥): تحليل إستاتيكي غير خطي، فالبند بيسمح بإهمال المركبة '
            'الرأسية. (العربي المطبوع فيه قلب: «غير إستاتيكي خطى»، والإنجليزي '
            'على نفس السطر بيحسم المعنى.)',
      );
    }
    if (avgOverG != null && avgOverG > 0.25) {
      return const VerticalGate(
        applies: true,
        caseName: VerticalCase.acceleration,
        reason:
            'a_vg أكبر من 0.25g، فالبند (١) بيطلب المركبة الرأسية لكل المنشآت.',
      );
    }
    if (longestSpanM != null && longestSpanM >= 20.0) {
      return VerticalGate(
        applies: true,
        caseName: VerticalCase.longSpan,
        reason:
            'البحر ${longestSpanM.toStringAsFixed(1)} م، والبند بيطلبها '
            'للعناصر ذات بحور ٢٠.٠ م أو أكثر.',
      );
    }
    if (longestCantileverM != null && longestCantileverM > 50.0) {
      return VerticalGate(
        applies: true,
        caseName: VerticalCase.cantilever,
        reason:
            'الكابولي ${longestCantileverM.toStringAsFixed(1)} م، والبند '
            'بيطلبها للكوابيل اللي تزيد على ٥٠.٠ م. الرقم المطبوع ٥٠.٠ م — '
            'راجعه.',
        reviewNumber: true,
      );
    }
    if (prestressedBeams == true) {
      return const VerticalGate(
        applies: true,
        caseName: VerticalCase.prestressed,
        reason: 'كمرات سابقة الإجهاد: البند بيطلبها ليها بلا شرط.',
      );
    }
    if (beamsCarryingColumns == true) {
      return const VerticalGate(
        applies: true,
        caseName: VerticalCase.beamCarryingColumn,
        reason: 'كمرات حاملة لأعمدة: البند بيطلبها للمباني القائمة.',
      );
    }
    if (baseIsolated == true) {
      return const VerticalGate(
        applies: true,
        caseName: VerticalCase.baseIsolated,
        reason: 'منشأ معزول زلزالياً: البند بيطلبها له بلا شرط.',
      );
    }
    final unstated = <String>[
      if (avgOverG == null) 'a_vg',
      if (longestSpanM == null) 'أطول بحر',
      if (longestCantileverM == null) 'أطول كابولي',
      if (prestressedBeams == null) 'الكمرات سابقة الإجهاد',
      if (beamsCarryingColumns == null) 'الكمرات الحاملة للأعمدة',
      if (baseIsolated == null) 'العزل الزلزالي',
    ];
    if (unstated.isNotEmpty) {
      return VerticalGate(
        applies: null,
        caseName: null,
        reason:
            'مفيش حالة من الستة اتحققت من اللي دخل، و${unstated.join(' و')} '
            'مش مدخل. والحالة اللي مش مدخلة مش «لأ»: البند بيتسأل مش بيتخمّن.',
      );
    }
    return const VerticalGate(
      applies: false,
      caseName: null,
      reason:
          'ولا حالة من الستة اتحققت: a_vg ≤ 0.25g، وأطول بحر أقل من ٢٠.٠ م، '
          'وأطول كابولي ≤ ٥٠.٠ م، ومفيش كمرات سابقة الإجهاد ولا حاملة لأعمدة ولا '
          'عزل زلزالي — فالبند مابيطلبش المركبة الرأسية.',
    );
  }

  /// Table (8-5) p.124: a_vg / a_g is 0.45 for a type (1) spectrum and 0.90
  /// for type (2), and the page prints it as not depending on the soil.
  static double verticalAgRatio(SpectralType type) {
    // The ratio of table (8-5): 0.45 for type (1), 0.90 for type (2).
    final ratio = type == SpectralType.type1 ? 0.45 : 0.90;
    return ratio;
  }

  /// Eqs (8-6) to (8-9) p.124, the vertical elastic spectrum, read on the page
  /// and transcribed as printed:
  ///
  ///   0 <= T <= T_B        S_ve = a_vg gamma_I [1 + (T/T_B)(3.0 eta_v - 1)]   (8-6)
  ///   T_B <= T <= T_C      S_ve = 3.0 a_vg gamma_I eta_v                      (8-7)
  ///   T_C <= T <= T_D      S_ve = 3.0 a_vg gamma_I eta_v [T_C / T]            (8-8)
  ///   T_D <= T <= 4 sec    S_ve = 3.0 a_vg gamma_I eta_v [T_C T_D / T^2]      (8-9)
  ///
  /// It is not the horizontal curve with a factor in front of it. The
  /// horizontal elastic value is S times 2.5 with the damping correction; the
  /// vertical is a flat 3.0 a_vg gamma_I eta_v, with eta_v its own column of
  /// table (8-4), and its own T_B 0.05, T_C 0.15 and T_D 1.0 from table (8-5),
  /// the same for every soil and both spectrum types. There is no R: this is
  /// the elastic spectrum the vertical component is taken from.
  ///
  /// The equations are printed to T <= 4 s. Past 4 s the page has nothing, and
  /// null says so instead of a number nobody wrote.
  static double? verticalElastic({
    required double t,
    required double avg,
    required double gammaI,
    required double etaV,
  }) {
    if (t < 0 || t > 4.0) return null;
    final plateau = verticalAmplification * avg * gammaI * etaV;
    if (t <= verticalTb) {
      final ratio = verticalTb == 0 ? 0.0 : t / verticalTb;
      return avg * gammaI * (1 + ratio * (verticalAmplification * etaV - 1));
    }
    if (t <= verticalTc) return plateau;
    if (t <= verticalTd) return plateau * verticalTc / t;
    return plateau * verticalTc * verticalTd / (t * t);
  }

  /// The vertical base shear: the vertical elastic spectrum at the building's
  /// period times its seismic weight.
  ///
  /// No lambda and no R. Lambda (0.85, 8-7-3-2-2 p.137) is printed for the
  /// horizontal base shear of a building whose first mode carries most of the
  /// mass, and the vertical clause prints none; R is a design reduction and
  /// S_ve is the elastic value the component is taken from. A build that
  /// reused either of them here would be applying a horizontal clause's number
  /// to a vertical question.
  ///
  /// Null where the spectrum itself is null - past 4 s the page has nothing.
  static double? verticalBaseShearKN({
    required double t,
    required double avg,
    required double gammaI,
    required double etaV,
    required double weightKN,
  }) {
    final sve = verticalElastic(t: t, avg: avg, gammaI: gammaI, etaV: etaV);
    if (sve == null) return null;
    return sve * weightKN;
  }

  /// Table (8-9) p.149.
  static double importanceFactor(ImportanceGroup g) => switch (g) {
    ImportanceGroup.i => 1.40,
    ImportanceGroup.ii => 1.20,
    ImportanceGroup.iii => 1.00,
    ImportanceGroup.iv => 0.80,
  };

  /// Table (8-10) p.154 - the same group, a second number.
  static double driftMultiplier(ImportanceGroup g) => switch (g) {
    ImportanceGroup.i => 0.4,
    ImportanceGroup.ii => 0.4,
    ImportanceGroup.iii => 0.5,
    ImportanceGroup.iv => 0.5,
  };

  /// Table (8-7) p.134: the seismic mass takes D in full plus psi_EI of L.
  static double massFactor(BuildingUse use) => switch (use) {
    BuildingUse.residential => 0.25,
    BuildingUse.general => 0.50,
    BuildingUse.longTerm => 1.00,
  };

  /// 203 (3-5) p.3-3: the live-load factor of the seismic combination.
  static double alphaFactor(BuildingUse use) => switch (use) {
    BuildingUse.residential => 0.25,
    BuildingUse.general => 0.50,
    BuildingUse.longTerm => 1.00,
  };

  static SoilFactors soilFactors(SpectralType type, SoilClass soil) =>
      (type == SpectralType.type1 ? kType1 : kType2)[soil]!;

  /// Table (8-8) p.155 and 6-8-2-1 p.6-81. A moment frame without a ductility
  /// answer has no R: 5.0 and 7.0 differ by 40% on every seismic force, so the
  /// number is asked for, never assumed.
  ///
  /// The grade does not hand out the number by itself. 6-8-2-1 ties R to
  /// compliance with the requirements, and table (8-8)'s footnote makes the
  /// adequate values conditional on a detailing that lets plastic hinges form
  /// at the joints. A grade whose detailing this build does not compute
  /// therefore takes 85 % of the limited value, 4.25, and the page says why:
  /// the number the page prints and the number the frame has earned are the
  /// same number, which is the only way the two cannot drift apart. The day
  /// the detailing exists, `detailingMet` returns true and R moves by itself.
  static double? responseFactor(StructuralSystem system, DuctilityLevel? d) {
    if (!system.hasDuctilityLevels) return system.r;
    if (d == null) return null;
    return switch (d) {
      DuctilityLevel.adequate =>
        detailingMet(DuctilityLevel.adequate)
            ? kAdequateResponseFactor
            : kUngradedResponseFactor,
      DuctilityLevel.limited =>
        detailingMet(DuctilityLevel.limited)
            ? kLimitedResponseFactor
            : kUngradedResponseFactor,
      DuctilityLevel.belowLimited => kUngradedResponseFactor,
    };
  }

  /// Why the page prints the R it prints, when the grade asked for a larger
  /// one. Empty when the grade's own value is the one on the page.
  static String responseFactorReason(
    StructuralSystem system,
    DuctilityLevel? d,
  ) {
    if (!system.hasDuctilityLevels || d == null) return '';
    final r = responseFactor(system, d);
    final own = switch (d) {
      DuctilityLevel.adequate => kAdequateResponseFactor,
      DuctilityLevel.limited => kLimitedResponseFactor,
      DuctilityLevel.belowLimited => kUngradedResponseFactor,
    };
    if (r == own) return '';
    return detailingReason(d);
  }

  /// Annex (8-b) p.156, eq (B-1): C_t by structural family. The annex names
  /// systems, not materials: 0.085 for steel space frames resisting moments,
  /// 0.075 for concrete space frames, 0.050 for everything else.
  static double periodCoefficient(StructuralSystem system) => switch (system) {
    StructuralSystem.momentFrames => 0.075,
    StructuralSystem.latticeTowers => 0.085,
    _ => 0.050,
  };

  /// Annex (8-b) p.156, eq (B-1): T1 = C_t H^0.75, H in metres from the top of
  /// the foundations, and the formula is printed for buildings up to 60 m.
  static double codePeriod({required double ct, required double heightM}) =>
      ct * math.pow(heightM, 0.75).toDouble();

  /// Eq (8-11) to (8-14) p.125. S_d is in multiples of g, so the base shear is
  /// S_d times lambda times W with no second division by g - the trap the
  /// chapter's own example records: dividing again gives a shear 9.8 times
  /// too small.
  static SdPoint designSd({
    required double t,
    required double ag,
    required double gammaI,
    required SoilFactors f,
    required double r,
  }) {
    final base = ag * gammaI * f.s;
    if (t <= f.tb) {
      final ratio = f.tb == 0 ? 0.0 : t / f.tb;
      final v = base * (2.0 / 3.0 + ratio * (2.5 / r - 2.0 / 3.0));
      return SdPoint(v, '8-11', v, false);
    }
    if (t <= f.tc) {
      final v = base * (2.5 / r);
      return SdPoint(v, '8-12', v, false);
    }
    final floor = 0.20 * ag * gammaI;
    if (t <= f.td) {
      final v = base * (2.5 / r) * (f.tc / t);
      return SdPoint(math.max(v, floor), '8-13', v, v < floor);
    }
    final v = base * (2.5 / r) * (f.tc * f.td / (t * t));
    return SdPoint(math.max(v, floor), '8-14', v, v < floor);
  }

  // The run and the element helpers live in extensions below, where they can
  // read the whole class without a forward reference; these are the names a
  // caller uses.
  static SeismicReport run(SeismicInput input) => SeismicRun.run(input);

  static SeismicCombination? combination({
    required double deadKN,
    required double liveKN,
    required double seismicKN,
    required BuildingUse? use,
  }) => SeismicElements.combination(
    deadKN: deadKN,
    liveKN: liveKN,
    seismicKN: seismicKN,
    use: use,
  );

  static double governingLateral({
    required double seismicKN,
    required double windKN,
  }) => SeismicElements.governingLateral(seismicKN: seismicKN, windKN: windKN);

  static ({double combined, double srss, double thirtyPercent, String governs})
  combineDirections({required double xKN, required double yKN}) =>
      SeismicElements.combineDirections(xKN: xKN, yKN: yKN);

  static double torsionalAmplification({
    required double xM,
    required double leM,
    bool separateModels = false,
  }) => SeismicElements.torsionalAmplification(
    xM: xM,
    leM: leM,
    separateModels: separateModels,
  );

  static double foundationResponseFactor({
    required double structureR,
    bool tiedByTieBeams = true,
  }) => SeismicElements.foundationResponseFactor(
    structureR: structureR,
    tiedByTieBeams: tiedByTieBeams,
  );

  static double pileResponseFactor({
    bool plasticHingesAtCaps = false,
    bool inclined = false,
  }) => SeismicElements.pileResponseFactor(
    plasticHingesAtCaps: plasticHingesAtCaps,
    inclined: inclined,
  );

  static JointCapacity? jointCapacity({
    required List<double>? beamCapacitiesKNm,
    required double? sumColumnCapacitiesKNm,
    required double? axialKN,
    required double? grossAreaMm2,
    required double? fcu,
  }) => SeismicElements.jointCapacity(
    beamCapacitiesKNm: beamCapacitiesKNm,
    sumColumnCapacitiesKNm: sumColumnCapacitiesKNm,
    axialKN: axialKN,
    grossAreaMm2: grossAreaMm2,
    fcu: fcu,
  );
}

/// A computed check against a limit the code states. A check that fails is not
/// a warning: it is the reason the design cannot be used.
class SeismicCheck {
  const SeismicCheck({
    required this.key,
    required this.text,
    required this.clause,
    required this.page,
    required this.value,
    required this.limit,
    this.atLeast = false,
  });

  final String key;
  final String text;
  final String clause;
  final String page;
  final double value;
  final double limit;

  /// True where the check is a factor that must not fall below the limit
  /// (overturning, sliding); false where the value must not exceed it (drift).
  final bool atLeast;

  bool get pass => atLeast ? value >= limit : value <= limit;
}

/// Stage 5: the seismic action an element carries, behind an input that is null
/// until the user enters it. A null is "not entered", never zero: a zero axial
/// load is a design, and a column designed on gravity alone with a seismic
/// moment of zero is a column designed on gravity alone.
class SeismicColumnActions {
  const SeismicColumnActions({
    this.axialKN,
    this.momentXKNm,
    this.momentYKNm,
    this.shearKN,
  });

  final double? axialKN;
  final double? momentXKNm;
  final double? momentYKNm;
  final double? shearKN;

  bool get complete =>
      axialKN != null && momentXKNm != null && momentYKNm != null;

  List<String> get missing => [
    if (axialKN == null) 'القوة المحورية من الزلزال',
    if (momentXKNm == null) 'عزم الزلزال حول المحور x',
    if (momentYKNm == null) 'عزم الزلزال حول المحور y',
  ];

  /// The reason this module produces no element action, ready for a screen to
  /// print instead of a blank or a zero.
  ///
  /// An empty holder is not a member with no seismic action. A reader shown a
  /// blank concludes the member carries nothing, and a column detailed on that
  /// conclusion is detailed for gravity alone. The clause is gap 3 of this
  /// module: the storey forces exist, the distribution to the resisting members
  /// does not, and it waits on a frame analysis.
  static const SeismicGate elementActionsGap = SeismicGate(
    clause: '8-7-3-2-3',
    // The clause's title and its items 1-3 are on printed p.137; items 4-5,
    // including Eq 8-18, run on to 138. The distribution this gap names is the
    // clause's own subject, so the page is the page the clause opens on.
    page: 'p.137',
    printed:
        'توزيع قوى الأدوار على العناصر المقاومة حسب جساءتها الفعلية '
        'مع الحوائط الصلبة',
    message:
        'قوى العنصر من الزلزال مش محسوبة هنا: الموديول بيطلع قوى الأدوار '
        '(F_i وV_i) وبس. توزيعها على العناصر المقاومة محتاج تحليل الإطار '
        'بالجساءات الفعلية (8-7-3-2-3 p.137)، وده مش منفّذ.',
    codeRefusal: false,
  );

  /// The refusal to print where an element's seismic action would be, or null
  /// when the caller has filled the holder from its own analysis.
  SeismicGate? get refusal => complete ? null : elementActionsGap;
}

/// The frame type as the screen asks it. The three states map to the code's two
/// ductility levels plus 203's discount, and the mapping is printed beside each
/// value so the number is never separated from its clause.
enum BeamFrameType {
  ordinary(
    'إطار عادي — من غير تفاصيل 6-8-2-2',
    kUngradedResponseFactor,
    '6-8-2-1',
    'p.6-81',
  ),
  intermediate(
    'إطار متوسط — مطاولية محدودة 6-8-2-2',
    kLimitedResponseFactor,
    '8-8',
    'p.155',
  ),
  special(
    'إطار خاص — مطاولية كافية 6-8-2-3',
    kAdequateResponseFactor,
    '8-8',
    'p.155',
  );

  const BeamFrameType(this.label, this.r, this.clause, this.page);
  final String label;
  final double r;
  final String clause;

  /// The printed page the clause was read on: 6-8-2-1 on 203's p.6-81, and
  /// table (8-8) on 201's p.155. A clause without its page is a number a
  /// reader cannot check.
  final String page;
}

/// The joint's capacity check, 6-8-2-3-2 item c, printed p.6-87: where the
/// axial compression exceeds 0.04 A_g f_cu the column moments must exceed 1.2
/// times the beams' - the strong-column weak-beam order the chapter asks for.
///
/// The area is the GROSS area A_g, which is what the page prints: «إذا زادت
/// قيمة الضغط المحوري في العمود عن 0.04A_g f_cu». The parameter carries the
/// name so a caller cannot hand it the concrete area by mistake.
class JointCapacity {
  const JointCapacity({
    required this.sumBeamKNm,
    required this.sumColumnKNm,
    required this.requiredColumnKNm,
    required this.compressionRatio,
    required this.required,
  });

  final double sumBeamKNm;
  final double sumColumnKNm;
  final double requiredColumnKNm;

  /// N / (A_g f_cu). The condition applies above 0.04.
  final double compressionRatio;

  /// False where the clause's condition is not met, so the check is not asked.
  final bool required;

  bool? get pass => !required ? null : sumColumnKNm >= requiredColumnKNm;
}

/// The run: the zone to the base shear, the stability coefficient, the
/// foundation's R, and the two global stability checks. A gate stops it; the
/// report then carries no values at all.
extension SeismicRun on SeismicActions {
  static SeismicReport run(SeismicInput i) {
    final gates = <SeismicGate>[];
    final steps = <SeismicStep>[];
    final notes = <String>[];
    final checks = <SeismicCheck>[];

    SeismicReport stop(SeismicStatus status) => SeismicReport(
      status: status,
      gates: gates,
      steps: steps,
      notes: notes,
      checks: checks,
    );

    // 8-4-2-5 item 3 p.126: the spectrum is not sufficient for a base-isolated
    // or damped structure. It stops before any number.
    if (i.baseIsolated) {
      gates.add(
        const SeismicGate(
          clause: '8-4-2-5',
          page: 'p.126',
          printed: 'الطيف التصميمي غير كافٍ لمنشآت ذات قواعد مطاطية أو مخمدات',
          message:
              'المنشأ فيه عزل قاعدي أو مخمدات — الباب الثامن مش بيغطيه، '
              'ومفيش حساب بطيف مش معمول للحالة دي.',
        ),
      );
      return stop(SeismicStatus.refused);
    }

    // Every required input, named with the clause that asks it. A missing one
    // is not filled with a default: the run says which question is open.
    void need(bool present, String what, String clause, String page) {
      if (present) return;
      gates.add(
        SeismicGate(
          clause: clause,
          page: page,
          printed: what,
          message: 'مُدخل ناقص: $what — مفيش رقم بيتحسب من غيره.',
          codeRefusal: false,
        ),
      );
    }

    need(i.soil != null, 'فئة التربة', '8-4-2-2', 'p.123');
    need(i.spectralType != null, 'نوع الطيف (1) أو (2)', '8-4-2-1-3', 'p.120');
    need(i.importance != null, 'مجموعة الأهمية', 'table 8-9', 'p.149');
    need(i.system != null, 'النظام الإنشائي', 'table 8-8', 'p.155');
    if (i.system != null && i.system!.hasDuctilityLevels) {
      need(
        i.ductility != null,
        'مستوى المطاولة (كافية / محدودة / أقل من المحدودة)',
        '6-8-2-1',
        'p.6-81',
      );
    }
    need(
      i.use != null,
      'نوع المنشأ (سكني / عام / طويل الأحمال) — يغذي ψ_EI وα وγ_I',
      'table 8-7',
      'p.134',
    );
    need(i.storeys.isNotEmpty, 'أدوار المبنى بأحمالها', '8-7-1', 'p.134');
    need(i.regularInPlan != null, 'انتظام المسقط الأفقي', '8-6-3-2', 'p.129');
    need(
      i.regularInElevation != null,
      'انتظام المسقط الرأسي',
      '8-6-3-3',
      'p.130',
    );
    if (i.periodSource == PeriodSource.analysis) {
      need(
        i.analysisPeriodS != null,
        'الزمن الدوري من التحليل',
        '8-7-3-2-2',
        'p.137',
      );
      need(
        i.participatingMassRatio != null,
        'نسبة الكتلة المشاركة',
        '8-4-2-6',
        'p.126',
      );
    }
    if (gates.isNotEmpty) return stop(SeismicStatus.incomplete);

    // 8-4-2-6 p.126: the period used in the design spectrum must carry more
    // than 90% of the mass. Below that the period is not admissible and every
    // number after it is wrong however right it is.
    final massRatio = i.participatingMassRatio;
    if (massRatio != null && massRatio <= 0.90) {
      gates.add(
        SeismicGate(
          clause: '8-4-2-6',
          page: 'p.126',
          printed: 'الزمن الدوري يجب أن يحقق كتلة مشاركة أكبر من 90٪',
          message:
              'الكتلة المشاركة ${_pct(massRatio)} — أقل من 90٪ المطلوبة. '
              'الزمن الدوري ده مش مقبول، وكل اللي بعده غلط مهما كان صح.',
        ),
      );
      return stop(SeismicStatus.refused);
    }

    // 8-7-3-2-1 p.136: regularity in both plans is a condition, not a
    // preference. The alternative is the multimodal method (8-7-3-3 p.139),
    // which this module does not implement - so an irregular building gets no
    // seismic numbers here, and the screen says why.
    if (i.regularInPlan == false || i.regularInElevation == false) {
      gates.add(
        SeismicGate(
          clause: '8-7-3-2-1',
          page: 'p.136',
          printed: 'الطريقة المبسطة مسموحة للمنتظم في المسقطين فقط',
          message:
              'المبنى غير منتظم — الطريقة المبسطة مرفوضة بالنص، '
              'والبديل تحليل مركب متعدد الأنماط (8-7-3-3 p.139) مش منفّذ هنا. '
              'مفيش قص قاعدي ولا توزيع ولا إزاحة من الموديول ده.',
        ),
      );
      return stop(SeismicStatus.refused);
    }

    // 1 — the zone, table (8-2-b) p.119, and a_g, table (8-2-a) p.116.
    final entry = i.place == null ? null : seismicZoneOf(i.place!);
    // A row that names two zones - الجيزة and شمال سيناء print «3،2» - has no
    // single a_g in the table: the choice inside the governorate is the
    // specific site's, and the table's own note says so. The module takes the
    // governing (higher) of the named zones, which is what clause 8-4-1-4
    // p.117 asks for, and an a_g the engineer read off the map wins over it,
    // because on such a row the map is what fixes the site's zone.
    double? ag;
    if (entry == null) {
      ag = i.agG;
    } else if (i.agG != null) {
      // An a_g the engineer typed wins over the table for every row, not only
      // the multi-zone ones. The table is where the number comes from when
      // nobody typed one; a value read off the map (figure 8-1 p.118) or out of
      // a report is the site's own, and a field that accepts a number and then
      // discards it is worse than a field that is not there. Where the two
      // disagree the note says both, so the reader sees the difference instead
      // of a silent override.
      ag = i.agG;
      final table = entry.agG;
      if (entry.multiZone) {
        // English in the engine, the Arabic beside it in the dictionary
        // (lib/l10n.dart), because an engine file carries no Arabic sentence:
        // the screen translates the sentence and the numbers ride on their own
        // line, left to right, so a bidi run cannot reorder them.
        notes.add(
          'Table (8-2-b) p.119 prints more than one zone for this governorate, '
          'and the choice inside it is the site\'s. The calculation here is on '
          'the a_g typed from the map (figure 8-1 p.118).',
        );
        notes.add(
          'a_g = ${_g(ag!)} g · table (8-2-b) p.119 «${_zoneCell(entry.zone)}» '
          '· \u2066${entry.governorate}\u2069',
        );
      } else if (table != null && (table - ag!).abs() > 0.000001) {
        notes.add(
          'The a_g typed in governs, and table (8-2-a) p.116 prints a different '
          'value for this governorate. Both are shown because the difference is '
          'the engineer\'s decision: the typed number is the site reading, the '
          'table is the governorate value.',
        );
        notes.add(
          'a_g typed = ${_g(ag)} g · table (8-2-a) p.116 = ${_g(table)} g · '
          '\u2066${entry.governorate}\u2069',
        );
      } else {
        notes.add(
          'The a_g typed matches table (8-2-a) p.116 for this governorate.',
        );
        notes.add('a_g = ${_g(ag!)} g · \u2066${entry.governorate}\u2069');
      }
    } else {
      ag = entry.agG;
      if (entry.multiZone && ag != null) {
        notes.add(
          'Table (8-2-b) p.119 prints more than one zone for this governorate, '
          'and the engine takes the governing (higher) of the named zones, '
          'which is what clause 8-4-1-4 p.117 asks: design on the maximum '
          'design ground acceleration. If the site is in the lower zone, type '
          'its a_g from the map and it governs.',
        );
        notes.add(
          'a_g = ${_g(ag)} g · table (8-2-b) p.119 «${_zoneCell(entry.zone)}» '
          '· \u2066${entry.governorate}\u2069',
        );
      }
    }
    if (ag == null) {
      gates.add(
        SeismicGate(
          clause: '8-4-1-1',
          page: 'p.116',
          printed: 'المناطق الزلزالية — جدول (8-2-أ) وخريطة شكل (8-1) p.118',
          message:
              'المدينة مش في جدول (8-2-ب) p.119، ومفيش a_g مدخلة. '
              'الخريطة (شكل 8-1 p.118) كنتورات بالسنتيمتر/ث² ومش مرقمنة هنا، '
              'فالمطلوب a_g من الخريطة أو مدينة من الجدول.',
          codeRefusal: false,
        ),
      );
      return stop(SeismicStatus.incomplete);
    }

    // 8-4-2-1-4 p.120: the Red Sea coast south of Safaga, within 40 km, is
    // designed for a_g not less than 0.15 g - a floor over the city table.
    var agFloored = false;
    if (i.southOfSafagaWithin40Km && ag < 0.15) {
      ag = 0.15;
      agFloored = true;
    }

    // 2 — the type and the soil class give S, T_B, T_C, T_D (table 8-3 p.123).
    final soil = i.soil!;
    var type = i.spectralType!;
    var factors = SeismicActions.soilFactors(type, soil);
    steps.add(
      SeismicStep(
        'zone',
        'المنطقة ${entry?.zone ?? "—"} ← a_g = ${_g(ag)}'
            '${agFloored ? " (أرضية 8-4-2-1-4 p.120: a_g لا تقل عن 0.15)" : ""}'
            ' — جدول (8-2-أ) p.116',
        clause: '8-4-1-1',
        page: 'p.116',
      ),
    );

    final gammaI = SeismicActions.importanceFactor(i.importance!);
    final nu = SeismicActions.driftMultiplier(i.importance!);
    final r = SeismicActions.responseFactor(i.system!, i.ductility);
    if (r == null) {
      gates.add(
        const SeismicGate(
          clause: 'table 8-8',
          page: 'p.155',
          printed: 'R للإطارات المقاومة للعزوم: 7.0 كافية · 5.0 محدودة',
          message: 'مستوى المطاولة مش متحدد، وR مفيش رقم من غيره.',
          codeRefusal: false,
        ),
      );
      return stop(SeismicStatus.incomplete);
    }

    // 6-8-2-3 p.6-86: a flat slab inside a frame of adequate ductility is not
    // permitted, which is a refusal and not a preference.
    if (i.flatSlabInSystem && i.ductility == DuctilityLevel.adequate) {
      gates.add(
        const SeismicGate(
          clause: '6-8-2-3',
          page: 'p.6-86',
          printed: 'لا يسمح باستخدام البلاطات المسطحة في الإطارات ذات المطاولية الكافية',
          message:
              'بلاطة مسطحة داخل إطار بمطاولية كافية — ممنوع بالنص (6-8-2-3 p.6-86). '
              'يا إما مطاولية محدودة، يا إما بلاطة مش مسطحة.',
        ),
      );
      return stop(SeismicStatus.refused);
    }

    // 3 — the period, annex (8-b) p.156, or the analysis's with its 1.2 cap.
    final heightM = i.storeys.fold<double>(0, (s, e) => s + e.heightM);
    final ct = SeismicActions.periodCoefficient(i.system!);
    final codeT = SeismicActions.codePeriod(ct: ct, heightM: heightM);
    double t1;
    if (i.periodSource == PeriodSource.codeFormula) {
      if (heightM > 60.0) {
        gates.add(
          SeismicGate(
            clause: '8-b-2',
            page: 'p.156',
            printed: 'المعادلة (B-1) للمنشآت حتى ارتفاع 60 متراً',
            message:
                'الارتفاع ${_n(heightM, 1)} م — أكبر من 60 م، فـ(B-1) مش مسموحة. '
                'محتاج زمن من تحليل (B-2 أو حاسب) بسقف 1.2 × ${_n(codeT, 4)} ث.',
          ),
        );
        return stop(SeismicStatus.incomplete);
      }
      t1 = codeT;
    } else {
      final ta = i.analysisPeriodS!;
      if (ta > 1.2 * codeT) {
        gates.add(
          SeismicGate(
            clause: '8-b-3',
            page: 'p.157',
            printed: 'T من التحليل يجب ألا يزيد عن 1.2 × قيمة (B-1)',
            message:
                'الزمن من التحليل ${_n(ta, 4)} ث أكبر من السقف '
                '1.2 × ${_n(codeT, 4)} = ${_n(1.2 * codeT, 4)} ث — مرفوض بالنp.',
          ),
        );
        return stop(SeismicStatus.refused);
      }
      t1 = ta;
    }

    // No equation past 4 s (8-5 p.122, 8-14 p.125).
    if (t1 > 4.0) {
      gates.add(
        SeismicGate(
          clause: '8-4-2-5',
          page: 'p.126',
          printed: 'آخر معادلة للطيف تنتهي عند T ≤ 4 ثانية',
          message:
              'T = ${_n(t1, 3)} ث — الكود مابيديش معادلة بعد 4 ثواني. '
              'محتاج تحليل ديناميكي زمني (8-4-3 p.126).',
        ),
      );
      return stop(SeismicStatus.refused);
    }

    // 4 — the spectrum at T1. A Mediterranean-coast site is asked for both
    // types (8-4-2-1-3 p.120), so both are computed and the worse one governs;
    // the other is carried beside it rather than dropped.
    var sd = SeismicActions.designSd(
      t: t1,
      ag: ag,
      gammaI: gammaI,
      f: factors,
      r: r,
    );
    double? altSd;
    if (i.nearMediterraneanCoast) {
      final other = type == SpectralType.type1
          ? SpectralType.type2
          : SpectralType.type1;
      final otherFactors = SeismicActions.soilFactors(other, soil);
      final otherPoint = SeismicActions.designSd(
        t: t1,
        ag: ag,
        gammaI: gammaI,
        f: otherFactors,
        r: r,
      );
      altSd = otherPoint.sd;
      notes.add(
        'الموقع ساحلي (البحر المتوسط داخل 40 كم) — الكود بيطلب النوع (1) '
        'والنوع (2) مع بعض (8-4-2-1-3 p.120). اتحسب الاتنين: '
        'النوع (1) ${_g(sd.sd)} والنوع (2) ${_g(otherPoint.sd)}، '
        'والمستخدم هو الأعلى (${type == SpectralType.type1 ? "النوع (1)" : "النوع (2)"}).',
      );
      if (otherPoint.sd > sd.sd) {
        type = other;
        factors = otherFactors;
        sd = otherPoint;
      }
    }

    // 8-7-3-2-1 p.136: the simplified method needs T1 ≤ 4 T_C **or** T1 ≤ 2 s.
    // The "or" is the print's: either one admits the method.
    final simplifiedByTc = t1 <= 4.0 * factors.tc;
    final simplifiedByTime = t1 <= 2.0;
    if (!simplifiedByTc && !simplifiedByTime) {
      gates.add(
        SeismicGate(
          clause: '8-7-3-2-1',
          page: 'p.136',
          printed: 'T₁ ≤ 4T_C أو T₁ ≤ 2.0 ثانية',
          message:
              'T₁ = ${_n(t1, 3)} ث > 4T_C = ${_n(4 * factors.tc, 3)} ث '
              'و> 2.0 ث — الطريقة المبسطة مرفوضة، والمطلوب تحليل مركب '
              '(8-7-3-3 p.139) مش منفّذ هنا.',
        ),
      );
      return stop(SeismicStatus.refused);
    }

    // 5 — lambda, 8-7-3-2-2 p.137: 0.85 only for T1 ≤ 2 T_C **and** more than
    // two storeys. A single-storey building takes 1.0 whatever its period.
    final storeyCount = i.storeys.length;
    final lambda = (t1 <= 2.0 * factors.tc && storeyCount > 2) ? 0.85 : 1.0;
    steps.add(
      SeismicStep(
        'lambda',
        'λ = ${_n(lambda, 2)} — T₁ ${_n(t1, 4)} ث '
            '${lambda == 0.85 ? "≤" : ">"} 2T_C = ${_n(2 * factors.tc, 3)} ث '
            'وعدد الأدوار $storeyCount (8-7-3-2-2 p.137)',
        clause: '8-7-3-2-2',
        page: 'p.137',
      ),
    );

    // 6 — the seismic mass, table (8-7) p.134: D in full plus psi_EI of L.
    final psi = SeismicActions.massFactor(i.use ?? BuildingUse.general);
    if (i.use == null) {
      notes.add(
        'نوع المنشأ مش مدخل، فـψ_EI وα مش معروفين. الكتلة هنا اتحسبت بـ'
        'ψ_EI = ${_n(psi, 2)} (منشآت عامة، جدول 8-7 p.134) وده **مش** اختيار '
        'المهندس: لازم يتأكد. وتركيبة (3-5) مابتدخلش الحساب لحد ما نوع المنشأ يتحدد.',
      );
    }
    final weight = i.storeys.fold<double>(
      0,
      (s, e) => s + e.deadKN + psi * e.liveKN,
    );
    steps.add(
      SeismicStep(
        'weight',
        'W = Σ(D + ψ_EI L) = ${_n(weight, 1)} ك.ن — ψ_EI = ${_n(psi, 2)} '
            '(جدول 8-7 p.134)',
        clause: '8-7-1',
        page: 'p.134',
      ),
    );

    // 7 — the base shear, eq (8-16) p.136. S_d is in g, so there is no second
    // division by g: F_b = S_d λ W directly.
    final baseShear = sd.sd * lambda * weight;

    // 8 — the distribution, eq (8-18) p.138, linear mode. z is measured above
    // the foundation level; the sum is checked against F_b, because a
    // distribution that does not add up is the one error that looks right.
    var z = 0.0;
    final zs = <double>[];
    for (final s in i.storeys) {
      z += s.heightM;
      zs.add(z);
    }
    final denominator = [
      for (var k = 0; k < i.storeys.length; k++)
        zs[k] * (i.storeys[k].deadKN + psi * i.storeys[k].liveKN),
    ].fold<double>(0, (a, b) => a + b);

    final eccentricity = i.planLengthM == null ? null : 0.05 * i.planLengthM!;
    final forces = <SeismicStoreyForce>[];
    var shear = baseShear;
    for (var k = 0; k < i.storeys.length; k++) {
      final s = i.storeys[k];
      final wk = s.deadKN + psi * s.liveKN;
      final f = denominator == 0 ? 0.0 : zs[k] * wk / denominator * baseShear;
      final level = k + 1;
      forces.add(
        SeismicStoreyForce(
          level: level,
          heightM: s.heightM,
          zM: zs[k],
          weightKN: wk,
          forceKN: f,
          shearKN: shear,
          overturningKNm: f * zs[k],
          eccentricityM: eccentricity,
          torsionKNm: eccentricity == null ? null : eccentricity * f,
        ),
      );
      shear -= f;
    }

    // 9 — theta, 8-8-2-2 items 2-5 pp.150-151:
    //     theta = P_tot d_r / (V_tot h), d_r = 0.7 R d_e (eq 8-25 p.146).
    // The design drift is the analysis's elastic drift times 0.7 R; without it
    // there is no theta, and a run without theta is not a seismic design.
    final drifts = <double?>[];
    var missingDrift = false;
    for (final s in i.storeys) {
      final de = s.elasticDriftM;
      if (de == null) {
        missingDrift = true;
        drifts.add(null);
      } else {
        drifts.add(0.7 * r * de);
      }
    }

    var thetaMax = 0.0;
    var thetaLevel = 0;
    var thetaKnown = !missingDrift;
    final withTheta = <SeismicStoreyForce>[];
    for (var k = 0; k < forces.length; k++) {
      final f = forces[k];
      double? theta;
      if (drifts[k] != null && f.shearKN > 0 && f.heightM > 0) {
        final p = [for (var j = k; j < forces.length; j++) forces[j].weightKN]
            .fold<double>(0, (a, b) => a + b);
        theta = p * drifts[k]! / (f.shearKN * f.heightM);
        if (theta > thetaMax) {
          thetaMax = theta;
          thetaLevel = f.level;
        }
      } else {
        thetaKnown = false;
      }
      withTheta.add(
        SeismicStoreyForce(
          level: f.level,
          heightM: f.heightM,
          zM: f.zM,
          weightKN: f.weightKN,
          forceKN: f.forceKN,
          shearKN: f.shearKN,
          overturningKNm: f.overturningKNm,
          eccentricityM: f.eccentricityM,
          torsionKNm: f.torsionKNm,
          theta: theta,
        ),
      );
    }

    if (!thetaKnown) {
      gates.add(
        const SeismicGate(
          clause: '8-8-2-2',
          page: 'p.150',
          printed: 'θ = P_tot d_r / (V_tot h) لكل الأدوار',
          message:
              'الإزاحة المرنة لكل دور (d_e) مش مدخلة، فـθ مش محسوب. '
              'الحد ده هو اللي بيقول إذا كان المنشأ مسموح أصلاً (θ > 0.30 ممنوع)، '
              'ومفيش قص قاعدي بيتسلّم من غير θ.',
          codeRefusal: false,
        ),
      );
      return stop(SeismicStatus.incomplete);
    }

    final band = thetaBand(thetaMax);
    if (band == ThetaBand.notPermitted) {
      gates.add(
        SeismicGate(
          clause: '8-8-2-2',
          page: 'p.151',
          printed: 'غير مسموح أن يزيد المعامل θ عن 0.30',
          message:
              'θ = ${_n(thetaMax, 3)} > 0.30 — المنشأ غير مسموح بالكود. '
              'محتاج تقوية أو إعادة تصميم، ومفيش قوى زلزالية بتتسلّم من الحالة دي.',
        ),
      );
      return stop(SeismicStatus.refused);
    }
    if (band == ThetaBand.pDeltaAnalysis) {
      gates.add(
        SeismicGate(
          clause: '8-8-2-2',
          page: 'p.151',
          printed: 'في حالة 0.20 < θ ≤ 0.30 يجب التحليل بطريقة (P-Δ)',
          message:
              'θ = ${_n(thetaMax, 3)} > 0.20 في الدور $thetaLevel — الكود بيطلب '
              'تحليل (P-Δ) كامل، والمعامل التقريبي 1/(1−θ) مسموح للنطاق '
              '0.10–0.20 بس. المطلوب لتحليل P-Δ: تحليل إزاحات من الدرجة التانية '
              'على نفس النموذج بقساوة القطاعات المشروخة (8-7-1 p.134: أعمدة '
              '${kColumnStiffnessFactor.toStringAsFixed(2)} · كمرات '
              '${kBeamStiffnessFactor.toStringAsFixed(2)} · بلاطات '
              '${kSlabStiffnessFactor.toStringAsFixed(2)} من العطالة الكلية، ومن '
              'غير تخفيض في مساحة القطاع)، بالأحمال الرأسية P_tot والقوى الأفقية '
              'من 8-7-3، ويتكرر '
              'لحد ما الإزاحة d_r تستقر؛ وبعدها يُعاد حساب θ من الإزاحة الجديدة. '
              'الموديول عنده P_tot وV_tot لكل دور، والناقص هو الإزاحة من '
              'الدرجة التانية — مش المعامل.',
          codeRefusal: false,
        ),
      );
      return stop(SeismicStatus.refused);
    }

    final amplification = band == ThetaBand.amplify
        ? 1.0 / (1.0 - thetaMax)
        : 1.0;
    if (band == ThetaBand.amplify) {
      notes.add(
        'θ = ${_n(thetaMax, 3)} في نطاق 0.10–0.20 = كل قوى الزلزال مضروبة في '
        '1/(1−θ) = ${_n(amplification, 3)} (8-8-2-2 بند 3 p.151). '
        'المعامل نفسه مدى من 1.11 لـ1.25 حسب θ، فبيتحسب بالـθ الفعلي مش برقم ثابت.',
      );
    }

    final designBase = baseShear * amplification;
    final designForces = [
      for (final f in withTheta)
        SeismicStoreyForce(
          level: f.level,
          heightM: f.heightM,
          zM: f.zM,
          weightKN: f.weightKN,
          forceKN: f.forceKN * amplification,
          shearKN: f.shearKN * amplification,
          overturningKNm: f.overturningKNm * amplification,
          eccentricityM: f.eccentricityM,
          torsionKNm: f.torsionKNm == null
              ? null
              : f.torsionKNm! * amplification,
          theta: f.theta,
        ),
    ];

    // 10 — the drift limit, 8-8-3-2 p.154: d_r nu ≤ 0.0075 h, or 0.010 h for
    // elements fixed so they cannot interact. nu is the same importance group
    // as gamma_I (table 8-10 p.154).
    final driftLimitRatio = i.driftLimitFixedElements ? 0.010 : 0.0075;
    var worstDrift = 0.0;
    var worstHeight = 0.0;
    for (var k = 0; k < i.storeys.length; k++) {
      final d = drifts[k];
      if (d == null) continue;
      final ratio = d * nu;
      if (ratio > worstDrift) {
        worstDrift = ratio;
        worstHeight = i.storeys[k].heightM;
      }
    }
    if (worstHeight > 0) {
      checks.add(
        SeismicCheck(
          key: 'drift',
          text:
              'الحركة النسبية d_r ν = ${_n(worstDrift * 1000, 2)} مم في دور '
              'ارتفاعه ${_n(worstHeight, 2)} م — الحد '
              '${_n(driftLimitRatio * worstHeight * 1000, 2)} مم '
              '(8-8-3-2 p.154 · ν = ${_n(nu, 2)} من جدول 8-10)',
          clause: '8-8-3-2',
          page: 'p.154',
          value: worstDrift,
          limit: driftLimitRatio * worstHeight,
        ),
      );
    }

    // 11 — the foundation's R, 8-8-2-6 p.152: 60% of the structure's, never
    // below 1.0. Piles take 1.0. Applying the structure's R to the foundation
    // is the silent error that leaves the footing 40% short.
    final foundationR = math.max(0.60 * r, 1.0);
    const pileR = 1.0;

    // 12 — overturning and sliding, 8-8-2-4 p.151, under the 8-5 combinations:
    // the destabilising case is 0.90 D + S (203 eq 3-9 p.3-4), so the resisting
    // weight is 0.90 of the dead load and no live load.
    StabilityCheck? stability;
    final b = i.planWidthM;
    if (b == null) {
      notes.add(
        'الانقلاب والانزلاق مش محسوبين: بُعد المسقط في اتجاه القوة (B) مش مدخل. '
        'البند 8-8-2-4 p.151 بيطلب الفحصين تحت تركيبات 8-5، فده نقص في المخرجات مش نجاح.',
      );
    } else {
      final deadTotal = i.storeys.fold<double>(0, (s, e) => s + e.deadKN);
      final nStab = 0.90 * deadTotal;
      final otm = designForces.fold<double>(0, (s, f) => s + f.overturningKNm);
      final rm = nStab * b / 2.0;
      final sliding = designBase;
      final friction = i.frictionCoefficient == null
          ? 0.0
          : i.frictionCoefficient! * nStab;
      stability = StabilityCheck(
        overturningKNm: otm,
        resistingKNm: rm,
        overturningFactor: otm == 0 ? double.infinity : rm / otm,
        requiredOverturning: i.requiredOverturningFactor,
        slidingKN: sliding,
        frictionKN: friction,
        slidingFactor: sliding == 0 ? double.infinity : friction / sliding,
        requiredSliding: i.requiredSlidingFactor,
      );
      if (i.frictionCoefficient == null) {
        notes.add(
          'الانزلاق محسوب بقوة احتكاك صفر: معامل الاحتكاك مش مدخل. '
          'البند بيطلب الفحص ومابيديش معامل، فالمعامل مدخل المستخدم مش افتراض.',
        );
      }
      final ro = stability.requiredOverturning;
      if (ro != null) {
        checks.add(
          SeismicCheck(
            key: 'overturning',
            text:
                'الانقلاب: عزم القلب ${_n(otm, 1)} ك.ن.م مقابل مقاومة '
                '${_n(rm, 1)} ك.ن.م (0.90D + S) = معامل ${_n(stability.overturningFactor, 2)} '
                'والحد ${_n(ro, 2)} (8-8-2-4 p.151)',
            clause: '8-8-2-4',
            page: 'p.151',
            value: ro == 0 ? 0 : stability.overturningFactor,
            limit: ro,
            atLeast: true,
          ),
        );
      }
      final rs = stability.requiredSliding;
      if (rs != null && i.frictionCoefficient != null) {
        checks.add(
          SeismicCheck(
            key: 'sliding',
            text:
                'الانزلاق: قوة أفقية ${_n(sliding, 1)} ك.ن مقابل احتكاك '
                '${_n(friction, 1)} ك.ن (μ = ${_n(i.frictionCoefficient!, 2)}) '
                '= معامل ${_n(stability.slidingFactor, 2)} والحد ${_n(rs, 2)} '
                '(8-8-2-4 p.151)',
            clause: '8-8-2-4',
            page: 'p.151',
            value: rs == 0 ? 0 : stability.slidingFactor,
            limit: rs,
            atLeast: true,
          ),
        );
      }
    }

    steps.add(
      SeismicStep(
        'spectrum',
        'S = ${_n(factors.s, 3)} · T_B = ${_n(factors.tb, 2)} · '
            'T_C = ${_n(factors.tc, 2)} · T_D = ${_n(factors.td, 2)} — '
            'النوع (${type == SpectralType.type1 ? "1" : "2"}) وفئة ${soil.name.toUpperCase()} '
            '(جدول 8-3 p.123)',
        clause: '8-4-2-2',
        page: 'p.123',
      ),
    );
    steps.add(
      SeismicStep(
        't1',
        'T₁ = ${_n(t1, 4)} ث — ${i.periodSource == PeriodSource.codeFormula ? "المعادلة (B-1): C_t ${_n(ct, 3)} × H^0.75" : "من التحليل، بسقف 1.2 × (B-1) = ${_n(1.2 * codeT, 4)} ث"} '
            '(ملحق 8-ب p.156)',
        clause: '8-b-2',
        page: 'p.156',
      ),
    );
    steps.add(
      SeismicStep(
        'sd',
        'S_d(T₁) = ${_g(sd.sd)} — المعادلة (${sd.branch}) p.126'
            '${sd.floorApplied ? " · الأرضية 0.20 a_g γ_I حاكمة (القيمة قبلها ${_g(sd.beforeFloor)})" : ""}',
        clause: '8-4-2-5',
        page: 'p.126',
      ),
    );
    steps.add(
      SeismicStep(
        'fb',
        'F_b = S_d λ W = ${_g(sd.sd)} × ${_n(lambda, 2)} × ${_n(weight, 1)} = '
            '${_n(baseShear, 2)} ك.ن — من غير قسمة تانية على g (S_d بـg) '
            '(8-16 p.136)',
        clause: '8-7-3',
        page: 'p.136',
      ),
    );
    final sumForces = forces.fold<double>(0, (s, f) => s + f.forceKN);
    steps.add(
      SeismicStep(
        'distribution',
        'ΣF_i = ${_n(sumForces, 2)} ك.ن وF_b = ${_n(baseShear, 2)} ك.ن — '
            '${(sumForces - baseShear).abs() < 0.01 ? "مطابق" : "غير مطابق"} '
            '(8-18 p.138)',
        // Eq (8-18) belongs to the distribution clause 8-7-3-2-3, not the
        // torsional one: 8-7-3-2-4 begins on the same printed page with Eq
        // (8-19), and its item 4 (1.2 instead of 0.6) is on 139. Read on
        // printed 138 and 139.
        clause: '8-7-3-2-3',
        page: 'p.138',
      ),
    );
    steps.add(
      SeismicStep(
        'theta',
        'θ = ${_n(thetaMax, 3)} في الدور $thetaLevel — ${switch (band) {
          ThetaBand.neglected => "التأثيرات الثانوية تُهمل (θ ≤ 0.10)",
          ThetaBand.amplify => "القوى مضروبة في 1/(1−θ) = ${_n(amplification, 3)}",
          ThetaBand.pDeltaAnalysis => "تحليل (P-Δ) مطلوب",
          ThetaBand.notPermitted => "غير مسموح",
        }} (8-8-2-2 p.150–151)',
        clause: '8-8-2-2',
        page: 'p.151',
      ),
    );
    steps.add(
      SeismicStep(
        'foundation_r',
        'R الأساس = max(0.60 × ${_n(r, 2)}, 1.0) = ${_n(foundationR, 2)} · '
            'الخوازيق R = ${_n(pileR, 1)} (8-8-2-6 p.152)',
        clause: '8-8-2-6',
        page: 'p.152',
      ),
    );

    final failed = checks.any((c) => !c.pass);
    return SeismicReport(
      status: failed ? SeismicStatus.failed : SeismicStatus.computed,
      gates: gates,
      steps: steps,
      notes: notes,
      checks: checks,
      values: SeismicValues(
        zone: entry?.zone ?? '—',
        agG: ag,
        agFloored: agFloored,
        type: type,
        altTypeSdG: altSd,
        soil: soil,
        factors: factors,
        gammaI: gammaI,
        nu: nu,
        r: r,
        ct: ct,
        periodS: t1,
        periodIsCodeFormula: i.periodSource == PeriodSource.codeFormula,
        sdG: sd.sd,
        spectrumBranch: sd.branch,
        floorApplied: sd.floorApplied,
        lambda: lambda,
        weightKN: weight,
        baseShearKN: baseShear,
        forces: withTheta,
        thetaMax: thetaMax,
        thetaLevel: thetaLevel,
        thetaBand: band,
        amplification: band == ThetaBand.amplify ? amplification : null,
        designBaseShearKN: designBase,
        designForces: designForces,
        foundationR: foundationR,
        pileR: pileR,
        stability: stability,
        topDesignDriftM: worstHeight == 0 ? null : worstDrift,
        driftLimitM: worstHeight == 0 ? null : driftLimitRatio * worstHeight,
      ),
    );
  }
}

/// The four bands of 8-8-2-2 pp.150-151. The boundaries are the print's: 0.10
/// and 0.20 belong to the band below them ("0.10 ≤ θ ≤ 0.20"), 0.30 is the
/// last permitted value ("not permitted that θ exceeds 0.30").
ThetaBand thetaBand(double theta) {
  if (theta <= 0.10) return ThetaBand.neglected;
  if (theta <= 0.20) return ThetaBand.amplify;
  if (theta <= 0.30) return ThetaBand.pDeltaAnalysis;
  return ThetaBand.notPermitted;
}

/// The seismic combination of 203 (3-5) p.3-3, with the floor of (3-1) that
/// makes a lower combination inadmissible however right its arithmetic is.
class SeismicCombination {
  const SeismicCombination({
    required this.ultimate,
    required this.gravityFloor,
    required this.floorGoverns,
    required this.stability,
  });

  /// U = 1.12 D + alpha L + S.
  final double ultimate;

  /// 1.40 D + 1.60 L, eq (3-1) p.3-2: U is not allowed below it.
  final double gravityFloor;
  final bool floorGoverns;

  /// 0.90 D + S, eq (3-9) p.3-4, where the permanent load stabilises.
  final double stability;

  double get design => floorGoverns ? gravityFloor : ultimate;
}

/// Stage 5 and the combinations: the element actions, the frame type, the
/// joint's capacity and the two directions.
extension SeismicElements on SeismicActions {
  /// 203 (3-5) p.3-3. alpha is asked, never defaulted: 0.25 on a hospital
  /// halves the live load in the seismic combination. A missing use returns
  /// null - there is no combination without alpha.
  static SeismicCombination? combination({
    required double deadKN,
    required double liveKN,
    required double seismicKN,
    required BuildingUse? use,
  }) {
    if (use == null) return null;
    final a = SeismicActions.alphaFactor(use);
    final u = 1.12 * deadKN + a * liveKN + seismicKN;
    final floor = 1.40 * deadKN + 1.60 * liveKN;
    return SeismicCombination(
      ultimate: u,
      gravityFloor: floor,
      floorGoverns: u < floor,
      stability: 0.90 * deadKN + seismicKN,
    );
  }

  /// ECP 203 §3-2-1-1 (ب) item 4, p. 3-3, Eq [3-4] U = 0.8 (1.40 D.L. +
  /// 1.6 L.L. + 1.6 W.L.) against Eq [3-5] U = 1.12 D.L. + α L.L. + S, closing
  /// «ولا يجوز الجمع بين حالتي أحمال الرياح والزلازل»: wind and earthquake are
  /// never added, and the larger of the two governs.
  ///
  /// That is the second half of the clause only. The same clause keeps U from
  /// falling below Eq (3-1), 1.40 D.L. + 1.60 L.L., and [combination] carries
  /// that floor: a design that satisfies this rule can still sit under the
  /// minimum, and then the floor governs.
  ///
  /// α is the use's own and is asked, never defaulted: 0.25 residential, 0.50
  /// public and commercial, 1.00 silos, tanks and structures under
  /// long-duration live load. A residential α on a commercial building is a
  /// quiet underestimate of the seismic term.
  static double governingLateral({
    required double seismicKN,
    required double windKN,
  }) => math.max(seismicKN, windKN);

  /// ECP 201 8-7-3-5-1 p.143 against figure 8-4 p.144. A different subject from
  /// the wind-versus-seismic rule above, and the two are easy to confuse: this
  /// one combines the two horizontal components with each other (E_T =
  /// √(E²Fx + E²Fy), or E_Fx + 0.30 E_Fy), it does not choose between wind and
  /// earthquake. The clause makes SRSS primary and 100% + 0.30 the
  /// alternative, the figure names 100% + 0.30 the general case. Both are
  /// carried and the larger governs, so the choice between two prints cannot
  /// quietly lower a force.
  static ({double combined, double srss, double thirtyPercent, String governs})
  combineDirections({required double xKN, required double yKN}) {
    final srss = math.sqrt(xKN * xKN + yKN * yKN);
    final thirty = math.max(xKN + 0.30 * yKN, 0.30 * xKN + yKN);
    return (
      combined: math.max(srss, thirty),
      srss: srss,
      thirtyPercent: thirty,
      governs: srss >= thirty ? 'SRSS (8-7-3-5-1)' : '100٪ + 0.30 (شكل 8-4)',
    );
  }

  /// 8-7-3-2-4 p.139, eq (8-20): the torsional amplification, 0.6 or 1.2 of
  /// x/L_e. The 1.2 is for the two-directions-modelled-separately case.
  static double torsionalAmplification({
    required double xM,
    required double leM,
    bool separateModels = false,
  }) {
    if (leM <= 0) return 1.0;
    final k = separateModels ? 1.2 : 0.6;
    return 1.0 + k * (xM / leM);
  }

  /// 8-8-2-6 p.152: 60% of the structure's R, never below 1.0; an isolated
  /// footing with no tie beams is 1.0; a pile is 1.0, or 2.0 vertical and 1.5
  /// inclined where plastic hinges at the caps are detailed for.
  static double foundationResponseFactor({
    required double structureR,
    bool tiedByTieBeams = true,
  }) {
    if (!tiedByTieBeams) return 1.0;
    return math.max(0.60 * structureR, 1.0);
  }

  /// Piles: 1.0 by the clause; 2.0 vertical and 1.5 inclined only where the
  /// plastic hinges at the caps are detailed as the clause requires, and that
  /// is a declaration the user makes, not a default.
  static double pileResponseFactor({
    bool plasticHingesAtCaps = false,
    bool inclined = false,
  }) {
    if (!plasticHingesAtCaps) return 1.0;
    return inclined ? 1.5 : 2.0;
  }

  /// 6-8-2-3-2 item c, printed p.6-87: where N > 0.04 A_g f_cu the column
  /// moments at a joint must be at least 1.2 times the beams'. Below that
  /// compression the clause does not ask for it, and a check that is not asked
  /// is not a pass.
  ///
  /// A_g is the gross area the page prints. A_c, the concrete area, is smaller
  /// wherever the section is hollow, and a smaller area puts the threshold
  /// lower: the check would then fire on a column the clause does not send to
  /// it. The name is the guard.
  static JointCapacity? jointCapacity({
    required List<double>? beamCapacitiesKNm,
    required double? sumColumnCapacitiesKNm,
    required double? axialKN,
    required double? grossAreaMm2,
    required double? fcu,
  }) {
    if (beamCapacitiesKNm == null || beamCapacitiesKNm.isEmpty) return null;
    if (sumColumnCapacitiesKNm == null) return null;
    if (axialKN == null || grossAreaMm2 == null || fcu == null) return null;
    final ratio = axialKN * 1000.0 / (grossAreaMm2 * fcu);
    final sumBeam = beamCapacitiesKNm.fold<double>(0, (a, b) => a + b);
    return JointCapacity(
      sumBeamKNm: sumBeam,
      sumColumnKNm: sumColumnCapacitiesKNm,
      requiredColumnKNm: 1.2 * sumBeam,
      compressionRatio: ratio,
      required: ratio > 0.04,
    );
  }
}

/// The zone cell as the page prints it: the stored '3,2' is «3،2» on p.119,
/// and a note that quotes the table quotes what the table prints.
String _zoneCell(String zone) => zone
    .replaceAllMapped(RegExp(r'[0-9]'), (m) => '0123456789'[int.parse(m[0]!)])
    .replaceAll(',', '،');

String _n(double v, int d) => v.toStringAsFixed(d);

String _g(double v) => '${v.toStringAsFixed(4)} g';

String _pct(double v) => '${(v * 100).toStringAsFixed(1)}٪';
