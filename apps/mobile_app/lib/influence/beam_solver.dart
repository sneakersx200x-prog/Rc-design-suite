/// Beam solver for the internal-force screen.
///
/// Method: a 2D Euler-Bernoulli beam by direct stiffness (exact consistent
/// loads, 3-point Gauss on the element load vector, which is exact for a
/// linear intensity on a cubic shape function). Reactions come from the
/// stiffness solution; Q(x) and M(x) are then read by statics from the left
/// free body, so a wrong sign in an element matrix cannot hide in a diagram.
///
/// Units: m, kN, kNm. EI is taken as 1: it cancels in every statically
/// determinate result, and a constant EI is the only case this module claims.
library;

import 'dart:math' as math;

import 'beam_model.dart';

/// One station of a drawn diagram.
class BeamStation {
  const BeamStation(this.x, this.q, this.m);
  final double x;
  final double q;
  final double m;
}

/// The solved beam: reactions, deflected shape, and the two diagrams.
class BeamSolution {
  BeamSolution({
    required this.model,
    required this.reactions,
    required this.reactionMoments,
    required this.deflections,
    required this.stable,
    this.error,
  });

  final BeamModel model;

  /// Vertical reaction at every support, upward positive, in the same order as
  /// [BeamModel.supportPositions].
  final List<double> reactions;

  /// Moment reaction at a fixed support, counter-clockwise positive.
  final List<double> reactionMoments;

  /// Vertical displacement at the solve nodes, upward positive (EI = 1, so the
  /// shape is right but the magnitude is not a deflection in mm).
  final List<double> deflections;

  final bool stable;
  final String? error;

  bool get ok => stable && error == null;

  /// Shear at x, kN. Positive when the left part pushes the section upward.
  double shearAt(double x) {
    var q = 0.0;
    final sx = model.supportPositions;
    for (var i = 0; i < sx.length; i++) {
      if (sx[i] < x - 1e-9) q += reactions[i];
    }
    for (final l in model.loads) {
      switch (l.kind) {
        case LoadKind.point:
          if (l.x1 < x - 1e-9) q -= l.p;
        case LoadKind.distributed:
          final u = math.min(x, l.x2);
          if (u > l.x1) q -= _intensityIntegral(l, l.x1, u);
        case LoadKind.moment:
          break;
      }
    }
    return q;
  }

  /// Bending moment at x, kNm. Sagging positive.
  double momentAt(double x) {
    var m = 0.0;
    final sx = model.supportPositions;
    for (var i = 0; i < sx.length; i++) {
      if (sx[i] < x - 1e-9) {
        m += reactions[i] * (x - sx[i]);
        // a fixed end also feeds its couple into the free body; it is stored
        // counter-clockwise positive, and a counter-clockwise couple at the
        // left end reduces the sagging moment
        m -= reactionMoments[i];
      }
    }
    for (final l in model.loads) {
      switch (l.kind) {
        case LoadKind.point:
          if (l.x1 < x - 1e-9) m -= l.p * (x - l.x1);
        case LoadKind.distributed:
          final u = math.min(x, l.x2);
          if (u > l.x1) m -= _momentIntegral(l, l.x1, u, x);
        case LoadKind.moment:
          if (l.x1 < x - 1e-9) m -= l.m;
      }
    }
    return m;
  }

  /// Supports whose reaction came out downward (tension). A pin or a roller
  /// cannot hold the beam down, so the beam lifts off there; a fixed end can,
  /// and is reported but not refused.
  List<int> get upliftSupports {
    final kinds = model.supports.whereType<SupportKind>().toList();
    final out = <int>[];
    for (var i = 0; i < reactions.length && i < kinds.length; i++) {
      if (reactions[i] < -1e-6 && kinds[i] != SupportKind.fixed) out.add(i);
    }
    return out;
  }

  /// Supports that carry tension but are fixed, so the tension is legitimate.
  List<int> get tensionAtFixed {
    final kinds = model.supports.whereType<SupportKind>().toList();
    final out = <int>[];
    for (var i = 0; i < reactions.length && i < kinds.length; i++) {
      if (reactions[i] < -1e-6 && kinds[i] == SupportKind.fixed) out.add(i);
    }
    return out;
  }

  /// Normal force at x. A beam with only vertical loads has none, so this is
  /// zero by construction and is reported as such instead of being invented.
  double axialAt(double x) => 0;

  /// A diagram sampled on a grid fine enough to draw, with the load edges and
  /// the supports always on a station.
  BeamDiagram diagram({int perSpan = 60}) {
    final xs = <double>{0.0, model.length};
    final ends = model.spanEnds;
    for (final e in ends) {
      xs.add(e);
    }
    for (final l in model.loads) {
      xs.add(l.x1.clamp(0.0, model.length));
      xs.add(l.x2.clamp(0.0, model.length));
    }
    for (var i = 0; i < ends.length - 1; i++) {
      for (var k = 0; k <= perSpan; k++) {
        xs.add(ends[i] + (ends[i + 1] - ends[i]) * k / perSpan);
      }
    }
    // A concentrated load makes Q jump: sample both sides of it.
    for (final l in model.loads) {
      if (l.kind == LoadKind.point) {
        xs.add(l.x1 - 1e-6);
        xs.add(l.x1 + 1e-6);
      }
      if (l.kind == LoadKind.moment) {
        xs.add(l.x1 - 1e-6);
        xs.add(l.x1 + 1e-6);
      }
    }
    final sorted =
        xs.where((x) => x >= -1e-9 && x <= model.length + 1e-9).toList()
          ..sort();
    return BeamDiagram(<BeamStation>[
      // read just inside the beam at the two ends: a reaction sitting exactly
      // on the end belongs to the section at x = 0+, not to the outside face
      for (final x in sorted)
        BeamStation(
          x,
          shearAt(
            x <= 0 ? 1e-6 : (x >= model.length ? model.length - 1e-6 : x),
          ),
          momentAt(
            x <= 0 ? 1e-6 : (x >= model.length ? model.length - 1e-6 : x),
          ),
        ),
    ], moment: momentAt);
  }
}

/// A drawn diagram: the stations plus the extreme values the screen labels.
class BeamDiagram {
  BeamDiagram(this.stations, {double Function(double)? moment})
    : _moment = moment;

  final List<BeamStation> stations;

  /// The continuous moment function, when one is known: the peak between two
  /// stations is then found by a search instead of being read off the drawing
  /// grid, so the number on the diagram is the real maximum.
  final double Function(double)? _moment;

  double get maxM {
    if (stations.isEmpty) return 0;
    final best = stations.reduce((a, b) => a.m >= b.m ? a : b);
    return _refineAround(best.x, best.m, true);
  }

  double get minM {
    if (stations.isEmpty) return 0;
    final best = stations.reduce((a, b) => a.m <= b.m ? a : b);
    return _refineAround(best.x, best.m, false);
  }

  double _refineAround(double x, double value, bool maximize) {
    final f = _moment;
    if (f == null) return value;
    // bracket: the neighbouring stations
    var i = stations.indexWhere((s) => s.x >= x);
    if (i < 0) i = stations.length - 1;
    final a = i > 0 ? stations[i - 1].x : stations[i].x;
    final b = i < stations.length - 1 ? stations[i + 1].x : stations[i].x;
    if ((b - a).abs() < 1e-9) return value;
    var lo = a, hi = b;
    for (var k = 0; k < 80; k++) {
      final m1 = lo + (hi - lo) / 3;
      final m2 = hi - (hi - lo) / 3;
      final f1 = f(m1), f2 = f(m2);
      if (maximize ? f1 < f2 : f1 > f2) {
        lo = m1;
      } else {
        hi = m2;
      }
    }
    final mid = (lo + hi) / 2;
    final refined = f(mid);
    return maximize ? math.max(refined, value) : math.min(refined, value);
  }

  double get maxQ =>
      stations.isEmpty ? 0 : stations.map((s) => s.q).reduce(math.max);
  double get minQ =>
      stations.isEmpty ? 0 : stations.map((s) => s.q).reduce(math.min);

  double get xAtMaxM {
    var best = double.negativeInfinity, bx = 0.0;
    for (final s in stations) {
      if (s.m > best) {
        best = s.m;
        bx = s.x;
      }
    }
    final f = _moment;
    if (f == null) return bx;
    var i = stations.indexWhere((s) => s.x >= bx);
    if (i < 0) i = stations.length - 1;
    final a = i > 0 ? stations[i - 1].x : stations[i].x;
    final b = i < stations.length - 1 ? stations[i + 1].x : stations[i].x;
    var lo = a, hi = b;
    for (var k = 0; k < 80; k++) {
      final m1 = lo + (hi - lo) / 3;
      final m2 = hi - (hi - lo) / 3;
      if (f(m1) < f(m2)) {
        lo = m1;
      } else {
        hi = m2;
      }
    }
    return (lo + hi) / 2;
  }

  double get xAtMinM {
    var best = double.infinity, bx = 0.0;
    for (final s in stations) {
      if (s.m < best) {
        best = s.m;
        bx = s.x;
      }
    }
    final f = _moment;
    if (f == null) return bx;
    var i = stations.indexWhere((s) => s.x >= bx);
    if (i < 0) i = stations.length - 1;
    final a = i > 0 ? stations[i - 1].x : stations[i].x;
    final b = i < stations.length - 1 ? stations[i + 1].x : stations[i].x;
    var lo = a, hi = b;
    for (var k = 0; k < 80; k++) {
      final m1 = lo + (hi - lo) / 3;
      final m2 = hi - (hi - lo) / 3;
      if (f(m1) > f(m2)) {
        lo = m1;
      } else {
        hi = m2;
      }
    }
    return (lo + hi) / 2;
  }

  double get maxAbsQ {
    var best = 0.0;
    for (final s in stations) {
      if (s.q.abs() > best) best = s.q.abs();
    }
    return best;
  }

  double get xAtMaxAbsQ {
    var best = 0.0, bx = 0.0;
    for (final s in stations) {
      if (s.q.abs() > best) {
        best = s.q.abs();
        bx = s.x;
      }
    }
    return bx;
  }
}

double _intensityIntegral(BeamLoad l, double a, double u) {
  final len = l.x2 - l.x1;
  if (len <= 1e-12) return 0;
  final k = (l.w2 - l.w1) / len;
  final t = u - a;
  return l.w1 * t + k * t * t / 2;
}

/// Integral of w(t) * (x - t) from a to u, with w linear.
double _momentIntegral(BeamLoad l, double a, double u, double x) {
  final len = l.x2 - l.x1;
  if (len <= 1e-12) return 0;
  final k = (l.w2 - l.w1) / len;
  final t = u - a;
  final first = l.w1 * t + k * t * t / 2; // force
  // centroid of that piece, measured from a
  final moment = l.w1 * t * t / 2 + k * (t * t * t / 3);
  return first * (x - a) - moment;
}

/// Solve the beam. [nodes] may carry extra stations (a section the user is
/// watching) so the deflected shape passes through them.
BeamSolution solveBeam(BeamModel model, {List<double> extraNodes = const []}) {
  final problem = model.problem;
  if (problem != null) {
    return BeamSolution(
      model: model,
      reactions: List<double>.filled(model.supportCount, 0),
      reactionMoments: List<double>.filled(model.supportCount, 0),
      deflections: const [],
      stable: false,
      error: problem,
    );
  }

  // ---- nodes: every point where the loading changes, plus supports and any
  // station the caller asked for. One element between neighbours, so a point
  // load always lands on a node and a distributed load is linear per element.
  final xs = <double>{0.0, model.length};
  for (final e in model.spanEnds) {
    xs.add(e);
  }
  for (final s in model.supportPositions) {
    xs.add(s);
  }
  for (final l in model.loads) {
    xs.add(l.x1.clamp(0.0, model.length));
    xs.add(l.x2.clamp(0.0, model.length));
  }
  for (final x in extraNodes) {
    if (x > 0 && x < model.length) xs.add(x);
  }
  final nodes = xs.toList()..sort();
  // merge duplicates that are numerically the same point
  final merged = <double>[nodes.first];
  for (final x in nodes.skip(1)) {
    if (x - merged.last > 1e-9) merged.add(x);
  }
  final n = merged.length;
  final dof = 2 * n;

  final k = List<List<double>>.generate(
    dof,
    (_) => List<double>.filled(dof, 0),
  );
  final f = List<double>.filled(dof, 0);

  void addElement(int i, double l) {
    final ei = 1.0;
    final l2 = l * l;
    final l3 = l2 * l;
    final ke = <List<double>>[
      [12 / l3, 6 / l2, -12 / l3, 6 / l2],
      [6 / l2, 4 / l, -6 / l2, 2 / l],
      [-12 / l3, -6 / l2, 12 / l3, -6 / l2],
      [6 / l2, 2 / l, -6 / l2, 4 / l],
    ];
    final map = [2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 3];
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        k[map[r]][map[c]] += ei * ke[r][c];
      }
    }
    // consistent nodal loads for the intensity on this element
    final q1 = _intensityAt(model, merged[i], side: 1);
    final q2 = _intensityAt(model, merged[i + 1], side: -1);
    final (fv1, fm1, fv2, fm2) = _consistentLoads(l, q1, q2);
    f[2 * i] -= fv1;
    f[2 * i + 1] -= fm1;
    f[2 * i + 2] -= fv2;
    f[2 * i + 3] -= fm2;
  }

  for (var i = 0; i < n - 1; i++) {
    addElement(i, merged[i + 1] - merged[i]);
  }

  // concentrated loads, applied at their node
  for (final l in model.loads) {
    if (l.kind == LoadKind.point) {
      final i = _nodeIndex(merged, l.x1);
      if (i != null) f[2 * i] -= l.p;
    } else if (l.kind == LoadKind.moment) {
      final i = _nodeIndex(merged, l.x1);
      // a clockwise couple is a negative (counter-clockwise) nodal moment
      if (i != null) f[2 * i + 1] -= l.m;
    }
  }

  // ---- boundary conditions
  final restrained = <int>{};
  for (var s = 0; s < model.supports.length; s++) {
    final kind = model.supports[s];
    if (kind == null) continue;
    final i = _nodeIndex(merged, model.spanEnds[s]);
    if (i == null) continue;
    restrained.add(2 * i);
    if (kind == SupportKind.fixed) restrained.add(2 * i + 1);
  }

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

  final d = List<double>.filled(dof, 0);
  final solved = _solveLinear(kr, fr);
  if (solved == null) {
    return BeamSolution(
      model: model,
      reactions: List<double>.filled(model.supportCount, 0),
      reactionMoments: List<double>.filled(model.supportCount, 0),
      deflections: const [],
      stable: false,
      error:
          'الكمرة مش ثابتة: الركائز مش مانعة الحركة. ضيف ركيزة أو ثبّت واحدة.',
    );
  }
  for (var r = 0; r < free.length; r++) {
    d[free[r]] = solved[r];
  }

  // ---- reactions from the assembled system
  final reactions = <double>[];
  final reactionMoments = <double>[];
  for (var s = 0; s < model.supports.length; s++) {
    final kind = model.supports[s];
    if (kind == null) continue;
    final i = _nodeIndex(merged, model.spanEnds[s])!;
    var rv = 0.0;
    var rm = 0.0;
    for (var c = 0; c < dof; c++) {
      rv += k[2 * i][c] * d[c];
      rm += k[2 * i + 1][c] * d[c];
    }
    reactions.add(rv - f[2 * i]);
    reactionMoments.add(rm - f[2 * i + 1]);
  }

  return BeamSolution(
    model: model,
    reactions: reactions,
    reactionMoments: reactionMoments,
    deflections: [for (var i = 0; i < n; i++) d[2 * i]],
    stable: true,
  );
}

/// Summed intensity at [x], read as a one-sided limit: [side] is +1 for the
/// value just right of x and -1 for just left. An element samples its left end
/// from the right and its right end from the left, so a load that stops at a
/// node does not leak a ramp into the neighbouring element.
double _intensityAt(BeamModel m, double x, {int side = 0}) {
  var w = 0.0;
  for (final l in m.loads) {
    w += l.intensityAt(x, side: side);
  }
  return w;
}

/// Consistent nodal forces of a linear intensity q1..q2 on an element, exact
/// for the cubic shape functions (3-point Gauss is exact to degree 5).
(double, double, double, double) _consistentLoads(
  double l,
  double q1,
  double q2,
) {
  const gp = [-0.7745966692414834, 0.0, 0.7745966692414834];
  const gw = [0.5555555555555556, 0.8888888888888888, 0.5555555555555556];
  var fv1 = 0.0, fm1 = 0.0, fv2 = 0.0, fm2 = 0.0;
  for (var i = 0; i < 3; i++) {
    // Gauss points live on [-1, 1]; the element parameter is x/L on [0, 1]
    final xi = (gp[i] + 1) / 2;
    final jac = l / 2;
    final q = q1 + (q2 - q1) * xi;
    final n1 = 1 - 3 * xi * xi + 2 * xi * xi * xi;
    final n2 = l * (xi - 2 * xi * xi + xi * xi * xi);
    final n3 = 3 * xi * xi - 2 * xi * xi * xi;
    final n4 = l * (-xi * xi + xi * xi * xi);
    final wgt = gw[i] * jac * q;
    fv1 += wgt * n1;
    fm1 += wgt * n2;
    fv2 += wgt * n3;
    fm2 += wgt * n4;
  }
  return (fv1, fm1, fv2, fm2);
}

int? _nodeIndex(List<double> nodes, double x) {
  for (var i = 0; i < nodes.length; i++) {
    if ((nodes[i] - x).abs() < 1e-7) return i;
  }
  return null;
}

/// Gaussian elimination with partial pivoting. Null when the matrix is
/// singular, which for this problem means the beam is a mechanism.
List<double>? _solveLinear(List<List<double>> a, List<double> b) {
  final n = b.length;
  if (n == 0) return <double>[];
  final m = [
    for (var i = 0; i < n; i++) [...a[i], b[i]],
  ];
  // scale reference, so a stiff-but-solvable system is not called singular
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
    var s = m[r][n];
    for (var j = r + 1; j < n; j++) {
      s -= m[r][j] * x[j];
    }
    x[r] = s / m[r][r];
  }
  return x;
}
