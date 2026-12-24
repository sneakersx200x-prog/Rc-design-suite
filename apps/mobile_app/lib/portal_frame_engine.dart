// A standalone rigid frame: one bay, one storey, monolithic joints.
//
// This is the frame the engineer draws on its own, not a line cut out of the
// building: a single bay wider than the building's own, two columns, one beam,
// and a joint that is poured in one piece. The point of it is the joint. The
// app already designs a beam and a column side by side; what it could not say
// is what happens where they meet, and that is what this file answers.
//
// Three separate things live here, and they are kept separate on purpose:
//
//   1. The analysis. One 2D frame, solved by lib/frame_solver.dart - the same
//      direct-stiffness solver the building's line frames use, not a second
//      one. Its output is checked against the closed-form slope-deflection
//      answer for a symmetric portal in test/portal_frame_test.dart.
//   2. The members. The beam and the column are designed by the app's own
//      engines (lib/beam_engine.dart, lib/column_interaction.dart), so a
//      number on this screen is the same number the beam screen and the column
//      screen would print for the same section and the same actions.
//   3. The joint. Clause 6-6 of the 2025 print, read from pages 6-64 to 6-68:
//      the joint shear Q_ujh, the effective width b_j, the effective area
//      A_j = b_j c_2, the confinement factor k_j of table (6-15), and the
//      check Q_ujh <= Q_ujmax = k_j A_j sqrt(f_cu / gamma_c), Eq [6-58].
//
// What this file refuses to do: invent a number. Every clause below is the one
// that was read, on the page it was read from. The two geometric readings the
// print leaves to the figure - x in b_j, and which area the 0.75 confinement
// condition compares - are marked as readings, not as printed values, so the
// engineer sees which is which.

import 'dart:math' as math;

import 'beam_engine.dart';
import 'column_interaction.dart';
import 'development_length.dart';
import 'frame_solver.dart';

/// Which of the two joint types of 6-6-1 this frame is.
///
/// Type (1): the frame is designed with no special ductility requirement and
/// carries moments and shears from gravity and wind, not from earthquakes.
/// Type (2): the frame is designed for special ductility and carries the
/// earthquake moments and shears as well. The type is a question about the
/// forces the joint carries, and it sets the column of table (6-15) that k_j
/// is read from, and it sets lambda - 1.00 for type (1) and 1.25 for type (2)
/// under 6-6-2 p.6-65. The ductility degree is what chooses the type.
enum PortalJointType {
  type1('١', 1.00),
  type2('٢', 1.25);

  const PortalJointType(this.number, this.lambda);

  /// The type's number as the print writes it.
  final String number;

  /// lambda, the steel stress increase, as 6-6-2 p.6-65 puts it: "the steel
  /// stress increase factor, taken 1.0 for type (1) joints and 1.25 for type
  /// (2) joints". The joint's type sets it, and nothing else does.
  final double lambda;

  /// The ductility degree this type belongs to: limited ductility takes type
  /// (1) with lambda 1.00 (6-8-2-2-4 p.6-85) and sufficient ductility takes
  /// type (2) with lambda 1.25 (6-8-2-3-3 p.6-89). The degree chooses the type;
  /// the type is what sets lambda, so the two cannot disagree.
  PortalDuctility get ductility => this == PortalJointType.type2
      ? PortalDuctility.sufficient
      : PortalDuctility.limited;
}

/// The ductility degree, and the joint type it designs to. The degree is what
/// the engineer chooses and it chooses the type: limited ductility takes type
/// (1) (6-8-2-2-4 p.6-85) and sufficient ductility takes type (2)
/// (6-8-2-3-3 p.6-89). lambda belongs to the type (6-6-2 p.6-65), so the
/// degree reaches it through the type and there is one source, not two.
enum PortalDuctility {
  limited('محدودة', PortalJointType.type1),
  sufficient('كافية', PortalJointType.type2);

  const PortalDuctility(this.arabic, this.jointType);

  /// The degree in Arabic, as the screen names it.
  final String arabic;

  /// The joint type the degree designs to. Choosing a degree is choosing a
  /// type; lambda then comes from the type, so there is one source and no
  /// combination the code does not print.
  final PortalJointType jointType;
}

/// How the column is held at its base.
enum PortalBase { fixed, pinned }

/// How many faces of the joint the beams surround, for table (6-15).
enum PortalConfinement { fourFaces, threeFaces, other }

/// Which of the four kinds a number is, in the same vocabulary the rest of the
/// app uses for a source: a clause read off the print, a clause taken from the
/// workbook and not checked, this app's own geometry, or plain statics.
enum PortalSourceKind { codeVerified, codeUnverified, statics, office }

/// Everything the frame needs. All of it is an input: nothing here is a
/// constant of the building, because this frame is not the building.
class PortalFrameInput {
  const PortalFrameInput({
    this.spanM = 6.0,
    this.heightM = 4.0,
    this.beamWidthMm = 250,
    this.beamDepthMm = 600,
    this.columnWidthMm = 300,
    this.columnDepthMm = 500,
    this.fcu = 30,
    this.fy = 400,
    this.coverMm = 50,
    this.deadKNm = 20,
    this.liveKNm = 10,
    this.base = PortalBase.fixed,
    this.jointType = PortalJointType.type1,
    this.confinement = PortalConfinement.fourFaces,
    this.columnContinuous = true,
    this.columnFaceBars = 2,
    this.columnSideBars = 1,
    this.columnBarMm = 16,
    this.topBarMm = 16,
    this.bottomBarMm = 16,
    this.stirrupMm = 8,
  });

  /// The bay, centre line to centre line, in metres.
  final double spanM;

  /// The height from the base to the beam's centre line, in metres.
  final double heightM;

  final double beamWidthMm, beamDepthMm;

  /// The column's width across the frame's plane, and its depth in that plane.
  /// The depth is c_2 of clause 6-6: the joint is the part of the column that
  /// falls inside the beam's depth, and A_j = b_j c_2.
  final double columnWidthMm, columnDepthMm;

  final double fcu, fy, coverMm;

  /// The factored line loads on the beam, kN/m.
  final double deadKNm, liveKNm;

  final PortalBase base;
  final PortalJointType jointType;
  final PortalConfinement confinement;

  /// Whether the column runs past this joint (a lower storey's column below
  /// it). Table (6-15) is read on this, and it is a separate question from the
  /// joint type: the table asks about continuity and faces, 6-6-1 asks about
  /// earthquakes.
  final bool columnContinuous;

  /// The column's own cage.
  final int columnFaceBars, columnSideBars;
  final double columnBarMm;

  /// The beam's bars.
  final double topBarMm, bottomBarMm, stirrupMm;

  /// The load the frame carries, kN/m.
  double get totalKNm => deadKNm + liveKNm;

  PortalFrameInput copyWith({
    double? spanM,
    double? heightM,
    double? beamWidthMm,
    double? beamDepthMm,
    double? columnWidthMm,
    double? columnDepthMm,
    double? fcu,
    double? fy,
    double? coverMm,
    double? deadKNm,
    double? liveKNm,
    PortalBase? base,
    PortalJointType? jointType,
    PortalConfinement? confinement,
    bool? columnContinuous,
    int? columnFaceBars,
    int? columnSideBars,
    double? columnBarMm,
    double? topBarMm,
    double? bottomBarMm,
    double? stirrupMm,
  }) => PortalFrameInput(
    spanM: spanM ?? this.spanM,
    heightM: heightM ?? this.heightM,
    beamWidthMm: beamWidthMm ?? this.beamWidthMm,
    beamDepthMm: beamDepthMm ?? this.beamDepthMm,
    columnWidthMm: columnWidthMm ?? this.columnWidthMm,
    columnDepthMm: columnDepthMm ?? this.columnDepthMm,
    fcu: fcu ?? this.fcu,
    fy: fy ?? this.fy,
    coverMm: coverMm ?? this.coverMm,
    deadKNm: deadKNm ?? this.deadKNm,
    liveKNm: liveKNm ?? this.liveKNm,
    base: base ?? this.base,
    jointType: jointType ?? this.jointType,
    confinement: confinement ?? this.confinement,
    columnContinuous: columnContinuous ?? this.columnContinuous,
    columnFaceBars: columnFaceBars ?? this.columnFaceBars,
    columnSideBars: columnSideBars ?? this.columnSideBars,
    columnBarMm: columnBarMm ?? this.columnBarMm,
    topBarMm: topBarMm ?? this.topBarMm,
    bottomBarMm: bottomBarMm ?? this.bottomBarMm,
    stirrupMm: stirrupMm ?? this.stirrupMm,
  );
}

/// The frame's straining actions, as the solver gives them and as the code
/// needs them: at the column face, not at the axis.
class PortalAnalysis {
  const PortalAnalysis({
    required this.beamEndMomentKNm,
    required this.beamEndMomentAtFaceKNm,
    required this.beamMidspanMomentKNm,
    required this.beamShearAtFaceKN,
    required this.beamShearKN,
    required this.columnTopMomentKNm,
    required this.columnBaseMomentKNm,
    required this.columnShearKN,
    required this.columnAxialKN,
    required this.swayMm,
    required this.spreadMm,
    required this.totalLoadKN,
    required this.totalReactionKN,
    required this.eModulusKNm2,
  });

  /// The hogging at the joint axis, kN.m, positive in magnitude.
  final double beamEndMomentKNm;

  /// The same at the column's face, which is where 6-6-2 item 1 puts the
  /// design forces. Statics: M at the face is the axis moment less the shear
  /// over half the column depth.
  final double beamEndMomentAtFaceKNm;

  final double beamMidspanMomentKNm;

  /// The shear at the column's face, kN.
  final double beamShearAtFaceKN;

  final double beamShearKN;

  final double columnTopMomentKNm, columnBaseMomentKNm;

  /// Q_uCol of Eqs [6-57a]/[6-57b]: the governing design shear in the column
  /// above or below the joint.
  final double columnShearKN;

  /// Compression positive.
  final double columnAxialKN;

  /// The antisymmetric part of the top joints' horizontal movement, mm: the
  /// sway. Zero on a symmetric frame under a symmetric load, which is a check
  /// on the solve rather than a design number.
  final double swayMm;

  /// The symmetric part: how much the bay widens under the beam's thrust, mm.
  final double spreadMm;

  final double totalLoadKN, totalReactionKN;

  /// The concrete's modulus this solve used, kN/m2.
  final double eModulusKNm2;

  /// Load against reaction, as a fraction. One means the frame is in
  /// equilibrium; a solve that is not is a bug, not a design.
  double get equilibriumRatio =>
      totalLoadKN == 0 ? 1 : totalReactionKN / totalLoadKN;
}

/// Clause 6-6 on one joint: the shear the joint has to carry, and the shear it
/// can carry.
class PortalJointDesign {
  const PortalJointDesign({
    required this.type,
    required this.lambda,
    required this.external,
    required this.qUjhKN,
    required this.qUjhFromTopKN,
    required this.qUjhFromBottomKN,
    required this.qUColKN,
    required this.bjMm,
    required this.bjFromColumnMm,
    required this.bjFromOffsetMm,
    required this.xMm,
    required this.ajMm2,
    required this.kj,
    required this.qUjmaxKN,
    required this.confined,
    required this.beamAreaMm2,
    required this.confinedFaceAreaMm2,
    required this.confinementRatio,
  });

  final PortalJointType type;
  final double lambda;

  /// True when the beam frames into the joint from one side only, which is
  /// every joint of a single-bay frame. Eqs [6-57a] and [6-57b] then each drop
  /// the steel of the other side.
  final bool external;

  /// Q_ujh, the governing joint shear, kN.
  final double qUjhKN;

  final double qUjhFromTopKN, qUjhFromBottomKN;

  /// Q_uCol, kN.
  final double qUColKN;

  final double bjMm;

  /// b + 2c_2 and b + 2x, the two candidates of item 6; b_j is the smaller.
  final double bjFromColumnMm, bjFromOffsetMm;

  /// x, the smaller vertical distance from the beam's face to the column's
  /// edge. Read from the geometry: with the beam inside the column's depth,
  /// x = (c_2 - h_b) / 2; with the beam deeper than the column, x = 0.
  final double xMm;

  final double ajMm2;

  /// Table (6-15), kN/mm2 per sqrt(N/mm2): the joint's confinement factor.
  final double kj;

  /// Q_ujmax of Eq [6-58], kN.
  final double qUjmaxKN;

  /// Item 7's condition: the beam's area is not less than 0.75 of the joint
  /// face the beam frames into.
  final bool confined;

  final double beamAreaMm2, confinedFaceAreaMm2, confinementRatio;

  /// The joint's own verdict. Eq [6-58] is the check: a joint shear above what
  /// the joint can carry is a failure, and no bar fixes it.
  bool get passes => qUjhKN <= qUjmaxKN + 1e-9;

  /// How much of the joint's capacity the demand uses.
  double get utilisation => qUjmaxKN <= 0 ? double.infinity : qUjhKN / qUjmaxKN;
}

/// The hoops inside the joint: the part of "the joint is designed by 6-6" that
/// a steel fixer can build from.
///
/// The clause's own numbers are the check (Eq [6-58]) and the confinement
/// condition (item 7). Neither of them tells anyone what to tie, so this is the
/// schedule that goes with them:
///
///   - the diameter is the column's tie, which is an input on this screen;
///   - the spacing is the column's own end-zone spacing, because a joint is the
///     end zone of the column above and below it. That rule is the column
///     engine's (15 phi capped at 200 mm, and 100 mm in the end zone), and this
///     class cites it as the column's, not as 6-6's: the printed 6-6 pages read
///     for this screen were 6-64 to 6-68, and the hoop spacing of the joint
///     itself was not among the numbers read there. Saying which clause each
///     number stands on is the difference between a schedule and a guess.
///   - the count is how many of those fit across the joint's depth, which is
///     the beam's depth by the joint's own definition.
class PortalJointHoops {
  const PortalJointHoops({
    required this.diaMm,
    required this.spacingMm,
    required this.legs,
    required this.count,
    required this.depthMm,
    required this.spacingSource,
    required this.ajNeededMm2,
    required this.bjNeededMm,
    required this.beamWidthNeededMm,
  });

  final double diaMm, spacingMm;
  final int legs, count;
  final double depthMm;

  /// The rule the spacing comes from, in words, so the reader knows whose
  /// number it is.
  final String spacingSource;

  /// What Eq [6-58] needs the joint's area to be when the check fails, mm2, and
  /// the effective width that gives it at this column depth, mm. Zero when the
  /// check passes: a number here would invite a change nobody needs.
  final double ajNeededMm2, bjNeededMm;

  /// The beam width the joint would need at this column depth, mm, when the
  /// clause's own answer - enlarge the joint - is the action. Zero when it
  /// passes.
  final double beamWidthNeededMm;
}

/// The continuous cage: the column's bars running on into the beam, and what
/// that costs in anchorage through the joint.
class PortalContinuityDesign {
  const PortalContinuityDesign({
    required this.continuous,
    required this.beamTopLdMm,
    required this.beamTopLdReducedMm,
    required this.reductionRatio,
    required this.beamTopAvailableMm,
    required this.columnBarLdMm,
    required this.columnBarAvailableMm,
    required this.beamTopAnchored,
    required this.columnBarAnchored,
    required this.coverOk,
    required this.columnDepthNeededMm,
    required this.barNeededMm,
    required this.beamTopLdHookedMm,
    required this.beamTopAnchoredWithHook,
    required this.bendDiameterMm,
    required this.supportEndMm,
    required this.supportEndOk,
  });

  final bool continuous;

  /// The development length of the beam's top bar, mm, from 4-2-5-4: Eq [4-66]
  /// on printed 4-50 with f_bu of Eq [4-67] on 4-51, never below the floor of
  /// 4-2-5-4-ج. The top bar of a beam is the print's own case for eta =
  /// 1.30: a horizontal tension bar with more than 300 mm of concrete cast
  /// below it.
  final double beamTopLdMm;

  /// The same length after the reduction 4-2-5-4 permits, A_s required over
  /// A_s provided, and never below the floor of 4-2-5-4-ج.
  final double beamTopLdReducedMm;

  final double reductionRatio;

  /// What the joint actually offers that bar, mm: the column's depth less the
  /// cover, measured through the joint. Statics and geometry, not a clause.
  final double beamTopAvailableMm;

  final double columnBarLdMm, columnBarAvailableMm;

  final bool beamTopAnchored, columnBarAnchored;

  /// Cover not less than 2 phi, 4-2-5-4-1.
  final bool coverOk;

  /// What the column's depth would have to be for the straight bar to be
  /// anchored, mm. A finding, not a design: the frame may want a hook instead.
  final double columnDepthNeededMm;

  /// The largest bar that would be anchored straight through the joint as it
  /// is, mm, rounded down to a half millimetre.
  final double barNeededMm;

  /// The same length with a 90 degree hook at the end, mm: alpha 0.75 in Eq
  /// [4-66], table (4-7) on printed 4-52, then the permitted reduction and the
  /// floor. A hook does nothing in compression; this bar is in tension.
  final double beamTopLdHookedMm;

  final bool beamTopAnchoredWithHook;

  /// The inside bend diameter the print's notes to table (4-7) ask for, mm:
  /// 4 phi for a 240 grade, 6 phi up to 25 mm on a high grade, 8 phi from 25.
  final double bendDiameterMm;

  /// The distance from the support's axis to the end of the bar, mm, and
  /// whether it clears the 150 mm of 4-2-5-4-1, the overlap-joint clause on
  /// printed p. 4-57. It was written here with the fourth and fifth groups
  /// transposed, beside a note claiming the print has no 4.2.5 section; it does,
  /// and this is the section - bar_schedules and development_length cite it
  /// correctly on p. 4-58.
  final double supportEndMm;
  final bool supportEndOk;

  bool get anchored => beamTopAnchored && columnBarAnchored;
}

/// What would make the column work, when it does not.
///
/// A verdict that says FAIL and stops is not a verdict: the engineer is left
/// with a red word and no next move. These are the moves, each with the number
/// it produces - the capacity at the demand axial, the axial the section takes
/// at the demand moment, and a trial ring with one more bar on each face.
class PortalColumnFix {
  const PortalColumnFix({
    required this.momentCapacityKNm,
    required this.axialCapacityAtDemandMomentKN,
    required this.trialFaceBars,
    required this.trialSideBars,
    required this.trialUtilisation,
  });

  /// The largest moment the section carries at the demand axial, kN.m.
  final double momentCapacityKNm;

  /// The largest axial the section carries at the demand moment, kN.
  final double axialCapacityAtDemandMomentKN;

  /// The trial the fix runs: one more bar on each face of the ring.
  final int trialFaceBars, trialSideBars;

  /// The trial's utilisation. Below one means that ring carries the demand.
  final double trialUtilisation;

  bool get trialWorks => trialUtilisation <= 1.0;
}

/// The whole frame: analysis, two members, one joint, one cage.
class PortalFrameDesign {
  const PortalFrameDesign({
    required this.input,
    required this.analysis,
    required this.beam,
    required this.columnDemand,
    required this.columnUtilisation,
    required this.columnFix,
    required this.joint,
    required this.hoops,
    required this.continuity,
    required this.verdict,
    required this.reason,
  });

  final PortalFrameInput input;
  final PortalAnalysis analysis;
  final BeamResult beam;

  /// The column read against its interaction diagram, from the app's own
  /// strain-compatibility section.
  final DemandReadout columnDemand;
  final double columnUtilisation;

  /// What would make the column work, computed whether or not it fails, so the
  /// screen can show the next move beside the number that is short.
  final PortalColumnFix columnFix;

  final PortalJointDesign joint;

  /// The hoops the joint is tied with, and what the check needs if it fails.
  final PortalJointHoops hoops;
  final PortalContinuityDesign continuity;

  /// WORKING, REVIEW or FAIL, in the words the rest of the app uses.
  final String verdict;
  final String reason;
}

/// Designs the frame.
PortalFrameDesign designPortalFrame(PortalFrameInput input) {
  final analysis = analysePortalFrame(input);
  final beam = _designBeam(input, analysis);
  final column = _checkColumn(input, analysis);
  final columnFix = _columnFix(input, analysis, column);
  final joint = _designJoint(input, beam, analysis);
  final hoops = _jointHoops(input, joint);
  final continuity = _designContinuity(input, beam);

  var verdict = 'WORKING';
  var reason = 'every check ran and passed';
  if (!joint.passes) {
    verdict = 'FAIL';
    reason =
        'the joint shear ${joint.qUjhKN.toStringAsFixed(1)} kN is over what the '
        'joint carries, ${joint.qUjmaxKN.toStringAsFixed(1)} kN, Eq [6-58]';
  } else if (!column.inside) {
    verdict = 'FAIL';
    reason =
        'the column demand is outside its interaction diagram: '
        '${(column.utilisation * 100).toStringAsFixed(0)}% of the section';
  } else if (!beam.sectionOk) {
    verdict = 'FAIL';
    reason = 'the beam section is over its maximum shear stress, Eq 4-27';
  } else if (!joint.confined) {
    verdict = 'REVIEW';
    reason =
        'the joint is not confined by the 0.75 condition of 6-6-2 item 7, so '
        'k_j is being read for a confined joint that the geometry does not give';
  } else if (!continuity.coverOk) {
    verdict = 'REVIEW';
    reason =
        'the cover is under 2 phi, 4-2-5-4-1: '
        '${input.coverMm.toStringAsFixed(0)} mm against '
        '${(2 * input.topBarMm).toStringAsFixed(0)} mm';
  } else if (!continuity.anchored) {
    if (continuity.beamTopAnchoredWithHook) {
      reason =
          'the straight bar is short; a 90 degree hook brings it to '
          '${continuity.beamTopLdHookedMm.toStringAsFixed(0)} mm and the joint '
          'offers ${continuity.beamTopAvailableMm.toStringAsFixed(0)} mm, so '
          'the hook is what anchors it';
    } else {
      verdict = 'REVIEW';
      reason =
          'the continuous cage is not anchored through the joint: '
          '${continuity.beamTopLdReducedMm.toStringAsFixed(0)} mm straight, '
          '${continuity.beamTopLdHookedMm.toStringAsFixed(0)} mm with a 90 '
          'degree hook, against ${continuity.beamTopAvailableMm.toStringAsFixed(0)} '
          'mm the joint offers';
    }
  }
  return PortalFrameDesign(
    input: input,
    analysis: analysis,
    beam: beam,
    columnDemand: column,
    columnUtilisation: column.utilisation,
    columnFix: columnFix,
    joint: joint,
    hoops: hoops,
    continuity: continuity,
    verdict: verdict,
    reason: reason,
  );
}

/// The one-bay, one-storey frame, solved by the app's own solver.
PortalAnalysis analysePortalFrame(PortalFrameInput input) {
  final h = input.heightM;
  final l = input.spanM;
  final eModulus = 4400 * math.sqrt(input.fcu) * 1000; // N/mm2 -> kN/m2
  final bw = input.beamWidthMm / 1000, bd = input.beamDepthMm / 1000;
  final cw = input.columnWidthMm / 1000, cd = input.columnDepthMm / 1000;
  final beamInertia = bw * bd * bd * bd / 12;
  final columnInertia = cw * cd * cd * cd / 12;
  final pinned = input.base == PortalBase.pinned;

  // The two top nodes sit on the beam's centre line, at the input height.
  final nodes = [
    FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: !pinned),
    FrameNode(x: 0, y: h),
    FrameNode(x: l, y: h),
    FrameNode(x: l, y: 0, fixX: true, fixY: true, fixR: !pinned),
  ];

  final members = [
    FrameMember(
      i: 0,
      j: 1,
      eModulusKNm2: eModulus,
      areaM2: cw * cd,
      inertiaM4: columnInertia,
    ),
    FrameMember(
      i: 1,
      j: 2,
      eModulusKNm2: eModulus,
      areaM2: bw * bd,
      inertiaM4: beamInertia,
      wKNm: input.totalKNm,
    ),
    FrameMember(
      i: 2,
      j: 3,
      eModulusKNm2: eModulus,
      areaM2: cw * cd,
      inertiaM4: columnInertia,
    ),
  ];

  final result = Frame(nodes: nodes, members: members).solve();
  final beamForces = result.memberEndForces[1];
  final leftColumn = result.memberEndForces[0];

  final mLeft = beamForces[2];
  final mRight = beamForces[5];
  final vLeft = beamForces[1];
  final vRight = beamForces[4];
  final axisHogging = math.max(mLeft.abs(), mRight.abs());
  final shear = math.max(vLeft.abs(), vRight.abs());

  // Statics, at the column face: half the column's depth in from the axis.
  final halfColumnM = input.columnDepthMm / 2000;
  final faceHogging = math.max(0.0, axisHogging - shear * halfColumnM);
  final faceShear = math.max(0.0, shear - input.totalKNm * halfColumnM);

  final midspan = input.totalKNm * l * l / 8 - (mLeft.abs() + mRight.abs()) / 2;

  // The solver hands back each member's end forces in GLOBAL axes, not the
  // member's own: for the vertical column that means index 0 is the horizontal
  // force and index 1 is the vertical one. Q_uCol is the horizontal shear the
  // joint sees, so it is index 0 - index 1 is the column's axial, which is the
  // whole gravity load and is not what the joint resists.
  final leftBase = result.reactions[0] ?? const [0.0, 0.0, 0.0];
  final rightBase = result.reactions[3] ?? const [0.0, 0.0, 0.0];
  final totalReaction = leftBase[1] + rightBase[1];

  // A symmetric frame under a symmetric load does not sway: the two top joints
  // move apart by the same amount, and the antisymmetric part - the average of
  // the two horizontal movements - is the sway. The difference between them is
  // the bay widening under the beam's thrust, and it is printed as its own
  // number rather than folded into the sway.
  double horizontal(int node) {
    final d = nodes[node].dofX;
    return d >= 0 && d < result.displacements.length
        ? result.displacements[d] * 1000
        : 0.0;
  }

  final sway = (horizontal(1) + horizontal(2)) / 2;
  final spread = horizontal(2) - horizontal(1);

  return PortalAnalysis(
    beamEndMomentKNm: axisHogging,
    beamEndMomentAtFaceKNm: faceHogging,
    beamMidspanMomentKNm: math.max(0.0, midspan),
    beamShearAtFaceKN: faceShear,
    beamShearKN: shear,
    columnTopMomentKNm: leftColumn[5].abs(),
    columnBaseMomentKNm: leftColumn[2].abs(),
    columnShearKN: leftColumn[0].abs(),
    columnAxialKN: leftBase[1],
    swayMm: sway,
    spreadMm: spread,
    totalLoadKN: input.totalKNm * l,
    totalReactionKN: totalReaction,
    eModulusKNm2: eModulus,
  );
}

BeamResult _designBeam(PortalFrameInput input, PortalAnalysis a) => designBeam(
  width: input.beamWidthMm,
  depth: input.beamDepthMm,
  fcu: input.fcu,
  fy: input.fy,
  cover: input.coverMm,
  bottomBar: input.bottomBarMm,
  topBar: input.topBarMm,
  stirrup: input.stirrupMm,
  muPos: a.beamMidspanMomentKNm,
  muNegLeft: a.beamEndMomentAtFaceKNm,
  muNegRight: a.beamEndMomentAtFaceKNm,
  qSupport: a.beamShearAtFaceKN,
  clearSpanM: math.max(0.0, input.spanM - input.columnDepthMm / 1000),
);

DemandReadout _checkColumn(PortalFrameInput input, PortalAnalysis a) {
  final curve = ColumnInteractionCurve.of(_columnSection(input));
  final moment = math.max(a.columnTopMomentKNm, a.columnBaseMomentKNm);
  return curve.demandAt(moment, a.columnAxialKN);
}

PortalColumnFix _columnFix(
  PortalFrameInput input,
  PortalAnalysis a,
  DemandReadout demand,
) {
  final moment = math.max(a.columnTopMomentKNm, a.columnBaseMomentKNm);
  final section = _columnSection(input);
  final curve = ColumnInteractionCurve.of(section);
  final capacityMoment = curve.momentCapacityAt(a.columnAxialKN);
  // The largest axial the section takes at the demand moment: the curve's own
  // points, read for the biggest n at that m.
  var capacityAxial = 0.0;
  for (final pt in curve.points) {
    if (pt.mKNm >= moment - 1e-9 && pt.nKN > capacityAxial) {
      capacityAxial = pt.nKN;
    }
  }
  final trialFace = input.columnFaceBars + 1;
  final trialSide = input.columnSideBars + 1;
  final trial = ColumnInteractionCurve.of(
    _columnSection(input, faceBars: trialFace, sideBars: trialSide),
  ).demandAt(moment, a.columnAxialKN);
  return PortalColumnFix(
    momentCapacityKNm: capacityMoment,
    axialCapacityAtDemandMomentKN: capacityAxial,
    trialFaceBars: trialFace,
    trialSideBars: trialSide,
    trialUtilisation: trial.utilisation,
  );
}

ColumnSectionInput _columnSection(
  PortalFrameInput input, {
  int? faceBars,
  int? sideBars,
}) => ColumnSectionInput(
  depthMm: input.columnDepthMm,
  widthMm: input.columnWidthMm,
  dPrimeMm: input.coverMm + input.stirrupMm + input.columnBarMm / 2,
  faceBars: faceBars ?? input.columnFaceBars,
  sideBars: sideBars ?? input.columnSideBars,
  barDiaMm: input.columnBarMm,
  fcu: input.fcu,
  fy: input.fy,
);

PortalJointDesign _designJoint(
  PortalFrameInput input,
  BeamResult beam,
  PortalAnalysis a,
) {
  const gammaS = 1.15;
  const gammaC = 1.5;
  final lambda = input.jointType.lambda;

  // The steel actually in the section, which is what the clause asks for: the
  // bars chosen to carry the design, not the design area.
  final topSteel = _providedSteelMm2(
    beam.asNegLeft,
    input.topBarMm,
    input.beamWidthMm,
  );
  final bottomSteel = _providedSteelMm2(
    beam.asPos,
    input.bottomBarMm,
    input.beamWidthMm,
  );

  final fromTop =
      topSteel * lambda * input.fy / gammaS / 1000 - a.columnShearKN;
  final fromBottom =
      bottomSteel * lambda * input.fy / gammaS / 1000 - a.columnShearKN;

  // A single-bay frame has the beam on one side of each joint, so every joint
  // is an external joint and Eqs [6-57a] and [6-57b] each lose the far side's
  // steel.
  // A joint shear is a magnitude: when the column's own shear is larger than
  // the steel either side of the joint can pull, the difference is not a
  // negative demand, it is no demand. It stops at zero and says so.
  final qUjh = math.max(0.0, math.max(fromTop, fromBottom));

  final b = input.beamWidthMm;
  // 6-6, figure 6-30 p.6-68: x is measured in plan between the beam's face and
  // the column's width, so b + 2x is the column width and b_j cannot exceed it.
  // The engine had x from the DEPTHS and b_j = b + 2 * column depth, which gave a
  // joint 20 % narrower than the column in the default case and an effective
  // area to match - a capacity 20 % low, so every utilisation 25 % high.
  final columnWidth = input.columnWidthMm;
  final x = math.max(0.0, (columnWidth - b) / 2);
  final bj = math.min(b + 2 * x, columnWidth);
  final aj = bj * input.columnDepthMm;

  final kj = _kj(
    input.columnContinuous,
    input.confinement,
    type: input.jointType,
  );
  final qUjmax = kj * aj * math.sqrt(input.fcu / gammaC) / 1000;

  final beamArea = input.beamWidthMm * input.beamDepthMm;
  final faceArea = aj;
  final ratio = faceArea <= 0 ? 0.0 : beamArea / faceArea;

  return PortalJointDesign(
    type: input.jointType,
    lambda: lambda,
    external: true,
    qUjhKN: qUjh,
    qUjhFromTopKN: fromTop,
    qUjhFromBottomKN: fromBottom,
    qUColKN: a.columnShearKN,
    bjMm: bj,
    bjFromColumnMm: columnWidth,
    bjFromOffsetMm: b + 2 * x,
    xMm: x,
    ajMm2: aj,
    kj: kj,
    qUjmaxKN: qUjmax,
    confined: ratio >= 0.75,
    beamAreaMm2: beamArea,
    confinedFaceAreaMm2: faceArea,
    confinementRatio: ratio,
  );
}

/// The hoops in the joint, and the number the joint would need to reach when
/// Eq [6-58] fails.
PortalJointHoops _jointHoops(PortalFrameInput input, PortalJointDesign joint) {
  // The column's own end-zone spacing: 15 phi capped at 200 mm, and the end
  // zone is the tighter 100 mm. Taken as the spacing in the joint, which is the
  // column's end zone above and below it.
  final byFactor = 15 * input.columnBarMm;
  final mid = math.min(byFactor, 200.0);
  final spacing = math.min(mid, 100.0);
  final depth = input.beamDepthMm;
  final count = (depth / spacing).ceil() + 1;
  final inner = input.columnFaceBars > 2 ? input.columnFaceBars - 2 : 0;
  final legs = 2 + 2 * inner;

  // Eq [6-58] inverted: the area the joint needs to carry the demand it has.
  const gammaC = 1.5;
  final root = math.sqrt(input.fcu / gammaC);
  final ajNeeded = joint.passes || root <= 0
      ? 0.0
      : joint.qUjhKN * 1000 / (joint.kj * root);
  final bjNeeded = input.columnDepthMm <= 0
      ? 0.0
      : ajNeeded / input.columnDepthMm;
  // b_j = min(b + c2, column width): the joint is the beam's width plus one
  // column depth, and never wider than the column it sits in. So the beam width
  // that reaches b_j needed is b_j needed less c2, and no beam can widen the
  // joint past the column. This used to subtract 2 c2, which asked for a beam
  // c2 too narrow.
  final widthNeeded = ajNeeded <= 0
      ? 0.0
      : math.max(
          0.0,
          math.min(bjNeeded - input.columnDepthMm, input.columnWidthMm),
        );

  return PortalJointHoops(
    diaMm: input.stirrupMm,
    spacingMm: spacing,
    legs: legs,
    count: count,
    depthMm: depth,
    spacingSource:
        'column end zone: 15 phi capped at 200 mm, 100 mm at the end',
    ajNeededMm2: ajNeeded,
    bjNeededMm: bjNeeded,
    beamWidthNeededMm: widthNeeded,
  );
}

/// Table (6-15) on printed 6-67: the joint's confinement factor.
/// Table 6-15 p.6-67: k_j by the joint's type and by how many faces are
/// confined, and the code divides the two types - 6-8-2-2-4-a gives type (I)
/// lambda 1.00 and its own column, 6-8-2-3-3-a gives type (II) lambda 1.25 and
/// its own. The engine read one column for both, which is why a type (II) joint
/// was designed on a k_j 25 % low.
double _kj(
  bool continuous,
  PortalConfinement faces, {
  PortalJointType type = PortalJointType.type1,
}) {
  final second = type == PortalJointType.type2;
  if (continuous) {
    return switch (faces) {
      PortalConfinement.fourFaces => second ? 1.6 : 2.0,
      PortalConfinement.threeFaces => second ? 1.2 : 1.6,
      PortalConfinement.other => second ? 0.9 : 1.2,
    };
  }
  return switch (faces) {
    PortalConfinement.fourFaces => second ? 1.2 : 1.6,
    PortalConfinement.threeFaces => second ? 0.9 : 1.2,
    PortalConfinement.other => second ? 0.6 : 0.9,
  };
}

PortalContinuityDesign _designContinuity(
  PortalFrameInput input,
  BeamResult beam,
) {
  // The beam's top bar is the print's own case for eta = 1.30: it is horizontal
  // and in tension, and the beam's depth puts far more than 300 mm of concrete
  // below it. The column's bar is vertical, so eta is 1.00 there.
  final beamLd = developmentLengthMm(
    phiMm: input.topBarMm,
    fy: input.fy,
    fcu: input.fcu,
    surface: BarSurface.deformed,
    end: BarEnd.straight,
    position: BarPosition.belowThreeHundredMm,
    tension: true,
  );
  final columnLd = developmentLengthMm(
    phiMm: input.columnBarMm,
    fy: input.fy,
    fcu: input.fcu,
    surface: BarSurface.deformed,
    end: BarEnd.straight,
    position: BarPosition.other,
    tension: true,
  );
  // The reduction the print permits: the steel required over the steel there.
  final provided = _providedSteelMm2(
    beam.asNegLeft,
    input.topBarMm,
    input.beamWidthMm,
  );
  final ratio = provided <= 0
      ? 1.0
      : (beam.asNegLeft / provided).clamp(0.0, 1.0).toDouble();
  final reduced = math.max(
    beamLd * ratio,
    ldMinimumMm(phiMm: input.topBarMm, surface: BarSurface.deformed),
  );

  // The joint's own definition, 6-6 on printed 6-64: the part of the column
  // inside the beam's depth. The bar runs across the column's depth, so that
  // is the length the joint offers it, less the cover at the far face.
  final beamAvailable = input.columnDepthMm - input.coverMm;
  final columnAvailable = input.beamDepthMm - input.coverMm;

  // The hook: alpha 0.75 in Eq [4-66] for a 90 degree bend, table (4-7) on
  // printed 4-52. It is a factor on the equation, so the floor of item ج still
  // applies to the answer, and so does the permitted reduction.
  final hooked = math.max(
    beamLd * 0.75 * ratio,
    ldMinimumMm(phiMm: input.topBarMm, surface: BarSurface.deformed),
  );
  final bend = input.fy <= 240
      ? 4 * input.topBarMm
      : (input.topBarMm >= 25 ? 8 * input.topBarMm : 6 * input.topBarMm);
  // 4-2-5-4-1 on printed p. 4-57: the end of a beam bar not less than 150 mm
  // from the support's axis. The bar ends at the column's face, half the
  // column's depth from the axis.
  final supportEnd = input.columnDepthMm / 2;
  final barNeeded = beamLd <= 0
      ? input.topBarMm
      : input.topBarMm * beamAvailable / reduced;
  return PortalContinuityDesign(
    continuous: true,
    beamTopLdMm: beamLd,
    beamTopLdReducedMm: reduced,
    reductionRatio: ratio,
    beamTopAvailableMm: beamAvailable,
    columnBarLdMm: columnLd,
    columnBarAvailableMm: columnAvailable,
    beamTopAnchored: beamAvailable >= reduced,
    columnBarAnchored: columnAvailable >= columnLd,
    coverOk: input.coverMm >= 2 * input.topBarMm,
    columnDepthNeededMm: reduced + input.coverMm,
    barNeededMm: (barNeeded * 2).floorToDouble() / 2,
    beamTopLdHookedMm: hooked,
    beamTopAnchoredWithHook: beamAvailable >= hooked,
    bendDiameterMm: bend,
    supportEndMm: supportEnd,
    supportEndOk: supportEnd >= 150,
  );
}

/// The bars chosen for a required area: the fewest bars, in the smallest
/// diameter, that cover it - the app's own choice, not a code rule.
double _providedSteelMm2(double requiredMm2, double barMm, double widthMm) {
  final area = math.pi * barMm * barMm / 4;
  var count = 2;
  while (count * area < requiredMm2 && count < 12) {
    count++;
  }
  // A practical ceiling on the count across the section's width, so the table
  // does not print eight bars in a 250 mm beam.
  final fit = math.max(2, (widthMm - 2 * 50) ~/ (barMm + 25));
  return math.min(count, math.max(2, fit)) * area;
}
