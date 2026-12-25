/// Plane trusses for the internal-force screen.
///
/// Joints carry 2 degrees of freedom (u, v). A member is a two-force bar, so
/// its only internal force is N, reported in tension positive.
library;

import 'dart:math' as math;

enum TrussSupport { pin, roller }

class TrussJoint {
  const TrussJoint(this.x, this.y);
  final double x;
  final double y;
}

class TrussMember {
  const TrussMember(this.i, this.j, {this.label = ''});
  final int i;
  final int j;
  final String label;
}

class TrussModel {
  TrussModel({
    required this.joints,
    required this.members,
    required this.supports,
    this.loads = const {},
    this.label = '',
  });

  final List<TrussJoint> joints;
  final List<TrussMember> members;

  /// joint index -> support kind
  final Map<int, TrussSupport> supports;

  /// joint index -> (Fx, Fy), in kN, y upward.
  final Map<int, (double, double)> loads;

  final String label;

  double memberLength(TrussMember m) {
    final a = joints[m.i], b = joints[m.j];
    return math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
  }

  /// Why this truss cannot be solved. Null when it is usable.
  String? get problem {
    if (joints.length < 3) return 'الجمالون محتاج ٣ عقد على الأقل.';
    if (members.isEmpty) return 'مفيش أعضاء في الجمالون.';
    if (supports.isEmpty) return 'مفيش ركيزة.';
    if (supports.length == 1) return 'ركيزة واحدة مش كفاية. ضيف ركيزة تانية.';
    for (final m in members) {
      if (m.i < 0 || m.i >= joints.length || m.j < 0 || m.j >= joints.length) {
        return 'عضو بيوصل لعقدة مش موجودة.';
      }
      if (m.i == m.j) return 'عضو بيوصل العقدة بنفسها.';
      if (memberLength(m) < 1e-9) return 'عضو طوله صفر.';
    }
    return null;
  }
}
