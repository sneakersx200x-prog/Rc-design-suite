// The column's own M–N interaction diagram.
//
// The curve is the section model the design path already carries, swept. It is
// the same [ColumnSectionResponse] the strain-compatibility cross-check uses
// (column_biaxial_check.dart, transcribed from his Columns sheet's DG–DL block):
// the same fcd = 0.67 fcu / 1.5, the same fyd = fy / 1.15, the same block factor
// k_a = 0.8, the same cover, bar diameter and bar layout. A neutral-axis depth
// is set, the section answers with the axial it carries and the moment about
// mid-depth, and the depth is walked from the tension end to the compression
// end. Nothing here is a copied equation or a fixed shape: change the section or
// the steel and the sweep gives a different curve, because the curve is the
// section.
//
// The top of the diagram is deliberately not the sweep's own asymptote. It is
// the axial capacity the design path prints and checks, 0.35 fcu (A − As) +
// 0.67 fy As, so the diagram closes on the engine's own number instead of
// opening a second one beside it. That is also what the code does: the section
// diagram is capped at the axial capacity.

import 'dart:math' as math;

import 'column_biaxial_check.dart';
import 'column_engine.dart';

/// One point of the diagram: a moment and the axial it was reached at.
class InteractionPoint {
  const InteractionPoint(this.mKNm, this.nKN);

  /// Moment about mid-depth, kN·m. Never negative: the diagram is the symmetric
  /// envelope, and a sign only says which way the section is bent.
  final double mKNm;

  /// Axial force, kN. Compression positive, tension negative.
  final double nKN;

  @override
  String toString() =>
      '(${mKNm.toStringAsFixed(1)}, ${nKN.toStringAsFixed(1)})';
}

/// The column section, as the interaction diagram sees it.
class ColumnSectionInput {
  const ColumnSectionInput({
    required this.depthMm,
    required this.widthMm,
    required this.dPrimeMm,
    required this.faceBars,
    required this.sideBars,
    required this.barDiaMm,
    required this.fcu,
    required this.fy,
  });

  /// The dimension measured in the direction of bending.
  final double depthMm;

  /// The dimension perpendicular to it.
  final double widthMm;

  /// Cover to the centre of the corner bar: cover + stirrup + half a bar.
  final double dPrimeMm;

  /// Bars on each of the two faces perpendicular to the bending.
  final int faceBars;

  /// Bars on each of the two faces parallel to the bending.
  final int sideBars;

  final double barDiaMm;
  final double fcu;
  final double fy;

  double get barAreaMm2 => math.pi * barDiaMm * barDiaMm / 4;

  /// The whole ring, corner bars counted once.
  int get barCount => 2 * faceBars + 2 * sideBars - 4;

  double get steelAreaMm2 => barCount * barAreaMm2;

  double get grossAreaMm2 => depthMm * widthMm;

  /// The axial capacity the design path prints and checks: 0.35 fcu (A − As) +
  /// 0.67 fy As. Written once here, and the curve closes on it.
  ///
  /// That is Eq. 4-12-a, read from ECP 203/2025 page 4-11 (cl. 4-2-1-3):
  /// P_u = 0.35 f_cu (A_c − A_sc) + 0.67 f_y A_sc ≥ P_u(applied), for a section
  /// with separated ties. The page was opened and read, not quoted from a
  /// summary: the equation sits under clause 4-2-1-3 with 4-12-b (spiral) and
  /// 4-12-c (the 1.14 spiral form) beneath it.
  ///
  /// The clause is 4-2-1-3, «القطاعات المعرضة لعزوم انحناء مصحوبة بأحمال ضغط
  /// محورية», and its heading prints on p.4-11 — `docs/ch4-page-reads.md:44`
  /// records both, and records that this file once had 4-2-1-3 starting on
  /// p.4-12 and corrected it. It is not 4-2-1-2-ح: that number is the flexure
  /// family, whose own items are on pp.4-4 to 4-10, and it was carrying three
  /// different clauses here until the headings were read one by one.
  double get axialCapacityKN =>
      (0.35 * fcu * (grossAreaMm2 - steelAreaMm2) + 0.67 * fy * steelAreaMm2) /
      1000;

  ColumnSectionResponse get response => ColumnSectionResponse(
    depthMm: depthMm,
    widthMm: widthMm,
    dPrimeMm: dPrimeMm,
    faceBars: faceBars,
    sideBars: sideBars,
    barAreaMm2: barAreaMm2,
    fcd: 0.67 * fcu / 1.5,
    fyd: fy / 1.15,
  );

  /// The same section bent the other way: depth and width swap, and so do the
  /// bar groups, exactly as the cross-check does it.
  ColumnSectionInput get transposed => ColumnSectionInput(
    depthMm: widthMm,
    widthMm: depthMm,
    dPrimeMm: dPrimeMm,
    faceBars: sideBars,
    sideBars: faceBars,
    barDiaMm: barDiaMm,
    fcu: fcu,
    fy: fy,
  );

  ColumnSectionInput withSection({
    double? depthMm,
    double? widthMm,
    int? faceBars,
    int? sideBars,
  }) => ColumnSectionInput(
    depthMm: depthMm ?? this.depthMm,
    widthMm: widthMm ?? this.widthMm,
    dPrimeMm: dPrimeMm,
    faceBars: faceBars ?? this.faceBars,
    sideBars: sideBars ?? this.sideBars,
    barDiaMm: barDiaMm,
    fcu: fcu,
    fy: fy,
  );
}

/// Which measure a reading is on.
enum DemandMeasure { axial, moment, axialOnly }

/// A demand read against the diagram, in a form that cannot print an infinity.
class DemandReadout {
  const DemandReadout({
    required this.inside,
    required this.measured,
    required this.utilisation,
    required this.overPct,
  });

  final bool inside;
  final DemandMeasure measured;

  /// Demand over capacity on the measure that governs. Always finite: a
  /// measure with no capacity is never divided by.
  final double utilisation;

  /// How far over, in per cent. Zero when inside.
  final double overPct;

  /// There was no moment capacity at this axial at all, so the only thing that
  /// can be said is that the axial itself is over.
  bool get axialOnly => measured == DemandMeasure.axialOnly;

  bool get axialGoverns => measured == DemandMeasure.axial;
}

/// Where the section is balanced: the concrete reaches its crushing strain at
/// the same instant the tension steel reaches yield. It is the boundary the
/// diagram is read against, and the reason a point above it is
/// compression-controlled and a point below it is tension-controlled.
class BalancedPoint {
  const BalancedPoint({
    required this.cMm,
    required this.mKNm,
    required this.nKN,
    required this.steelStrain,
  });

  /// The neutral-axis depth at balance.
  final double cMm;

  /// The moment and the axial the section carries there.
  final double mKNm;
  final double nKN;

  /// The tension steel's yield strain, `f_yd / E_s`.
  final double steelStrain;
}

/// The diagram: a closed polyline from pure tension, up the moment, to the
/// axial capacity, and along the cap back to the axial axis.
class ColumnInteractionCurve {
  ColumnInteractionCurve._({
    required this.section,
    required this.points,
    required this.momentAtAxialCapacityKNm,
    required this.peakMomentKNm,
    required this.peakAxialKN,
    required this.pureTensionKN,
    required this.sweepSteps,
  });

  final ColumnSectionInput section;

  /// Ordered from the tension end to the axial capacity, then the cap's last
  /// point on the axial axis. The first point is pure tension at zero moment.
  final List<InteractionPoint> points;

  /// The moment the section carries at the axial capacity: where the sweep
  /// meets the cap.
  final double momentAtAxialCapacityKNm;

  /// The largest moment anywhere on the diagram, and the axial it comes at.
  final double peakMomentKNm;
  final double peakAxialKN;

  /// The axial at zero moment on the tension side, negative.
  final double pureTensionKN;

  /// Where the section is balanced. Computed from the same section the curve
  /// was swept from, so the boundary drawn on the diagram is the section's own.
  BalancedPoint get balanced {
    final d = section.depthMm;
    final r = section.response;
    // f_yd / E_s is the steel's yield strain; the concrete crushes at 0.003.
    final ey = r.fyd / 200000;
    final c = d * 0.003 / (0.003 + ey);
    return BalancedPoint(
      cMm: c,
      mKNm: math.max(0.0, r.momentAt(c)),
      nKN: r.axialAt(c),
      steelStrain: ey,
    );
  }

  final int sweepSteps;

  double get axialCapacityKN => section.axialCapacityKN;

  /// The axial capacity the design path prints, for a caller that wants to
  /// compare without reaching into the section.
  double get maxAxialKN => axialCapacityKN;

  /// Builds the diagram by walking the neutral-axis depth.
  ///
  /// [steps] is how many depths the walk visits; the moment at any axial in
  /// between is interpolated on the polyline, and [momentCapacityAt] refines
  /// nothing - the walk is dense enough that the interpolation error is far
  /// below the last digit printed.
  factory ColumnInteractionCurve.of(
    ColumnSectionInput section, {
    int steps = 400,
  }) {
    final s = section.response;
    final d = section.depthMm;
    final pCap = section.axialCapacityKN;

    // The walk: from 0.002d (all steel in tension, the pure-tension end) to 8d
    // (deep compression, where the section is past the cap anyway). Log spaced,
    // because the interesting part of the curve is in the first depth or so.
    final raw = <InteractionPoint>[];
    var lastC = 0.0;
    var firstOver = -1.0;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final c = d * 0.002 * math.pow(4000.0, t);
      final n = s.axialAt(c);
      final m = math.max(0.0, s.momentAt(c));
      raw.add(InteractionPoint(m, n));
      if (n > pCap && firstOver < 0) {
        firstOver = c;
        break;
      }
      lastC = c;
    }

    // The depth at which the section carries exactly the axial capacity: the
    // cap is not a point the walk lands on, so it is solved for.
    double cCap = firstOver > 0 ? firstOver : d * 8;
    if (firstOver > 0) {
      var lo = lastC;
      var hi = firstOver;
      for (var k = 0; k < 60; k++) {
        final mid = (lo + hi) / 2;
        if (s.axialAt(mid) > pCap) {
          hi = mid;
        } else {
          lo = mid;
        }
      }
      cCap = (lo + hi) / 2;
    }
    final mCap = math.max(0.0, s.momentAt(cCap));

    // The polyline: everything below the cap, then the cap itself - the point
    // where the sweep meets it, and the axial axis.
    final pts = <InteractionPoint>[
      for (final p in raw)
        if (p.nKN < pCap - 1e-9) p,
      InteractionPoint(mCap, pCap),
      const InteractionPoint(0, 0),
    ];
    // The last point closes the cap on the axial axis at the capacity itself.
    pts[pts.length - 1] = InteractionPoint(0, pCap);

    var peakM = 0.0;
    var peakN = 0.0;
    for (final p in pts) {
      if (p.mKNm > peakM) {
        peakM = p.mKNm;
        peakN = p.nKN;
      }
    }

    return ColumnInteractionCurve._(
      section: section,
      points: pts,
      momentAtAxialCapacityKNm: mCap,
      peakMomentKNm: peakM,
      peakAxialKN: peakN,
      pureTensionKN: pts.isEmpty ? 0 : pts.first.nKN,
      sweepSteps: steps,
    );
  }

  /// The largest moment the section carries at this axial load: the load
  /// contour's own answer, read off the curve.
  ///
  /// The curve is single valued in the axial on its rising branch and doubles
  /// back above the peak, so the answer is the largest moment any segment
  /// reaches at that axial - the envelope, not one crossing.
  double momentCapacityAt(double nKN) {
    if (nKN > axialCapacityKN + 1e-9) return 0;
    var best = 0.0;
    var found = false;
    for (var i = 0; i + 1 < points.length; i++) {
      final a = points[i];
      final b = points[i + 1];
      final lo = math.min(a.nKN, b.nKN);
      final hi = math.max(a.nKN, b.nKN);
      if (nKN < lo - 1e-9 || nKN > hi + 1e-9) continue;
      final span = b.nKN - a.nKN;
      final t = span.abs() < 1e-12 ? 0.0 : (nKN - a.nKN) / span;
      final m = a.mKNm + (b.mKNm - a.mKNm) * t;
      if (!found || m > best) {
        best = m;
        found = true;
      }
    }
    return found ? best : 0;
  }

  /// The axial at which the moment capacity is zero, on the tension side.
  double get axialAtZeroMoment => pureTensionKN;

  /// Is this demand inside the section?
  ///
  /// Inside means both: the axial is no larger than the axial capacity, and the
  /// moment is no larger than what the curve carries at that axial. The second
  /// is the load contour, not a straight line beside it.
  bool contains(double mKNm, double nKN) =>
      nKN <= axialCapacityKN + 1e-9 &&
      mKNm.abs() <= momentCapacityAt(nKN) + 1e-9;

  /// How far outside, in per cent, on the measure that actually fails: the
  /// axial against the axial capacity, or the moment against the contour at
  /// that axial. Zero when the point is inside.
  double outsidePct(double mKNm, double nKN) {
    if (nKN > axialCapacityKN) return (nKN / axialCapacityKN - 1) * 100;
    final cap = momentCapacityAt(nKN);
    if (cap <= 1e-9) return mKNm.abs() > 1e-9 ? 100 : 0;
    return (mKNm.abs() / cap - 1) * 100;
  }

  /// Demand over capacity on the measure that governs, as a reading a screen
  /// can print without ever dividing by zero.
  ///
  /// A moment ratio only exists when the section has a moment at that axial.
  /// Above the axial capacity it has none, and dividing by it would put an
  /// infinity on the screen where the truth is a sentence: the axial alone is
  /// over. [DemandReadout.measured] says which of the two happened.
  DemandReadout demandAt(double mKNm, double nKN) {
    final uAxial = nKN / axialCapacityKN;
    final cap = momentCapacityAt(nKN);
    if (cap <= 1e-9) {
      // No moment capacity at this axial: the axial is the only measure there
      // is, and it is already over.
      return DemandReadout(
        inside: false,
        measured: DemandMeasure.axialOnly,
        utilisation: uAxial,
        overPct: (uAxial - 1) * 100,
      );
    }
    final uMoment = mKNm.abs() / cap;
    final axialGoverns = uAxial >= uMoment;
    final u = axialGoverns ? uAxial : uMoment;
    return DemandReadout(
      inside: u <= 1 + 1e-9,
      measured: axialGoverns ? DemandMeasure.axial : DemandMeasure.moment,
      utilisation: u,
      overPct: u <= 1 ? 0 : (u - 1) * 100,
    );
  }

  /// Demand over capacity, or null where there is nothing to divide by.
  double? utilisation(double mKNm, double nKN) {
    final r = demandAt(mKNm, nKN);
    return r.utilisation.isFinite ? r.utilisation : null;
  }
}

/// A change that would put a point back inside, with the numbers the change
/// would give - not an estimate.
class InteractionOption {
  const InteractionOption({
    required this.kind,
    required this.bMm,
    required this.hMm,
    required this.faceBars,
    required this.sideBars,
    required this.barCount,
    required this.axialCapacityKN,
    required this.momentCapacityKNm,
    required this.utilisation,
    required this.steelPct,
    required this.maxSteelPct,
    required this.cost,
  });

  /// 'steel' or 'section'.
  final String kind;
  final double bMm;
  final double hMm;
  final int faceBars;
  final int sideBars;
  final int barCount;
  final double axialCapacityKN;

  /// What the curve carries at the design axial after the change.
  final double momentCapacityKNm;

  /// Demand over capacity after the change. At or under 1 is inside.
  final double utilisation;

  /// The steel the change needs, and the ceiling it has to meet. A suggestion
  /// that carries the force on a ring the code does not allow is not a
  /// suggestion, and it says so.
  final double steelPct;
  final double maxSteelPct;

  bool get inside => utilisation <= 1 + 1e-9;

  bool get steelOverMax => steelPct > maxSteelPct + 1e-9;

  /// A change that would actually work: it carries the force and it can be
  /// built.
  bool get works => inside && !steelOverMax;

  /// What this change spends, as a fraction of the section it started from:
  /// concrete area for a bigger section, steel area for a heavier ring.
  ///
  /// The two are not the same material, so the fraction is what makes them
  /// comparable: 12% more concrete against 40% more steel is the sentence the
  /// engineer can act on, and the smaller of the two is the nearer answer to
  /// "which one costs less". It is not a price - there is no price list here -
  /// and the screen says so.
  final double cost;
}

/// What would bring this point inside, computed rather than guessed.
///
/// The search walks the two things he can change: the ring, two bars at a time,
/// and the section, one 50 mm step at a time. Each candidate is built and swept
/// like any other section, so a candidate that says "inside" has been drawn and
/// read, not assumed. Candidates that do not bring the point inside are
/// returned too, so the screen can say what does not work and by how much.
List<InteractionOption> optionsToFit({
  required ColumnSectionInput section,
  required double mKNm,
  required double nKN,
  required double maxDimMm,
  required double barDiaMm,
  required double maxSteelPct,
  int maxExtraBars = 16,
  int maxSectionSteps = 6,
}) {
  final out = <InteractionOption>[];

  InteractionOption optionFor(ColumnSectionInput s, String kind) {
    final curve = ColumnInteractionCurve.of(s);
    final cap = curve.momentCapacityAt(nKN);
    final util = nKN > curve.axialCapacityKN
        ? nKN / curve.axialCapacityKN
        : (cap <= 1e-9 ? (mKNm > 1e-9 ? double.infinity : 0.0) : mKNm / cap);
    return InteractionOption(
      kind: kind,
      bMm: s.depthMm,
      hMm: s.widthMm,
      faceBars: s.faceBars,
      sideBars: s.sideBars,
      barCount: s.barCount,
      axialCapacityKN: curve.axialCapacityKN,
      momentCapacityKNm: cap,
      utilisation: util,
      steelPct: s.steelAreaMm2 / s.grossAreaMm2 * 100,
      maxSteelPct: maxSteelPct,
      cost: kind == 'steel'
          ? s.steelAreaMm2 / section.steelAreaMm2 - 1
          : s.grossAreaMm2 / section.grossAreaMm2 - 1,
    );
  }

  // More steel on the same section: two bars at a time, laid out by the engine's
  // own rule (the extra bars are split between the faces in proportion to the
  // side lengths, corner bars counted once).
  final base = section.barCount;
  for (var extra = 2; extra <= maxExtraBars; extra += 2) {
    final total = base + extra;
    final ring = ringLayout(total);
    final s = section.withSection(faceBars: ring.$1, sideBars: ring.$2);
    final o = optionFor(s, 'steel');
    out.add(o);
    if (o.works) break;
  }

  // A bigger section, one grid step at a time on the smaller dimension and then
  // on both, which is the order the column screen sizes in.
  var b = section.depthMm;
  var h = section.widthMm;
  for (var step = 1; step <= maxSectionSteps; step++) {
    if (b <= h) {
      b = math.min(maxDimMm, b + 50);
    } else {
      h = math.min(maxDimMm, h + 50);
    }
    final s = section.withSection(depthMm: b, widthMm: h);
    final o = optionFor(s, 'section');
    out.add(o);
    if (o.works) break;
  }

  return out;
}

/// The suggestions in the order the question asks for: the ones that would
/// actually work first, cheapest first, and the ones that would not last.
///
/// "Which is nearer" is then the top row, which is a fact about the list rather
/// than a judgement the reader has to make by comparing four lines of numbers.
List<InteractionOption> rankOptions(
  List<InteractionOption> all, {
  int limit = 4,
}) {
  final list = [...all]
    ..sort((a, b) {
      if (a.works != b.works) return a.works ? -1 : 1;
      return a.cost.compareTo(b.cost);
    });
  return list.take(limit).toList();
}

/// The exponent in the code's load-contour method.
///
/// Table (6-12-ج), p.6-54, by the applied axial over the section's axial
/// capacity: 1.20 up to 0.40, 1.25 to 0.60, 1.30 to 0.80, 1.40 above it. Read on
/// the page, with Eq [6-47] beside it.
double contourExponentFor(double axialRatio) {
  if (!axialRatio.isFinite) return 1.40;
  if (axialRatio <= 0.40) return 1.20;
  if (axialRatio <= 0.60) return 1.25;
  if (axialRatio <= 0.80) return 1.30;
  return 1.40;
}

/// One Mx–My contour at a fixed axial, from the code's own load-contour method.
///
/// Cl. 6-4-6, p.6-54, Eq [6-47]:
///   (M_x / M'_x)^alpha_c + (M_y / M'_y)^alpha_c <= 1
/// with M'_x and M'_y what the section carries on each axis alone at that axial,
/// taken from the same curve the design uses, and alpha_c from Table (6-12-ج).
/// The design path's chord is the straight-line approximation of this same
/// inequality, so the two are drawn together rather than one instead of the
/// other.
class BiaxialContourAtN {
  const BiaxialContourAtN({
    required this.nKN,
    required this.axialRatio,
    required this.m0xKNm,
    required this.m0yKNm,
    required this.alpha,
    required this.points,
  });

  final double nKN;

  /// The applied axial over the section's axial capacity: what picks alpha_c.
  final double axialRatio;

  /// What the section carries on each axis alone at this axial.
  final double m0xKNm;
  final double m0yKNm;

  final double alpha;

  /// The contour, from the x axis round to the y axis: (Mx, My) in kN·m.
  final List<(double, double)> points;

  /// At or above the axial capacity there is no contour left: the section has
  /// nothing for a moment, and drawing a point at the origin would read as a
  /// section that carries zero rather than one the code does not allow.
  bool get degenerate => m0xKNm <= 1e-9 || m0yKNm <= 1e-9;
}

/// The contour at [nKN] for a section, both directions.
BiaxialContourAtN biaxialContourAtN(
  ColumnSectionInput section,
  double nKN, {
  int steps = 36,
}) {
  final curveX = ColumnInteractionCurve.of(section);
  final curveY = ColumnInteractionCurve.of(section.transposed);
  final m0x = curveX.momentCapacityAt(nKN);
  final m0y = curveY.momentCapacityAt(nKN);
  final cap = curveX.axialCapacityKN;
  final ratio = cap <= 1e-9 ? double.infinity : nKN / cap;
  final alpha = contourExponentFor(ratio);
  final points = <(double, double)>[];
  if (m0x > 1e-9 && m0y > 1e-9) {
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * math.pi / 2;
      // The contour in polar form: for each direction, the radius that lands on
      // the equality, so the polyline is the curve itself and not a guess at it.
      final c = math.cos(t).abs();
      final sn = math.sin(t).abs();
      final denom = math.pow(
        math.pow(c / m0x, alpha) + math.pow(sn / m0y, alpha),
        1 / alpha,
      );
      final r = denom <= 1e-12 ? 0.0 : 1 / denom.toDouble();
      points.add((r * c, r * sn));
    }
  }
  return BiaxialContourAtN(
    nKN: nKN,
    axialRatio: ratio,
    m0xKNm: m0x,
    m0yKNm: m0y,
    alpha: alpha,
    points: points,
  );
}

/// The ring for a given number of bars, split the way the engine splits it:
/// two bars on each face, the rest shared between the two pairs of faces in
/// proportion to their lengths.
(int, int) ringLayout(int total, {double bMm = 500, double hMm = 500}) {
  final extra = math.max(0, (total - 4) ~/ 2);
  final shareH = (extra * hMm / (bMm + hMm)).round();
  final barsH = 2 + shareH;
  final barsB = 2 + extra - shareH;
  return (barsB, barsH);
}

/// The ceiling on a column's longitudinal steel, and the clause it comes from.
///
/// ECP 203, cl. 6-4-7-b, p.6-55: 4% of the concrete section for an interior
/// column, 5% for an edge column, 6% for a corner one, and never more than 8%
/// at a lap splice. The limit follows the column's position, so it is read from
/// the row's own type and never written as one number.
///
/// The minimum is not here: the engine already applies it (0.80% of the
/// required section, and 0.60% of the actual section, `ColumnsConfig.muMin` and
/// `muActive`). The maximum is what the engine sizes without ever checking - at
/// 250x500 carrying 3794 kN it produced 48 bars, 7.72% of the section, and
/// called the row inside.
class SteelLimit {
  const SteelLimit({
    required this.pct,
    required this.maxPct,
    required this.type,
    this.minPct = 0.8,
    this.atLap = false,
  });

  /// The steel provided, per cent of the gross concrete section.
  final double pct;

  /// The ceiling, per cent of the gross concrete section.
  final double maxPct;

  /// The floor: ECP 203 cl. 6-4-7(a), p.6-55, 0.80% of the required concrete
  /// section and never less than 0.60% of the actual one. The code does not
  /// define the required section, and the recorded decision is that it is the
  /// actual one (the sheet takes the column's dimensions as the input), so the
  /// floor is 0.008 A_actual and the 0.006 term sits under it. A ring below it
  /// is not a design whatever the curve carries.
  final double minPct;

  /// The column's position, which is what the ceiling depends on.
  final ColumnType type;

  /// A lap splice region allows up to 8%, and no more.
  final bool atLap;

  /// ECP 203 cl. 6-4-7-b, p.6-55.
  static const String clause = '6-4-7-b';
  static const String page = 'p.6-55';

  /// 4% interior, 5% edge, 6% corner; 8% at a lap splice.
  static double maxPctFor(ColumnType type) => switch (type) {
    ColumnType.interior => 4.0,
    ColumnType.edge => 5.0,
    ColumnType.corner => 6.0,
    ColumnType.none => 4.0,
  };

  static String positionWord(ColumnType type) => switch (type) {
    ColumnType.interior => 'interior',
    ColumnType.edge => 'edge',
    ColumnType.corner => 'corner',
    ColumnType.none => 'interior',
  };

  bool get over => pct > maxPct + 1e-9;

  /// Steel under the code's floor. A different failure from [over], and it gets
  /// a different word: over is UNBUILDABLE, under is UNDER-MINIMUM.
  bool get under => pct < minPct - 1e-9;

  /// The floor, as the engine writes it: `max(0.008 A_required, 0.006 A_actual)`.
  /// Printed with the section's own numbers so the reader can check it.
  String get minSentence =>
      'steel ${pct.toStringAsFixed(2)}% under the ${minPct.toStringAsFixed(2)}% '
      'minimum (cl. 6-4-7(a), p.6-55)';

  /// Steel over the ceiling, as a multiple of it. Zero when inside.
  double get ratio => maxPct <= 1e-9 ? (pct > 0 ? 99 : 0) : pct / maxPct;

  /// The whole sentence, so the row's verdict and the screen cannot word it
  /// two ways.
  String get sentence =>
      'steel ${pct.toStringAsFixed(2)}% over the '
      '${maxPct.toStringAsFixed(0)}% ${positionWord(type)}-column maximum '
      '(cl. $clause, $page)';
}

/// The biaxial check at the design axial, in the ratios the screen plots.
///
/// The contour is the engine's own inequality, not a second one: the bending
/// check passes when mdX + beta (depthX / depthY) mdY is no larger than the
/// x capacity. Divided through by that capacity it is the straight chord the
/// chart draws, so the chart and the row cannot disagree.
class BiaxialContour {
  const BiaxialContour({
    required this.nKN,
    required this.mxKNm,
    required this.myKNm,
    required this.m0xKNm,
    required this.m0yKNm,
    required this.beta,
    required this.depthXMm,
    required this.depthYMm,
    required this.majorX,
  });

  /// The check exactly as the design path runs it: the same beta, the same
  /// major axis, the same two capacities. A chart built from this cannot
  /// disagree with the row it came from.
  factory BiaxialContour.of(ColumnGroupResult row, ColumnsConfig config) {
    final dPrime = config.coverMm + config.stirrupDiaMm + row.barDiaMm / 2;
    final depthX = row.bMm - 2 * dPrime;
    final depthY = row.hMm - 2 * dPrime;
    final beta = math.min(
      0.8,
      math.max(
        0.6,
        0.9 - row.puKN * 1000 / (row.bMm * row.hMm * config.fcu!) / 2,
      ),
    );
    return BiaxialContour(
      nKN: row.puKN,
      mxKNm: row.mdXKNm,
      myKNm: row.mdYKNm,
      m0xKNm: row.mCapXKNm,
      m0yKNm: row.mCapYKNm,
      beta: beta,
      depthXMm: depthX,
      depthYMm: depthY,
      majorX: row.mdXKNm / depthX > row.mdYKNm / depthY,
    );
  }

  final double nKN;
  final double mxKNm;
  final double myKNm;

  /// The moment each direction carries on its own at this axial.
  final double m0xKNm;
  final double m0yKNm;

  /// The limit his sheet adopts: 0.9 − R/2, clamped to 0.6…0.8.
  final double beta;
  final double depthXMm;
  final double depthYMm;

  /// Which direction the equivalent moment is built on: the one whose
  /// moment over depth is larger, exactly as the engine picks it.
  final bool majorX;

  double get mEqXKNm =>
      majorX ? mxKNm + beta * depthXMm / depthYMm * myKNm : mxKNm;

  double get mEqYKNm =>
      majorX ? myKNm : myKNm + beta * depthYMm / depthXMm * mxKNm;

  /// The plotted point: each demand over the capacity that direction carries
  /// on its own at this axial.
  double get ratioX => m0xKNm <= 1e-9 ? 0 : mxKNm / m0xKNm;
  double get ratioY => m0yKNm <= 1e-9 ? 0 : myKNm / m0yKNm;

  /// The chord's far end on the other axis, in the ratio space: the line the
  /// engine's inequality draws. On the major axis it runs from 1 to this.
  double get contourIntercept {
    if (majorX) {
      final k = beta * depthXMm / depthYMm * m0yKNm / math.max(m0xKNm, 1e-9);
      return k <= 1e-9 ? 1 : 1 / k;
    }
    final k = beta * depthYMm / depthXMm * m0xKNm / math.max(m0yKNm, 1e-9);
    return k <= 1e-9 ? 1 : 1 / k;
  }

  /// Demand over capacity on the engine's own measure: the larger of the two
  /// equivalent moments over their capacities. At or under 1 is inside.
  double get utilisation {
    // A capacity of zero is never divided by: the reading says the direction
    // has nothing left rather than an infinity.
    final x = m0xKNm <= 1e-9 ? (mxKNm > 0 ? 99.0 : 0.0) : mEqXKNm / m0xKNm;
    final y = m0yKNm <= 1e-9 ? (myKNm > 0 ? 99.0 : 0.0) : mEqYKNm / m0yKNm;
    final u = math.max(x, y);
    return u.isFinite ? u : 99.0;
  }

  bool get inside => utilisation <= 1 + 1e-9;

  /// How far outside the chord the point is, in per cent of the chord's own
  /// value at that ratio.
  double get outsidePct => inside ? 0 : (utilisation - 1) * 100;
}
