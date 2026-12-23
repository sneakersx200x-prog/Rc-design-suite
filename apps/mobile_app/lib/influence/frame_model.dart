/// A plane frame the engineer draws: nodes, members, supports and loads.
///
/// One engine for beams, cantilevers, continuous beams, frames and trusses
/// drawn as frames: 2D direct stiffness, three degrees of freedom per node
/// (u, v, rotation). Axial and bending are both carried, so N, Q and M all
/// come out of the same solve.
library;

import 'dart:math' as math;

/// What a support holds.
enum FrameSupport {
  /// u and v held, rotation free.
  pin,

  /// v held, u and rotation free.
  roller,

  /// u, v and rotation held.
  fixed,
}

/// A load on a member, given in the member's own axes: [q1]/[q2] are the
/// transverse intensities at the two ends (positive along local +y), [qx] is
/// axial, and a point load [p] sits at [a] metres from node i.
class MemberLoad {
  const MemberLoad.uniform(this.q1)
    : q2 = null,
      a = 0,
      p = 0,
      qx = 0,
      isPoint = false;

  const MemberLoad.trapezoid(this.q1, this.q2)
    : a = 0,
      p = 0,
      qx = 0,
      isPoint = false;

  const MemberLoad.point(this.a, this.p)
    : q1 = 0,
      q2 = null,
      qx = 0,
      isPoint = true;

  final double q1;
  final double? q2;
  final double a;
  final double p;
  final double qx;
  final bool isPoint;

  double get q2v => q2 ?? q1;
}

class FrameNode {
  const FrameNode(this.x, this.y);
  final double x;
  final double y;
}

class FrameMember {
  const FrameMember(
    this.i,
    this.j, {
    this.label = '',
    this.ea = 1,
    this.ei = 1,
    this.loads = const [],
  });
  final int i;
  final int j;
  final String label;
  final double ea;
  final double ei;
  final List<MemberLoad> loads;
}

class FrameModel {
  FrameModel({
    required this.nodes,
    required this.members,
    required this.supports,
    this.nodalLoads = const {},
    this.label = '',
  });

  final List<FrameNode> nodes;
  final List<FrameMember> members;

  /// node index -> support
  final Map<int, FrameSupport> supports;

  /// node index -> (Fx, Fy, M) in global axes, y up, moment counter-clockwise.
  final Map<int, (double, double, double)> nodalLoads;

  final String label;

  double memberLength(FrameMember m) {
    final a = nodes[m.i], b = nodes[m.j];
    return math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
  }

  double memberAngle(FrameMember m) {
    final a = nodes[m.i], b = nodes[m.j];
    return math.atan2(b.y - a.y, b.x - a.x);
  }

  /// How many restraints the supports apply.
  int get restraints {
    var r = 0;
    for (final kind in supports.values) {
      r += kind == FrameSupport.fixed ? 3 : (kind == FrameSupport.pin ? 2 : 1);
    }
    return r;
  }

  /// Degree of static indeterminacy of a rigid-jointed plane frame:
  /// 3m + r - 3j. Negative means a mechanism, zero a determinate frame.
  int get staticIndeterminacy =>
      3 * members.length + restraints - 3 * nodes.length;

  /// The frame's standing, in the words the screen shows. This is the count,
  /// before any matrix is solved; a negative number is a mechanism whatever the
  /// numbers say.
  String get standing {
    final d = staticIndeterminacy;
    final r = restraints;
    final expr =
        '3m + r - 3j = ${3 * members.length} + $r - ${3 * nodes.length} = $d';
    if (d < 0) {
      return 'غير مستقر: \u2066$expr\u2069 — ناقص \u2066${-d}\u2069 قيد. ضيف ركيزة أو عضو قبل أي حساب.';
    }
    if (d == 0) return 'محدد استاتيكياً: \u2066$expr\u2069.';
    return 'غير محدد استاتيكياً بدرجة \u2066$d\u2069: \u2066$expr\u2069.';
  }

  /// Why this frame cannot be solved, in the words the screen shows.
  String? get problem {
    if (nodes.length < 2) return 'محتاج عقدتين على الأقل.';
    if (members.isEmpty) return 'مفيش أعضاء.';
    if (supports.isEmpty) return 'مفيش ركيزة: الشكل مش ثابت.';
    for (final m in members) {
      if (m.i < 0 || m.i >= nodes.length || m.j < 0 || m.j >= nodes.length) {
        return 'عضو بيوصل لعقدة مش موجودة.';
      }
      if (m.i == m.j) return 'عضو بيوصل العقدة بنفسها.';
      if (memberLength(m) < 1e-9) return 'عضو طوله صفر.';
    }
    final used = <int>{};
    for (final m in members) {
      used.add(m.i);
      used.add(m.j);
    }
    for (var i = 0; i < nodes.length; i++) {
      if (!used.contains(i)) return 'العقدة ${i + 1} مش موصولة بأي عضو.';
    }
    var restraints = 0;
    for (final kind in supports.values) {
      restraints += kind == FrameSupport.fixed
          ? 3
          : (kind == FrameSupport.pin ? 2 : 1);
    }
    if (restraints < 3) {
      return 'الركائز مش كفاية: فيه $restraints قيد بس، والشكل محتاج ٣ على الأقل '
          '(مثبتة، أو مفصلة + تدحرجية).';
    }
    return null;
  }
}

/// Split member [index] at [t] (0..1 along its length) and return the model
/// with a new node there, plus the index of that node.
///
/// The two halves keep the same section, and the member's loads are divided
/// between them rather than duplicated: a point load goes to the half it sits
/// on, and a distributed load is cut at the split with the intensity taken from
/// the same line it had before.
({FrameModel model, int node}) splitMember(
  FrameModel model,
  int index,
  double t,
) {
  final m = model.members[index];
  final a = model.nodes[m.i], b = model.nodes[m.j];
  final f = t.clamp(0.02, 0.98);
  final len = model.memberLength(m);
  final cut = f * len;

  final nodes = [
    ...model.nodes,
    FrameNode(a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f),
  ];
  final k = nodes.length - 1;

  double intensity(double x) {
    // the transverse intensity of the member's distributed loads at x
    var q = 0.0;
    for (final l in m.loads) {
      if (l.isPoint) continue;
      final kk = (l.q2v - l.q1) / len;
      q += l.q1 + kk * x;
    }
    return q;
  }

  final left = <MemberLoad>[];
  final right = <MemberLoad>[];
  for (final l in m.loads) {
    if (l.isPoint) {
      if (l.a <= cut) {
        left.add(MemberLoad.point(l.a, l.p));
      } else {
        right.add(MemberLoad.point(l.a - cut, l.p));
      }
    } else {
      final q1 = l.q1;
      final qc = intensity(cut);
      final q2 = l.q2v;
      left.add(MemberLoad.trapezoid(q1, qc));
      right.add(MemberLoad.trapezoid(qc, q2));
    }
  }

  final members = <FrameMember>[
    for (var i = 0; i < model.members.length; i++)
      if (i != index) model.members[i],
    FrameMember(m.i, k, label: '${m.label}a', ea: m.ea, ei: m.ei, loads: left),
    FrameMember(k, m.j, label: '${m.label}b', ea: m.ea, ei: m.ei, loads: right),
  ];

  return (
    model: FrameModel(
      nodes: nodes,
      members: members,
      supports: model.supports,
      nodalLoads: model.nodalLoads,
      label: model.label,
    ),
    node: k,
  );
}
