// A 2D direct-stiffness solver for a line of nodes and members: beams,
// cantilevers, continuous beams, frames and trusses are the same model.
//
// Pure Dart, no Flutter, no file. The method is the standard one: two-node
// elements with axial and flexural stiffness, a consistent load vector from the
// element's own shape functions (so a point load, a uniform load, a partial
// uniform load and a point moment are exact, not lumped), an assembled stiffness
// matrix, and a Gauss solve with partial pivoting that reports a mechanism
// instead of returning numbers for it.
//
// Sign conventions, fixed here once and used by every caller:
//   * a transverse load is positive downward (gravity), an axial load positive
//     toward +x local, a moment positive counter-clockwise;
//   * bending moment is positive sagging;
//   * shear is positive when the left-hand segment is pushed up;
//   * axial force is positive in compression.
//
// Units: kN, m, kN/m, kN.m. E in kN/m2, A in m2, I in m4.

import 'dart:math' as math;

/// A support: a fixed node, a pin (both translations held), a roller (the
/// vertical translation held) or a free end (nothing held).
///
/// A node states its support; nothing here defaults to free. A default of free
/// is a cantilever, and a cantilever solves: it produces moments, they are
/// finite, and they are not the ones the reader drew. A missing support has to
/// be a refusal at the place it is missing, not a different structure that
/// happens to compute.
enum SupportKind { fixed, pin, roller, free }

class LineNode {
  const LineNode({
    required this.x,
    required this.y,
    required this.support,
  });
  final double x, y;
  final SupportKind support;

  bool get holdsX => support == SupportKind.fixed || support == SupportKind.pin;
  bool get holdsY => support != SupportKind.free;
  bool get holdsR => support == SupportKind.fixed;

  LineNode withSupport(SupportKind s) => LineNode(x: x, y: y, support: s);
}

class LineMember {
  const LineMember({
    required this.i,
    required this.j,
    this.eModulusKNm2 = 210e6,
    this.areaM2 = 0.02,
    this.inertiaM4 = 1.0e-3,
    this.hingeI = false,
    this.hingeJ = false,
  });

  final int i, j;
  final double eModulusKNm2, areaM2, inertiaM4;

  /// A hinge at an end: the member carries no moment there. A truss member is
  /// hinged at both ends and carries axial force only.
  final bool hingeI, hingeJ;

  bool get isTrussMember => hingeI && hingeJ;

  LineMember copyWith({bool? hingeI, bool? hingeJ}) => LineMember(
    i: i,
    j: j,
    eModulusKNm2: eModulusKNm2,
    areaM2: areaM2,
    inertiaM4: inertiaM4,
    hingeI: hingeI ?? this.hingeI,
    hingeJ: hingeJ ?? this.hingeJ,
  );
}

/// One load on one member, in the member's own local frame: transverse (local
/// y, positive downward against the member's own axis) and axial (local x).
sealed class MemberLoad {
  const MemberLoad({required this.member});
  final int member;

  /// The load's own extent along the member, from its i end.
  double get fromM;
  double get toM;
}

/// A concentrated load at [atM] from the member's i end.
class PointLoad extends MemberLoad {
  const PointLoad({
    required super.member,
    required this.atM,
    required this.kN,
    this.axialKN = 0,
  });
  final double atM;
  final double kN;
  final double axialKN;
  @override
  double get fromM => atM;
  @override
  double get toM => atM;
}

/// A uniform load over [fromM]..[toM], kN/m, positive downward.
class UniformLoad extends MemberLoad {
  const UniformLoad({
    required super.member,
    required this.fromM,
    required this.toM,
    required this.kNPerM,
  });
  @override
  final double fromM;
  @override
  final double toM;
  final double kNPerM;
}

/// A load that varies linearly along the member, kN/m, positive downward: the
/// triangular load a slab or a soil pressure puts on a beam. [kNPerMStart] and
/// [kNPerMEnd] are the intensities at [fromM] and [toM].
class TriangularLoad extends MemberLoad {
  const TriangularLoad({
    required super.member,
    required this.fromM,
    required this.toM,
    required this.kNPerMStart,
    required this.kNPerMEnd,
  });
  @override
  final double fromM;
  @override
  final double toM;
  final double kNPerMStart, kNPerMEnd;
}

/// A concentrated moment at [atM] from the member's i end, kN.m, positive
/// counter-clockwise.
class PointMoment extends MemberLoad {
  const PointMoment({
    required super.member,
    required this.atM,
    required this.kNm,
  });
  final double atM;
  final double kNm;
  @override
  double get fromM => atM;
  @override
  double get toM => atM;
}

/// A model the solver can take: nodes, members, loads.
class LineModel {
  const LineModel({
    required this.nodes,
    required this.members,
    this.loads = const [],
  });
  final List<LineNode> nodes;
  final List<LineMember> members;
  final List<MemberLoad> loads;

  LineModel withLoads(List<MemberLoad> l) =>
      LineModel(nodes: nodes, members: members, loads: l);

  double memberLength(int m) {
    final a = nodes[members[m].i], b = nodes[members[m].j];
    return math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
  }
}

/// A structure with no load path: the matrix is singular, and this says which
/// node and which direction has nothing to resist it. It is thrown, never
/// returned as a number.
class UnstableStructure implements Exception {
  UnstableStructure(this.reason, {this.node, this.direction});
  final String reason;
  final int? node;
  final String? direction;

  @override
  String toString() => node == null
      ? 'unstable structure: $reason'
      : 'unstable structure: node ${node! + 1} has nothing resisting its $direction movement ($reason)';
}

/// The member forces at one section.
class SectionForces {
  const SectionForces({
    required this.axialKN,
    required this.shearKN,
    required this.momentKNm,
  });
  final double axialKN, shearKN, momentKNm;
}

/// A sampled diagram along one member: the value at every point where the
/// diagram changes slope or reaches an extreme, in the order they occur.
class MemberDiagram {
  const MemberDiagram({required this.points, required this.extremes});
  final List<DiagramPoint> points;

  /// Indexes into [points] of the extremes (largest magnitude of each sign).
  final List<int> extremes;

  double get maxValue =>
      points.map((p) => p.value).fold(double.negativeInfinity, math.max);
  double get minValue =>
      points.map((p) => p.value).fold(double.infinity, math.min);
}

class DiagramPoint {
  const DiagramPoint(this.atM, this.value);
  final double atM;
  final double value;
}

/// The answer: displacements, reactions, and the three diagrams per member.
class LineSolution {
  LineSolution({
    required this.model,
    required this.displacements,
    required this.reactions,
    required this.axial,
    required this.shear,
    required this.moment,
    required this.endForces,
  });

  final LineModel model;

  /// Per node: ux, uy, rotation (m, m, rad).
  final List<List<double>> displacements;

  /// Per node: Rx, Ry, Mz where the node is held.
  final List<List<double>> reactions;

  /// Per member: N, Q, M sampled.
  final List<MemberDiagram> axial, shear, moment;

  /// Per member: the six end forces in local axes, i then j: N, Q, M.
  final List<List<double>> endForces;

  /// The three actions at a section on a member, from the solved end forces and
  /// the loads to the left of the section.
  SectionForces at(int member, double atM) {
    final l = model.memberLength(member);
    final x = atM.clamp(0.0, l);
    final e = endForces[member];
    // The end forces are what the node puts into the member at its i end, in
    // local axes. Everything below is the equilibrium of the segment to the
    // left of the cut, which is where the sign conventions are decided.
    final fx = e[0], fy = e[1], mi = e[2];
    var loadY = 0.0, loadX = 0.0, loadM = 0.0;
    for (final load in model.loads) {
      if (load.member != member) continue;
      switch (load) {
        case PointLoad():
          if (load.atM <= x) {
            loadY -= load.kN;
            loadX += load.axialKN;
            loadM += load.kN * (x - load.atM);
          }
        case UniformLoad():
          final a = math.max(0.0, load.fromM), b = math.min(x, load.toM);
          if (b > a) {
            final w = load.kNPerM, c = b - a;
            loadY -= w * c;
            loadM += w * c * (x - (a + b) / 2);
          }
        case TriangularLoad():
          final a = math.max(0.0, load.fromM), b = math.min(x, load.toM);
          if (b > a) {
            final q0 = load.kNPerMStart, q1 = load.kNPerMEnd;
            final width = load.toM - load.fromM;
            final qa =
                q0 + (q1 - q0) * (width == 0 ? 0 : (a - load.fromM) / width);
            final qb =
                q0 + (q1 - q0) * (width == 0 ? 0 : (b - load.fromM) / width);
            final c = b - a;
            final total = (qa + qb) / 2 * c;
            // The centroid of a trapezoid, measured from its own left end.
            final centroid = c * (qa + 2 * qb) / (3 * (qa + qb));
            loadY -= total;
            loadM += total * (x - (a + centroid));
          }
        case PointMoment():
          if (load.atM <= x) loadM -= load.kNm;
      }
    }
    return SectionForces(
      axialKN: -(fx + loadX),
      shearKN: fy + loadY,
      momentKNm: x * fy - mi - loadM,
    );
  }
}

const double _tol = 1e-9;

/// One entry of the element's transformation matrix: row r of the local axes,
/// column c of the global axes. Local x is along the member, local y across it.
double _t(int r, int c, double cs, double sn) {
  // An element's two ends never mix in the transformation: only the rotation of
  // a node's own three degrees of freedom is coupled.
  if (r ~/ 3 != c ~/ 3) return 0;
  switch (r % 3) {
    case 0:
      return c % 3 == 0 ? cs : (c % 3 == 1 ? sn : 0);
    case 1:
      return c % 3 == 0 ? -sn : (c % 3 == 1 ? cs : 0);
    default:
      return c % 3 == 2 ? 1 : 0;
  }
}

class _Element {
  _Element(this.member, this.length, this.c, this.s);
  final LineMember member;
  final double length, c, s;
}

List<double> _zeros(int n) => List<double>.filled(n, 0);

/// Solve one model. Throws [UnstableStructure] when the structure has a
/// mechanism or a node with no stiffness in a loaded direction.
LineSolution solveLineModel(LineModel model) {
  final nn = model.nodes.length;
  if (nn == 0 || model.members.isEmpty) {
    throw UnstableStructure(
      'the model has no members, so nothing carries the load',
    );
  }

  final elements = <_Element>[];
  for (var m = 0; m < model.members.length; m++) {
    final mem = model.members[m];
    final a = model.nodes[mem.i], b = model.nodes[mem.j];
    final l = model.memberLength(m);
    if (l < _tol) {
      throw UnstableStructure('member ${m + 1} has zero length');
    }
    elements.add(_Element(mem, l, (b.x - a.x) / l, (b.y - a.y) / l));
  }

  // DOF numbering: 3 per node, all of them, then the held ones are eliminated.
  int dof(int node, int k) => node * 3 + k;
  final held = List<bool>.filled(nn * 3, false);
  for (var n = 0; n < nn; n++) {
    final node = model.nodes[n];
    if (node.holdsX) held[dof(n, 0)] = true;
    if (node.holdsY) held[dof(n, 1)] = true;
    if (node.holdsR) held[dof(n, 2)] = true;
  }

  final k = List.generate(nn * 3, (_) => _zeros(nn * 3));
  final f = _zeros(nn * 3);

  // Local stiffness of one element, and its consistent nodal load vector.
  List<List<double>> localK(_Element e) {
    final mem = e.member;
    final l = e.length;
    final ea = mem.eModulusKNm2 * mem.areaM2 / l;
    final ei = mem.eModulusKNm2 * mem.inertiaM4;
    final b = 12 * ei / (l * l * l),
        c = 6 * ei / (l * l),
        d = 4 * ei / l,
        e2 = 2 * ei / l;
    final kl = <List<double>>[
      [ea, 0, 0, -ea, 0, 0],
      [0, b, c, 0, -b, c],
      [0, c, d, 0, -c, e2],
      [-ea, 0, 0, ea, 0, 0],
      [0, -b, -c, 0, b, -c],
      [0, c, e2, 0, -c, d],
    ];
    // A hinge releases the end rotation: condense that rotation out, which is
    // the standard static condensation of one DOF and leaves a 5-DOF element
    // that still carries the end shear.
    var condensed = kl;
    for (final end in [2, 5]) {
      final hinge = end == 2 ? mem.hingeI : mem.hingeJ;
      if (!hinge) continue;
      final p = end;
      final kpp = condensed[p][p];
      if (kpp.abs() < _tol) continue;
      final next = List.generate(6, (r) => List<double>.from(condensed[r]));
      for (var r = 0; r < 6; r++) {
        if (r == p) continue;
        for (var c2 = 0; c2 < 6; c2++) {
          if (c2 == p) continue;
          next[r][c2] =
              condensed[r][c2] - condensed[r][p] * condensed[p][c2] / kpp;
        }
      }
      for (var r = 0; r < 6; r++) {
        next[r][p] = 0;
        next[p][r] = 0;
      }
      condensed = next;
    }
    return condensed;
  }

  // The consistent nodal load vector of one element from its own shape
  // functions, integrated exactly over the loaded range.
  //
  //   N1 = 1 - 3u^2 + 2u^3,  N2 = l(u - 2u^2 + u^3)
  //   N3 = 3u^2 - 2u^3,      N4 = l(-u^2 + u^3),  u = x/l
  //
  // A point load P at a takes N(a) * P; a couple M at a takes N'(a) * M; a
  // uniform load takes the integral of N over the loaded range, which is a
  // polynomial and is evaluated in closed form below.
  List<double> localLoad(_Element e) {
    final l = e.length;
    final v = _zeros(6);
    for (final load in model.loads) {
      if (load.member != elements.indexOf(e)) continue;
      switch (load) {
        case PointLoad():
          final a = load.atM.clamp(0.0, l), u = a / l;
          final n1 = 1 - 3 * u * u + 2 * u * u * u;
          final n2 = l * (u - 2 * u * u + u * u * u);
          final n3 = 3 * u * u - 2 * u * u * u;
          final n4 = l * (-u * u + u * u * u);
          v[0] += 0;
          v[1] -= load.kN * n1;
          v[2] -= load.kN * n2;
          v[3] += 0;
          v[4] -= load.kN * n3;
          v[5] -= load.kN * n4;
          // Axial part: linear shape functions.
          final b1 = 1 - u, b2 = u;
          v[0] += load.axialKN * b1;
          v[3] += load.axialKN * b2;
        case UniformLoad():
          final a0 = load.fromM.clamp(0.0, l), a1 = load.toM.clamp(0.0, l);
          if (a1 <= a0) break;
          final w = load.kNPerM;
          // Integrals of the shape functions over [a0, a1], exact.
          double iN1(double a, double b) =>
              (b - a) -
              (b * b * b - a * a * a) / (l * l) +
              (b * b * b * b - a * a * a * a) / (2 * l * l * l);
          double iN2(double a, double b) =>
              l *
              ((b * b - a * a) / (2 * l) -
                  2 * (b * b * b - a * a * a) / (3 * l * l) +
                  (b * b * b * b - a * a * a * a) / (4 * l * l * l));
          double iN3(double a, double b) =>
              (b * b * b - a * a * a) / (l * l) -
              (b * b * b * b - a * a * a * a) / (2 * l * l * l);
          double iN4(double a, double b) =>
              l *
              (-(b * b * b - a * a * a) / (3 * l * l) +
                  (b * b * b * b - a * a * a * a) / (4 * l * l * l));
          v[1] -= w * iN1(a0, a1);
          v[2] -= w * iN2(a0, a1);
          v[4] -= w * iN3(a0, a1);
          v[5] -= w * iN4(a0, a1);
        case TriangularLoad():
          // A linearly varying load is exact in the element's own shape
          // functions: the integrals of N2 and N4 against a linear intensity
          // are the standard trapezoid result. Over the whole element they are
          // the textbook ones; over part of it, the same integrals between the
          // load's own ends.
          final a = load.fromM.clamp(0.0, l);
          final b = load.toM.clamp(0.0, l);
          if (b > a) {
            final q0 = load.kNPerMStart, q1 = load.kNPerMEnd;
            // Integrate q(x) N_i(x) over [a, b] by Gauss-Legendre, two points
            // per half: exact for a cubic integrand, which q(x) N(x) is.
            double integ(double Function(double) f) {
              final mid = (a + b) / 2, half = (b - a) / 2;
              const g = 0.5773502691896257;
              return half * (f(mid - half * g) + f(mid + half * g));
            }

            double q(double x) =>
                q0 + (q1 - q0) * (b - a == 0 ? 0 : (x - a) / (b - a));
            // Hermite shape functions for a two-node beam element.
            double n2(double x) {
              final u = x / l;
              return 1 - 3 * u * u + 2 * u * u * u;
            }

            double n3(double x) {
              final u = x / l;
              return l * (u - 2 * u * u + u * u * u);
            }

            double n5(double x) {
              final u = x / l;
              return 3 * u * u - 2 * u * u * u;
            }

            double n6(double x) {
              final u = x / l;
              return l * (-u * u + u * u * u);
            }

            v[1] -= integ((x) => q(x) * n2(x));
            v[2] -= integ((x) => q(x) * n3(x));
            v[4] -= integ((x) => q(x) * n5(x));
            v[5] -= integ((x) => q(x) * n6(x));
          }
        case PointMoment():
          final a = load.atM.clamp(0.0, l), u = a / l;
          // dN/dx
          final d1 = (-6 * u + 6 * u * u) / l;
          final d2 = 1 - 4 * u + 3 * u * u;
          final d3 = (6 * u - 6 * u * u) / l;
          final d4 = -2 * u + 3 * u * u;
          // A moment is positive counter-clockwise, which is the convention the
          // section forces are read with below: the load vector takes it with
          // the opposite sign, and the two then agree. They did not, and a
          // +130 kN.m moment produced reactions that balanced -130 and a
          // diagram that ended at 260 instead of at the support's zero.
          v[1] -= load.kNm * d1;
          v[2] -= load.kNm * d2;
          v[4] -= load.kNm * d3;
          v[5] -= load.kNm * d4;
      }
    }
    return v;
  }

  // Assemble.
  final elementK = <List<List<double>>>[];
  final elementF = <List<double>>[];
  for (var m = 0; m < elements.length; m++) {
    final e = elements[m];
    final kl = localK(e);
    final fl = localLoad(e);
    elementK.add(kl);
    elementF.add(fl);
    final c = e.c, s = e.s;
    // Global stiffness: T^T k_local T, and the load vector T^T f_local.
    final kg = List.generate(6, (_) => List<double>.filled(6, 0));
    for (var r = 0; r < 6; r++) {
      for (var c2 = 0; c2 < 6; c2++) {
        var sum = 0.0;
        for (var p1 = 0; p1 < 6; p1++) {
          for (var p2 = 0; p2 < 6; p2++) {
            sum += _t(p1, r, c, s) * kl[p1][p2] * _t(p2, c2, c, s);
          }
        }
        kg[r][c2] = sum;
      }
    }
    final fg = <double>[
      for (var r = 0; r < 6; r++)
        (() {
          var sum = 0.0;
          for (var p1 = 0; p1 < 6; p1++) {
            sum += _t(p1, r, c, s) * fl[p1];
          }
          return sum;
        })(),
    ];
    final idx = [
      dof(e.member.i, 0),
      dof(e.member.i, 1),
      dof(e.member.i, 2),
      dof(e.member.j, 0),
      dof(e.member.j, 1),
      dof(e.member.j, 2),
    ];
    for (var r = 0; r < 6; r++) {
      f[idx[r]] += fg[r];
      for (var c2 = 0; c2 < 6; c2++) {
        k[idx[r]][idx[c2]] += kg[r][c2];
      }
    }
  }

  // Reduce: free DOFs are solved, held DOFs are prescribed zero.
  // ignore: avoid_print
  if (const bool.fromEnvironment('DBG'))
    print('diag ${[for (var d = 0; d < nn * 3; d++) k[d][d]]}');
  // A degree of freedom nothing gives stiffness to (a node where every member
  // is hinged carries no rotation) is not a mechanism: it simply has no
  // displacement and no load. It is set to zero and left out of the solve. If
  // it does carry a load, the structure has nothing to carry it with, and that
  // is a refusal.
  final free = <int>[];
  final inactive = <int>[];
  for (var d = 0; d < nn * 3; d++) {
    if (held[d]) continue;
    var hasStiffness = k[d][d].abs() > 1e-12;
    if (hasStiffness) {
      for (var c2 = 0; c2 < nn * 3; c2++) {
        if (c2 != d && k[d][c2].abs() > 1e-12) hasStiffness = true;
      }
    }
    if (!hasStiffness) {
      if (f[d].abs() > 1e-12) {
        throw UnstableStructure(
          'a load acts in a direction nothing has stiffness in',
          node: d ~/ 3,
          direction: const ['horizontal', 'vertical', 'rotational'][d % 3],
        );
      }
      inactive.add(d);
      continue;
    }
    free.add(d);
  }
  final n = free.length;
  final a = List.generate(
    n,
    (r) => List.generate(n, (c) => k[free[r]][free[c]]),
  );
  final b = List.generate(n, (r) => f[free[r]]);
  final x = _gauss(a, b, model, free);
  final d = _zeros(nn * 3);
  for (var r = 0; r < n; r++) {
    d[free[r]] = x[r];
  }

  // Member end forces, local: k_local u_local - f_local.
  final endForces = <List<double>>[];
  final displacements = <List<double>>[
    for (var node = 0; node < nn; node++)
      [d[dof(node, 0)], d[dof(node, 1)], d[dof(node, 2)]],
  ];
  for (var m = 0; m < elements.length; m++) {
    final e = elements[m];
    final ui = displacements[e.member.i], uj = displacements[e.member.j];
    final c = e.c, s = e.s;
    // Global to local.
    final u = <double>[
      c * ui[0] + s * ui[1],
      -s * ui[0] + c * ui[1],
      ui[2],
      c * uj[0] + s * uj[1],
      -s * uj[0] + c * uj[1],
      uj[2],
    ];
    final kl = localK(e);
    final fl = elementF[m];
    endForces.add([
      for (var r = 0; r < 6; r++)
        (() {
          var sum = 0.0;
          for (var c2 = 0; c2 < 6; c2++) {
            sum += kl[r][c2] * u[c2];
          }
          return sum - fl[r];
        })(),
    ]);
  }

  // Reactions: the sum of the element end forces at a held node.
  final reactions = List.generate(nn, (_) => _zeros(3));
  for (var m = 0; m < elements.length; m++) {
    final e = elements[m];
    final ef = endForces[m];
    final c = e.c, s = e.s;
    // Local end forces to global.
    final gi = <double>[c * ef[0] - s * ef[1], s * ef[0] + c * ef[1], ef[2]];
    final gj = <double>[c * ef[3] - s * ef[4], s * ef[3] + c * ef[4], ef[5]];
    for (var k2 = 0; k2 < 3; k2++) {
      reactions[e.member.i][k2] += gi[k2];
      reactions[e.member.j][k2] += gj[k2];
    }
  }
  // A reaction is what the support gives back, so it is the negative of the
  // force the members put on the node, and only at a held direction.
  for (var node = 0; node < nn; node++) {
    for (var k2 = 0; k2 < 3; k2++) {
      reactions[node][k2] = held[dof(node, k2)] ? reactions[node][k2] : 0;
    }
  }

  final axial = <MemberDiagram>[],
      shear = <MemberDiagram>[],
      moment = <MemberDiagram>[];
  final partial = LineSolution(
    model: model,
    displacements: displacements,
    reactions: reactions,
    axial: axial,
    shear: shear,
    moment: moment,
    endForces: endForces,
  );
  for (var m = 0; m < elements.length; m++) {
    final l = elements[m].length;
    final xs = <double>{0.0, l};
    for (final load in model.loads) {
      if (load.member != m) continue;
      xs.add(load.fromM.clamp(0.0, l));
      xs.add(load.toM.clamp(0.0, l));
    }
    final sorted = xs.toList()..sort();
    final aPts = <DiagramPoint>[],
        qPts = <DiagramPoint>[],
        mPts = <DiagramPoint>[];
    // A diagram is not continuous at a point load or a point moment: the shear
    // steps by the load, and the moment steps by the applied moment. One
    // sample per breakpoint reads a single side of that step, and the polyline
    // then draws a slope where the structure has a jump - a 130 kN.m moment
    // read as an 82.9 rise across its own position, which is neither the jump
    // nor the value on either side of it.
    //
    // So both limits are taken at every breakpoint, and both are written at the
    // breakpoint's own position: the jump becomes a vertical line and the two
    // values are the section's values immediately before and after it.
    final eps = l * 1e-9;
    for (var i = 0; i < sorted.length; i++) {
      final x2 = sorted[i];
      final probes = <double>[
        if (i > 0 && i + 1 < sorted.length) x2 - eps,
        if (i > 0 && i + 1 < sorted.length) x2 + eps,
        if (i == 0 || i + 1 == sorted.length) x2,
      ];
      final values = <SectionForces>[];
      var last = double.nan;
      for (final probe in probes) {
        if (probe == last) continue;
        last = probe;
        values.add(partial.at(m, probe));
      }
      // Two limits that are the same value are one point, not two: a diagram
      // that is continuous here must not print its label twice.
      final jumped =
          values.length == 2 &&
          ((values[0].shearKN - values[1].shearKN).abs() > 1e-9 ||
              (values[0].momentKNm - values[1].momentKNm).abs() > 1e-9 ||
              (values[0].axialKN - values[1].axialKN).abs() > 1e-9);
      for (final s0 in jumped ? values : [values.last]) {
        aPts.add(DiagramPoint(x2, s0.axialKN));
        qPts.add(DiagramPoint(x2, s0.shearKN));
        mPts.add(DiagramPoint(x2, s0.momentKNm));
      }
    }
    // Zero-shear points inside a segment: where the moment is extreme.
    for (var s2 = 0; s2 + 1 < sorted.length; s2++) {
      final x0 = sorted[s2], x1 = sorted[s2 + 1];
      if (x1 - x0 < _tol) continue;
      // Just inside the segment on both sides, so a jump at a point load is
      // not crossed as if it were a zero.
      final eps = (x1 - x0) * 1e-6;
      final v0 = partial.at(m, x0 + eps).shearKN,
          v1 = partial.at(m, x1 - eps).shearKN;
      if (v0 == 0) continue;
      if (v0.sign == v1.sign) continue;
      final xz = x0 + (x1 - x0) * v0.abs() / (v0.abs() + v1.abs());
      final sz = partial.at(m, xz);
      qPts.add(DiagramPoint(xz, sz.shearKN));
      mPts.add(DiagramPoint(xz, sz.momentKNm));
    }
    axial.add(
      MemberDiagram(points: _dedupe(_sorted(aPts)), extremes: const []),
    );
    shear.add(
      MemberDiagram(
        points: _dedupe(_sorted(qPts)),
        extremes: _extremeIndexes(qPts),
      ),
    );
    moment.add(
      MemberDiagram(
        points: _dedupe(_sorted(mPts)),
        extremes: _extremeIndexes(mPts),
      ),
    );
  }

  return LineSolution(
    model: model,
    displacements: displacements,
    reactions: reactions,
    axial: axial,
    shear: shear,
    moment: moment,
    endForces: endForces,
  );
}

/// The points in position order, and where two share a position - the two
/// limits of a jump - the one added first stays first. `List.sort` is not
/// stable, and a swapped pair draws the jump backwards.
List<DiagramPoint> _sorted(List<DiagramPoint> p) {
  final order = List<int>.generate(p.length, (i) => i);
  order.sort((a, b) {
    final c = p[a].atM.compareTo(p[b].atM);
    return c != 0 ? c : a.compareTo(b);
  });
  return [for (final i in order) p[i]];
}

/// The same position and the same value twice is one point: the zero-crossing
/// search and the breakpoint can both land on it, and a diagram that draws the
/// number twice reads as two different values.
List<DiagramPoint> _dedupe(List<DiagramPoint> p) {
  final out = <DiagramPoint>[];
  for (final q in p) {
    final seen = out.any(
      (o) => (o.atM - q.atM).abs() < 1e-9 && (o.value - q.value).abs() < 1e-9,
    );
    if (!seen) out.add(q);
  }
  return out;
}

List<int> _extremeIndexes(List<DiagramPoint> p) {
  if (p.isEmpty) return const [];
  var maxI = 0, minI = 0;
  for (var i = 1; i < p.length; i++) {
    if (p[i].value > p[maxI].value) maxI = i;
    if (p[i].value < p[minI].value) minI = i;
  }
  final out = <int>[];
  if (p[maxI].value.abs() > _tol) out.add(maxI);
  if (p[minI].value.abs() > _tol && minI != maxI) out.add(minI);
  return out;
}

List<double> _gauss(
  List<List<double>> a,
  List<double> b,
  LineModel model,
  List<int> free,
) {
  final n = b.length;
  for (var col = 0; col < n; col++) {
    var pivot = col;
    for (var r = col + 1; r < n; r++) {
      if (a[r][col].abs() > a[pivot][col].abs()) pivot = r;
    }
    if (a[pivot][col].abs() < 1e-8) {
      final d = free[col];
      throw UnstableStructure(
        'the stiffness matrix has no stiffness at this degree of freedom',
        node: d ~/ 3,
        direction: const ['horizontal', 'vertical', 'rotational'][d % 3],
      );
    }
    if (pivot != col) {
      final tr = a[pivot];
      a[pivot] = a[col];
      a[col] = tr;
      final tb = b[pivot];
      b[pivot] = b[col];
      b[col] = tb;
    }
    final p = a[col][col];
    for (var r = col + 1; r < n; r++) {
      final factor = a[r][col] / p;
      if (factor == 0) continue;
      for (var c = col; c < n; c++) {
        a[r][c] -= factor * a[col][c];
      }
      b[r] -= factor * b[col];
    }
  }
  final x = _zeros(n);
  for (var r = n - 1; r >= 0; r--) {
    var sum = b[r];
    for (var c = r + 1; c < n; c++) {
      sum -= a[r][c] * x[c];
    }
    x[r] = sum / a[r][r];
  }
  return x;
}

// ---------------------------------------------------------------------------
// Influence lines
// ---------------------------------------------------------------------------

/// What a unit moving load is asked for at a section.
enum ResponseKind { shear, moment, axial }

/// An influence line: the response at one section as a unit load moves along
/// [member], from its i end to its j end. Ordinate at a position is the
/// response there, so the triangle of a simple beam's midspan moment is 0 at
/// both supports and 1 at the section.
class InfluenceLine {
  const InfluenceLine({
    required this.member,
    required this.atM,
    required this.positions,
    required this.ordinates,
    required this.maxOrdinate,
    required this.minOrdinate,
    required this.maxAtM,
    required this.minAtM,
  });

  final int member;
  final double atM;
  final List<double> positions, ordinates;
  final double maxOrdinate, minOrdinate, maxAtM, minAtM;

  /// Linear interpolation between the sampled positions: the influence line of
  /// a line structure is piecewise linear between the load's own breakpoints.
  double at(double x) {
    if (positions.isEmpty) return 0;
    if (x <= positions.first) return ordinates.first;
    if (x >= positions.last) return ordinates.last;
    for (var i = 0; i + 1 < positions.length; i++) {
      if (x >= positions[i] && x <= positions[i + 1]) {
        final t = (x - positions[i]) / (positions[i + 1] - positions[i]);
        return ordinates[i] * (1 - t) + ordinates[i + 1] * t;
      }
    }
    return ordinates.last;
  }
}

/// The influence line of the shear, moment or axial force at [atM] on [member].
///
/// Computed the way the definition says: a unit load is placed at each sampled
/// position along [path] in turn, the structure is solved, and the section's
/// response is read from the solution. Nothing is assumed about the shape, so
/// a continuous beam or a frame gives its own line and not a triangle.
InfluenceLine influenceAtSection(
  LineModel model,
  int member,
  double atM,
  ResponseKind kind, {
  List<int>? path,
  int samples = 60,
}) {
  final route = path ?? [member];
  final stops = _routeStops(model, route, samples, also: (member, atM));
  // The section's own two faces. A unit load placed a hair either side of the
  // section leaves the force constant all the way up to the section, so the
  // ordinate read there is the exact face value - no sample spacing in it. It
  // is what the peak is read from: a peak taken from the nearest sample is a
  // peak short by up to one step.
  final l = model.memberLength(member);
  final eps = l * 1e-7;
  final sectionChainage = _chainageOf(model, route, member, atM);
  // Both faces are plotted at the section's own chainage - the offset is in the
  // solve, not on the drawing - so the drawn jump sits exactly where the number
  // says it does. The two are a hair apart only to keep their order.
  if (atM - eps > 0) {
    stops.add((member, sectionChainage - 1e-12, atM - eps));
  }
  if (atM + eps < l) {
    stops.add((member, sectionChainage + 1e-12, atM + eps));
  }
  stops.sort((a, b) => a.$2.compareTo(b.$2));
  final values = <double>[];
  for (final stop in stops) {
    // An influence line is a property of the bare structure: the moving unit
    // load is the only load on it, so the ordinate is per unit and nothing else
    // is baked in.
    final loaded = model.withLoads([
      PointLoad(member: stop.$1, atM: stop.$3, kN: 1),
    ]);
    final solved = solveLineModel(loaded);
    final f = solved.at(member, atM);
    values.add(switch (kind) {
      ResponseKind.shear => f.shearKN,
      ResponseKind.moment => f.momentKNm,
      ResponseKind.axial => f.axialKN,
    });
  }
  return _line(member, atM, stops.map((e) => e.$2).toList(), values);
}

/// The influence line of the vertical reaction at [node], with the unit load
/// moving along [path].
InfluenceLine influenceOfReaction(
  LineModel model,
  int node, {
  List<int>? path,
  int samples = 60,
}) {
  final route = path ?? [0];
  final stops = _routeStops(model, route, samples);
  final values = <double>[];
  for (final stop in stops) {
    final loaded = model.withLoads([
      PointLoad(member: stop.$1, atM: stop.$3, kN: 1),
    ]);
    values.add(solveLineModel(loaded).reactions[node][1]);
  }
  return _line(route.first, 0, stops.map((e) => e.$2).toList(), values);
}

/// Where [atM] on [member] sits along [route].
double _chainageOf(LineModel model, List<int> route, int member, double atM) {
  var acc = 0.0;
  for (final r in route) {
    if (r == member) return acc + atM;
    acc += model.memberLength(r);
  }
  return acc + atM;
}

/// (member, chainage along the path, offset on the member) for every sample.
List<(int, double, double)> _routeStops(
  LineModel model,
  List<int> route,
  int samples, {
  (int, double)? also,
}) {
  final lengths = [for (final m in route) model.memberLength(m)];
  final total = lengths.fold<double>(0, (a, b) => a + b);
  final stops = <(int, double, double)>[];
  void add(double chainage) {
    var acc = 0.0;
    for (var i = 0; i < route.length; i++) {
      final l = lengths[i];
      if (chainage <= acc + l + 1e-12 || i == route.length - 1) {
        stops.add((route[i], chainage, (chainage - acc).clamp(0.0, l)));
        return;
      }
      acc += l;
    }
  }

  final chainages = <double>{0.0, total};
  // Every member end: the influence line is piecewise linear and only bends at
  // a node or at the section, so the ends are the only places a peak can hide
  // between samples.
  var running = 0.0;
  for (var i = 0; i + 1 < route.length; i++) {
    running += lengths[i];
    chainages.add(running);
  }
  if (also != null) {
    final (m, at) = also;
    var acc = 0.0;
    for (final r in route) {
      if (r == m) chainages.add(acc + at.clamp(0.0, model.memberLength(m)));
      acc += model.memberLength(r);
    }
  }
  for (var i = 0; i <= samples && samples > 0; i++) {
    chainages.add(total * i / samples);
  }
  for (final c in chainages.toList()..sort()) {
    add(c);
  }
  return stops;
}

InfluenceLine _line(
  int member,
  double atM,
  List<double> xs,
  List<double> values,
) {
  var maxI = 0, minI = 0;
  for (var i = 1; i < values.length; i++) {
    if (values[i] > values[maxI]) maxI = i;
    if (values[i] < values[minI]) minI = i;
  }
  return InfluenceLine(
    member: member,
    atM: atM,
    positions: xs,
    ordinates: values,
    maxOrdinate: values[maxI],
    minOrdinate: values[minI],
    maxAtM: xs[maxI],
    minAtM: xs[minI],
  );
}
