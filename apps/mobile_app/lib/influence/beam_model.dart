/// Beams for the internal-force (N, Q, M) screen and its influence lines.
///
/// Pure Dart on purpose: no Flutter import anywhere in this folder's engine
/// files, so the numbers can be run and checked without a UI
/// (see ../../tool/influence_check.dart).
library;

/// How a support restrains the beam.
/// [pin] and [roller] both stop vertical movement only (an axial force is not
/// drawn in this module, so the horizontal difference is not used here);
/// [fixed] also stops rotation.
enum SupportKind { pin, roller, fixed }

/// The shape of a load.
enum LoadKind { point, distributed, moment }

/// One load on the beam.
///
/// Sign conventions, fixed once for the whole module:
///  * a point load [p] and a distributed intensity [w1]/[w2] are positive
///    **downward**;
///  * an applied moment [m] is positive **clockwise**;
///  * x is measured from the left end of the beam, in metres.
class BeamLoad {
  const BeamLoad.point(double x, this.p)
    : kind = LoadKind.point,
      x1 = x,
      x2 = x,
      w1 = 0,
      w2 = 0,
      m = 0;

  const BeamLoad.distributed(this.x1, this.x2, this.w1, this.w2)
    : kind = LoadKind.distributed,
      p = 0,
      m = 0;

  const BeamLoad.uniform(this.x1, this.x2, double w)
    : kind = LoadKind.distributed,
      w1 = w,
      w2 = w,
      p = 0,
      m = 0;

  const BeamLoad.couple(double x, this.m)
    : kind = LoadKind.moment,
      x1 = x,
      x2 = x,
      p = 0,
      w1 = 0,
      w2 = 0;

  final LoadKind kind;
  final double x1;
  final double x2;
  final double p;
  final double w1;
  final double w2;
  final double m;

  /// The intensity of this load at [x], for a distributed load. Zero outside.
  ///
  /// A distributed load ends abruptly, so its value at the end point has two
  /// answers. The stiffness assembly needs the limit, not the closed value:
  /// sampling the closed interval at both ends of an element invents a ramp
  /// that carries load where there is none. [side] is that limit: `1` reads
  /// the intensity just to the right of [x] (0 at the right end), `-1` just to
  /// the left (0 at the left end), and `0` the closed value.
  double intensityAt(double x, {int side = 0}) {
    if (kind != LoadKind.distributed) return 0;
    final a = x1, b = x2;
    if (b - a <= 1e-12) return 0;
    const tol = 1e-9;
    if (x < a - tol || x > b + tol) return 0;
    if (side > 0 && x >= b - tol) return 0; // right limit at the right end
    if (side < 0 && x <= a + tol) return 0; // left limit at the left end
    final t = (x - a) / (b - a);
    return w1 + (w2 - w1) * t;
  }

  /// Total downward force of this load.
  double get resultant {
    switch (kind) {
      case LoadKind.point:
        return p;
      case LoadKind.distributed:
        return (w1 + w2) / 2 * (x2 - x1);
      case LoadKind.moment:
        return 0;
    }
  }

  /// The point the resultant acts through (centre of a trapezoid).
  double get resultantX {
    switch (kind) {
      case LoadKind.point:
      case LoadKind.moment:
        return x1;
      case LoadKind.distributed:
        final l = x2 - x1;
        if (l <= 1e-12) return x1;
        if ((w1 + w2).abs() < 1e-12) return x1 + l / 2;
        // centroid of a trapezoid
        return x1 + l * (w1 + 2 * w2) / (3 * (w1 + w2));
    }
  }
}

/// The beam as the user drew it: spans, a support (or nothing) at every span
/// end, and the loads on it.
class BeamModel {
  BeamModel({
    required this.spans,
    required this.supports,
    List<BeamLoad> loads = const [],
    this.label = '',
  }) : loads = List<BeamLoad>.unmodifiable(loads),
       assert(supports.length == spans.length + 1);

  /// Clear span lengths, left to right, in metres.
  final List<double> spans;

  /// One entry per span end (spans.length + 1). `null` = no support there.
  final List<SupportKind?> supports;

  final List<BeamLoad> loads;
  final String label;

  double get length {
    double t = 0;
    for (final s in spans) {
      t += s;
    }
    return t;
  }

  /// Absolute x of every span end.
  List<double> get spanEnds {
    final xs = <double>[0];
    double t = 0;
    for (final s in spans) {
      t += s;
      xs.add(t);
    }
    return xs;
  }

  /// Absolute x of every support, left to right, one per span end.
  List<double?> get supportXs {
    final ends = spanEnds;
    return <double?>[
      for (var i = 0; i < ends.length; i++)
        supports[i] == null ? null : ends[i],
    ];
  }

  List<double> get supportPositions =>
      supportXs.whereType<double>().toList(growable: false);

  int get supportCount => supportPositions.length;

  /// Why this beam cannot be solved, in the words the screen shows. Null when
  /// the model is usable.
  String? get problem {
    if (spans.isEmpty) return 'مفيش بحر. ارسم بحر واحد على الأقل.';
    for (final s in spans) {
      if (!(s > 0)) return 'طول البحر لازم يكون أكبر من صفر.';
    }
    if (supportCount == 0) return 'مفيش ركيزة. الكمرة مش ثابتة.';
    if (supportCount == 1 &&
        supports.whereType<SupportKind>().first != SupportKind.fixed) {
      return 'ركيزة واحدة بسيطة مش كفاية. خليها مثبتة (كابولي) أو ضيف ركيزة.';
    }
    for (final l in loads) {
      if (l.kind == LoadKind.distributed && !(l.x2 > l.x1)) {
        return 'الحمل الموزع لازم يمتد لمسافة أكبر من صفر.';
      }
      if (l.x1 < -1e-9 || l.x2 > length + 1e-9) {
        return 'الحمل خارج طول الكمرة.';
      }
    }
    return null;
  }

  /// A copy with a different set of loads (used by the influence-line sweep).
  BeamModel withLoads(List<BeamLoad> newLoads) => BeamModel(
    spans: spans,
    supports: supports,
    loads: newLoads,
    label: label,
  );
}
