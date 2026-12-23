/// مسار حمل الوحدة: الخط اللي بيمشي عليه الحمل في خط التأثير.
///
/// خط التأثير مالوش معنى من غير مسار: عزم في مقطع بيتغير بالكامل لو العربية
/// ماشية على الوتر العلوي ولا السفلي. عشان كده المسار بيتحدد، بيترسم على
/// الشاشة بلون مختلف، وبيتكتب على الورقة — «unit load path: from … to …».
library;

import 'dart:math' as math;

import 'truss_model.dart';

/// مسار: عقد مرتّبة بالترتيب اللي الحمل بيمشي بيه.
class LoadPath {
  const LoadPath(this.joints, {this.label = ''});

  /// أرقام العقد بترتيب المشي.
  final List<int> joints;

  /// اسم قصير يظهر على الشاشة والورقة.
  final String label;

  bool get isEmpty => joints.length < 2;

  /// المسار الافتراضي: الوتر السفلي (أقل y)، مرتّب من اليسار لليمين.
  ///
  /// ده اللي بيحصل في أغلب الحالات: جمالون، كوبري، رافعة.
  factory LoadPath.bottomChord(TrussModel model) {
    if (model.joints.isEmpty) return const LoadPath([]);
    final minY = model.joints.map((j) => j.y).reduce(math.min);
    final ids = <int>[
      for (var i = 0; i < model.joints.length; i++)
        if ((model.joints[i].y - minY).abs() < 1e-6) i,
    ]..sort((a, b) => model.joints[a].x.compareTo(model.joints[b].x));
    return LoadPath(ids, label: 'الوتر السفلي');
  }

  /// مسار مستقيم بين عقدتين: كل العقد اللي واقعة على الخط بينهم، بترتيب من
  /// [a] لـ[b]. لو مفيش عقد في النص، المسار بيبقى العقدتين بس.
  factory LoadPath.between(TrussModel model, int a, int b) {
    if (a == b ||
        a < 0 ||
        b < 0 ||
        a >= model.joints.length ||
        b >= model.joints.length) {
      return const LoadPath([]);
    }
    final pa = model.joints[a], pb = model.joints[b];
    final dx = pb.x - pa.x, dy = pb.y - pa.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1e-9) return const LoadPath([]);
    final onLine = <int>[];
    for (var i = 0; i < model.joints.length; i++) {
      final p = model.joints[i];
      // المسافة من النقطة للخط المستقيم
      final cross = ((p.x - pa.x) * dy - (p.y - pa.y) * dx).abs() / len;
      if (cross > 1e-6) continue;
      // لازم تكون بين الطرفين
      final t = ((p.x - pa.x) * dx + (p.y - pa.y) * dy) / (len * len);
      if (t < -1e-9 || t > 1 + 1e-9) continue;
      onLine.add(i);
    }
    onLine.sort((i, j) {
      final ti =
          ((model.joints[i].x - pa.x) * dx + (model.joints[i].y - pa.y) * dy);
      final tj =
          ((model.joints[j].x - pa.x) * dx + (model.joints[j].y - pa.y) * dy);
      return ti.compareTo(tj);
    });
    if (onLine.length < 2) onLine.addAll([a, b]);
    return LoadPath(onLine, label: 'من العقدة $a للعقدة $b');
  }

  /// نص الورقة: `unit load path: from (0.00, 0.00) to (8.00, 0.00)`.
  String describe(TrussModel model) {
    if (joints.length < 2) return 'unit load path: —';
    final a = model.joints[joints.first], b = model.joints[joints.last];
    return 'unit load path: from (${a.x.toStringAsFixed(2)}, ${a.y.toStringAsFixed(2)}) '
        'to (${b.x.toStringAsFixed(2)}, ${b.y.toStringAsFixed(2)})';
  }
}
