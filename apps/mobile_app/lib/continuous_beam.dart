// Continuous beam analysis, from the beam's own spans and loads.
//
// This is the elastic solution the design must use: the three-moment equation
// with constant EI over every span, end supports pinned, then shear and moment
// at every point of every span. Nothing here is a remembered coefficient table.
// Sagging is positive, hogging negative, lengths in m, loads in kN and kN/m,
// moments in kN.m.
//
// The simply-supported wL^2/8 estimate that the model tab carries is NOT this:
// it ignores the continuity that governs a support section.

import 'dart:math' as math;

class PointLoad {
  const PointLoad({required this.atM, required this.kn});
  final double atM;
  final double kn;
}

class BeamSpan {
  const BeamSpan({
    required this.lengthM,
    required this.wKnm,
    this.pointLoads = const <PointLoad>[],
  });
  final double lengthM;

  /// Uniformly distributed load over the whole span, kN/m. Positive downward.
  final double wKnm;
  final List<PointLoad> pointLoads;

  /// Simply-supported moment diagram for this span's own loads, at [x] from the
  /// span's left end. Independent of the end moments, which is what lets the
  /// three-moment equation and the final diagram share one load description.
  double m0(double x) {
    final l = lengthM;
    var m = wKnm * x * (l - x) / 2;
    for (final p in pointLoads) {
      if (x <= p.atM) {
        m += p.kn * (l - p.atM) * x / l;
      } else {
        m += p.kn * p.atM * (l - x) / l;
      }
    }
    return m;
  }

  /// Area of the simply-supported moment diagram over the whole span.
  double m0Area() {
    var a = wKnm * lengthM * lengthM * lengthM / 12;
    for (final p in pointLoads) {
      final b = lengthM - p.atM;
      a += p.kn * p.atM * b / 2;
    }
    return a;
  }

  /// Moment of the simply-supported moment area about the left end, kN.m^2.
  double m0FirstMoment() {
    var s = wKnm * lengthM * lengthM * lengthM / 12 * (lengthM / 2);
    for (final p in pointLoads) {
      final b = lengthM - p.atM;
      s += p.kn * p.atM * b / 2 * ((lengthM + p.atM) / 3);
    }
    return s;
  }
}

class BeamPoint {
  const BeamPoint(this.xM, this.vKn, this.mKnm, this.label);
  final double xM;
  final double vKn;
  final double mKnm;
  final String? label;
}

class BeamSpanResult {
  BeamSpanResult(
    this.span,
    this.leftMoment,
    this.rightMoment,
    this.points,
    this.leftReaction,
    this.rightReaction,
    this.maxSagging,
    this.maxHogging,
  );

  final BeamSpan span;
  final double leftMoment, rightMoment;
  final List<BeamPoint> points;
  final double leftReaction, rightReaction;
  final double maxSagging, maxHogging;

  /// x of the largest sagging moment in this span, from its left end.
  double get maxSaggingAtM {
    for (final p in points) {
      if (p.mKnm == maxSagging) return p.xM;
    }
    return 0;
  }
}

class ContinuousBeam {
  ContinuousBeam(this.spans);

  final List<BeamSpan> spans;

  /// End moments at each support, length spans.length + 1, sagging positive.
  List<double> supportMoments() {
    final n = spans.length;
    final m = List<double>.filled(n + 1, 0);
    if (n <= 1) return m;
    // Unknowns are the interior supports 1..n-1; the two ends are pinned.
    final size = n - 1;
    final lower = List<double>.filled(size, 0);
    final diag = List<double>.filled(size, 0);
    final upper = List<double>.filled(size, 0);
    final rhs = List<double>.filled(size, 0);
    for (var i = 1; i <= n - 1; i++) {
      final left = spans[i - 1];
      final right = spans[i];
      final row = i - 1;
      if (row > 0) lower[row] = left.lengthM;
      diag[row] = 2 * (left.lengthM + right.lengthM);
      if (row < size - 1) upper[row] = right.lengthM;
      rhs[row] =
          -6 *
          (left.m0FirstMoment() / left.lengthM +
              (right.m0Area() * right.lengthM - right.m0FirstMoment()) /
                  right.lengthM);
    }
    // Thomas algorithm.
    for (var i = 1; i < size; i++) {
      final f = lower[i] / diag[i - 1];
      diag[i] -= f * upper[i - 1];
      rhs[i] -= f * rhs[i - 1];
    }
    m[size] = rhs[size - 1] / diag[size - 1];
    for (var i = size - 2; i >= 0; i--) {
      m[i + 1] = (rhs[i] - upper[i] * m[i + 2]) / diag[i];
    }
    return m;
  }

  ContinuousBeamResult solve() {
    final moments = supportMoments();
    final results = <BeamSpanResult>[];
    final reactions = List<double>.filled(spans.length + 1, 0);
    for (var i = 0; i < spans.length; i++) {
      final s = spans[i];
      final l = s.lengthM;
      final ma = moments[i];
      final mb = moments[i + 1];
      final slope = (mb - ma) / l;
      // V is the slope of the moment diagram, so it carries the end moments and
      // the load's own simple-beam slope: for a point load at a that is
      // -P*a/l to its left and +P*(l-a)/l to its right.
      double vAt(double x) {
        var v = slope + s.wKnm * (l / 2 - x);
        for (final p in s.pointLoads) {
          v += x > p.atM ? -p.kn * p.atM / l : p.kn * (l - p.atM) / l;
        }
        return v;
      }

      double mAt(double x) => ma * (1 - x / l) + mb * (x / l) + s.m0(x);

      final xs = <double>{0.0, l};
      for (var k = 1; k <= 40; k++) {
        xs.add(l * k / 41);
      }
      for (final p in s.pointLoads) {
        xs.add(p.atM);
      }
      // Where the shear crosses zero inside the span the moment peaks; bracket
      // and bisect so the extreme is a solved point, not the nearest sample.
      final sorted = xs.toList()..sort();
      for (var k = 0; k < sorted.length - 1; k++) {
        final a = sorted[k];
        final b = sorted[k + 1];
        if (vAt(a) * vAt(b) < 0) {
          var lo = a, hi = b;
          for (var it = 0; it < 60; it++) {
            final mid = (lo + hi) / 2;
            if (vAt(lo) * vAt(mid) <= 0) {
              hi = mid;
            } else {
              lo = mid;
            }
          }
          xs.add((lo + hi) / 2);
        }
      }
      final ordered = xs.toList()..sort();
      final pts = <BeamPoint>[];
      var sag = 0.0, hog = 0.0;
      for (final x in ordered) {
        final mm = mAt(x);
        if (mm > sag) sag = mm;
        if (mm < hog) hog = mm;
        String? label;
        if (x == 0.0) {
          label = 'left end';
        } else if (x == l) {
          label = 'right end';
        } else if (s.pointLoads.any((p) => p.atM == x)) {
          label = 'point load';
        } else if ((vAt(x)).abs() < 1e-9 ||
            (ordered.indexOf(x) > 0 &&
                ordered.indexOf(x) < ordered.length - 1 &&
                vAt(x).abs() < 1e-6)) {
          label = 'max moment';
        }
        pts.add(BeamPoint(x, vAt(x), mm, label));
      }
      final ra = vAt(0);
      final rb = -vAt(l);
      reactions[i] += ra;
      reactions[i + 1] += rb;
      results.add(BeamSpanResult(s, ma, mb, pts, ra, rb, sag, hog));
    }
    return ContinuousBeamResult(spans, moments, reactions, results);
  }
}

class ContinuousBeamResult {
  ContinuousBeamResult(
    this.spans,
    this.supportMoments,
    this.reactions,
    this.spanResults,
  );
  final List<BeamSpan> spans;
  final List<double> supportMoments;
  final List<double> reactions;
  final List<BeamSpanResult> spanResults;

  double get maxSagging =>
      spanResults.map((r) => r.maxSagging).fold(0.0, math.max);

  double get maxHogging =>
      spanResults.map((r) => r.maxHogging).fold(0.0, math.min);

  /// The moment the section is designed for: the larger of the sagging peak and
  /// the hogging peak at any support, as an absolute value.
  double get designMoment => math.max(maxSagging, maxHogging.abs());

  /// The shear arriving at each support from one side. A support reaction is
  /// what both spans push in together; the section is designed for what comes
  /// in from the span it is in, which is the end shear of that span.
  List<double> get oneSidedShearAtSupports {
    final out = List<double>.filled(spans.length + 1, 0);
    for (var i = 0; i < spanResults.length; i++) {
      final left = spanResults[i].points.first.vKn.abs();
      final right = spanResults[i].points.last.vKn.abs();
      if (left > out[i]) out[i] = left;
      if (right > out[i + 1]) out[i + 1] = right;
    }
    return out;
  }

  /// The largest one-sided shear, before the column it frames into is taken off.
  double get designShearOneSide => oneSidedShearAtSupports.fold(0.0, math.max);

  /// The shear at the face of the column at the governing support: the
  /// one-sided shear less the load on the half column the section sits clear
  /// of. This is the number the stirrups are designed for.
  double designShearAtFace(double columnWidthM) {
    var worst = 0.0;
    for (var i = 0; i <= spans.length; i++) {
      final v = oneSidedShearAtSupports[i];
      if (v <= 0) continue;
      final span = i == 0 ? spans.first : spans[i - 1];
      final reduced = v - span.wKnm * columnWidthM / 2;
      if (reduced > worst) worst = reduced;
    }
    return worst > 0 ? worst : designShearOneSide;
  }

  /// The largest reaction, kept for the equilibrium line on the card. It is not
  /// a design shear.
  double get designShear => reactions.map((r) => r.abs()).fold(0.0, math.max);

  /// Labelled critical points across the whole beam, in order along it, with the
  /// chainage measured from the first span's left end.
  List<BeamPoint> get criticalPoints {
    final out = <BeamPoint>[];
    var offset = 0.0;
    for (var i = 0; i < spanResults.length; i++) {
      final r = spanResults[i];
      for (final p in r.points) {
        if (p.label != null) {
          out.add(
            BeamPoint(
              offset + p.xM,
              p.vKn,
              p.mKnm,
              i == 0 && p.xM == 0 ? 'support 1' : p.label,
            ),
          );
        }
      }
      offset += r.span.lengthM;
    }
    return out;
  }
}
