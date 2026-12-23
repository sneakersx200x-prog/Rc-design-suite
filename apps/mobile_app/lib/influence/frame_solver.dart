/// Direct stiffness for the plane frame in frame_model.dart.
///
/// Conventions, fixed here and used by the screen:
///  * global x to the right, y up, rotations counter-clockwise;
///  * N tension positive, Q and M with the beam convention (sagging positive);
///  * member loads are given along the member's local +y (left of i→j).
library;

import 'dart:math' as math;

import 'frame_model.dart';

/// A station of a member diagram.
class FrameStation {
  const FrameStation(this.x, this.n, this.q, this.m);
  final double x;
  final double n;
  final double q;
  final double m;
}

/// The solved frame.
class FrameSolution {
  FrameSolution({
    required this.model,
    required this.displacements,
    required this.reactions,
    required this.memberEndForces,
    required this.stable,
    this.error,
  });

  final FrameModel model;

  /// 3 per node: u, v, rotation.
  final List<double> displacements;

  /// node index -> (Rx, Ry, M) at a restrained node.
  final Map<int, (double, double, double)> reactions;

  /// per member: local end forces [Ni, Vi, Mi, Nj, Vj, Mj].
  final List<List<double>> memberEndForces;

  final bool stable;
  final String? error;

  bool get ok => stable && error == null;

  /// Largest imbalance of the whole frame, kN.
  double get globalResidual {
    var sx = 0.0, sy = 0.0;
    model.nodalLoads.forEach((_, f) {
      sx += f.$1;
      sy += f.$2;
    });
    for (final m in model.members) {
      for (final l in m.loads) {
        if (l.isPoint) {
          final ang = model.memberAngle(m);
          sx += -math.sin(ang) * l.p;
          sy += math.cos(ang) * l.p;
        } else {
          final len = model.memberLength(m);
          final total = (l.q1 + l.q2v) / 2 * len;
          final ang = model.memberAngle(m);
          sx += -math.sin(ang) * total;
          sy += math.cos(ang) * total;
        }
      }
    }
    for (final r in reactions.values) {
      sx += r.$1;
      sy += r.$2;
    }
    return math.sqrt(sx * sx + sy * sy);
  }

  /// N, Q and M at distance x along member [index].
  FrameStation at(int index, double x) {
    final m = model.members[index];
    final len = model.memberLength(m);
    final f = memberEndForces[index];
    final clamped = x.clamp(0.0, len);
    var n = -f[0];
    var q = f[1];
    // the end moment the node applies is opposite to the sagging internal one
    var mo = -f[2] + f[1] * clamped;
    for (final l in m.loads) {
      if (l.isPoint) {
        if (clamped > l.a) {
          // a downward point load lowers the shear (p is negative along +y)
          q += l.p;
          mo += l.p * (clamped - l.a);
        }
      } else {
        final u = math.min(clamped, len);
        if (u > 0) {
          final k = (l.q2v - l.q1) / len;
          final w = l.q1 * u + k * u * u / 2;
          final mw = l.q1 * u * u / 2 + k * u * u * u / 3;
          q += w;
          mo += w * clamped - mw;
        }
      }
    }
    return FrameStation(clamped, n, q, mo);
  }

  /// The whole member sampled, with the extremes the screen labels.
  List<FrameStation> memberDiagram(int index, {int stations = 60}) {
    final m = model.members[index];
    final len = model.memberLength(m);
    final xs = <double>{for (var i = 0; i <= stations; i++) len * i / stations};
    for (final l in m.loads) {
      if (l.isPoint) {
        xs.add((l.a - 1e-6).clamp(0.0, len));
        xs.add((l.a + 1e-6).clamp(0.0, len));
      }
    }
    final sorted = xs.toList()..sort();
    return [for (final x in sorted) at(index, x)];
  }
}

FrameSolution solveFrame(FrameModel model) {
  final problem = model.problem;
  if (problem != null) {
    return FrameSolution(
      model: model,
      displacements: const [],
      reactions: const {},
      memberEndForces: const [],
      stable: false,
      error: problem,
    );
  }

  final n = model.nodes.length;
  final dof = 3 * n;
  final k = List<List<double>>.generate(
    dof,
    (_) => List<double>.filled(dof, 0),
  );
  final f = List<double>.filled(dof, 0);
  final fixedEnd = <List<double>>[];

  for (final m in model.members) {
    final l = model.memberLength(m);
    final c = (model.nodes[m.j].x - model.nodes[m.i].x) / l;
    final s = (model.nodes[m.j].y - model.nodes[m.i].y) / l;
    final ea = m.ea, ei = m.ei;
    final kl = <List<double>>[
      [ea / l, 0, 0, -ea / l, 0, 0],
      [
        0,
        12 * ei / (l * l * l),
        6 * ei / (l * l),
        0,
        -12 * ei / (l * l * l),
        6 * ei / (l * l),
      ],
      [0, 6 * ei / (l * l), 4 * ei / l, 0, -6 * ei / (l * l), 2 * ei / l],
      [-ea / l, 0, 0, ea / l, 0, 0],
      [
        0,
        -12 * ei / (l * l * l),
        -6 * ei / (l * l),
        0,
        12 * ei / (l * l * l),
        -6 * ei / (l * l),
      ],
      [0, 6 * ei / (l * l), 2 * ei / l, 0, -6 * ei / (l * l), 4 * ei / l],
    ];
    final t = <List<double>>[
      [c, s, 0, 0, 0, 0],
      [-s, c, 0, 0, 0, 0],
      [0, 0, 1, 0, 0, 0],
      [0, 0, 0, c, s, 0],
      [0, 0, 0, -s, c, 0],
      [0, 0, 0, 0, 0, 1],
    ];
    // kg = T^T kl T
    final kt = _mul(kl, t);
    final kg = _mul(_transpose(t), kt);
    final map = [
      3 * m.i,
      3 * m.i + 1,
      3 * m.i + 2,
      3 * m.j,
      3 * m.j + 1,
      3 * m.j + 2,
    ];
    for (var r = 0; r < 6; r++) {
      for (var col = 0; col < 6; col++) {
        k[map[r]][map[col]] += kg[r][col];
      }
    }
    // fixed-end forces in local axes, then rotated into global
    final fe = _fixedEnd(m.loads, l, ea);
    final feGlobal = _mulVec(_transpose(t), fe);
    for (var r = 0; r < 6; r++) {
      // the consistent nodal load acts in the same direction as the load itself
      f[map[r]] += feGlobal[r];
    }
    fixedEnd.add(fe);
  }

  model.nodalLoads.forEach((node, load) {
    f[3 * node] += load.$1;
    f[3 * node + 1] += load.$2;
    f[3 * node + 2] += load.$3;
  });

  final restrained = <int>{};
  model.supports.forEach((node, kind) {
    restrained.add(3 * node);
    restrained.add(3 * node + 1);
    if (kind == FrameSupport.fixed) restrained.add(3 * node + 2);
  });

  final free = <int>[
    for (var d = 0; d < dof; d++)
      if (!restrained.contains(d)) d,
  ];
  final kr = List<List<double>>.generate(
    free.length,
    (r) => List<double>.filled(free.length, 0),
  );
  final fr = List<double>.filled(free.length, 0);
  for (var r = 0; r < free.length; r++) {
    fr[r] = f[free[r]];
    for (var c = 0; c < free.length; c++) {
      kr[r][c] = k[free[r]][free[c]];
    }
  }
  final solved = _solve(kr, fr);
  if (solved == null) {
    return FrameSolution(
      model: model,
      displacements: const [],
      reactions: const {},
      memberEndForces: const [],
      stable: false,
      error: 'الشكل مش مستقر: فيه حركة مش متقيدة. راجع الركائز (مثلاً عقدة بتلف أو بتتحرك أفقياً من غير ركيزة).',
    );
  }
  final d = List<double>.filled(dof, 0);
  for (var r = 0; r < free.length; r++) {
    d[free[r]] = solved[r];
  }

  // reactions at restrained dofs
  final reactions = <int, (double, double, double)>{};
  for (var node = 0; node < n; node++) {
    var rx = 0.0, ry = 0.0, rm = 0.0;
    for (var col = 0; col < dof; col++) {
      rx += k[3 * node][col] * d[col];
      ry += k[3 * node + 1][col] * d[col];
      rm += k[3 * node + 2][col] * d[col];
    }
    if (restrained.contains(3 * node)) {
      reactions[node] = (
        rx - f[3 * node],
        ry - f[3 * node + 1],
        rm - f[3 * node + 2],
      );
    }
  }

  // member end forces in local axes
  final ends = <List<double>>[];
  for (var mi = 0; mi < model.members.length; mi++) {
    final m = model.members[mi];
    final l = model.memberLength(m);
    final c = (model.nodes[m.j].x - model.nodes[m.i].x) / l;
    final s = (model.nodes[m.j].y - model.nodes[m.i].y) / l;
    final ea = m.ea, ei = m.ei;
    final kl = <List<double>>[
      [ea / l, 0, 0, -ea / l, 0, 0],
      [
        0,
        12 * ei / (l * l * l),
        6 * ei / (l * l),
        0,
        -12 * ei / (l * l * l),
        6 * ei / (l * l),
      ],
      [0, 6 * ei / (l * l), 4 * ei / l, 0, -6 * ei / (l * l), 2 * ei / l],
      [-ea / l, 0, 0, ea / l, 0, 0],
      [
        0,
        -12 * ei / (l * l * l),
        -6 * ei / (l * l),
        0,
        12 * ei / (l * l * l),
        -6 * ei / (l * l),
      ],
      [0, 6 * ei / (l * l), 2 * ei / l, 0, -6 * ei / (l * l), 4 * ei / l],
    ];
    final t = <List<double>>[
      [c, s, 0, 0, 0, 0],
      [-s, c, 0, 0, 0, 0],
      [0, 0, 1, 0, 0, 0],
      [0, 0, 0, c, s, 0],
      [0, 0, 0, -s, c, 0],
      [0, 0, 0, 0, 0, 1],
    ];
    final dg = [
      d[3 * m.i],
      d[3 * m.i + 1],
      d[3 * m.i + 2],
      d[3 * m.j],
      d[3 * m.j + 1],
      d[3 * m.j + 2],
    ];
    final dl = _mulVec(t, dg);
    final fl = _mulVec(kl, dl);
    for (var r = 0; r < 6; r++) {
      fl[r] -= fixedEnd[mi][r];
    }
    ends.add(fl);
  }

  return FrameSolution(
    model: model,
    displacements: d,
    reactions: reactions,
    memberEndForces: ends,
    stable: true,
  );
}

/// Fixed-end forces of the member loads, in local axes, with the same sign
/// convention as the element (forces the nodes apply to the member).
List<double> _fixedEnd(List<MemberLoad> loads, double l, double ea) {
  final fe = List<double>.filled(6, 0);
  const gp = [-0.7745966692414834, 0.0, 0.7745966692414834];
  const gw = [0.5555555555555556, 0.8888888888888888, 0.5555555555555556];
  for (final load in loads) {
    if (load.isPoint) {
      final xi = (load.a / l).clamp(0.0, 1.0);
      final n1 = 1 - 3 * xi * xi + 2 * xi * xi * xi;
      final n2 = l * (xi - 2 * xi * xi + xi * xi * xi);
      final n3 = 3 * xi * xi - 2 * xi * xi * xi;
      final n4 = l * (-xi * xi + xi * xi * xi);
      fe[1] += n1 * load.p;
      fe[2] += n2 * load.p;
      fe[4] += n3 * load.p;
      fe[5] += n4 * load.p;
    } else {
      for (var i = 0; i < 3; i++) {
        final xi = (gp[i] + 1) / 2;
        final jac = l / 2;
        final q = load.q1 + (load.q2v - load.q1) * xi;
        final n1 = 1 - 3 * xi * xi + 2 * xi * xi * xi;
        final n2 = l * (xi - 2 * xi * xi + xi * xi * xi);
        final n3 = 3 * xi * xi - 2 * xi * xi * xi;
        final n4 = l * (-xi * xi + xi * xi * xi);
        final w = gw[i] * jac * q;
        fe[1] += w * n1;
        fe[2] += w * n2;
        fe[4] += w * n3;
        fe[5] += w * n4;
      }
    }
  }
  return fe;
}

List<List<double>> _mul(List<List<double>> a, List<List<double>> b) {
  final n = a.length, m = b[0].length, p = b.length;
  final out = List<List<double>>.generate(n, (_) => List<double>.filled(m, 0));
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < m; j++) {
      var sum = 0.0;
      for (var k = 0; k < p; k++) {
        sum += a[i][k] * b[k][j];
      }
      out[i][j] = sum;
    }
  }
  return out;
}

List<List<double>> _transpose(List<List<double>> a) {
  final out = List<List<double>>.generate(
    a[0].length,
    (_) => List<double>.filled(a.length, 0),
  );
  for (var i = 0; i < a.length; i++) {
    for (var j = 0; j < a[0].length; j++) {
      out[j][i] = a[i][j];
    }
  }
  return out;
}

List<double> _mulVec(List<List<double>> a, List<double> v) {
  final out = List<double>.filled(a.length, 0);
  for (var i = 0; i < a.length; i++) {
    var sum = 0.0;
    for (var j = 0; j < v.length; j++) {
      sum += a[i][j] * v[j];
    }
    out[i] = sum;
  }
  return out;
}

List<double>? _solve(List<List<double>> a, List<double> b) {
  final n = b.length;
  if (n == 0) return <double>[];
  final m = [
    for (var i = 0; i < n; i++) [...a[i], b[i]],
  ];
  var scale = 0.0;
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < n; j++) {
      if (m[i][j].abs() > scale) scale = m[i][j].abs();
    }
  }
  if (scale == 0) return null;
  for (var c = 0; c < n; c++) {
    var piv = c;
    for (var r = c + 1; r < n; r++) {
      if (m[r][c].abs() > m[piv][c].abs()) piv = r;
    }
    if (m[piv][c].abs() < 1e-12 * scale) return null;
    final tmp = m[c];
    m[c] = m[piv];
    m[piv] = tmp;
    for (var r = c + 1; r < n; r++) {
      final factor = m[r][c] / m[c][c];
      if (factor == 0) continue;
      for (var j = c; j <= n; j++) {
        m[r][j] -= factor * m[c][j];
      }
    }
  }
  final x = List<double>.filled(n, 0);
  for (var r = n - 1; r >= 0; r--) {
    var sum = m[r][n];
    for (var j = r + 1; j < n; j++) {
      sum -= m[r][j] * x[j];
    }
    x[r] = sum / m[r][r];
  }
  return x;
}

/// An influence line inside a frame: a unit load travelling along member
/// [pathMember], and the N, Q or M it produces at [targetX] of
/// [targetMember]. Every station is a full frame solve, so the line is exact
/// for the structure, not interpolated from a beam formula.
class FrameInfluence {
  FrameInfluence(this.label, this.positions, this.n, this.q, this.m);
  final String label;
  final List<double> positions;
  final List<double> n, q, m;

  double get maxM => m.isEmpty ? 0 : m.reduce(math.max);
  double get minM => m.isEmpty ? 0 : m.reduce(math.min);
  double get maxQ => q.isEmpty ? 0 : q.reduce(math.max);
  double get minQ => q.isEmpty ? 0 : q.reduce(math.min);
}

FrameInfluence frameInfluence(
  FrameModel base, {
  required int pathMember,
  required int targetMember,
  required double targetX,
  int steps = 24,
}) {
  final path = base.members[pathMember];
  final length = base.memberLength(path);
  final positions = <double>[];
  final ns = <double>[];
  final qs = <double>[];
  final ms = <double>[];

  for (var i = 0; i <= steps; i++) {
    final a = length * i / steps;
    final members = <FrameMember>[
      for (var k = 0; k < base.members.length; k++)
        FrameMember(
          base.members[k].i,
          base.members[k].j,
          label: base.members[k].label,
          ea: base.members[k].ea,
          ei: base.members[k].ei,
          loads: k == pathMember ? [MemberLoad.point(a, -1)] : const [],
        ),
    ];
    final s = solveFrame(
      FrameModel(nodes: base.nodes, members: members, supports: base.supports),
    );
    if (!s.ok) continue;
    final st = s.at(targetMember, targetX);
    positions.add(a);
    ns.add(st.n);
    qs.add(st.q);
    ms.add(st.m);
  }
  return FrameInfluence(
    '${base.members[targetMember].label} @ ${targetX.toStringAsFixed(2)}',
    positions,
    ns,
    qs,
    ms,
  );
}
