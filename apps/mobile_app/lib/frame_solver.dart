import 'dart:math' as math;

// A 2D frame solver: direct stiffness, small displacements, pure Dart.
//
// This exists because the app has no way to distribute a joint moment between
// the members that meet there, so every column was designed for the full beam
// hogging. That is conservative but it is not the structure: a beam framing
// into a column shares its end moment with the column, and the column carries
// part of it.
//
// What is here is the standard method and nothing invented: two-node beam
// elements with axial and flexural stiffness, fixed-end forces for a uniform
// load, an assembled stiffness matrix, and a banded-free Gauss solve. The tests
// hold it against the closed-form answers for a fixed-ended beam and against
// the app's own three-moment continuous-beam solution, which is an independent
// method and the only honest cross-check available without his frame.

class FrameNode {
  FrameNode({
    required this.x,
    required this.y,
    this.fixX = false,
    this.fixY = false,
    this.fixR = false,
  });
  final double x, y;
  final bool fixX, fixY, fixR;
  int dofX = -1, dofY = -1, dofR = -1;
}

class FrameMember {
  FrameMember({
    required this.i,
    required this.j,
    required this.eModulusKNm2,
    required this.areaM2,
    required this.inertiaM4,
    this.wKNm = 0,
    this.releaseI = false,
    this.releaseJ = false,
  });

  final int i, j;
  final double eModulusKNm2, areaM2, inertiaM4;

  /// Uniform load, kN/m, acting downward in global Y.
  final double wKNm;

  /// A hinged connection at an end: the member carries no moment there, so its
  /// rotational stiffness is condensed out at that end. The node still rotates,
  /// which is what a beam sitting on a column does; the member's own end
  /// rotation is then not the node's, and the force recovery below allows for
  /// it. A rigid connection is the default, which is what a monolithic frame is.
  final bool releaseI;
  final bool releaseJ;

  double get lengthM {
    return 0; // replaced by the solver, which owns the geometry
  }
}

class FrameResult {
  FrameResult({
    required this.displacements,
    required this.memberEndForces,
    required this.reactions,
  });
  final List<double> displacements;

  /// Per member, in GLOBAL axes: Fx at i, Fy at i, M at i, Fx at j, Fy at j,
  /// M at j. Moments are kN.m, sagging positive at midspan.
  ///
  /// Global, not the member's own axes. On a vertical column that means the
  /// axial force sits in the Fy slots (1 and 4) and the horizontal shear in the
  /// Fx slots (0 and 3); on a horizontal beam the axial sits in Fx. This
  /// comment used to say "axial at i, shear at i", which reads as the member's
  /// own axes and is what made a joint shear read the whole gravity load off a
  /// column: index 1 is the vertical force whatever the member's direction, so
  /// the shear of a vertical member is index 0, not index 1.
  final List<List<double>> memberEndForces;
  final Map<int, List<double>> reactions;

  double momentAt(int member, {required bool atJ}) =>
      memberEndForces[member][atJ ? 5 : 2];
}

/// A load applied at a node, in the global axes: kN in X and Y, kN.m about Z.
///
/// A uniform load is a member's own [FrameMember.wKNm]; this is the other kind,
/// the one a cantilever's tip or a beam's end reaction needs, and without it a
/// member with no span load could not be loaded at all.
///
/// The vertical sign is the one the member load already uses: a positive [fy]
/// pushes the way a positive [FrameMember.wKNm] loads a member, which is
/// downward. The test that holds the two together is in
/// frame_hand_calculation_test.dart, so a later change to either cannot split
/// them silently.
class FrameLoad {
  const FrameLoad(this.node, {this.fx = 0, this.fy = 0, this.mz = 0});

  final int node;
  final double fx, fy, mz;
}

class Frame {
  Frame({required this.nodes, required this.members, this.loads = const []});

  final List<FrameNode> nodes;
  final List<FrameMember> members;

  /// Nodal loads, in the global axes, on the same vertical sign as a member's
  /// own uniform load.
  final List<FrameLoad> loads;

  late final List<double> _lengths = [
    for (final m in members)
      math.sqrt(
        math.pow(nodes[m.j].x - nodes[m.i].x, 2) +
            math.pow(nodes[m.j].y - nodes[m.i].y, 2),
      ),
  ];

  double memberLength(int m) => _lengths[m];

  /// The stiffness matrix of one member in global coordinates.
  List<List<double>> _k(FrameMember m, double l) {
    final n = nodes[m.i], p = nodes[m.j];
    final c = (p.x - n.x) / l, s = (p.y - n.y) / l;
    final ea = m.eModulusKNm2 * m.areaM2 / l;
    final ei = m.eModulusKNm2 * m.inertiaM4;
    final a = ea,
        b = 12 * ei / (l * l * l),
        cc = 6 * ei / (l * l),
        d = 4 * ei / l,
        e = 2 * ei / l;
    final t = <List<double>>[
      [a, 0, 0, -a, 0, 0],
      [0, b, cc, 0, -b, cc],
      [0, cc, d, 0, -cc, e],
      [-a, 0, 0, a, 0, 0],
      [0, -b, -cc, 0, b, -cc],
      [0, cc, e, 0, -cc, d],
    ];
    final r = <List<double>>[
      [c, s, 0, 0, 0, 0],
      [-s, c, 0, 0, 0, 0],
      [0, 0, 1, 0, 0, 0],
      [0, 0, 0, c, s, 0],
      [0, 0, 0, -s, c, 0],
      [0, 0, 0, 0, 0, 1],
    ];
    return _mul(_mul(_transpose(r), t), r);
  }

  /// Fixed-end forces for a uniform downward load, in global coordinates.
  List<double> _fixedEnd(FrameMember m, double l) {
    final w = m.wKNm;
    if (w == 0) return List<double>.filled(6, 0);
    final n = nodes[m.i], p = nodes[m.j];
    final c = (p.x - n.x) / l, s = (p.y - n.y) / l;
    // Local: axial 0, shear wL/2, moment wL^2/12 at each end.
    final v = w * l / 2, mo = w * l * l / 12;
    final fx = 0.0, fy = v;
    return [
      -(fx * c - fy * s),
      -(fx * s + fy * c),
      -mo,
      -(fx * c - fy * s),
      -(fx * s + fy * c),
      mo,
    ];
  }

  /// The member stiffness and fixed-end forces with any released rotation
  /// condensed out. The released degree of freedom keeps a unit diagonal so the
  /// global system stays solvable; its force is zero by construction.
  (List<List<double>>, List<double>) _condensed(FrameMember m, double l) {
    var km = _k(m, l);
    var fe = _fixedEnd(m, l);
    for (final released in [if (m.releaseI) 2, if (m.releaseJ) 5]) {
      final pivot = km[released][released];
      if (pivot.abs() < 1e-9) continue;
      final kc = List.generate(6, (_) => List<double>.filled(6, 0));
      final fc = List<double>.filled(6, 0);
      for (var a = 0; a < 6; a++) {
        for (var b = 0; b < 6; b++) {
          kc[a][b] = km[a][b] - km[a][released] * km[released][b] / pivot;
        }
        fc[a] = fe[a] - km[a][released] * fe[released] / pivot;
      }
      for (var a = 0; a < 6; a++) {
        kc[a][released] = 0;
        kc[released][a] = 0;
      }
      kc[released][released] = 1;
      fc[released] = 0;
      km = kc;
      fe = fc;
    }
    return (km, fe);
  }

  FrameResult solve() {
    var ndof = 0;
    for (final n in nodes) {
      if (!n.fixX) n.dofX = ndof++;
      if (!n.fixY) n.dofY = ndof++;
      if (!n.fixR) n.dofR = ndof++;
    }
    final k = List.generate(ndof, (_) => List<double>.filled(ndof, 0));
    final f = List<double>.filled(ndof, 0);

    // A nodal load is what is applied to the node, and the system solves for
    // the displacements that balance it, so it enters the right-hand side with
    // the sign it is given in. A load on a fixed degree of freedom is not lost:
    // it is not a displacement, and the reaction it produces is reported with
    // the reactions.
    for (final load in loads) {
      final n = nodes[load.node];
      if (n.dofX >= 0) f[n.dofX] += load.fx;
      if (n.dofY >= 0) f[n.dofY] += load.fy;
      if (n.dofR >= 0) f[n.dofR] += load.mz;
    }

    for (var mi = 0; mi < members.length; mi++) {
      final m = members[mi];
      final l = _lengths[mi];
      final (km, fe) = _condensed(m, l);
      final map = [
        nodes[m.i].dofX,
        nodes[m.i].dofY,
        nodes[m.i].dofR,
        nodes[m.j].dofX,
        nodes[m.j].dofY,
        nodes[m.j].dofR,
      ];
      for (var a = 0; a < 6; a++) {
        final ra = map[a];
        if (ra >= 0) f[ra] -= fe[a];
        for (var b = 0; b < 6; b++) {
          final ca = map[a], cb = map[b];
          if (ca >= 0 && cb >= 0) k[ca][cb] += km[a][b];
        }
      }
    }

    final u = gaussSolve(k, f);
    final endForces = <List<double>>[];
    for (var mi = 0; mi < members.length; mi++) {
      final m = members[mi];
      final l = _lengths[mi];
      final km = _k(m, l);
      final fe = _fixedEnd(m, l);
      final map = [
        nodes[m.i].dofX,
        nodes[m.i].dofY,
        nodes[m.i].dofR,
        nodes[m.j].dofX,
        nodes[m.j].dofY,
        nodes[m.j].dofR,
      ];
      final du = [for (final d in map) d >= 0 ? u[d] : 0.0];
      // A released end does not share the node's rotation: the member's own
      // end rotations are whatever make the moments there zero. With two
      // releases the two equations are coupled, so they are solved together
      // rather than one after the other.
      final released = [if (m.releaseI) 2, if (m.releaseJ) 5];
      if (released.length == 1) {
        final r = released.first;
        final pivot = km[r][r];
        if (pivot.abs() > 1e-9) {
          var s0 = fe[r];
          for (var b = 0; b < 6; b++) {
            if (b != r) s0 += km[r][b] * du[b];
          }
          du[r] = -s0 / pivot;
        }
      } else if (released.length == 2) {
        final a = released[0], b = released[1];
        final m11 = km[a][a], m12 = km[a][b], m21 = km[b][a], m22 = km[b][b];
        var rhs1 = fe[a], rhs2 = fe[b];
        for (var c = 0; c < 6; c++) {
          if (c == a || c == b) continue;
          rhs1 += km[a][c] * du[c];
          rhs2 += km[b][c] * du[c];
        }
        final det = m11 * m22 - m12 * m21;
        if (det.abs() > 1e-12) {
          du[a] = (-rhs1 * m22 + rhs2 * m12) / det;
          du[b] = (-rhs2 * m11 + rhs1 * m21) / det;
        }
      }
      final forces = List<double>.filled(6, 0);
      for (var a = 0; a < 6; a++) {
        var s = fe[a];
        for (var b = 0; b < 6; b++) {
          s += km[a][b] * du[b];
        }
        forces[a] = s;
      }
      endForces.add(forces);
    }

    final reactions = <int, List<double>>{};
    for (var ni = 0; ni < nodes.length; ni++) {
      final n = nodes[ni];
      if (!(n.fixX || n.fixY || n.fixR)) continue;
      final r = [0.0, 0.0, 0.0];
      for (var mi = 0; mi < members.length; mi++) {
        final m = members[mi];
        if (m.i != ni && m.j != ni) continue;
        final atI = m.i == ni;
        final e = endForces[mi];
        // The member end forces are what the member applies to the joint, so
        // the support reaction is the negative of their sum. Upward positive.
        r[0] -= atI ? e[0] : e[3];
        r[1] -= atI ? e[1] : e[4];
        r[2] -= atI ? e[2] : e[5];
      }
      reactions[ni] = r;
    }
    // A load applied straight to a support is carried by that support, so it is
    // part of the reaction. Without this a nodal load at a fixed node would
    // vanish from the equilibrium check.
    for (final load in loads) {
      final r = reactions[load.node];
      if (r == null) continue;
      r[0] -= load.fx;
      r[1] -= load.fy;
      r[2] -= load.mz;
    }
    return FrameResult(
      displacements: u,
      memberEndForces: endForces,
      reactions: reactions,
    );
  }
}

List<List<double>> _transpose(List<List<double>> a) =>
    List.generate(a.length, (i) => List.generate(a.length, (j) => a[j][i]));

List<List<double>> _mul(List<List<double>> a, List<List<double>> b) {
  final n = a.length;
  final out = List.generate(n, (_) => List<double>.filled(n, 0));
  for (var i = 0; i < n; i++) {
    for (var k = 0; k < n; k++) {
      final aik = a[i][k];
      if (aik == 0) continue;
      for (var j = 0; j < n; j++) {
        out[i][j] += aik * b[k][j];
      }
    }
  }
  return out;
}

/// Gaussian elimination with partial pivoting. A singular system throws rather
/// than returning a plausible vector: an unstable frame is a finding, not a
/// number.
///
/// Public because the three dimensional solver beside this one is the same
/// problem with more unknowns, and two copies of a solver can disagree.
List<double> gaussSolve(List<List<double>> a0, List<double> b0) {
  final n = b0.length;
  final a = [for (final row in a0) List<double>.from(row)];
  final b = List<double>.from(b0);
  for (var col = 0; col < n; col++) {
    var piv = col;
    for (var r = col + 1; r < n; r++) {
      if (a[r][col].abs() > a[piv][col].abs()) piv = r;
    }
    if (a[piv][col].abs() < 1e-12) {
      throw StateError(
        'the frame is unstable: zero pivot at degree of freedom $col',
      );
    }
    if (piv != col) {
      final tr = a[piv];
      a[piv] = a[col];
      a[col] = tr;
      final tb = b[piv];
      b[piv] = b[col];
      b[col] = tb;
    }
    for (var r = col + 1; r < n; r++) {
      final factor = a[r][col] / a[col][col];
      if (factor == 0) continue;
      for (var c = col; c < n; c++) {
        a[r][c] -= factor * a[col][c];
      }
      b[r] -= factor * b[col];
    }
  }
  final x = List<double>.filled(n, 0);
  for (var r = n - 1; r >= 0; r--) {
    var s = b[r];
    for (var c = r + 1; c < n; c++) {
      s -= a[r][c] * x[c];
    }
    x[r] = s / a[r][r];
  }
  return x;
}
