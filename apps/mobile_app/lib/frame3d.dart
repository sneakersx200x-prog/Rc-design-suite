import 'dart:math' as math;

import 'frame_solver.dart' show gaussSolve;

// A three dimensional frame solver: direct stiffness, small displacements, pure
// Dart, no Flutter.
//
// The two dimensional solver beside this one answers what a single grid line
// shares with its own columns. That is the right model for gravity, and it is
// not a model of the building: two parallel lines never talk to each other, so
// a wind or seismic force applied at one level has no path through the frame
// and the torsional response of an unsymmetric plan cannot be seen at all.
//
// This is the standard space frame and nothing invented: a two node member with
// six degrees of freedom at each end - three translations, three rotations -
// axial, bending about the member's two local axes, and torsion. Fixed supports
// are per degree of freedom. Loads are nodal, in global axes.
//
// What it is not yet: the slab is not modelled. A real building's floor
// diaphragm ties the tops of the columns together in plan, and this solver has
// no diaphragm, so a lateral load is carried only by the members that are
// actually connected to it. Wiring the diaphragm and the model's own geometry
// into this is a separate step, and until it is done the plane frames remain
// the analysis the column design reads.

/// A node of the space frame, with the six degrees of freedom it holds.
class Frame3Node {
  Frame3Node({
    required this.x,
    required this.y,
    required this.z,
    this.fixX = false,
    this.fixY = false,
    this.fixZ = false,
    this.fixRx = false,
    this.fixRy = false,
    this.fixRz = false,
  });

  final double x, y, z;
  final bool fixX, fixY, fixZ, fixRx, fixRy, fixRz;

  /// The six global degrees of freedom, -1 when the node is restrained in that
  /// direction. Filled in by the solve.
  final List<int> dofs = List<int>.filled(6, -1);
}

/// One member: two nodes, its section, and its material.
class Frame3Member {
  Frame3Member({
    required this.i,
    required this.j,
    required this.eModulusKNm2,
    required this.gModulusKNm2,
    required this.areaM2,
    required this.inertiaY,
    required this.inertiaZ,
    required this.torsionJ,
    this.wDownKNm = 0,
    this.wLocalY = 0,
    this.wLocalZ = 0,
  });

  final int i, j;
  final double eModulusKNm2, gModulusKNm2;
  final double areaM2;

  /// Second moments of area about the member's own local y and z axes, m4.
  final double inertiaY, inertiaZ;

  /// Torsion constant, m4.
  final double torsionJ;

  /// A uniform load per metre of member, acting downward in the global Y axis:
  /// gravity. Positive is downward, the same axis and the same sign the 2D
  /// solver's member load uses, so a member solves the same way in either. On a
  /// horizontal member it is a transverse load; on a vertical member it is
  /// axial, and both are carried.
  final double wDownKNm;

  /// A uniform load per metre in the member's own local y or z, for anything
  /// that is not gravity.
  final double wLocalY, wLocalZ;
}

/// A load at a node, in the global axes: forces in kN, moments in kN.m.
class Frame3Load {
  const Frame3Load(
    this.node, {
    this.fx = 0,
    this.fy = 0,
    this.fz = 0,
    this.mx = 0,
    this.my = 0,
    this.mz = 0,
  });

  final int node;
  final double fx, fy, fz, mx, my, mz;
}

/// One member's end forces, in the member's own axes: axial, the two shears,
/// the torque, and the two bending moments, at each end.
class Frame3MemberForces {
  const Frame3MemberForces({
    required this.axialI,
    required this.shearYI,
    required this.shearZI,
    required this.torqueI,
    required this.momentYI,
    required this.momentZI,
    required this.axialJ,
    required this.shearYJ,
    required this.shearZJ,
    required this.torqueJ,
    required this.momentYJ,
    required this.momentZJ,
  });

  final double axialI, shearYI, shearZI, torqueI, momentYI, momentZI;
  final double axialJ, shearYJ, shearZJ, torqueJ, momentYJ, momentZJ;
}

class Frame3Result {
  Frame3Result({
    required this.displacements,
    required this.memberForces,
    required this.reactions,
    required this.lengths,
  });

  /// Six per node, in node order, global axes. A restrained degree of freedom
  /// reads zero, because it did not move.
  final List<List<double>> displacements;
  final List<Frame3MemberForces> memberForces;

  /// Six per supported node, in the global axes: the force the support applies
  /// to the structure.
  final Map<int, List<double>> reactions;
  final List<double> lengths;
}

class Frame3 {
  Frame3({required this.nodes, required this.members, this.loads = const []});

  final List<Frame3Node> nodes;
  final List<Frame3Member> members;
  final List<Frame3Load> loads;

  late final List<double> _lengths = [
    for (final m in members)
      math.sqrt(
        math.pow(nodes[m.j].x - nodes[m.i].x, 2) +
            math.pow(nodes[m.j].y - nodes[m.i].y, 2) +
            math.pow(nodes[m.j].z - nodes[m.i].z, 2),
      ),
  ];

  List<double> lengths() => _lengths;

  /// The member's local axes as rows: x along the member, y and z square to it.
  ///
  /// The local y is chosen from the global vertical, so a horizontal member has
  /// its local y pointing up and a vertical member has its local y along global
  /// X. A member whose direction is the reference itself falls back to global X,
  /// which is the one direction that cannot be parallel to a vertical member.
  List<List<double>> _axes(Frame3Member m, double l) {
    final a = nodes[m.i], b = nodes[m.j];
    final ex = [(b.x - a.x) / l, (b.y - a.y) / l, (b.z - a.z) / l];
    final ref = ex[2].abs() > 0.99 ? [1.0, 0.0, 0.0] : [0.0, 0.0, 1.0];
    var ey = [
      ref[1] * ex[2] - ref[2] * ex[1],
      ref[2] * ex[0] - ref[0] * ex[2],
      ref[0] * ex[1] - ref[1] * ex[0],
    ];
    final n = math.sqrt(ey[0] * ey[0] + ey[1] * ey[1] + ey[2] * ey[2]);
    ey = [ey[0] / n, ey[1] / n, ey[2] / n];
    final ez = [
      ex[1] * ey[2] - ex[2] * ey[1],
      ex[2] * ey[0] - ex[0] * ey[2],
      ex[0] * ey[1] - ex[1] * ey[0],
    ];
    return [ex, ey, ez];
  }

  /// The member's uniform load in its own axes: gravity resolved onto them plus
  /// whatever was given in local components.
  List<double> _localLoad(Frame3Member m, List<List<double>> axes) {
    // A downward load is (0, -w, 0); its components on the member's own axes
    // are the dot product with each axis, which is the axis' y entry.
    final p = [
      -m.wDownKNm * axes[0][1],
      -m.wDownKNm * axes[1][1] + m.wLocalY,
      -m.wDownKNm * axes[2][1] + m.wLocalZ,
    ];
    return p;
  }

  /// Fixed-end forces of a uniform load on a member with both ends held, in the
  /// member's own axes: what the member applies to its two ends when neither
  /// can move.
  ///
  /// The axial part is exact as two equal end forces. The bending parts are the
  /// standard wL/2 shear and wL^2/12 moment at each end, with the moment's sign
  /// turning over between the two bending planes, exactly as the stiffness does.
  List<double> _fixedEnd(Frame3Member m, double l, List<List<double>> axes) {
    final p = _localLoad(m, axes);
    final q = List<double>.filled(12, 0);
    q[0] = p[0] * l / 2;
    q[6] = p[0] * l / 2;
    q[1] = p[1] * l / 2;
    q[2] = p[2] * l / 2;
    q[7] = p[1] * l / 2;
    q[8] = p[2] * l / 2;
    q[5] = p[1] * l * l / 12;
    q[11] = -p[1] * l * l / 12;
    q[4] = -p[2] * l * l / 12;
    q[10] = p[2] * l * l / 12;
    return q;
  }

  /// The 12 by 12 stiffness of one member in its own axes.
  List<List<double>> _local(Frame3Member m, double l) {
    final k = List.generate(12, (_) => List<double>.filled(12, 0));
    final ea = m.eModulusKNm2 * m.areaM2 / l;
    final gj = m.gModulusKNm2 * m.torsionJ / l;
    k[0][0] = ea;
    k[0][6] = -ea;
    k[6][0] = -ea;
    k[6][6] = ea;
    k[3][3] = gj;
    k[3][9] = -gj;
    k[9][3] = -gj;
    k[9][9] = gj;

    // Bending in the local x-y plane: translation v and rotation about z.
    final az = 12 * m.eModulusKNm2 * m.inertiaZ / (l * l * l);
    final bz = 6 * m.eModulusKNm2 * m.inertiaZ / (l * l);
    final cz = 4 * m.eModulusKNm2 * m.inertiaZ / l;
    final dz = 2 * m.eModulusKNm2 * m.inertiaZ / l;
    k[1][1] = az;
    k[1][5] = bz;
    k[1][7] = -az;
    k[1][11] = bz;
    k[5][1] = bz;
    k[5][5] = cz;
    k[5][7] = -bz;
    k[5][11] = dz;
    k[7][1] = -az;
    k[7][5] = -bz;
    k[7][7] = az;
    k[7][11] = -bz;
    k[11][1] = bz;
    k[11][5] = dz;
    k[11][7] = -bz;
    k[11][11] = cz;

    // Bending in the local x-z plane: translation w and rotation about y. The
    // sign of the coupling term turns over between the two planes, which is the
    // single place a three dimensional element is easy to get wrong.
    final ay = 12 * m.eModulusKNm2 * m.inertiaY / (l * l * l);
    final by = 6 * m.eModulusKNm2 * m.inertiaY / (l * l);
    final cy = 4 * m.eModulusKNm2 * m.inertiaY / l;
    final dy = 2 * m.eModulusKNm2 * m.inertiaY / l;
    k[2][2] = ay;
    k[2][4] = -by;
    k[2][8] = -ay;
    k[2][10] = -by;
    k[4][2] = -by;
    k[4][4] = cy;
    k[4][8] = by;
    k[4][10] = dy;
    k[8][2] = -ay;
    k[8][4] = by;
    k[8][8] = ay;
    k[8][10] = by;
    k[10][2] = -by;
    k[10][4] = dy;
    k[10][8] = by;
    k[10][10] = cy;
    return k;
  }

  Frame3Result solve() {
    var ndof = 0;
    for (final n in nodes) {
      final fixed = [n.fixX, n.fixY, n.fixZ, n.fixRx, n.fixRy, n.fixRz];
      for (var d = 0; d < 6; d++) {
        n.dofs[d] = fixed[d] ? -1 : ndof++;
      }
    }
    final k = List.generate(ndof, (_) => List<double>.filled(ndof, 0));
    final f = List<double>.filled(ndof, 0);

    for (final load in loads) {
      final n = nodes[load.node];
      final v = [load.fx, load.fy, load.fz, load.mx, load.my, load.mz];
      for (var d = 0; d < 6; d++) {
        if (n.dofs[d] >= 0) f[n.dofs[d]] += v[d];
      }
    }

    // Every member's stiffness in global axes, kept for the force recovery:
    // T' k T, with T the block diagonal of the member's own axes.
    final locals = <List<List<double>>>[];
    final transforms = <List<List<double>>>[];
    final globals = <List<List<double>>>[];
    final fixedEnds = <List<double>>[];
    for (var mi = 0; mi < members.length; mi++) {
      final m = members[mi];
      final l = _lengths[mi];
      final kl = _local(m, l);
      final axes = _axes(m, l);
      final t = List.generate(12, (_) => List<double>.filled(12, 0));
      for (var block = 0; block < 4; block++) {
        for (var a = 0; a < 3; a++) {
          for (var b = 0; b < 3; b++) {
            t[block * 3 + a][block * 3 + b] = axes[a][b];
          }
        }
      }
      final kg = List.generate(12, (_) => List<double>.filled(12, 0));
      for (var a = 0; a < 12; a++) {
        for (var b = 0; b < 12; b++) {
          var sum = 0.0;
          for (var p = 0; p < 12; p++) {
            if (t[p][a] == 0) continue;
            for (var q = 0; q < 12; q++) {
              if (t[q][b] == 0 || kl[p][q] == 0) continue;
              sum += t[p][a] * kl[p][q] * t[q][b];
            }
          }
          kg[a][b] = sum;
        }
      }
      locals.add(kl);
      transforms.add(t);
      globals.add(kg);

      // The fixed-end forces, in the member's own axes, are what the load puts
      // into the member with its ends held. Carried to global axes they are
      // subtracted from the load vector, which is the standard equivalent nodal
      // load of a span load.
      final qf = _fixedEnd(m, l, axes);
      final qfg = List<double>.filled(12, 0);
      for (var a = 0; a < 12; a++) {
        var sum = 0.0;
        for (var b = 0; b < 12; b++) {
          sum += t[b][a] * qf[b];
        }
        qfg[a] = sum;
      }
      fixedEnds.add(qf);

      final map = [
        ...nodes[m.i].dofs,
        ...nodes[m.j].dofs,
      ];
      for (var a = 0; a < 12; a++) {
        final ra = map[a];
        if (ra < 0) continue;
        f[ra] -= qfg[a];
        for (var b = 0; b < 12; b++) {
          final cb = map[b];
          if (cb >= 0) k[ra][cb] += kg[a][b];
        }
      }
    }

    final u = gaussSolve(k, f);

    final displacement = <List<double>>[];
    for (final n in nodes) {
      displacement.add([
        for (var d = 0; d < 6; d++) n.dofs[d] >= 0 ? u[n.dofs[d]] : 0.0,
      ]);
    }

    final forces = <Frame3MemberForces>[];
    final globalEndForces = <List<double>>[];
    for (var mi = 0; mi < members.length; mi++) {
      final m = members[mi];
      final t = transforms[mi];
      final du = [...displacement[m.i], ...displacement[m.j]];
      // Into the member's own axes.
      final local = List<double>.filled(12, 0);
      for (var a = 0; a < 12; a++) {
        var sum = 0.0;
        for (var b = 0; b < 12; b++) {
          sum += t[a][b] * du[b];
        }
        local[a] = sum;
      }
      final q = List<double>.filled(12, 0);
      for (var a = 0; a < 12; a++) {
        var sum = fixedEnds[mi][a];
        for (var b = 0; b < 12; b++) {
          sum += locals[mi][a][b] * local[b];
        }
        q[a] = sum;
      }
      // Back to global axes, for the reactions.
      final qg = List<double>.filled(12, 0);
      for (var a = 0; a < 12; a++) {
        var sum = 0.0;
        for (var b = 0; b < 12; b++) {
          sum += t[b][a] * q[b];
        }
        qg[a] = sum;
      }
      globalEndForces.add(qg);
      forces.add(
        Frame3MemberForces(
          axialI: q[0],
          shearYI: q[1],
          shearZI: q[2],
          torqueI: q[3],
          momentYI: q[4],
          momentZI: q[5],
          axialJ: q[6],
          shearYJ: q[7],
          shearZJ: q[8],
          torqueJ: q[9],
          momentYJ: q[10],
          momentZJ: q[11],
        ),
      );
    }

    final reactions = <int, List<double>>{};
    for (var ni = 0; ni < nodes.length; ni++) {
      final n = nodes[ni];
      final r = List<double>.filled(6, 0);
      var supported = false;
      for (var d = 0; d < 6; d++) {
        if (n.dofs[d] < 0) supported = true;
      }
      if (!supported) continue;
      for (var mi = 0; mi < members.length; mi++) {
        final m = members[mi];
        if (m.i != ni && m.j != ni) continue;
        final atI = m.i == ni;
        final e = globalEndForces[mi];
        for (var d = 0; d < 6; d++) {
          r[d] -= atI ? e[d] : e[d + 6];
        }
      }
      for (final load in loads) {
        if (load.node != ni) continue;
        final v = [load.fx, load.fy, load.fz, load.mx, load.my, load.mz];
        for (var d = 0; d < 6; d++) {
          r[d] -= v[d];
        }
      }
      reactions[ni] = r;
    }

    return Frame3Result(
      displacements: displacement,
      memberForces: forces,
      reactions: reactions,
      lengths: _lengths,
    );
  }
}
