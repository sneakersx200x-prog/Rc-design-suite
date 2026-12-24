// What the standalone frame does with a load that moves, and where its load
// goes.
//
// Two questions the rigid-frame screen could not answer, and both of them are
// statics, not a new method:
//
//   1. Influence lines. One unit load walks across the bay, the frame is
//      solved at each position, and the ordinate is what that position does to
//      the number the engineer is designing on: the beam's sagging at midspan,
//      the hogging at the joint, the column's moment and shear, and each
//      column's reaction. The peak says where to put the live load; the sign
//      says whether it helps or hurts.
//   2. Load distribution. The same solve, with the dead load on the whole bay
//      and the live load on the whole bay, on the left half, and on the right
//      half. What comes out is how much of the load each column actually
//      carries in each case, which is the number a foundation or a column
//      design downstream needs, and which a symmetric full-span case hides: it
//      splits the load in half and says nothing about the case that does not.
//
// The solver is the app's own (lib/frame_solver.dart), the same one the
// building's line frames use. The beam is cut into segments at every point
// where the load changes, because a nodal load needs a node: that is exact for
// a point load and for a partial uniform load, and a beam cut in two has the
// same stiffness as the beam whole (the tests hold the split answer against the
// single-member answer the rigid-frame engine already produces).
//
// Nothing here designs. It is the analysis the screen draws.
import 'dart:math' as math;

import 'frame_solver.dart';
import 'portal_frame_engine.dart';

/// A uniform load over part of the bay, kN/m, positive downward.
class PortalUdl {
  const PortalUdl(this.fromM, this.toM, this.intensityKNm);
  final double fromM, toM, intensityKNm;
}

/// A point load at a position on the beam, kN, positive downward.
class PortalPoint {
  const PortalPoint(this.atM, this.kn);
  final double atM, kn;
}

/// One solve of the one-bay frame under any combination of loads.
class PortalSolve {
  const PortalSolve({
    required this.leftAxialKN,
    required this.rightAxialKN,
    required this.beamLeftMomentKNm,
    required this.beamRightMomentKNm,
    required this.beamLeftShearKN,
    required this.beamRightShearKN,
    required this.columnTopMomentKNm,
    required this.columnBaseMomentKNm,
    required this.columnShearKN,
    required this.swayMm,
    required this.totalLoadKN,
  });

  /// Vertical reaction at each base, upward positive: what each column carries.
  final double leftAxialKN, rightAxialKN;

  /// Beam end moments as the solver reports them, sagging positive at the i
  /// end and with the j end's own sign, which is the opposite one: the solver
  /// returns what each end applies to its joint, so a hogging moment reads
  /// negative at i and positive at j. Use [beamLeftHoggingKNm] and
  /// [beamRightHoggingKNm] rather than these two unless the raw end forces are
  /// what is wanted.
  final double beamLeftMomentKNm, beamRightMomentKNm;

  /// The hogging at each end of the beam, positive: the number a joint is
  /// designed on.
  double get beamLeftHoggingKNm => -beamLeftMomentKNm;
  double get beamRightHoggingKNm => beamRightMomentKNm;

  final double beamLeftShearKN, beamRightShearKN;

  final double columnTopMomentKNm, columnBaseMomentKNm;
  final double columnShearKN;
  final double swayMm;

  /// The load put on the frame, kN, so equilibrium can be checked rather than
  /// assumed.
  final double totalLoadKN;

  double get totalReactionKN => leftAxialKN + rightAxialKN;

  /// Load against reaction. One means the frame is in equilibrium.
  double get equilibriumRatio =>
      totalLoadKN.abs() < 1e-9 ? 1 : totalReactionKN / totalLoadKN;

  double get leftShare => totalReactionKN.abs() < 1e-9
      ? 0
      : leftAxialKN / totalReactionKN;

  double get rightShare => totalReactionKN.abs() < 1e-9
      ? 0
      : rightAxialKN / totalReactionKN;
}

/// The one-bay, one-storey frame solved under the loads given.
///
/// The beam is split at every load boundary and at every point load, so a
/// partial uniform load is a member's own w and a point load is a nodal force -
/// both exact, neither an approximation of the other.
PortalSolve solvePortalFrame(
  PortalFrameInput input, {
  List<PortalUdl> udls = const [],
  List<PortalPoint> points = const [],
}) {
  final h = input.heightM;
  final l = input.spanM;
  final eModulus = 4400 * math.sqrt(input.fcu) * 1000; // N/mm2 -> kN/m2
  final bw = input.beamWidthMm / 1000, bd = input.beamDepthMm / 1000;
  final cw = input.columnWidthMm / 1000, cd = input.columnDepthMm / 1000;
  final beamInertia = bw * bd * bd * bd / 12;
  final columnInertia = cw * cd * cd * cd / 12;
  final pinned = input.base == PortalBase.pinned;

  // 0 base left, 1 top left, 2 top right, 3 base right; then the cuts along
  // the beam, in order, from the left.
  final nodes = [
    FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: !pinned),
    FrameNode(x: 0, y: h),
    FrameNode(x: l, y: h),
    FrameNode(x: l, y: 0, fixX: true, fixY: true, fixR: !pinned),
  ];

  final cuts = <double>{0, l};
  for (final u in udls) {
    cuts.add(u.fromM.clamp(0.0, l).toDouble());
    cuts.add(u.toM.clamp(0.0, l).toDouble());
  }
  for (final p in points) {
    cuts.add(p.atM.clamp(0.0, l).toDouble());
  }
  final xs = cuts.toList()..sort();

  /// The node a position on the beam sits on, adding one if it is interior.
  int nodeAt(double x) {
    if (x <= 1e-9) return 1;
    if (x >= l - 1e-9) return 2;
    for (var i = 0; i < nodes.length; i++) {
      if ((nodes[i].x - x).abs() < 1e-9 && (nodes[i].y - h).abs() < 1e-9) {
        return i;
      }
    }
    nodes.add(FrameNode(x: x, y: h));
    return nodes.length - 1;
  }

  // Materialise every cut as a node first, so the beam segments below can name
  // them, then build the members.
  final beamNodes = [for (final x in xs) nodeAt(x)];

  final members = <FrameMember>[
    FrameMember(
      i: 0,
      j: 1,
      eModulusKNm2: eModulus,
      areaM2: cw * cd,
      inertiaM4: columnInertia,
    ),
  ];
  final beamFirst = members.length;
  for (var i = 0; i < beamNodes.length - 1; i++) {
    final a = xs[i], b = xs[i + 1];
    if (b - a <= 1e-9) continue;
    final mid = (a + b) / 2;
    var w = 0.0;
    for (final u in udls) {
      if (mid >= u.fromM && mid <= u.toM) w += u.intensityKNm;
    }
    members.add(
      FrameMember(
        i: beamNodes[i],
        j: beamNodes[i + 1],
        eModulusKNm2: eModulus,
        areaM2: bw * bd,
        inertiaM4: beamInertia,
        wKNm: w,
      ),
    );
  }
  final beamLast = members.length - 1;
  members.add(
    FrameMember(
      i: 2,
      j: 3,
      eModulusKNm2: eModulus,
      areaM2: cw * cd,
      inertiaM4: columnInertia,
    ),
  );

  final loads = <FrameLoad>[
    for (final p in points) FrameLoad(nodeAt(p.atM.clamp(0.0, l)), fy: p.kn),
  ];

  final result = Frame(nodes: nodes, members: members, loads: loads).solve();

  double axialAt(int node) {
    final r = result.reactions[node];
    return r == null ? 0.0 : r[1];
  }

  double horizontal(int node) {
    final d = nodes[node].dofX;
    return d >= 0 && d < result.displacements.length
        ? result.displacements[d] * 1000
        : 0.0;
  }

  final beamFirstForces = result.memberEndForces[beamFirst];
  final beamLastForces = result.memberEndForces[beamLast];
  final leftColumn = result.memberEndForces[0];

  var applied = 0.0;
  for (final u in udls) {
    applied += u.intensityKNm * (u.toM - u.fromM).abs();
  }
  for (final p in points) {
    applied += p.kn;
  }

  return PortalSolve(
    leftAxialKN: axialAt(0),
    rightAxialKN: axialAt(3),
    beamLeftMomentKNm: beamFirstForces[2],
    beamRightMomentKNm: beamLastForces[5],
    beamLeftShearKN: beamFirstForces[1],
    beamRightShearKN: beamLastForces[4],
    columnTopMomentKNm: leftColumn[5],
    columnBaseMomentKNm: leftColumn[2],
    columnShearKN: leftColumn[0],
    swayMm: (horizontal(1) + horizontal(2)) / 2,
    totalLoadKN: applied,
  );
}

/// One influence line: an ordinate for every position of the unit load.
class PortalInfluenceLine {
  PortalInfluenceLine(this.label, this.unit, this.positions, this.values);

  /// What is being influenced, and its unit per kN of moving load.
  final String label, unit;
  final List<double> positions, values;

  double at(double x) {
    if (positions.isEmpty) return 0;
    if (x <= positions.first) return values.first;
    if (x >= positions.last) return values.last;
    for (var i = 0; i < positions.length - 1; i++) {
      if (x <= positions[i + 1]) {
        final x0 = positions[i], x1 = positions[i + 1];
        final t = (x1 - x0).abs() < 1e-12 ? 0.0 : (x - x0) / (x1 - x0);
        return values[i] + (values[i + 1] - values[i]) * t;
      }
    }
    return values.last;
  }

  double get maxValue =>
      values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);
  double get minValue =>
      values.isEmpty ? 0 : values.reduce((a, b) => a < b ? a : b);

  double get xAtMaxValue {
    var best = double.negativeInfinity, bx = 0.0;
    for (var i = 0; i < values.length; i++) {
      if (values[i] > best) {
        best = values[i];
        bx = positions[i];
      }
    }
    return bx;
  }

  double get xAtMinValue {
    var best = double.infinity, bx = 0.0;
    for (var i = 0; i < values.length; i++) {
      if (values[i] < best) {
        best = values[i];
        bx = positions[i];
      }
    }
    return bx;
  }

  /// The ordinate with the largest magnitude, and where it is. A line that
  /// goes both ways is drawn to its bigger side.
  double get peakValue =>
      maxValue.abs() >= minValue.abs() ? maxValue : minValue;

  double get xAtPeak =>
      maxValue.abs() >= minValue.abs() ? xAtMaxValue : xAtMinValue;
}

/// The lines the screen draws: one unit load, five answers.
class PortalInfluenceSet {
  const PortalInfluenceSet({
    required this.positions,
    required this.midspanMoment,
    required this.jointMoment,
    required this.columnMoment,
    required this.columnShear,
    required this.leftReaction,
    required this.rightReaction,
    required this.stable,
  });

  final List<double> positions;
  final PortalInfluenceLine midspanMoment, jointMoment, columnMoment;
  final PortalInfluenceLine columnShear, leftReaction, rightReaction;
  final bool stable;

  List<PortalInfluenceLine> get all => [
    midspanMoment,
    jointMoment,
    columnMoment,
    columnShear,
    leftReaction,
    rightReaction,
  ];
}

/// The influence lines of the frame, one unit load walking the bay.
///
/// The unit load is a point load, not a uniform one: that is what an influence
/// line is, and it is why the lines are kinked rather than smooth. Every
/// ordinate is the answer per kN of live load at that position.
PortalInfluenceSet portalInfluenceLines(
  PortalFrameInput input, {
  int steps = 40,
}) {
  final l = input.spanM;
  final n = steps < 4 ? 4 : steps;
  final positions = <double>[for (var i = 0; i <= n; i++) l * i / n];

  final midspan = <double>[];
  final joint = <double>[];
  final column = <double>[];
  final shear = <double>[];
  final left = <double>[];
  final right = <double>[];

  var stable = true;
  for (final x in positions) {
    final s = solvePortalFrame(input, points: [PortalPoint(x, 1)]);
    if (!s.totalReactionKN.isFinite) {
      stable = false;
      break;
    }
    // Statics at midspan: the left end moment, the left reaction over half the
    // bay, and the unit load itself when it stands left of the section.
    final sagging =
        s.beamLeftMomentKNm +
        s.leftAxialKN * l / 2 -
        (x < l / 2 ? 1.0 * (l / 2 - x) : 0.0);
    midspan.add(sagging);
    // The hogging at the joint, positive: whichever end of the beam is the
    // more hogging governs. Both ends are hogging under a gravity load, and the
    // two signs above are the solver's own, not the engineer's.
    final hogging = math.max(s.beamLeftHoggingKNm, s.beamRightHoggingKNm);
    joint.add(hogging);
    final top = s.columnTopMomentKNm.abs();
    final base = s.columnBaseMomentKNm.abs();
    column.add(top >= base ? top : base);
    shear.add(s.columnShearKN.abs());
    left.add(s.leftAxialKN);
    right.add(s.rightAxialKN);
  }

  return PortalInfluenceSet(
    positions: positions,
    midspanMoment: PortalInfluenceLine(
      'M midspan',
      'kN·m/kN',
      positions,
      midspan,
    ),
    jointMoment: PortalInfluenceLine('M joint', 'kN·m/kN', positions, joint),
    columnMoment: PortalInfluenceLine(
      'M column',
      'kN·m/kN',
      positions,
      column,
    ),
    columnShear: PortalInfluenceLine('Q column', 'kN/kN', positions, shear),
    leftReaction: PortalInfluenceLine('R left', 'kN/kN', positions, left),
    rightReaction: PortalInfluenceLine('R right', 'kN/kN', positions, right),
    stable: stable,
  );
}

/// One case of the load distribution: which load is on, and what each column
/// takes from it.
class PortalLoadCase {
  const PortalLoadCase({
    required this.name,
    required this.solve,
    required this.loadKN,
  });

  final String name;
  final PortalSolve solve;

  /// The load on the frame in this case, kN.
  final double loadKN;

  double get leftKN => solve.leftAxialKN;
  double get rightKN => solve.rightAxialKN;
  double get leftShare => solve.leftShare;
  double get rightShare => solve.rightShare;
}

/// How the frame's load reaches its two columns.
class PortalLoadDistribution {
  const PortalLoadDistribution({
    required this.deadKNm,
    required this.liveKNm,
    required this.spanM,
    required this.symmetric,
    required this.liveLeft,
    required this.liveRight,
  });

  final double deadKNm, liveKNm, spanM;

  /// Dead and live over the whole bay: the case a symmetric frame is usually
  /// designed on.
  final PortalLoadCase symmetric;

  /// Dead over the whole bay, live on the left half only, and on the right
  /// half only: the cases that put the load on one column.
  final PortalLoadCase liveLeft, liveRight;

  List<PortalLoadCase> get cases => [symmetric, liveLeft, liveRight];

  double get totalLoadKN => (deadKNm + liveKNm) * spanM;

  /// The largest axial each column has to carry, over the three cases.
  double get governingLeftKN => cases
      .map((c) => c.leftKN)
      .reduce((a, b) => a > b ? a : b);
  double get governingRightKN => cases
      .map((c) => c.rightKN)
      .reduce((a, b) => a > b ? a : b);

  /// The governing column's share of the whole load, as a fraction.
  double get governingShare {
    final g = governingLeftKN > governingRightKN
        ? governingLeftKN
        : governingRightKN;
    return totalLoadKN.abs() < 1e-9 ? 0 : g / totalLoadKN;
  }

  /// How much more the loaded column takes than half: the number a full-span
  /// case hides.
  double get imbalance {
    final full = symmetric.leftShare;
    final half = liveLeft.leftShare;
    return half - full;
  }
}

/// The three load cases, solved.
PortalLoadDistribution portalLoadDistribution(PortalFrameInput input) {
  final l = input.spanM;
  final dead = input.deadKNm, live = input.liveKNm;

  final symmetric = solvePortalFrame(
    input,
    udls: [
      PortalUdl(0, l, dead),
      PortalUdl(0, l, live),
    ],
  );
  final left = solvePortalFrame(
    input,
    udls: [
      PortalUdl(0, l, dead),
      PortalUdl(0, l / 2, live),
    ],
  );
  final right = solvePortalFrame(
    input,
    udls: [
      PortalUdl(0, l, dead),
      PortalUdl(l / 2, l, live),
    ],
  );

  return PortalLoadDistribution(
    deadKNm: dead,
    liveKNm: live,
    spanM: l,
    symmetric: PortalLoadCase(
      name: 'dead + live over the whole bay',
      solve: symmetric,
      loadKN: (dead + live) * l,
    ),
    liveLeft: PortalLoadCase(
      name: 'dead everywhere, live on the left half',
      solve: left,
      loadKN: dead * l + live * l / 2,
    ),
    liveRight: PortalLoadCase(
      name: 'dead everywhere, live on the right half',
      solve: right,
      loadKN: dead * l + live * l / 2,
    ),
  );
}
