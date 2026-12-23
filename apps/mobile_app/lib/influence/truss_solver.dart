/// Plane-truss solver: direct stiffness on axial bars, then a joint-by-joint
/// equilibrium check that is reported with the answer rather than assumed.
library;

import 'dart:math' as math;

import 'truss_model.dart';
import 'load_path.dart';

class TrussSolution {
  TrussSolution({
    required this.model,
    required this.memberForces,
    required this.reactions,
    required this.stable,
    required this.worstJointResidual,
    this.error,
  });

  final TrussModel model;

  /// Axial force per member, tension positive, kN.
  final List<double> memberForces;

  /// joint index -> (Rx, Ry), kN.
  final Map<int, (double, double)> reactions;

  final bool stable;

  /// Largest imbalance at any joint after the solve, kN. A correct determinate
  /// truss leaves this at rounding level.
  final double worstJointResidual;

  final String? error;

  bool get ok => stable && error == null;

  double forceOf(String label) {
    for (var i = 0; i < model.members.length; i++) {
      if (model.members[i].label == label) return memberForces[i];
    }
    return double.nan;
  }
}

TrussSolution solveTruss(TrussModel model) {
  final problem = model.problem;
  if (problem != null) {
    return TrussSolution(
      model: model,
      memberForces: List<double>.filled(model.members.length, 0),
      reactions: const {},
      stable: false,
      worstJointResidual: 0,
      error: problem,
    );
  }

  final n = model.joints.length;
  final dof = 2 * n;
  final k = List<List<double>>.generate(
    dof,
    (_) => List<double>.filled(dof, 0),
  );
  final f = List<double>.filled(dof, 0);

  const ea = 1.0;
  for (final m in model.members) {
    final a = model.joints[m.i], b = model.joints[m.j];
    final l = model.memberLength(m);
    final c = (b.x - a.x) / l;
    final s = (b.y - a.y) / l;
    final base = <List<double>>[
      [c * c, c * s, -c * c, -c * s],
      [c * s, s * s, -c * s, -s * s],
      [-c * c, -c * s, c * c, c * s],
      [-c * s, -s * s, c * s, s * s],
    ];
    final map = [2 * m.i, 2 * m.i + 1, 2 * m.j, 2 * m.j + 1];
    for (var r = 0; r < 4; r++) {
      for (var col = 0; col < 4; col++) {
        k[map[r]][map[col]] += ea / l * base[r][col];
      }
    }
  }

  model.loads.forEach((joint, load) {
    f[2 * joint] += load.$1;
    f[2 * joint + 1] += load.$2;
  });

  final restrained = <int>{};
  model.supports.forEach((joint, kind) {
    restrained.add(2 * joint + 1);
    if (kind == TrussSupport.pin) restrained.add(2 * joint);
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
    return TrussSolution(
      model: model,
      memberForces: List<double>.filled(model.members.length, 0),
      reactions: const {},
      stable: false,
      worstJointResidual: 0,
      error: 'الجمالون مش ثابت: الأعضاء أو الركائز مش مانعة الحركة.',
    );
  }
  final d = List<double>.filled(dof, 0);
  for (var r = 0; r < free.length; r++) {
    d[free[r]] = solved[r];
  }

  // member axial forces
  final forces = <double>[];
  for (final m in model.members) {
    final a = model.joints[m.i], b = model.joints[m.j];
    final l = model.memberLength(m);
    final c = (b.x - a.x) / l;
    final s = (b.y - a.y) / l;
    final du = d[2 * m.j] - d[2 * m.i];
    final dv = d[2 * m.j + 1] - d[2 * m.i + 1];
    forces.add(ea / l * (du * c + dv * s));
  }

  // reactions at restrained joints
  final reactions = <int, (double, double)>{};
  var residual = 0.0;
  for (var j = 0; j < n; j++) {
    var rx = 0.0, ry = 0.0;
    for (var col = 0; col < dof; col++) {
      rx += k[2 * j][col] * d[col];
      ry += k[2 * j + 1][col] * d[col];
    }
    if (restrained.contains(2 * j) || restrained.contains(2 * j + 1)) {
      final x = restrained.contains(2 * j) ? rx - f[2 * j] : 0.0;
      final y = ry - f[2 * j + 1];
      reactions[j] = (x, y);
    }
  }

  // joint equilibrium check, from the member forces alone
  for (var j = 0; j < n; j++) {
    var fx = 0.0, fy = 0.0;
    for (var mi = 0; mi < model.members.length; mi++) {
      final m = model.members[mi];
      if (m.i != j && m.j != j) continue;
      final a = model.joints[m.i], b = model.joints[m.j];
      final l = model.memberLength(m);
      final sign = m.i == j ? 1.0 : -1.0; // pull on this joint when tension
      fx += sign * forces[mi] * (b.x - a.x) / l;
      fy += sign * forces[mi] * (b.y - a.y) / l;
    }
    final r = reactions[j] ?? (0.0, 0.0);
    final load = model.loads[j] ?? (0.0, 0.0);
    fx += r.$1 + load.$1;
    fy += r.$2 + load.$2;
    residual = math.max(residual, math.sqrt(fx * fx + fy * fy));
  }

  return TrussSolution(
    model: model,
    memberForces: forces,
    reactions: reactions,
    stable: true,
    worstJointResidual: residual,
  );
}

/// A Warren truss: a bottom chord of [panels] equal panels, a top chord of
/// zig-zag apexes, one diagonal per half panel. Determinately supported.
TrussModel warrenTruss({
  int panels = 2,
  double panel = 4,
  double height = 2,
  String label = '',
}) {
  final joints = <TrussJoint>[
    for (var i = 0; i <= panels; i++) TrussJoint(i * panel, 0),
  ];
  final members = <TrussMember>[
    for (var i = 0; i < panels; i++) TrussMember(i, i + 1, label: 'B${i + 1}'),
  ];
  // apexes over each panel, at mid-panel height
  final apex = <int>[];
  for (var i = 0; i < panels; i++) {
    joints.add(TrussJoint(i * panel + panel / 2, height));
    apex.add(joints.length - 1);
  }
  for (var i = 0; i < panels; i++) {
    members.add(TrussMember(i, apex[i], label: 'D${2 * i + 1}'));
    members.add(TrussMember(apex[i], i + 1, label: 'D${2 * i + 2}'));
  }
  for (var i = 0; i < apex.length - 1; i++) {
    members.add(TrussMember(apex[i], apex[i + 1], label: 'T${i + 1}'));
  }
  return TrussModel(
    joints: joints,
    members: members,
    supports: {0: TrussSupport.pin, panels: TrussSupport.roller},
    label: label,
  );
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
    var s = m[r][n];
    for (var j = r + 1; j < n; j++) {
      s -= m[r][j] * x[j];
    }
    x[r] = s / m[r][r];
  }
  return x;
}

/// The influence line of one member: a unit load placed at each bottom-chord
/// joint in turn, and the force it puts in [memberLabel].
///
/// A determinate truss answers in straight lines between panel points, so the
/// ordinates at the joints are the whole line, not a sample of it.
class MemberInfluence {
  MemberInfluence(this.label, this.positions, this.values);
  final String label;
  final List<double> positions;
  final List<double> values;

  double get maxValue =>
      values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);
  double get minValue =>
      values.isEmpty ? 0 : values.reduce((a, b) => a < b ? a : b);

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
}

MemberInfluence memberInfluenceLine(
  TrussModel base,
  String memberLabel, {
  LoadPath? path,
}) {
  // المسار: اللي المستخدم اختاره، وإلا الوتر السفلي
  final route = path ?? LoadPath.bottomChord(base);
  final bottom = route.joints;
  final positions = <double>[];
  final values = <double>[];
  for (final j in bottom) {
    final probe = TrussModel(
      joints: base.joints,
      members: base.members,
      supports: base.supports,
      loads: {j: (0.0, -1.0)},
    );
    final s = solveTruss(probe);
    if (!s.ok) continue;
    positions.add(base.joints[j].x);
    values.add(s.forceOf(memberLabel));
  }
  return MemberInfluence(memberLabel, positions, values);
}

/// The shape of a panel truss.
enum TrussStyle {
  /// zig-zag diagonals, apexes at mid-panel (the Warren already built above)
  warren,

  /// verticals with diagonals sloping down toward the centre
  pratt,

  /// verticals with diagonals sloping up toward the centre
  howe,
}

/// A flat-chord panel truss: bottom chord, top chord, a vertical at every panel
/// point and one diagonal per panel. Determinately supported (pin at the left,
/// roller at the right).
TrussModel panelTruss({
  required int panels,
  double panel = 4,
  double height = 3,
  TrussStyle style = TrussStyle.pratt,
  String label = '',
}) {
  final n = panels;
  final joints = <TrussJoint>[
    for (var i = 0; i <= n; i++) TrussJoint(i * panel, 0),
    for (var i = 0; i <= n; i++) TrussJoint(i * panel, height),
  ];
  int top(int i) => n + 1 + i;

  final members = <TrussMember>[
    for (var i = 0; i < n; i++) TrussMember(i, i + 1, label: 'B${i + 1}'),
    for (var i = 0; i < n; i++)
      TrussMember(top(i), top(i + 1), label: 'T${i + 1}'),
    for (var i = 0; i <= n; i++) TrussMember(i, top(i), label: 'V${i + 1}'),
  ];
  for (var i = 0; i < n; i++) {
    final leftHalf = i < n / 2;
    // Pratt: the diagonal leans toward the centre; Howe: away from it
    final towardCentre = style == TrussStyle.pratt ? leftHalf : !leftHalf;
    members.add(
      towardCentre
          ? TrussMember(top(i + 1), i, label: 'D${i + 1}')
          : TrussMember(top(i), i + 1, label: 'D${i + 1}'),
    );
  }
  return TrussModel(
    joints: joints,
    members: members,
    supports: {0: TrussSupport.pin, n: TrussSupport.roller},
    label: label,
  );
}
