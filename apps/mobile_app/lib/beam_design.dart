import 'dart:math' as math;

import 'k_limits.dart';

import 'bar_schedule.dart';
import 'beam_engine.dart';
import 'seismic_engine.dart';
import 'stirrup_detail.dart';
import 'torsion_engine.dart';
import 'cover_inputs.dart';
import 'continuous_beam.dart';
import 'crack_width.dart';
import 'ec_modulus.dart' as ec;

// The beam design pass: the section is chosen by the app from the moments the
// continuous solve produces, using his workbook's own flexure and shear
// formulas (lib/beam_engine.dart, transcribed cell by cell from Beams AN8 to
// CF8 and checked against them). Nothing here is a remembered table.
//
// The depth search takes the shallowest section, in 50 mm steps, whose
// Mu,lim (his AZ8) is at least the design moment. That is his own limit
// criterion; no other limit is applied and none is invented.

class BeamDesignInputs {
  const BeamDesignInputs({
    this.widthMm = 250,
    // Required, not defaulted: the section depth, the steel and the lever arm
    // all come off the two grades, so a beam designed on the engine's own
    // 30/400 is a beam for another building that prints a plausible number.
    required this.fcu,
    required this.fy,
    this.coverMm = 25,
    this.bottomBarMm = 16,
    this.topBarMm = 16,
    this.stirrupMm = 8,
    this.flangeWidthMm = 0,
    this.flangeLimitMm = 0,
    this.flangeThicknessMm = 0,
    this.supportWidthMm = 0,
    this.unbracedLengthMm = 0,
    this.firePeriodHours = CoverInputs.firePeriodHours,
    this.maxDepthMm = 0,
    this.headroomM = 2.1,
    this.columnWidthM = 0.5,
    this.covers = const CoverInputs(),
    this.shearOverrideKN,
    this.momentOverrideKNm,
    this.hoggingOverrideKNm,
    this.saggingOverrideKNm,
    this.torsionKNm = 0,
    this.torsionType,
    this.torsionWallMm = 0,
    this.torsionLongBarMm = 16,
    this.seismicBeam,
    this.ductility,
    this.mildSteel,
    this.section,
    this.concreteModulusMpa,
    this.sustainedLiveFraction,
    this.elementLabel = '',
  });

  /// The exposure section of this element (Table 4-11, cl. 4-3-2). Null is
  /// "not set", and the crack check refuses rather than taking the mildest
  /// section. It is not the cover class of cover_inputs.dart: the cover tables
  /// sort a member by what attacks it, this table sorts it by how exposed the
  /// tension face is, and no page read joins the two.
  final ExposureSection? section;

  /// Ec in N/mm2. The app has no source for it yet, so it is null and the crack
  /// check refuses by name instead of using 4400 sqrt(fcu).
  final double? concreteModulusMpa;

  /// The share of the live load that is sustained, for the long-term
  /// deflection. Null is the code's own position: it names "the permanent part
  /// of the live loads" and prints no value for it, so it is the designer's and
  /// the long-term term is not computed without it.
  final double? sustainedLiveFraction;

  /// Which element this is, so a refusal names the beam to go and set rather
  /// than saying "exposure missing" somewhere on a building.
  final String elementLabel;

  /// The frame's ductility grade, from the seismic module. Null is not stated,
  /// and a beam stated as seismic with no grade gets no critical-region spacing
  /// rather than the limited grade's.
  final DuctilityLevel? ductility;

  final double widthMm, fcu, fy, coverMm, bottomBarMm, topBarMm, stirrupMm;

  /// cl 4-2-1-2-ج: whether this beam's bars are mild steel, because the
  /// percentage floor is 0.25 per cent of A_c for mild and 0.15 to 0.18 per
  /// cent for deformed. It is derived from the grade at the one place the grade
  /// is read (beam_loads.dart, fy <= 240 as development_length.dart already
  /// draws that boundary), so a beam at fy 400 is not held to the mild figure.
  /// Null is a caller that did not say, and then the mild figure stands in.
  final bool? mildSteel;

  /// The flange width the beam is designed with, from his own AQ8 formula in
  /// lib/beam_loads.dart: bw + MIN(alpha L / 2, ...). That is a different cell
  /// from b_e (cl 6-3-1-8, Eqs 6-27), and the two must not be swapped: on his
  /// grid X1 AQ8 gives 650 mm, which is what his row prints.
  final double flangeWidthMm;

  /// The b_e of cl 6-3-1-8 / 6-3-1-9 for this line, from lib/flange_width.dart.
  /// It is not the same quantity as [flangeWidthMm], which is his AQ8 cell: the
  /// design uses the smaller of the two, and a flange the clause does not allow
  /// is refused with both numbers rather than designed on.
  final double flangeLimitMm;

  /// The slab thickness over the beam, which cl 6-3-1-9 needs: the flange has
  /// to be at least half the web wide and the links have to reach into it.
  final double flangeThicknessMm;

  /// cl 4-2-4-1: the length the beam bears on at its support, mm. 0 means it
  /// was not given, and then the bearing check does not run - and says so. It
  /// is not the column width: a 300 x 600 column carrying a beam on its 300
  /// face bears on 300, and taking 500 there makes the capacity larger than the
  /// real one.
  final double supportWidthMm;

  /// cl 6-3-1-7: the distance between the points that restrain the compression
  /// zone. 0 means it was not held, and the longest span stands in for it with
  /// a sentence on the row saying so.
  final double unbracedLengthMm;

  /// The fire period. He set it at two hours, so two is the app's default now;
  /// null still means unset, and an unset period is not evaluated rather than
  /// assumed.
  final double? firePeriodHours;

  /// The deepest section the storey can take and still leave [headroomM] clear
  /// under it. 0 means no limit is applied.
  final double maxDepthMm;
  final double headroomM;

  /// The column the beam frames into, m. The shear is taken at its face.
  final double columnWidthM;

  /// The covers he typed, so the fire line reads his number and not a sentence
  /// written into this file.
  final CoverInputs covers;

  /// The design shear when it comes from a separate shear-load case, as his
  /// sheet does with the Q-equivalent slab load. Null means take it from
  /// [result].
  ///
  /// Null, not zero: a zero sentinel cannot say "not set" on a quantity whose
  /// real values run through zero, and one of these three does. The hogging is
  /// negative on every member, so `hoggingOverrideKNm > 0` was false for every
  /// value the envelope could hand it, and the redistributed hogging was
  /// silently dropped: the card printed the redistributed design moment and
  /// then sized the top steel on the elastic one, four lines apart. The sign
  /// carried a meaning it was never given. Null is the absence; a number is the
  /// number, sign and all.
  final double? shearOverrideKN;

  /// The moment the section is designed for, when the caller has an envelope
  /// of live-load patterns rather than a single all-spans-loaded solve. Null
  /// means take it from [result].
  final double? momentOverrideKNm;

  /// The hogging the top steel is sized for, from the same envelope. Null means
  /// take it from [result]; the value itself is negative, as hogging is.
  final double? hoggingOverrideKNm;

  /// The sagging the bottom steel is sized for, from the same envelope. Null
  /// means take it from [result].
  ///
  /// This one was missing while the other three existed, and it is the half of
  /// the design that had never seen the envelope at all: the bottom steel was
  /// sized on the all-spans-loaded solve (79.14 on X1) while the envelope's own
  /// worst span case, the outer spans loaded and the middle one light, is 81.97
  /// - the alternate loading that governs the span in a continuous beam. The
  /// redistribution raises it again, to 86.58. A moment that is understated by
  /// the load case is an under-design in the one direction that matters.
  final double? saggingOverrideKNm;

  /// The torsion this beam carries, kN.m, and which kind it is. The section is
  /// chosen with it, not designed first and checked after: a section that cannot
  /// carry the torsion is not a candidate at all.
  final double torsionKNm;
  final TorsionType? torsionType;

  /// A hollow section's wall thickness, mm. Zero is a solid section.
  final double torsionWallMm;

  /// The diameter of the additional longitudinal torsion bars.
  final double torsionLongBarMm;

  /// cl 6-8-2-2-2: whether this beam is part of a seismic frame. Null is
  /// nobody having said, and it is not false: false is someone having said it
  /// is not seismic, and the row prints the difference. A beam whose frame
  /// nobody stated gets no critical-region spacing claimed for it.
  final bool? seismicBeam;
}

class BeamDesign {
  BeamDesign({
    required this.depthMm,
    required this.asPosMm2,
    required this.asNegMm2,
    required this.asMinMm2,
    required this.muLimKNm,
    required this.muLimHogKNm,
    required this.muKNm,
    required this.qMPa,
    required this.qcuMPa,
    required this.qUmaxMPa,
    required this.stirrupSpacingMm,
    required this.stirrupMaxSpacingMm,
    required this.dBottomMm,
    required this.dTopMm,
    required this.fireLine,
    required this.assumptions,
    this.torsion,
    this.sideBarsPerFace = 0,
    this.sideBarDiaMm = 0,
    this.sideBarSpacingMm = 0,
    required this.governing,
    this.governingKey = '',
    this.governingArgs = const [],
    required this.widthMm,
    required this.stirrupLegs,
    required this.stirrupBarMm,
    required this.headroomM,
    required this.saggingKNm,
    required this.hoggingKNm,
    required this.columnWidthM,
    required this.shearKN,
    required this.lateralLine,
    required this.bearingLine,
    this.lateralOk = false,
    this.bearingOk = false,
    this.lateralUnbracedMm,
    this.lateralLimitMm,
    this.bearingCapacityKN,
    this.bearingDemandKN,
    this.fireCoverEquivalentMm,
    this.fireCoverRequiredMm,
    this.review,
    this.seismicStirrups,
    this.serviceMomentKNm = 0,
    this.serviceHoggingKNm = 0,
    this.crackLine = '',
    this.deflectionLine = '',
    this.deflectionComputed = false,
    this.asPrimePosMm2 = 0,
    this.asPrimeNegMm2 = 0,
    this.reliesOnCompressionSteel = false,
    this.compressionSteelLine = '',
  });

  /// cl ٤-٢-١-٢-٤-د, printed p.4-8: the compression steel this section needs
  /// because the moment is past the singly reinforced limit, face by face.
  /// Zero means that face does not need any.
  final double asPrimePosMm2, asPrimeNegMm2;

  /// Whether any face of the chosen section leans on compression steel. A
  /// section search takes one only when no singly reinforced section fits, and
  /// the verdict reads this so a doubly reinforced line is never a bare PASS.
  final bool reliesOnCompressionSteel;

  /// The sentence the card prints for it, empty when it does not apply.
  final String compressionSteelLine;

  /// The unfactored moments beside the factored ones, from the same solve:
  /// the section is designed on [muKNm] and the service checks run on these.
  final double serviceMomentKNm, serviceHoggingKNm;

  /// The crack check of cl. 4-3-2, or the reason it did not run.
  final String crackLine;

  /// The deflection check, or the reason it did not run, and whether it ran.
  /// A beam whose checks pass and whose deflection was never computed is
  /// PARTIAL on the screen, and this is the flag that says so.
  final String deflectionLine;
  final bool deflectionComputed;

  final double depthMm;
  final double asPosMm2, asNegMm2, asMinMm2;

  /// The sagging limit at the bottom face and the hogging limit at the top
  /// face. Both are checked: a beam whose support moment governs is not
  /// accepted on its span moment alone.
  final double muLimKNm, muLimHogKNm, muKNm;
  final double qMPa, qcuMPa;

  /// Eq 4-27's ceiling on the shear stress, shown beside q on the card whether
  /// or not it governs, so the margin (or its absence) is visible.
  final double qUmaxMPa;
  final double stirrupSpacingMm;

  /// The spacing the minimum shear reinforcement would allow, which is not the
  /// design spacing and must never be shown as if it were.
  final double stirrupMaxSpacingMm;

  /// The effective depth the bottom steel was sized at, and the one the top
  /// steel was sized at. They are not the same number: the top steel sits on
  /// the stirrup with a bar under it, so its lever arm is shorter.
  final double dBottomMm, dTopMm;

  /// What the fire check says, in words, including when it was not evaluated.
  final String fireLine;

  /// The torsion design of the section that was chosen, or null when this beam
  /// carries no torque. It was computed for every candidate - a section that
  /// cannot carry the torsion is dropped - and then thrown away at the return,
  /// so the beam's own verdict could not read it and a line whose torsion was
  /// refused came back PASS. The same object the candidate search judged, not a
  /// second computation.
  final TorsionDesign? torsion;

  /// cl 6-3-1-9 (5) and (6): side-face bars on a deep beam, at 300 mm or
  /// closer, of a diameter at least sqrt(S_b b / f_y). The engine computed all
  /// three on every beam and no reader existed anywhere, so the drawing did not
  /// show them and the bar list did not order them: a beam over 600 mm deep was
  /// detailed without the bars its own clause asks for.
  final int sideBarsPerFace;
  final double sideBarDiaMm;
  final double sideBarSpacingMm;

  /// Everything the design rests on that is not the code: stated, not implied.
  final List<String> assumptions;

  /// Which condition set the depth: flexure, shear, or the buildable stirrup
  /// spacing. Printed on the card so the choice is not a mystery.
  final String governing;

  /// [governing] as a template with `{0}` slots, and the numbers that fill it,
  /// so the sentence can be spoken in Arabic without the numbers baked in.
  final String governingKey;
  final List<String> governingArgs;

  /// The section the engine landed on: width, and the stirrup arrangement it
  /// needed to keep the spacing buildable.
  final double widthMm;
  final double stirrupLegs;
  final double stirrupBarMm;

  /// Clear height under the beam soffit, m.
  final double headroomM;

  /// The moment each steel row is designed for, and the column the shear is
  /// taken at the face of, so no number on the card is unattributed.
  final double saggingKNm, hoggingKNm, columnWidthM;

  /// The design shear the stirrups were sized against, kN.
  final double shearKN;

  /// Why the engine's own row is not a design, carried from [BeamResult.review]
  /// so the screen and the report read the engine's sentence and not a second
  /// copy of it. Null on a row that was designed. A reviewed row still has
  /// numbers on it, and none of them is a result: the stirrup spacing in
  /// particular is the minimum-spacing fallback, never a design.
  final String? review;

  /// cl 6-3-1-7, in words, including when the unbraced length was not held so
  /// the check was not made. Never empty: a check that was not made says so.
  final String lateralLine;

  /// cl 4-2-4-1, in words, on the same terms as [lateralLine].
  final String bearingLine;

  final bool lateralOk, bearingOk;

  /// The two numbers behind the lateral row, when the engine held the unbraced
  /// length. Null is the length not being held, and the row then says it was
  /// not checked instead of printing a verdict with nothing behind it.
  final double? lateralUnbracedMm, lateralLimitMm;

  /// cl 4-2-4-1's two numbers: what the concrete under the support carries, and
  /// the reaction it carries. Null on the same terms as [lateralUnbracedMm].
  final double? bearingCapacityKN, bearingDemandKN;

  /// The fire row's two numbers: the cover in place, plaster included at the
  /// value the note on p.2-41 allows, against the cover the two-hour row of
  /// جدول ٢-٢٦ asks for. Null when no fire value is transcribed for this beam,
  /// and then the row claims no verdict.
  final double? fireCoverEquivalentMm, fireCoverRequiredMm;

  /// cl 6-8-2-2-2: the critical-region stirrup limits, or null when the beam's
  /// frame was not stated or a dimension they need was not held. The row prints
  /// [SeismicStirrupLimits.note] either way, so "nobody said" and "not seismic"
  /// and "no links needed" never look alike.
  final SeismicStirrupLimits? seismicStirrups;

  /// The clause's own sentence for this row, never empty.
  String get seismicLine =>
      seismicStirrups?.note ??
      'cl 6-8-2-2-2: no seismic stirrup limits were computed for this row.';

  /// True when the shear is carried, either by the concrete alone or by
  /// stirrups at a spacing that can be built.
  bool get shearOk => stirrupSpacingMm >= 75;

  /// What the shear row says, without a bare FAIL next to a finished section.
  String get shearLine {
    if (qUmaxMPa <= 0) {
      // The ceiling of Eq 4-27 is 0.70 sqrt(fcu/gamma_c). With no fcu the
      // ceiling is not computed, and the old line fell through to "concrete
      // alone carries it" - a pass on a number nobody worked out.
      return 'q ${qMPa.toStringAsFixed(2)} MPa, and the ceiling of Eq 4-27 is '
          'not computed (no fcu), so the shear verdict is partial: the section '
          'is not cleared and it is not failed';
    }
    if (qMPa > qUmaxMPa) {
      return 'q ${qMPa.toStringAsFixed(2)} MPa over q_umax ${qUmaxMPa.toStringAsFixed(2)} MPa '
          '(ratio ${(qMPa / qUmaxMPa).toStringAsFixed(2)}, Eq 4-27): the section is too small in '
          'shear, and no stirrup spacing is given for it';
    }
    final carried = qMPa <= qcuMPa
        ? '${qMPa.toStringAsFixed(2)} MPa against ${qcuMPa.toStringAsFixed(2)} MPa, concrete alone carries it'
        : '${qMPa.toStringAsFixed(2)} MPa against ${qcuMPa.toStringAsFixed(2)} MPa, stirrups carry the excess '
              'at ${stirrupSpacingMm.toStringAsFixed(0)} mm centres';
    return qUmaxMPa > 0
        ? '$carried · q_umax ${qUmaxMPa.toStringAsFixed(2)} MPa (Eq 4-27)'
        : carried;
  }

  bool get flexureOk => muLimKNm >= muKNm;
  double get asGoverningMm2 => asPosMm2 > asNegMm2 ? asPosMm2 : asNegMm2;
}

BeamDesign designBeamLine(
  ContinuousBeamResult result,
  BeamDesignInputs inp, {
  double serviceMomentKNm = 0,
  double serviceHoggingKNm = 0,
  String deflectionLine = '',
  bool deflectionComputed = false,
}) {
  final mu = inp.momentOverrideKNm ?? result.designMoment;
  // The design shear is what arrives from one side at the face of the column,
  // not the support reaction, which is both spans pushing in together.
  final q = inp.shearOverrideKN ?? result.designShearAtFace(inp.columnWidthM);
  final asNeg = inp.hoggingOverrideKNm?.abs() ?? result.maxHogging.abs();
  // The span moment the bottom steel is sized for: the envelope's, when the
  // caller has one, and the plain solve's when it does not.
  final sagging = inp.saggingOverrideKNm ?? result.maxSagging;
  // The top steel is sized for the hogging the card prints, which occurs at
  // the interior supports. The first and last entries of supportMoments are
  // the end supports, and those are pinned, so they carry no hogging at all:
  // sizing the top steel from them is how this card came to print a design
  // moment of 98.9 and size 315 mm2 against it.
  final asNegLeft = asNeg;
  final asNegRight = asNeg;

  // His depth rule, read out of his Beams sheet cell by cell (Z and AA columns):
  // the depth is the larger of the deflection depth and the moment depth, each
  // rounded up to 50 mm, and the engine may not choose a shallower section.
  //
  // Deflection depth: U = L(mm) / (ratio x mf_fy) with the span/depth ratio from
  // his Tables C60/C61/C62 (12 simply supported, 14 one end continuous, 16 both
  // ends) and mf_fy 0.9714286 from Loads C18; never below tb_min 400 (Inputs
  // C65); rounded up to 50.
  // Moment depth: d = sqrt(M / (bm_kstr x K_lim x fcd x b)) with bm_kstr 0.8
  // (Tables C21) and K_lim 0.223232 (Loads C17), then t = d + cover 25 (Inputs
  // C33) + stirrup 8 (C43) + the larger top/extra bar 16 (C41/C42) + half of
  // max(25, extra) for the bar below; rounded up to 50.
  double hisDepthMm() {
    final spanM = result.spans.isEmpty
        ? 0.0
        : result.spans.map((e) => e.lengthM).reduce((a, b) => a > b ? a : b);
    if (spanM <= 0) return 0;
    final spanCount = result.spans.length;
    var deflection = 0.0;
    for (var i = 0; i < spanCount; i++) {
      final d = i + 1;
      final ratio = spanCount == 1
          ? 12.0
          : d == 1
          ? 14.0
          : d == spanCount
          ? 16.0
          : 14.0;
      final u = spanM * 1000 / (ratio * 0.971428571428571);
      if (u > deflection) deflection = u;
    }
    final v = deflection < 400 ? 400.0 : (deflection / 50).ceil() * 50.0;
    const bmKstr = 0.8;
    // K_lim from the grade, not frozen at the fy 400 value.
    final kLim = kKlimFor(inp.fy);
    final fcd = 0.67 * inp.fcu / 1.5;
    final m = mu > asNeg ? mu : asNeg;
    final dReq = math.sqrt(m * 1000000 / (bmKstr * kLim * fcd * 250.0));
    final tMoment =
        dReq +
        inp.coverMm +
        inp.stirrupMm +
        (inp.topBarMm > inp.stirrupMm ? inp.topBarMm : inp.stirrupMm) +
        ((25.0 > inp.stirrupMm ? 25.0 : inp.stirrupMm) / 2);
    final z = (tMoment / 50).ceil() * 50.0;
    return v > z ? v : z;
  }

  final hisDepth = hisDepthMm();

  // The length over which the torsion steel is counted: the longest span on the
  // line, because that is where a torsion moment has the most length to run.
  final torsionRegionM = result.spans.isEmpty
      ? 0.0
      : result.spans.map((s) => s.lengthM).reduce(math.max);
  // The two checks the engine makes beyond flexure and shear, and the inputs
  // each needs. The unbraced lateral length is taken as the longest span: the
  // slab does restrain the top flange, but crediting it is a claim about
  // continuous restraint that nothing here measures, so the check runs on the
  // span and a beam over the limit is flagged rather than passed.
  final longestSpanM = result.spans.isEmpty
      ? 0.0
      : result.spans.map((e) => e.lengthM).reduce(math.max);
  final unbracedHeld = inp.unbracedLengthMm > 0;
  final unbracedMm = unbracedHeld ? inp.unbracedLengthMm : longestSpanM * 1000;
  // Bearing is the reaction at the support, which is every span pushing in
  // together. That is not the one-sided shear at the face the stirrups are
  // sized for, and the two must not be swapped.
  final bearingKN = result.designShear;

  // A stirrup spacing below this is not a design, it is a section that is too
  // small. 75 mm is engineering judgement, not a code value, and the screen
  // says so.
  const minBuildableSpacingMm = 75.0;

  // The section is not fixed: the depth, the width and the stirrup arrangement
  // are all the engine's to choose, in that order of preference, because a
  // 250 wide beam cannot always carry a heavy shear by getting deeper. His
  // sheet's 250 x 700 is a starting section, not a law.
  const widths = <double>[250, 300, 350, 400];
  const legOptions = <double>[2, 4];
  const barOptions = <double>[8.0, 10.0, 12.0];

  BeamResult? best;
  // True when a candidate was dropped because its torsion could not be
  // computed. Without this the failure below says no section fits, and the
  // reason it does not fit is a torsion calculation that never ran.
  var torsionUncomputed = false;
  var bestDepth = 0.0, bestWidth = 0.0;
  var bestLegs = 2.0;
  var bestBar = 8.0;
  var governing = '';
  // The same sentence with its numbers left as slots, so the screen can say it
  // in the other language without the numbers being baked in.
  var governingKey = '';
  var governingArgs = <String>[];
  String gov(String key, List<String> args) {
    governingKey = key;
    governingArgs = args;
    var out = key;
    for (var i = 0; i < args.length; i++) {
      out = out.replaceAll('{$i}', args[i]);
    }
    return out;
  }

  var flexureOnly = 0.0;

  (bool, BeamResult, double, double, double, double) tryAt(
    double depth,
    double w, {
    required bool cap,
    bool allowDoubly = false,
  }) {
    if (cap && inp.maxDepthMm > 0 && depth > inp.maxDepthMm) {
      return (false, _dummy, 0, 0, 0, 0);
    }
    // cl 4-2-2-1-6-b: a web 400 mm or wider is detailed with four branches,
    // not two, so the search does not offer a two-leg stirrup at that width.
    final legsFrom = w >= 400 ? 4.0 : 2.0;
    for (final legs in legOptions.where((l) => l >= legsFrom)) {
      for (final bar in barOptions) {
        BeamResult run({double? dB, double? dT}) => designBeam(
          width: w,
          depth: depth,
          fcu: inp.fcu,
          fy: inp.fy,
          cover: inp.coverMm,
          bottomBar: inp.bottomBarMm,
          topBar: inp.topBarMm,
          // The stirrup diameter the section is measured with is the one it is
          // detailed with. Before this, the depth used the input bar (8) while
          // the design detailed a 10, and the sheet printed both.
          stirrup: bar,
          muPos: sagging,
          muNegLeft: asNegLeft.abs(),
          muNegRight: asNegRight.abs(),
          qSupport: q,
          seismicBeam: inp.seismicBeam,
          ductility: inp.ductility,
          mildSteel: inp.mildSteel,
          flangeWidth: inp.flangeWidthMm,
          flangeLimitMm: inp.flangeLimitMm,
          flangeThicknessMm: inp.flangeThicknessMm,
          stirrupLegs: legs,
          stirrupBar: bar,
          torsionKnm: inp.torsionKNm,
          torsionType: inp.torsionType,
          torsionStirrupBar: bar,
          torsionLongBarMm: inp.torsionLongBarMm,
          hollowWallMm: inp.torsionWallMm,
          clearSpanM: torsionRegionM,
          unbracedLengthMm: unbracedMm,
          unbracedAssumed: !unbracedHeld,
          supportWidthMm: inp.supportWidthMm,
          bearingReactionKN: bearingKN,
          dBottomOverride: dB,
          dTopOverride: dT,
        );
        var r = run();
        // The bars a design asks for may need two rows, and a two-row layer sits
        // lower than the one-row assumption the engine carries. Lay them out, and
        // design again at the depth they give - until the depth the design reports
        // is the depth its own bars produce, which is the only way one page can
        // carry one number. Three passes at most: the areas move a few per cent
        // and a loop that never settles would be a design that never settles.
        for (var pass = 0; pass < 3; pass++) {
          // A design in REVIEW can carry an area that is not a number (a torque
          // with no type yet), and a layout of NaN is not a layout: skip the pass
          // and let the REVIEW stand on its own number.
          final topNeed =
              (r.asNegLeft > r.asNegRight ? r.asNegLeft : r.asNegRight) >
                  r.asMinTotalMm2
              ? (r.asNegLeft > r.asNegRight ? r.asNegLeft : r.asNegRight)
              : r.asMinTotalMm2;
          if (!r.asPos.isFinite || !topNeed.isFinite) break;
          // A bar diameter of zero is a section nobody has stated yet: there is
          // no row to lay out and no depth to read off it.
          if (inp.bottomBarMm <= 0 || inp.topBarMm <= 0) break;
          final bottomLayout = beamBarLayout(
            requiredMm2: r.asPos,
            widthMm: w,
            coverMm: inp.coverMm,
            stirrupMm: bar,
            sheetMm: [inp.bottomBarMm],
          );
          final topLayout = beamBarLayout(
            requiredMm2: topNeed,
            widthMm: w,
            coverMm: inp.coverMm,
            stirrupMm: bar,
            sheetMm: [inp.topBarMm],
          );
          final dB = beamLayerDepthMm(
            depthMm: depth,
            coverMm: inp.coverMm,
            layout: bottomLayout,
          );
          final dT = beamLayerDepthMm(
            depthMm: depth,
            coverMm: inp.coverMm,
            layout: topLayout,
          );
          if ((dB - r.dBottom).abs() < 0.5 && (dT - r.dTop).abs() < 0.5) break;
          r = run(dB: dB, dT: dT);
        }

        // A row with no designed spacing has nothing to check against the
        // buildable minimum: it is skipped here, not given the maximum.
        final spacing = (r.sSupport ?? 0) > 0 ? r.sSupport! : r.sMax;
        // When the concrete alone cannot carry the shear, the stirrups are
        // doing structural work, and two T8 legs at 200 mm sit within one per
        // cent of the requirement at this size of beam. A margin that thin is
        // not a margin, so a section that needs stirrups is detailed with at
        // least T10. It is a detailing rule of this app, not a code clause.
        if (r.q > r.qcu && bar < 10) continue;
        // A section that cannot carry the torsion is not a candidate. When
        // the torsion itself could not be computed, that is recorded: it is a
        // different answer from "this section is too small for it".
        if (inp.torsionKNm > 0 &&
            (r.torsion == null ||
                r.torsion!.refused ||
                r.torsion!.steel == null)) {
          torsionUncomputed = true;
          continue;
        }
        // Two moments, two faces. The sagging moment is carried on the bottom
        // steel, so it is read against the limit at dB; the hogging moment is
        // carried on the top steel, so it is read against the limit at dT. Only
        // the sagging one used to be compared, and it was compared at the wrong
        // face - so a section could be accepted for a hogging moment nobody
        // checked, on a beam where the support moment governs.
        final saggingOk = r.muLimBottom >= mu;
        final hoggingOk = r.muLimTop >= asNeg;
        // cl ٤-٢-١-٢-٤-د, printed p.4-8: a section that leans on compression
        // steel is taken only in the second pass, when no singly reinforced
        // section fits. Compression steel is a warning, not a normal outcome:
        // it is harder to build, harder to inspect, and the clause's own item 4
        // prefers a larger section to more top steel.
        final doublyOk = allowDoubly && r.flexureOk && r.doublyOk;
        // A section the steel does not fit in is not a section, whatever it
        // carries: 4 per cent of b x h is the ceiling, and past it the answer
        // is a bigger beam.
        if ((saggingOk && hoggingOk || doublyOk) &&
            r.steelFits &&
            spacing >= minBuildableSpacingMm) {
          return (true, r, depth, w, legs, bar);
        }
      }
    }
    return (false, _dummy, 0, 0, 0, 0);
  }

  // The lightest section that works: smallest concrete area b x d, and the
  // shallower of two equal areas. A beam does not get deeper when widening the
  // web will do, and it does not get wider when a little depth will do.
  var bestArea = double.infinity;
  var fellBackToDoubly = false;
  void search({required bool allowDoubly}) {
    for (var depth = 300.0; depth <= 1400.0; depth += 50) {
      // His rule sets a floor on the depth: a shallower section is not one he
      // would design, whatever it might carry.
      if (hisDepth > 0 && depth < hisDepth) continue;
      if (flexureOnly == 0) {
        final probe = designBeam(
          width: 250,
          depth: depth,
          fcu: inp.fcu,
          fy: inp.fy,
          cover: inp.coverMm,
          bottomBar: inp.bottomBarMm,
          topBar: inp.topBarMm,
          stirrup: inp.stirrupMm,
          seismicBeam: inp.seismicBeam,
          ductility: inp.ductility,
          muPos: sagging,
          muNegLeft: asNegLeft.abs(),
          muNegRight: asNegRight.abs(),
          qSupport: q,
          mildSteel: inp.mildSteel,
          flangeWidth: inp.flangeWidthMm,
          flangeLimitMm: inp.flangeLimitMm,
          flangeThicknessMm: inp.flangeThicknessMm,
        );
        if (probe.muLimBottom >= mu && probe.muLimTop >= asNeg) {
          flexureOnly = depth;
        }
      }
      if (inp.maxDepthMm > 0 && depth > inp.maxDepthMm) continue;
      for (final w in widths) {
        final area = w * depth;
        if (area >= bestArea) continue;
        final (ok, r, d2, w2, legs, bar) = tryAt(
          depth,
          w,
          cap: true,
          allowDoubly: allowDoubly,
        );
        if (ok) {
          best = r;
          bestDepth = d2;
          bestWidth = w2;
          bestLegs = legs;
          bestBar = bar;
          bestArea = area;
        }
      }
    }
  }

  // First pass: singly reinforced only.
  search(allowDoubly: false);
  // Second pass: the same search, now allowed to take a section that leans on
  // compression steel, because nothing singly reinforced fits.
  if (best == null) {
    search(allowDoubly: true);
    fellBackToDoubly = best != null;
  }

  // Nothing fits under the headroom: step past it rather than leaving the beam
  // unsized, and let the card say the section eats the storey.
  var overran = false;
  if (best == null) {
    for (var depth = 300.0; depth <= 1400.0; depth += 50) {
      for (final w in widths) {
        final (ok, r, d2, w2, legs, bar) = tryAt(depth, w, cap: false);
        if (ok) {
          best = r;
          bestDepth = d2;
          bestWidth = w2;
          bestLegs = legs;
          bestBar = bar;
          overran = true;
          break;
        }
      }
      if (best != null) break;
    }
  }

  if (best == null) {
    return BeamDesign(
      depthMm: 0,
      asPosMm2: 0,
      asNegMm2: 0,
      asMinMm2: 0,
      muLimKNm: 0,
      muLimHogKNm: 0,
      muKNm: mu,
      qMPa: 0,
      qcuMPa: 0,
      qUmaxMPa: 0,
      stirrupSpacingMm: 0,
      stirrupMaxSpacingMm: 0,
      dBottomMm: 0,
      dTopMm: 0,
      fireLine: _fireLine(inp.firePeriodHours, covers: inp.covers),
      governing: 'not resolved',
      widthMm: 0,
      stirrupLegs: 0,
      stirrupBarMm: 0,
      headroomM: 0,
      saggingKNm: sagging,
      hoggingKNm: asNeg,
      columnWidthM: inp.columnWidthM,
      shearKN: q,
      lateralLine:
          'not checked: no section was sized, so there is no section to '
          'check for lateral slenderness (cl 6-3-1-7, p.6-38)',
      bearingLine:
          'not checked: no section was sized, so there is no loaded area to '
          'check for bearing (cl 4-2-4-1, p.4-49)',
      assumptions: [
        'No section up to 1400 mm deep and 400 mm wide carries this moment and this shear with a '
            'buildable stirrup spacing. The section is not sized, and nothing is shown as if it were.',
        if (torsionUncomputed)
          'The torque of this beam could not be computed for any of the candidates, so the '
              'search was stopped by a torsion calculation that never ran rather than by a '
              'section that is too small: the row is partial, not failed.',
      ],
    );
  }

  final BeamResult chosen = best!;
  final spacing = (chosen.sSupport ?? 0) > 0 ? chosen.sSupport! : chosen.sMax;
  // What the chosen section actually carries with compression steel, face by
  // face. The design is a design; this is the fact a person has to see.
  final bool reliesOnCompressionSteel =
      chosen.asPrimePos > 0 ||
      chosen.asPrimeNegLeft > 0 ||
      chosen.asPrimeNegRight > 0;
  final headroom = inp.maxDepthMm > 0
      ? inp.headroomM + (inp.maxDepthMm - bestDepth) / 1000
      : inp.headroomM;
  if (fellBackToDoubly && !overran) {
    governing = gov(
      'no singly reinforced section carries this moment under the {0} m headroom: the section leans on compression steel (cl ٤-٢-١-٢-٤-د)',
      [inp.headroomM.toStringAsFixed(1)],
    );
  } else if (overran) {
    governing = gov(
      'no section fits the {0} m headroom: the shallowest section that works still leaves {1} m, and the card says so',
      [inp.headroomM.toStringAsFixed(1), headroom.toStringAsFixed(2)],
    );
  } else if (flexureOnly <= 0) {
    // No depth carried the moment on flexure alone inside the limits, so the
    // section was driven by something else. The old line fell through to the
    // shear reasons and named one of them as if it had been the cause.
    governing = gov(
      'not settled by flexure alone: no depth up to the limit carried the moment on flexure alone, '
      'so the section was driven by shear and the buildable stirrup spacing ({0} mm)',
      [bestDepth.toStringAsFixed(0)],
    );
  } else if (flexureOnly < bestDepth) {
    governing = gov(
      'shear and the buildable stirrup spacing: flexure alone would have allowed {0} mm',
      [flexureOnly.toStringAsFixed(0)],
    );
  } else if (bestWidth > 250) {
    governing = gov(
      'shear: the web was widened from 250 mm to {0} mm rather than making the beam deeper',
      [bestWidth.toStringAsFixed(0)],
    );
  } else if (bestLegs > 2 || bestBar > inp.stirrupMm) {
    governing = gov(
      'shear: carried by {0} legs of T{1} at {2} mm, so the depth did not have to grow for it',
      [
        bestLegs.toStringAsFixed(0),
        bestBar.toStringAsFixed(0),
        spacing.toStringAsFixed(0),
      ],
    );
  } else {
    governing = chosen.q <= chosen.qcu
        ? gov('flexure; the concrete alone carries the shear', const [])
        : gov('flexure, with stirrups carrying the excess shear', const []);
  }

  return BeamDesign(
    torsion: chosen.torsion,
    sideBarsPerFace: chosen.sideBarsPerFace,
    sideBarDiaMm: chosen.sideBarDiaMm,
    // The spacing is the engine's own 300 mm, cl 6-3-1-9 (5), and it is not a
    // field on the result: the bar count above is what that spacing produced.
    sideBarSpacingMm: chosen.sideBarsPerFace > 0 ? 300 : 0,
    review: chosen.review,
    asPrimePosMm2: chosen.asPrimePos,
    asPrimeNegMm2: chosen.asPrimeNegLeft > chosen.asPrimeNegRight
        ? chosen.asPrimeNegLeft
        : chosen.asPrimeNegRight,
    reliesOnCompressionSteel: reliesOnCompressionSteel,
    compressionSteelLine: !reliesOnCompressionSteel
        ? ''
        : 'cl ٤-٢-١-٢-٤-د (printed p.4-8): this section leans on compression '
              'steel - A\'s ${chosen.asPrimePos.toStringAsFixed(0)} mm2 at the '
              'sagging face against As ${chosen.asPos.toStringAsFixed(0)} mm2'
              '${chosen.asPrimeNegLeft > 0 || chosen.asPrimeNegRight > 0 ? ', and ${(chosen.asPrimeNegLeft > chosen.asPrimeNegRight ? chosen.asPrimeNegLeft : chosen.asPrimeNegRight).toStringAsFixed(0)} mm2 at the hogging face' : ''}'
              '. No singly reinforced section carries this moment here; '
              'enlarging the section is what the clause prefers',
    serviceMomentKNm: serviceMomentKNm,
    serviceHoggingKNm: serviceHoggingKNm,
    crackLine: _crackRefusal(inp),
    deflectionLine: deflectionLine,
    deflectionComputed: deflectionComputed,
    depthMm: bestDepth,
    asPosMm2: chosen.asPos,
    // The area, not the moment. This line once passed the moment through as
    // the area, which is why the card printed a hogging requirement of 99 mm2
    // beside a design moment of 98.9.
    asNegMm2: chosen.asNegLeft > chosen.asNegRight
        ? chosen.asNegLeft
        : chosen.asNegRight,
    asMinMm2: chosen.asMinTotalMm2,
    // The moment is sagging: it is carried on the bottom steel, so the limit it
    // is read against is the one at dB. `muLimTop` here made flexureOk true for
    // a section whose bottom face was short.
    muLimKNm: chosen.muLimBottom,
    muLimHogKNm: chosen.muLimTop,
    muKNm: mu,
    qMPa: chosen.q,
    qUmaxMPa: chosen.qUmax,
    qcuMPa: chosen.qcu,
    stirrupSpacingMm: spacing,
    stirrupMaxSpacingMm: chosen.sMax,
    dBottomMm: chosen.dBottom,
    dTopMm: chosen.dTop,
    fireLine: _fireLine(inp.firePeriodHours, covers: inp.covers),
    governing: governing,
    governingKey: governingKey,
    governingArgs: governingArgs,
    widthMm: bestWidth,
    stirrupLegs: bestLegs,
    stirrupBarMm: bestBar,
    headroomM: headroom,
    saggingKNm: sagging,
    hoggingKNm: asNeg,
    columnWidthM: inp.columnWidthM,
    shearKN: q,
    lateralLine: chosen.lateralLine,
    bearingLine: chosen.bearingLine,
    lateralOk: chosen.lateralOk,
    bearingOk: chosen.bearingOk,
    lateralUnbracedMm: chosen.lateral?.unbracedMm,
    lateralLimitMm: chosen.lateral?.limitMm,
    bearingCapacityKN: chosen.bearing?.capacityKN,
    bearingDemandKN: chosen.bearing?.reactionKN,
    fireCoverEquivalentMm: _fireCoverPair(inp).$1,
    fireCoverRequiredMm: _fireCoverPair(inp).$2,
    seismicStirrups: chosen.seismicStirrups,
    assumptions: [
      'The section is the engine\'s: depth, width and stirrup arrangement are chosen here, starting '
          'from his 250 mm width.',
      'Flexure and shear are his workbook\'s formulas (Beams AN8 to CF8), checked against his cells.',
      'A stirrup spacing below 75 mm is treated as a section that is too small. That floor is '
          'engineering judgement, not a code value.',
      'The after-finishes deflection row is stated with Eqs 4-78 and 4-79 and quantity Eq 4-80, and '
          'left open: his sheet marks it not yet checked, so no deflection number is claimed. '
          'The print gives two clauses the same number on this page, so the row cites the equations. '
          'Torsion is not in this design yet and is not claimed.',
      'الترابط مش محسوب، ونقطة القطع مش محسوبة، والوصلة مش محسوبة: المحرك مبيطلعش Ld ولا lap ولا '
          'طول تقطيع، والشاشة مش بتعرض أي رقم فيهم بدل ما تسيب خانة فاضية تتقري كإنها نجحت.',
    ],
  );
}

final _dummy = BeamResult(
  0, // dBottom
  0, // dTop
  0, // asMin
  0, // asPos
  0, // asNegLeft
  0, // asNegRight
  0, // muLimTop
  0, // muLimBottom
  0, // muPos
  0, // muNeg
  0, // q
  0, // qcu
  '', // qBoundary
  '', // asBoundary
  0, // sSupport
  0, // sCalc
  0, // sMax
  0, // asv
  0, // asvReq
  0, // count
  0, // linkBarLength
  0, // stirrupKg
  0, // qUmax
  StirrupDetail.of(
    bMm: 0,
    hMm: 0,
    coverMm: 0,
    diaMm: 8,
    barDiaMm: 16,
    spacingMidMm: 0,
    spacingEndMm: 0,
    count: 0,
    innerTieCount: 0,
  ),
  2, // legs
);

/// The fire line, read from the cover he typed rather than from a sentence
/// written into this file.
///
/// The period is two hours, which he set, so the beam's own cover field is the
/// one that decides: plain cover, plaster as equivalent cover, or short of the
/// requirement with the number printed beside his.
/// The fire row's pair of numbers, when the two-hour row of جدول ٢-٢٦ applies to this
/// beam: the cover in place with any plaster the note on p.2-41 allows counted
/// at its equivalent, and the cover that row asks for. Null when no row applies
/// to this beam, and then the tab claims no fire verdict rather than a word with
/// no comparison behind it.
(double?, double?) _fireCoverPair(BeamDesignInputs inp) {
  if (inp.firePeriodHours == null ||
      inp.firePeriodHours != CoverInputs.firePeriodHours) {
    return (null, null);
  }
  final f = inp.covers.beam;
  if (!f.fireApplies) return (null, null);
  return (f.effectiveCoverMm, f.fireMinimumMm);
}

String _fireLine(double? hours, {CoverInputs covers = const CoverInputs()}) {
  final f = covers.beam;
  if (hours == null) {
    return 'not evaluated: no fire period set, and none assumed';
  }
  if (hours == CoverInputs.firePeriodHours) {
    final verdict = covers.verdictLine(f);
    if (!covers.beamWidthOk) {
      return '$verdict. The table also asks for a width of at least '
          '${covers.beamMinimumWidthMm.toStringAsFixed(0)} mm '
          '${covers.beamContinuous ? 'continuous' : 'simply supported'}, and this line is '
          '${covers.beamWidthMm.toStringAsFixed(0)} mm';
    }
    return verdict;
  }
  return '${hours.toStringAsFixed(0)} h: REVIEW, not a pass. Only the two-hour row is transcribed, so no '
      'cover can be checked against the ${hours.toStringAsFixed(0)} hour row';
}

/// Why the crack check did not run, or an empty string when the pieces it needs
/// are set. It never assumes: an unset exposure section is a refusal, not the
/// mildest one, and Ec has no source in the app yet so it is not defaulted.
/// The refusal names the element and the field, so it says which beam to set.
String _crackRefusal(BeamDesignInputs inp) {
  final who = inp.elementLabel.isEmpty
      ? 'this element'
      : 'beam line ${inp.elementLabel}';
  if (inp.section == null) {
    return 'REVIEW | $who: crack width not checked. Exposure section is not set '
        '(BeamDesignInputs.section, Table 4-11 of cl. 4-3-2). Set it for $who; '
        'the mildest section is not assumed';
  }
  // Ec is no longer a refusal: Eq [2-1], p.2-23 (PDF 51), «معايير المرونة» gives it, and
  // lib/ec_modulus.dart holds it once. A project can still override the field;
  // what it cannot do any more is leave the check unrun for want of a number
  // that has a page.
  return '';
}
