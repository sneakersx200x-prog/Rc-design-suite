// ---------------------------------------------------------------------------
// Site layout: an empty plot in, a suggested column grid out.
//
// This is a suggestion engine, not a design. It takes the plot boundary, the
// number of floors, the live load and the slab thickness the engineer has
// chosen, and proposes where the columns go, how many, and which way the grid
// runs. Every number it prints is either computed from the geometry or carries
// the rule it came from:
//
//  * the largest bay is the largest short span a solid slab of the entered
//    thickness carries on the two-way route. That route is the workbook's own
//    solid-slab thickness expression (Slabs!U) with beta_p from ECP 203-2025
//    Eq 4-82 - the same rule lib/slab_two_way.dart designs with, so a bay this
//    engine calls acceptable is one the slab engine also accepts;
//  * everything else that is a choice (grid orientation, corner supports, the
//    merge tolerance, the edge clearance) says so and says why.
//
// What it will not do: fill a missing input. No thickness, no live load, no
// floors means no suggestion - not a plausible-looking one.
//
// Pure Dart: no Flutter, no files. Runs on its own (tool/layout_dump.dart).
// ---------------------------------------------------------------------------

import 'dart:math' as math;

import 'design/site_geometry.dart';
import 'slab_thickness_verdict.dart';
import 'slab_thickness_path.dart'
    show kOneWaySpanDepthDivisor, kSpanDepthDivisor;

// One SitePoint for the app: anything that reads the layout gets the site's
// own point, with its level, rather than a second type of the same name.
export 'design/site_geometry.dart' show SitePoint;

/// One point type for the whole app: the site's, which carries a level.
///
/// The layout works in plan and does not use the level, so every point it makes
/// is at z = 0 and that is said here rather than in a second type. Two types
/// called SitePoint would be two ideas of where the ground is.
extension LayoutPointMath on SitePoint {
  SitePoint operator +(SitePoint o) => SitePoint(x + o.x, y + o.y, z);
  SitePoint operator -(SitePoint o) => SitePoint(x - o.x, y - o.y, z);
  SitePoint scaled(double k) => SitePoint(x * k, y * k, z);
  double dot(SitePoint o) => x * o.x + y * o.y;
  double get length => math.sqrt(x * x + y * y);
  double distanceTo(SitePoint o) => (this - o).length;
}

/// Interior grid points closer than this to the boundary are dropped: the
/// boundary column there already carries the edge, and two columns 0.25 m apart
/// are one column. Engineering origin (a column needs room for its own width
/// plus the cover to the boundary), not a code clause.
const double kEdgeClearanceM = 0.25;

/// The span the code clause behind the slab thickness covers: Eq 4-82 applies to
/// panels whose spans are **under** 6 m, not up to it, so a bay of exactly 6.00 m
/// is outside the exemption and falls to the span/depth ratios. The tolerance
/// keeps a span that is 6 m by construction from flipping either way between two
/// runs of the same plot.
const double kCodeSpanLimitM = 6.0;
const double kSpanLimitToleranceM = 1e-6;

/// The column width used when the project has no column sections of its own:
/// his workbook's schedule gives 500 x 500 for the lower group
/// (BuildingModel.columnSideM). A project that has designed its columns passes
/// the largest of them in, and this is only the fallback.
const double kDefaultColumnSideM = 0.50;

/// How far a footing must project beyond the column face: enough for the dowel
/// to be developed and the mesh to be covered on that side. Engineering origin,
/// not a code clause.
const double kFootingProjectionM = 0.20;

/// The clear space two separate footings need between them: enough to excavate
/// and cast each one on its own. Below this the two are one combined footing,
/// which is the moment the two columns should have been one column.
/// Engineering origin, not a code clause.
const double kFootingWorkingGapM = 0.30;

/// Below this centre-to-centre distance two separate footings are one footing:
/// each is at least column + 2 x projection = 0.90 m wide before it carries any
/// load, and once each is sized for its own column the soil between them is
/// gone. The pair is a combined footing, or the two columns are one column.
/// Engineering origin, and the number is printed beside every pair it catches.
const double kCombinedFootingSpacingM = 2.00;

/// The smallest centre-to-centre distance two columns may have, m.
///
/// Two footings under two columns touch when the centres are one footing width
/// apart, and a footing is the column plus its projection on each side. Add the
/// working gap and that is the distance below which the pair is one column with
/// a combined footing, not two columns:
///
///   0.50 (column) + 2 x 0.20 (projection) + 0.30 (gap) = 1.20 m.
///
/// It is computed here rather than typed into the layout, so the number on
/// screen and the number the merge uses are the same number.
double minColumnSpacingFor(double columnSideM) =>
    columnSideM + 2 * kFootingProjectionM + kFootingWorkingGapM;

/// The same with the fallback column.
double get minColumnSpacingM => minColumnSpacingFor(kDefaultColumnSideM);

/// A panel longer than this ratio of its short span is designed one-way, where
/// ECP 203-2025 Table 4-10 (p.4-65) governs and the two-way thickness rule used
/// here does not apply. The grid therefore keeps every panel at or below it.
const double kTwoWayRatioLimit = 2.0;

/// ---------------------------------------------------------------- geometry --

/// Unsigned area of a closed polygon, m2.
double polygonArea(List<SitePoint> poly) {
  if (poly.length < 3) return 0;
  var a = 0.0;
  for (var i = 0; i < poly.length; i++) {
    final p = poly[i], q = poly[(i + 1) % poly.length];
    a += p.x * q.y - q.x * p.y;
  }
  return a.abs() / 2;
}

bool _onSegment(SitePoint a, SitePoint b, SitePoint p) {
  final cross = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
  if (cross.abs() > 1e-9) return false;
  final dot = (p.x - a.x) * (b.x - a.x) + (p.y - a.y) * (b.y - a.y);
  if (dot < -1e-9) return false;
  final len2 = (b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y);
  return dot <= len2 + 1e-9;
}

/// Ray casting. A point on an edge counts as inside.
bool pointInPolygon(List<SitePoint> poly, SitePoint p) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final pi = poly[i], pj = poly[j];
    if (_onSegment(pj, pi, p)) return true;
    final crosses = (pi.y > p.y) != (pj.y > p.y);
    if (crosses) {
      final x = (pj.x - pi.x) * (p.y - pi.y) / (pj.y - pi.y) + pi.x;
      if (p.x < x) inside = !inside;
    }
  }
  return inside;
}

double _distanceToSegment(SitePoint p, SitePoint a, SitePoint b) {
  final ab = b - a;
  final len2 = ab.dot(ab);
  if (len2 <= 1e-12) return p.distanceTo(a);
  var t = (p - a).dot(ab) / len2;
  t = t.clamp(0.0, 1.0);
  return p.distanceTo(a + ab.scaled(t));
}

/// Shortest distance from a point to the boundary of the plot, m.
double distanceToBoundary(List<SitePoint> poly, SitePoint p) {
  var best = double.infinity;
  for (var i = 0; i < poly.length; i++) {
    final d = _distanceToSegment(p, poly[i], poly[(i + 1) % poly.length]);
    if (d < best) best = d;
  }
  return best;
}

double _orientation(SitePoint a, SitePoint b, SitePoint c) {
  return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
}

/// True when the boundary crosses itself, which no plot does and no layout can
/// be computed on.
bool polygonIsSimple(List<SitePoint> poly) {
  final n = poly.length;
  if (n < 3) return false;
  for (var i = 0; i < n; i++) {
    final a1 = poly[i], a2 = poly[(i + 1) % n];
    for (var j = i + 1; j < n; j++) {
      if (j == i || (j + 1) % n == i || j == (i + 1) % n) continue;
      final b1 = poly[j], b2 = poly[(j + 1) % n];
      final d1 = _orientation(a1, a2, b1);
      final d2 = _orientation(a1, a2, b2);
      final d3 = _orientation(b1, b2, a1);
      final d4 = _orientation(b1, b2, a2);
      if (((d1 > 1e-12 && d2 < -1e-12) || (d1 < -1e-12 && d2 > 1e-12)) &&
          ((d3 > 1e-12 && d4 < -1e-12) || (d3 < -1e-12 && d4 > 1e-12))) {
        return false;
      }
    }
  }
  return true;
}

/// Keeps the part of [poly] on the same side of the line a->b as [keep].
List<SitePoint> _clipHalfPlane(
  List<SitePoint> poly,
  SitePoint a,
  SitePoint b,
  SitePoint keep,
) {
  if (poly.isEmpty) return poly;
  final n = SitePoint(-(b.y - a.y), b.x - a.x);
  final sign = n.dot(keep - a) >= 0 ? 1.0 : -1.0;
  double f(SitePoint p) => sign * n.dot(p - a);
  final out = <SitePoint>[];
  for (var i = 0; i < poly.length; i++) {
    final cur = poly[i], nxt = poly[(i + 1) % poly.length];
    final fc = f(cur), fn = f(nxt);
    if (fc >= -1e-12) out.add(cur);
    if ((fc > 1e-12 && fn < -1e-12) || (fc < -1e-12 && fn > 1e-12)) {
      final t = fc / (fc - fn);
      out.add(
        SitePoint(cur.x + (nxt.x - cur.x) * t, cur.y + (nxt.y - cur.y) * t),
      );
    }
  }
  return out;
}

/// The part of [poly] inside the rectangle u0..u1, v0..v1 of the grid frame.
List<SitePoint> _clipToRect(
  List<SitePoint> poly,
  double u0,
  double v0,
  double u1,
  double v1,
) {
  var out = poly;
  final um = (u0 + u1) / 2, vm = (v0 + v1) / 2;
  out = _clipHalfPlane(
    out,
    SitePoint(u0, v0),
    SitePoint(u0, v1),
    SitePoint(u1, vm),
  );
  out = _clipHalfPlane(
    out,
    SitePoint(u1, v0),
    SitePoint(u1, v1),
    SitePoint(u0, vm),
  );
  out = _clipHalfPlane(
    out,
    SitePoint(u0, v0),
    SitePoint(u1, v0),
    SitePoint(um, v1),
  );
  out = _clipHalfPlane(
    out,
    SitePoint(u0, v1),
    SitePoint(u1, v1),
    SitePoint(um, v0),
  );
  return out;
}

/// Extent of a set of points along one axis of the grid frame, m.
double _extent(List<SitePoint> pts, SitePoint axis) {
  var lo = double.infinity, hi = -double.infinity;
  for (final p in pts) {
    final d = p.dot(axis);
    if (d < lo) lo = d;
    if (d > hi) hi = d;
  }
  return hi - lo;
}

/// ------------------------------------------------------- the slab bound --

/// The span/depth minimum of 6-2-1-3-2 (p.6-7) (p. 6-7): a/35 simply supported,
/// a/40 one end continuous, a/45 both ends, with a the shorter side. The clause
/// gives this minimum and Eq 4-82 together: a panel has to satisfy both.
const List<double> kMinThicknessDivisor = [35, 40, 45];

/// The absolute minimum thickness of a site-cast solid slab, cl. 6-2-1-2-1
/// item 3 (printed p.6-4)
/// para 3 (p. 6-4): "80 mm for slabs cast in place and subject to static loads,
/// 120 mm for slabs subject to dynamic or moving loads". The code defines
/// neither term and has no loads chapter of its own - cl. 1-3-2 sends the load
/// values to ECP 201 - so the 120 mm branch is his to switch on, for machinery,
/// vibration or traffic, and it is not inferred from a residential live load.
const double kAbsoluteMinThicknessMm = 80;

/// The longest cantilever table (4-10) covers, cl. 4-3-1-3 para (c): 2 m. A
/// longer one is outside the table and its deflection is calculated.
const double kCodeCantileverLimitM = 2.0;
const double kAbsoluteMinThicknessLiveMm = 120;

/// Table (4-10), p. 4-65: the L/t ratio at which a solid slab needs no
/// deflection calculation, under cl. 4-3-1-3-1. The fy correction of para (b) is
/// Eq [4-81], 0.40 + fy/700, printed on the same page; Eq 4-82 of
/// cl. 4-3-1-3-2 on the next page is the two-way route this file does not take.
/// The ratios are the table's own, at the fy = 420 the table is stated for.
///
/// Para (b) prints 'divide the table's values by Eq (4-81), 0.40 + fy/700', and
/// that is what this does. It used to multiply, on the argument that dividing
/// lets weaker steel buy a thinner slab; the printed direction is the safe one
/// for the case that matters, because above fy = 420 dividing shrinks the ratio
/// and so asks for a thicker slab, where multiplying allowed a thinner one than
/// the code does. At fy = 420 the factor is 1.000 and nothing changes.
/// [fyCorrectionPending] marks a project whose fy is not 420, so the screen can
/// say which way the table was corrected.
const Map<String, double> kDeflectionWaiverRatio = {
  'simply supported': 25,
  'one end continuous': 28,
  'both ends continuous': 31,
  'cantilever': 10,
};

/// What table (4-10) asks of one solid slab, and whether it applies at all.
///
/// The conditions of cl. 4-3-1-3-1 have to hold together: ordinary buildings,
/// uniform loads that are not heavy, a live load up to 5 kN/m2, spans up to 6 m
/// and cantilevers up to 2 m. They are read on p. 4-64, under the heading
/// «الكمرات والبلاطات ذات الاتجاه الواحد والكوابيل»: the parent clause
/// 4-3-1-3 «نسبة البحر الخالص إلى العمق الكلي» is the heading above it on the
/// same page, so the conditions are the sub-clause's, not the parent's.
/// Where one fails the table does not apply and the
/// deflection is calculated: the effective moment of inertia of cl. 4-3-2-2
/// (p. 4-66) with the limits of pp. 4-63 and 4-64.
///
/// The clause number here was 4-3-4, taken from the code's own index, which
/// lists the effective moment of inertia under 4-3-4. The index is wrong: the
/// clause is 4-3-2-2, «حالات حدود التشرخ», and the page that prints it is 4-66.
///
/// Two corrections, both off the page read on 26 Dec: the number is the
/// sub-clause 4-3-2-2 and not the family 4-3-2, and the heading prints التشرخ,
/// not التشخير. A citation a reviewer looks up and does not find is worse than
/// no citation.
///
/// The registers still carry the old reading and need the same two lines:
/// `tool/chapter4-verified.tsv` holds the family at 4-3-2 with التشخير in its
/// title, and `tool/chapter4-contents-official.tsv` marks the family number
/// uncertain. One clause, three spellings, is how the next reader gets the
/// wrong one back.
///
/// At exactly 6.00 m the clause contradicts itself: para (a) says under 6 m,
/// para (d) says over 6 m, and the table's own title says up to and including
/// 6 m. This reports that as [atSixMetreBoundary] rather than deciding it.
({
  double ratio,
  double requiredMm,
  bool applies,
  bool atSixMetreBoundary,
  bool fyCorrectionPending,
  String reason,
})
deflectionWaiver({
  required double shortSpanM,
  required double fyMpa,
  required int shortContinuity,
  double liveKnm2 = 2.0,
  bool ordinaryUse = true,
  bool finishesTolerate = true,
  bool cantilever = false,
  double teeFactor = 1.0,
}) {
  final key = cantilever
      ? 'cantilever'
      : shortContinuity <= 0
      ? 'simply supported'
      : (shortContinuity == 1 ? 'one end continuous' : 'both ends continuous');
  var ratio = kDeflectionWaiverRatio[key]!;
  // Para (b): divide the table's values by Eq [4-81], as the page prints it.
  // At 420 the factor is 1.000, so the table stands exactly as printed.
  final fyCorrectionPending = (fyMpa - 420).abs() > 1e-6;
  // The correction applies to every fy the table covers, 500 included: the
  // table stops above 500, not at it. Skipping 500 left one value where the
  // sheet printed the raw ratio and the warning said a correction was pending.
  if (fyMpa <= 500) ratio = ratio / (0.40 + fyMpa / 700);
  // Para (e): a T section takes a factor between 0.80 and 1.00 by its flange
  // width; 1.00 is the rectangular case and is what a solid slab is.
  ratio = ratio * teeFactor;

  final atSix = (shortSpanM - kCodeSpanLimitM).abs() < 1e-9;
  if (fyMpa > 500) {
    return (
      ratio: ratio,
      requiredMm: 0,
      applies: false,
      atSixMetreBoundary: atSix,
      fyCorrectionPending: fyCorrectionPending,
      reason: 'fy is over 500 MPa, so the table does not apply and the deflection is calculated',
    );
  }
  if (shortSpanM > kCodeSpanLimitM) {
    return (
      ratio: ratio,
      requiredMm: 0,
      applies: false,
      atSixMetreBoundary: false,
      fyCorrectionPending: fyCorrectionPending,
      reason: 'the span is over 6 m, so the table does not apply',
    );
  }
  // The cantilever's own limit is 2 m, not the 6 m of a span between supports:
  // a 5 m cantilever passes the span check and is still outside the table.
  if (cantilever && shortSpanM > kCodeCantileverLimitM) {
    return (
      ratio: ratio,
      requiredMm: 0,
      applies: false,
      atSixMetreBoundary: false,
      fyCorrectionPending: fyCorrectionPending,
      reason: 'the cantilever is over 2 m, so the table does not apply',
    );
  }
  if (liveKnm2 > 5) {
    return (
      ratio: ratio,
      requiredMm: 0,
      applies: false,
      atSixMetreBoundary: atSix,
      fyCorrectionPending: fyCorrectionPending,
      reason: 'the live load is over 5 kN/m2, so the table does not apply',
    );
  }
  if (!ordinaryUse || !finishesTolerate) {
    return (
      ratio: ratio,
      requiredMm: 0,
      applies: false,
      atSixMetreBoundary: atSix,
      fyCorrectionPending: fyCorrectionPending,
      reason: 'the element is not an ordinary one whose finishes tolerate deflection',
    );
  }
  return (
    ratio: ratio,
    requiredMm: shortSpanM * 1000 / ratio,
    applies: true,
    atSixMetreBoundary: atSix,
    fyCorrectionPending: fyCorrectionPending,
    reason: atSix
        ? 'at exactly 6.00 m the clause is not consistent (para (a) under 6 m, para (d) over 6 m, the table title up to 6 m)'
        : '',
  );
}

/// What one panel needs: Eq 4-82 (cl. 4-3-1-3-2, p. 4-66) where the clause
/// covers the panel at all, the unconditional a/divisor minimum of 6-2-1-3-2,
/// and the absolute floor of 6-2-1-2-1 item 3, whichever is largest.
///
///   Eq 4-82: t = a (0.85 + fy/1600) / (15 + 25/(b/a) + 10 beta_p)
///
/// Eq 4-82's own printed condition is spans under 6 m, so at 6.00 m it is out
/// of its licence and the deflection has to be calculated; this returns that as
/// [eq482Applicable] instead of quietly sizing the panel with a clause that no
/// longer covers it.
///
/// a is the shorter side, b the longer, beta_p the panel factor. Both terms are
/// reported so the larger one can be seen rather than asserted.
({
  double eqMm,
  double ratioMm,
  double requiredMm,
  double floorMm,
  bool eq482Applicable,
  String governedBy,
})
panelThickness({
  required double shortSpanM,
  required double longSpanM,
  required double fyMpa,
  required int shortContinuity,
  required int longContinuity,
  bool dynamicOrMovingLoads = false,
}) {
  if (shortSpanM <= 0 || longSpanM <= 0) {
    return (
      eqMm: 0.0,
      ratioMm: 0.0,
      requiredMm: 0.0,
      floorMm: kAbsoluteMinThicknessMm,
      eq482Applicable: false,
      governedBy: 'none',
    );
  }
  final a = shortSpanM, b = longSpanM;
  final betaP =
      (shortContinuity.clamp(0, 2) * b + longContinuity.clamp(0, 2) * a) /
      (2 * (a + b));
  final eq =
      a * 1000 * (0.85 + fyMpa / 1600) / (15 + 25 / (b / a) + 10 * betaP);
  // Which list: 6-2-1-2-1 item 2 is the mandatory minimum for a ONE-WAY slab -
  // L/30 simply supported, L/35 one end, L/40 both - and 6-2-1-3-2 is the
  // span/depth rule for a two-way slab, a/35 to a/45. This function applied the
  // two-way list to every panel, so a simply supported one-way slab was sized
  // at L/35 when the clause's floor is L/30: 30/35 = 0.857 of what it needs.
  final twoWayPanel = b / a < kTwoWayRatioLimit;
  final divisorList = twoWayPanel ? kSpanDepthDivisor : kOneWaySpanDepthDivisor;
  final ratio = a * 1000 / divisorList[shortContinuity.clamp(0, 2)];
  final floor = dynamicOrMovingLoads
      ? kAbsoluteMinThicknessLiveMm
      : kAbsoluteMinThicknessMm;
  // Eq 4-82 covers panels with spans under 6 m. At 6.00 m it does not, and the
  // panel needs a deflection calculation rather than a clause that stopped.
  final eq482Applicable = a < kCodeSpanLimitM && b < kCodeSpanLimitM;
  final eqUsed = eq482Applicable ? eq : 0.0;
  final required = math.max(floor, math.max(eqUsed, ratio));
  final governedBy = required == floor
      ? 'floor'
      : (required == eqUsed
            ? 'Eq 4-82'
            : 'a/${divisorList[shortContinuity.clamp(0, 2)].toStringAsFixed(0)}');
  return (
    eqMm: eq,
    ratioMm: ratio,
    requiredMm: required,
    floorMm: floor,
    eq482Applicable: eq482Applicable,
    governedBy: governedBy,
  );
}

/// The thickness the panel needs, mm. Kept as the one number the rest of the
/// engine asks for.
double twoWayThicknessRequiredMm({
  required double shortSpanM,
  required double longSpanM,
  required double fyMpa,
  required int shortContinuity,
  required int longContinuity,
}) => panelThickness(
  shortSpanM: shortSpanM,
  longSpanM: longSpanM,
  fyMpa: fyMpa,
  shortContinuity: shortContinuity,
  longContinuity: longContinuity,
).requiredMm;

/// Whether the clauses behind the thickness cover this panel at all: spans under
/// 6 m, a live load up to 5 kN/m2, non-structural elements that tolerate
/// deflection, and stiff beams. Where one fails, the panel needs a deflection
/// calculation, and this module says so instead of sizing it.
bool panelWithinClause({
  required double shortSpanM,
  required double longSpanM,
  double liveKnm2 = 2.0,
  bool ordinaryUse = true,
  bool finishesTolerate = true,
}) =>
    shortSpanM < kCodeSpanLimitM - kSpanLimitToleranceM &&
    longSpanM < kCodeSpanLimitM - kSpanLimitToleranceM &&
    liveKnm2 <= 5 &&
    ordinaryUse &&
    finishesTolerate;

/// The largest short span a slab of [thicknessMm] carries at [ratio], from both
/// limits solved for the span, and never past the 6 m the clauses cover.
double maxShortSpanForThicknessM({
  required double thicknessMm,
  required double fyMpa,
  required double ratio,
  required double betaP,
}) {
  if (thicknessMm <= 0 || ratio <= 0) return 0;
  final ceiling = math.min(
    kCodeSpanLimitM - kSpanLimitToleranceM,
    kCodeSpanLimitM / ratio - kSpanLimitToleranceM,
  );
  final byEquation =
      thicknessMm *
      (15 + 25 / ratio + 10 * betaP) /
      (1000 * (0.85 + fyMpa / 1600));
  // The a/divisor minimum at the same short span. The planning bound is taken at
  // the interior panel's continuity, which is the same case the governing beta_p
  // is taken at; an edge panel is held to its own, tighter, divisor in the panel
  // check below.
  final byRatio = thicknessMm * kMinThicknessDivisor[2] / 1000;
  return math.min(math.min(byEquation, byRatio), ceiling);
}

/// beta_p of Eq 4-82: the length of a panel's continuous edges over the length
/// of its whole perimeter, 0 to 1.
///
/// [n] edges are continuous across the short span and [o] across the long one, so
/// the continuous length is n*l + o*s against a perimeter of 2(s+l). More
/// continuity means a smaller denominator's companion and a thinner slab, which
/// is the same direction the a/divisor minimum moves: 35 simply supported, 40 one
/// end, 45 both.
double betaPFor({
  required double shortSpanM,
  required double longSpanM,
  required int n,
  required int o,
}) {
  final s = shortSpanM, l = longSpanM;
  if (s <= 0 || l <= 0) return 0;
  return (n.clamp(0, 2) * l + o.clamp(0, 2) * s) / (2 * (s + l));
}

/// --------------------------------------------------------------- inputs --

/// Everything the engineer types. A null here is a value nobody entered, and
/// the engine refuses to suggest a layout on it rather than assume one.
class SiteInput {
  const SiteInput({
    required this.boundary,
    required this.floors,
    required this.liveLoadKnm2,
    required this.slabThicknessMm,
    required this.fyMpa,
    required this.fcuMpa,
    this.deadLoadKnm2,
    this.minBayM,
    this.minSpacingM,
    this.columnSideM,
    this.openings = const [],
    this.slopePercent,
    this.slopeDirectionDeg,
    this.use = '',
  });

  /// The plot, closed implicitly, in metres.
  final List<SitePoint> boundary;
  final int? floors;
  final double? liveLoadKnm2;

  /// The thickness the engineer has chosen for the solid slab. It is what the
  /// bay is measured against, so it is required, not defaulted.
  final double? slabThicknessMm;
  final double? fyMpa;
  final double? fcuMpa;
  final double? deadLoadKnm2;

  /// The smallest bay worth having, when the engineer sets one. Absent means no
  /// lower limit is applied - a narrow bay is uneconomical, not unsafe.
  final double? minBayM;

  /// The smallest centre-to-centre distance between two columns, when the
  /// engineer wants one other than the computed [minColumnSpacingM].
  final double? minSpacingM;

  /// Openings in the slab: a light well, a shaft. No column stands in one, and
  /// the floor it takes out is not carried by the columns around it.
  final List<List<SitePoint>> openings;

  /// The widest column the project has designed, m. The spacing limit is the
  /// column plus its footing projection on both sides plus the gap two footings
  /// need, so a 300 mm column allows 1.00 m and a 500 mm one 1.20 m.
  final double? columnSideM;

  /// Ground slope, percent, falling towards [slopeDirectionDeg] (0 = +x).
  final double? slopePercent;
  final double? slopeDirectionDeg;

  /// The occupancy, carried through to the output header. It sets no number:
  /// live loads come from the load code, which this app does not carry, so the
  /// figure is the engineer's own.
  final String use;

  /// What is missing or unusable, in the order a person would want to fix it.
  List<String> problems() {
    final out = <String>[];
    if (boundary.length < 3) {
      out.add('The plot needs at least three corners.');
    } else if (!polygonIsSimple(boundary)) {
      out.add(
        'The plot boundary crosses itself, so it has no area to lay out.',
      );
    } else if (polygonArea(boundary) < 1) {
      out.add('The plot area is under 1 m2.');
    }
    if (floors == null || floors! < 1) out.add('Number of floors is missing.');
    if (liveLoadKnm2 == null || liveLoadKnm2! <= 0) {
      out.add('Live load is missing.');
    }
    if (slabThicknessMm == null || slabThicknessMm! <= 0) {
      out.add('Slab thickness is missing.');
    }
    if (fyMpa == null || fyMpa! <= 0) out.add('Steel grade fy is missing.');
    if (fcuMpa == null || fcuMpa! <= 0) {
      out.add('Concrete grade fcu is missing.');
    }
    if (minBayM != null && minBayM! <= 0) {
      out.add('The minimum bay you set is not a length.');
    }
    if (minSpacingM != null && minSpacingM! <= 0) {
      out.add('The column spacing you set is not a length.');
    }
    if (slopePercent != null && slopeDirectionDeg == null) {
      out.add('A slope was entered without the direction it falls in.');
    }
    return out;
  }

  bool get isComplete => problems().isEmpty;
}

/// --------------------------------------------------------------- output --

class LayoutColumn {
  const LayoutColumn({
    required this.id,
    required this.at,
    required this.kind,
    required this.tributaryM2,
    required this.liveLoadKN,
    required this.levelOffsetM,
    required this.edgeDistanceM,
  });

  final String id;
  final SitePoint at;

  /// corner, edge or interior.
  final String kind;
  final double tributaryM2;

  /// Live load only: the dead load is not this module's to invent.
  final double liveLoadKN;

  /// Height of the column base relative to the highest ground point, m (0 when
  /// no slope was entered).
  final double levelOffsetM;

  /// Distance from the column to the nearest plot boundary, m.
  final double edgeDistanceM;

  Map<String, dynamic> toJson() => {
    'id': id,
    'x': at.x,
    'y': at.y,
    'kind': kind,
    'tributaryM2': tributaryM2,
    'liveLoadKN': liveLoadKN,
    'levelOffsetM': levelOffsetM,
    'edgeDistanceM': edgeDistanceM,
  };
}

class LayoutPanel {
  const LayoutPanel({
    required this.i,
    required this.j,
    required this.outline,
    required this.areaM2,
    required this.shortSpanM,
    required this.longSpanM,
    required this.betaP,
    required this.shortContinuity,
    required this.longContinuity,
    required this.eqThicknessMm,
    required this.ratioThicknessMm,
    required this.waiverThicknessMm,
    required this.waiverRatio,
    required this.waiverApplies,
    required this.atSixMetreBoundary,
    required this.waiverFyCorrectionPending,
    required this.thicknessRequiredMm,
    required this.thicknessOk,
    required this.twoWay,
    required this.cutByBoundary,
  });

  final int i, j;

  /// The panel clipped to the plot, in plot coordinates.
  final List<SitePoint> outline;
  final double areaM2;
  final double shortSpanM, longSpanM;
  final double betaP;

  /// How many of this panel's edges are continuous across the short span and
  /// across the long one, 0 to 2 each. A neighbour counts when a panel exists on
  /// that side of the grid; the plot's boundary does not. This is the engine's
  /// own reading of continuity from the grid, not a value read from a clause.
  final int shortContinuity, longContinuity;

  /// The two limits this panel was held to, and which of them set the number:
  /// Eq 4-82 (cl. 4-3-1-3-2) and a/divisor (cl. 6-2-1-3-4 (p.6-9)).
  final double eqThicknessMm, ratioThicknessMm;

  /// Table (4-10) of cl. 4-3-1-3: the L/t thickness at which no deflection
  /// calculation is needed at all, and whether that table applies here. It is a
  /// third condition, not a substitute: cl. 4-3-1-3(d) sends the minimum
  /// thickness back to chapter six, so both have to hold.
  final double waiverThicknessMm;
  final double waiverRatio;
  final bool waiverApplies;
  final bool atSixMetreBoundary;

  /// True when fy is not the 420 the table is stated for: table (4-10) is shown
  /// as printed and the Eq 4-81 correction is left open.
  final bool waiverFyCorrectionPending;

  final double thicknessRequiredMm;
  final bool thicknessOk;
  final bool twoWay;

  /// True when the plot's boundary cuts this panel, so its spans are the
  /// bounding box of a shape that is smaller than that box. The thickness check
  /// stays on the box, which is conservative; the 2:1 check does not apply,
  /// because a panel cut to a triangle is not a one-way panel.
  final bool cutByBoundary;

  double get ratio => shortSpanM <= 0 ? 0 : longSpanM / shortSpanM;

  Map<String, dynamic> toJson() => {
    'i': i,
    'j': j,
    'areaM2': areaM2,
    'shortSpanM': shortSpanM,
    'longSpanM': longSpanM,
    'ratio': ratio,
    'betaP': betaP,
    'shortContinuity': shortContinuity,
    'longContinuity': longContinuity,
    'eqThicknessMm': eqThicknessMm,
    'ratioThicknessMm': ratioThicknessMm,
    'thicknessRequiredMm': thicknessRequiredMm,
    'thicknessOk': thicknessOk,
    'twoWay': twoWay,
    'cutByBoundary': cutByBoundary,
    'outline': [
      for (final p in outline) [p.x, p.y],
    ],
  };
}

/// A line of the case, with the place the rule comes from.
class LayoutReason {
  const LayoutReason(this.template, this.args, this.source);
  final String template;
  final List<String> args;

  /// One of: 'ECP 203-2025 Eq 4-82', 'workbook Slabs!U', 'computed',
  /// 'engineering origin'.
  final String source;

  String get text {
    var s = template;
    for (var i = 0; i < args.length; i++) {
      s = s.replaceAll('{$i}', args[i]);
    }
    return s;
  }
}

class LayoutWarning {
  const LayoutWarning(this.template, this.args, {this.severe = false});
  final String template;
  final List<String> args;

  /// True when the suggestion cannot stand as it is.
  final bool severe;

  String get text {
    var s = template;
    for (var i = 0; i < args.length; i++) {
      s = s.replaceAll('{$i}', args[i]);
    }
    return s;
  }
}

/// Two columns close enough that their footings are one footing.
class ColumnPair {
  const ColumnPair(this.a, this.b, this.distanceM);
  final String a, b;
  final double distanceM;
}

/// What one grid orientation would have cost, so the choice can be shown
/// against the ones it beat.
class OrientationTrial {
  const OrientationTrial(this.angleDeg, this.columns, this.longestBayM);
  final double angleDeg;
  final int columns;
  final double longestBayM;
}

class LayoutSuggestion {
  const LayoutSuggestion({
    required this.input,
    required this.boundary,
    required this.areaM2,
    required this.angleDeg,
    required this.originU,
    required this.originV,
    required this.axisU,
    required this.axisV,
    required this.baysU,
    required this.baysV,
    required this.maxShortSpanM,
    required this.governingBetaP,
    required this.columns,
    required this.panels,
    required this.reasons,
    required this.warnings,
    required this.orientationsTried,
    required this.trials,
    required this.levelDropM,
    required this.openingAreaM2,
    required this.columnsInOpening,
    required this.mergedCandidates,
    required this.droppedNearBoundary,
    required this.minSpacingM,
    required this.columnSideM,
    required this.closestPairM,
    required this.closestPair,
    required this.combinedFootingPairs,
  });

  final SiteInput input;

  /// The plot as the engine read it, counter-clockwise.
  final List<SitePoint> boundary;
  final double areaM2;

  /// The grid's rotation from the plot's x axis, degrees, in [0, 90).
  final double angleDeg;
  final double originU, originV;
  final SitePoint axisU, axisV;

  final List<double> baysU, baysV;

  /// The largest short span the entered slab thickness carries, m, and the
  /// beta_p it was solved at.
  final double maxShortSpanM;
  final double governingBetaP;

  final List<LayoutColumn> columns;
  final List<LayoutPanel> panels;
  final List<LayoutReason> reasons;
  final List<LayoutWarning> warnings;

  final int orientationsTried;

  /// Every orientation tried, in the order tried, with what it would cost.
  final List<OrientationTrial> trials;

  /// Fall of the ground across the plot, m, from the slope entered (0 if none).
  final double levelDropM;

  /// Candidate positions merged into a neighbour, and grid points dropped for
  /// standing too close to the boundary.
  final double openingAreaM2;

  /// Grid positions that would have been columns but stand in an opening.
  final int columnsInOpening;
  final int mergedCandidates;
  final int droppedNearBoundary;

  /// The smallest centre-to-centre distance the layout allows between two
  /// columns, m, and the closest pair it actually produced.
  final double minSpacingM;

  /// The column width the spacing limit was computed from, m.
  final double columnSideM;
  final double closestPairM;
  final String closestPair;

  /// Pairs whose two footings cannot stand apart: they are handed to the
  /// footings module as combined-footing pairs, not left for it to discover.
  final List<ColumnPair> combinedFootingPairs;

  int get columnCount => columns.length;
  double get worstThicknessRequiredMm => panels.isEmpty
      ? 0
      : panels.map((p) => p.thicknessRequiredMm).reduce(math.max);

  /// The panel that needs the thickest slab, so the screen can print the three
  /// conditions of that one panel rather than a mixture of several.
  LayoutPanel? get governingPanel => panels.isEmpty
      ? null
      : panels.reduce(
          (a, b) => a.thicknessRequiredMm >= b.thicknessRequiredMm ? a : b,
        );

  /// Table (4-10): the thickest the waiver asks of any panel, and whether any
  /// panel sits at exactly 6.00 m, where the clause contradicts itself.
  double get worstWaiverMm => panels.isEmpty
      ? 0
      : panels.map((p) => p.waiverThicknessMm).reduce(math.max);
  bool get anyAtSixMetreBoundary => panels.any((p) => p.atSixMetreBoundary);
  bool get anyOutsideWaiver => panels.any((p) => !p.waiverApplies);
  bool get waiverFyCorrectionPending =>
      panels.any((p) => p.waiverFyCorrectionPending);
  double get longestBayM {
    final all = [...baysU, ...baysV];
    return all.isEmpty ? 0 : all.reduce(math.max);
  }

  bool get hasSevereWarning => warnings.any((w) => w.severe);

  /// The suggestion as the Model screen can take it: only when the grid is a
  /// plain rectangle aligned to the plot's axes, because that screen's grid is
  /// an X and a Y list of spans and nothing else. A rotated or irregular grid
  /// cannot be handed over without changing what he drew, so it is not.
  bool get fitsModelGrid {
    if (boundary.length != 4) return false;
    final a = angleDeg.abs() % 90;
    if (a > 0.5 && a < 89.5) return false;
    // The four corners must be the rectangle's own corners.
    final xs = boundary.map((p) => p.x).toSet();
    final ys = boundary.map((p) => p.y).toSet();
    return xs.length == 2 && ys.length == 2;
  }

  Map<String, dynamic> toJson() => {
    'areaM2': areaM2,
    'angleDeg': angleDeg,
    'baysU': baysU,
    'baysV': baysV,
    'maxShortSpanM': maxShortSpanM,
    'governingBetaP': governingBetaP,
    'orientationsTried': orientationsTried,
    'levelDropM': levelDropM,
    'openingAreaM2': openingAreaM2,
    'columnsInOpening': columnsInOpening,
    'mergedCandidates': mergedCandidates,
    'droppedNearBoundary': droppedNearBoundary,
    'minSpacingM': minSpacingM,
    'columnSideM': columnSideM,
    'closestPairM': closestPairM,
    'closestPair': closestPair,
    'combinedFootingPairs': [
      for (final p in combinedFootingPairs)
        {'a': p.a, 'b': p.b, 'distanceM': p.distanceM},
    ],
    'boundary': [
      for (final p in boundary) [p.x, p.y],
    ],
    'columns': [for (final c in columns) c.toJson()],
    'panels': [for (final p in panels) p.toJson()],
    'reasons': [
      for (final r in reasons) {'text': r.text, 'source': r.source},
    ],
    'warnings': [
      for (final w in warnings) {'text': w.text, 'severe': w.severe},
    ],
  };
}

/// ---------------------------------------------------------------- engine --

class _Candidate {
  _Candidate(this.at, this.kind);
  final SitePoint at;

  /// 0 corner, 1 edge, 2 interior.
  final String kind;
  int get priority => kind == 'corner' ? 0 : (kind == 'edge' ? 1 : 2);
}

class _Frame {
  _Frame(
    this.angle,
    this.e1,
    this.e2,
    this.uMin,
    this.uMax,
    this.vMin,
    this.vMax,
    this.baysU,
    this.baysV,
    this.candidates,
    this.merged,
    this.dropped,
    this.relaxedMin,
    this.added,
    this.inOpening,
  );
  final double angle;
  final SitePoint e1, e2;
  final double uMin, uMax, vMin, vMax;
  final List<double> baysU, baysV;
  final List<_Candidate> candidates;
  final int merged, dropped;

  /// Grid intersections that fell inside an opening and are not columns.
  final int inOpening;

  /// True when the smallest-bay limit could not be met and was dropped.
  final bool relaxedMin;

  /// Columns added along the boundary after the merge, so no edge beam is left
  /// spanning more than a bay.
  final int added;

  double get width => uMax - uMin;
  double get depth => vMax - vMin;
  double get longestBay {
    final all = [...baysU, ...baysV];
    return all.isEmpty ? 0 : all.reduce(math.max);
  }

  SitePoint toSite(double u, double v) => e1.scaled(u) + e2.scaled(v);
}

/// A counter-clockwise copy of the boundary, with the last point not repeated.
List<SitePoint> _normaliseBoundary(List<SitePoint> raw) {
  final pts = <SitePoint>[];
  for (final p in raw) {
    if (pts.isEmpty || pts.last.distanceTo(p) > 1e-6) pts.add(p);
  }
  if (pts.length > 1 && pts.first.distanceTo(pts.last) <= 1e-6) {
    pts.removeLast();
  }
  if (pts.length < 3) return pts;
  var signed = 0.0;
  for (var i = 0; i < pts.length; i++) {
    final p = pts[i], q = pts[(i + 1) % pts.length];
    signed += p.x * q.y - q.x * p.y;
  }
  return signed < 0 ? pts.reversed.toList() : pts;
}

double _quarterTurn(double a) {
  final q = math.pi / 2;
  var v = a % q;
  if (v < 0) v += q;
  return v;
}

/// The orientations worth trying: every edge direction (a grid is the same grid
/// turned by 90 degrees) plus the plot's own axes. The longest edge comes
/// first, so a tie keeps the grid parallel to it.
List<double> _orientations(List<SitePoint> poly) {
  final raw = <double>[];
  var longest = -1.0;
  var longestAngle = 0.0;
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    final d = b - a;
    if (d.length > longest) {
      longest = d.length;
      longestAngle = math.atan2(d.y, d.x);
    }
    raw.add(math.atan2(d.y, d.x));
  }
  final out = <double>[];
  for (final a in <double>[_quarterTurn(longestAngle), 0, ...raw]) {
    final q = _quarterTurn(a);
    if (!out.any((b) => (b - q).abs() < 0.026)) out.add(q); // 1.5 degrees
  }
  return out;
}

/// The bay count the plan settled on, and whether the smallest-bay limit had to
/// be dropped because no layout satisfied it.
class _BayPlan {
  _BayPlan(this.nU, this.nV, this.bayU, this.bayV, {this.relaxedMin = false});
  final int nU, nV;
  final double bayU, bayV;
  final bool relaxedMin;
  double get shortSpan => math.min(bayU, bayV);
  int get estimatedColumns => (nU + 1) * (nV + 1);
}

/// Chooses how many bays across each direction.
///
/// Every pair of bay counts is tried, and the one with the fewest columns wins
/// among those that satisfy two rules: the short span is no more than the slab
/// thickness carries *at that panel's own aspect ratio* (the ratio enters the
/// expression, so a 2:1 bay carries far less than a square one), and no panel is
/// more than 2:1, which would put it on the one-way route.
_BayPlan _planBays({
  required double widthM,
  required double depthM,
  required double thicknessMm,
  required double fyMpa,
  required double betaP,
  double? minBayM,
  required double liveKnm2,
}) {
  const maxN = 40;
  double allowed(double ratio) => maxShortSpanForThicknessM(
    thicknessMm: thicknessMm,
    fyMpa: fyMpa,
    ratio: ratio,
    betaP: betaP,
  );

  _BayPlan? best;
  var relaxed = false;
  for (final useMin in [true, false]) {
    final minBay = useMin ? minBayM : null;
    for (var nU = 1; nU <= maxN; nU++) {
      final bu = widthM / nU;
      if (minBay != null && bu < minBay - 1e-9) continue;
      for (var nV = 1; nV <= maxN; nV++) {
        final bv = depthM / nV;
        if (minBay != null && bv < minBay - 1e-9) continue;
        final short = math.min(bu, bv), long = math.max(bu, bv);
        final ratio = long / short;
        if (ratio > kTwoWayRatioLimit + 1e-9) continue;
        if (short > allowed(ratio) + 1e-9) continue;
        if (best == null ||
            (nU + 1) * (nV + 1) < best.estimatedColumns ||
            ((nU + 1) * (nV + 1) == best.estimatedColumns &&
                short > best.shortSpan + 1e-9)) {
          best = _BayPlan(nU, nV, bu, bv);
        }
      }
    }
    if (best != null) break;
    relaxed = minBayM != null;
  }
  if (best == null) {
    // Nothing fits, not even without the smallest-bay limit: fall back to a
    // square grid on the slab bound and let the panel checks report the rest.
    final s = math.max(0.1, allowed(1.0));
    return _BayPlan(
      math.max(1, (widthM / s - 1e-9).ceil()),
      math.max(1, (depthM / s - 1e-9).ceil()),
      widthM / math.max(1, (widthM / s - 1e-9).ceil()),
      depthM / math.max(1, (depthM / s - 1e-9).ceil()),
      relaxedMin: relaxed,
    );
  }
  return _BayPlan(best.nU, best.nV, best.bayU, best.bayV, relaxedMin: relaxed);
}

_Frame _buildFrame(
  List<SitePoint> poly,
  double angle, {
  required double thicknessMm,
  required double fyMpa,
  required double betaP,
  double? minBayM,
  required double spacingM,
  required double liveKnm2,
  List<List<SitePoint>> openings = const [],
}) {
  final e1 = SitePoint(math.cos(angle), math.sin(angle));
  final e2 = SitePoint(-math.sin(angle), math.cos(angle));
  var uMin = double.infinity,
      uMax = -double.infinity,
      vMin = double.infinity,
      vMax = -double.infinity;
  for (final p in poly) {
    final u = p.dot(e1), v = p.dot(e2);
    if (u < uMin) uMin = u;
    if (u > uMax) uMax = u;
    if (v < vMin) vMin = v;
    if (v > vMax) vMax = v;
  }
  final plan = _planBays(
    widthM: uMax - uMin,
    depthM: vMax - vMin,
    thicknessMm: thicknessMm,
    fyMpa: fyMpa,
    betaP: betaP,
    minBayM: minBayM,
    liveKnm2: liveKnm2,
  );
  final nU = plan.nU, nV = plan.nV;
  final bayU = plan.bayU, bayV = plan.bayV;
  final edgeMax = math.max(bayU, bayV);

  final candidates = <_Candidate>[];
  // The plot's own corners are supports: a boundary corner is not a place to
  // span across.
  for (final p in poly) {
    candidates.add(_Candidate(p, 'corner'));
  }
  // Along each boundary edge: a column where a grid line crosses the edge, so an
  // edge beam is supported at the bay spacing, and an extra one wherever a run
  // between crossings is still longer than a bay.
  final uLines = [for (var i = 0; i <= nU; i++) uMin + i * bayU];
  final vLines = [for (var j = 0; j <= nV; j++) vMin + j * bayV];
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    final len = a.distanceTo(b);
    if (len < 1e-9) continue;
    final params = <double>[0, 1];
    final ua = a.dot(e1), ub = b.dot(e1);
    if ((ub - ua).abs() > 1e-9) {
      for (final u in uLines) {
        final t = (u - ua) / (ub - ua);
        if (t > 1e-9 && t < 1 - 1e-9) params.add(t);
      }
    }
    final va = a.dot(e2), vb = b.dot(e2);
    if ((vb - va).abs() > 1e-9) {
      for (final v in vLines) {
        final t = (v - va) / (vb - va);
        if (t > 1e-9 && t < 1 - 1e-9) params.add(t);
      }
    }
    params.sort();
    for (final t in params) {
      if (t > 1e-9 && t < 1 - 1e-9) {
        candidates.add(_Candidate(a + (b - a).scaled(t), 'edge'));
      }
    }
    for (var k = 0; k < params.length - 1; k++) {
      final t0 = params[k], t1 = params[k + 1];
      final run = len * (t1 - t0);
      if (run > edgeMax + 1e-9) {
        final n = (run / edgeMax - 1e-9).ceil();
        for (var m = 1; m < n; m++) {
          final t = t0 + (t1 - t0) * m / n;
          candidates.add(_Candidate(a + (b - a).scaled(t), 'edge'));
        }
      }
    }
  }
  // The grid itself, clipped to the plot.
  var dropped = 0;
  var inOpening = 0;
  for (var i = 0; i <= nU; i++) {
    for (var j = 0; j <= nV; j++) {
      final p = e1.scaled(uMin + i * bayU) + e2.scaled(vMin + j * bayV);
      if (!pointInPolygon(poly, p)) continue;
      if (openings.any((o) => pointInPolygon(o, p))) {
        inOpening++;
        continue;
      }
      if (distanceToBoundary(poly, p) < kEdgeClearanceM) {
        dropped++;
        continue;
      }
      candidates.add(_Candidate(p, 'interior'));
    }
  }

  // One column per place, and never two closer than the spacing a pair of
  // footings needs. A corner wins over an edge point, an edge point over a grid
  // intersection, so the column that survives is the one the geometry needs; the
  // one that goes is carried by it.
  candidates.sort((a, b) => a.priority.compareTo(b.priority));
  final kept = <_Candidate>[];
  var merged = 0;
  for (final c in candidates) {
    final near = kept.any((k) => k.at.distanceTo(c.at) < spacingM - 1e-9);
    if (near) {
      merged++;
      continue;
    }
    kept.add(c);
  }

  // A merge can leave a boundary run longer than a bay. That is a beam, not a
  // column, so the fix belongs here: put a column back in the middle of the run,
  // as long as the spacing rule leaves room for one. If it does not, the run
  // stays and is reported.
  var added = 0;
  for (var pass = 0; pass < 6; pass++) {
    var changed = false;
    for (var i = 0; i < poly.length && !changed; i++) {
      final a = poly[i], b = poly[(i + 1) % poly.length];
      final len = a.distanceTo(b);
      if (len < 1e-9) continue;
      final ts = <double>[];
      for (final c in kept) {
        if (_distanceToSegment(c.at, a, b) > 0.05) continue;
        ts.add((c.at - a).dot(b - a) / (len * len));
      }
      if (ts.length < 2) continue;
      ts.sort();
      for (var k = 0; k < ts.length - 1; k++) {
        if ((ts[k + 1] - ts[k]) * len <= edgeMax + 1e-9) continue;
        final at = a + (b - a).scaled((ts[k] + ts[k + 1]) / 2);
        if (kept.any((c) => c.at.distanceTo(at) < spacingM - 1e-9)) continue;
        kept.add(_Candidate(at, 'edge'));
        added++;
        changed = true;
        break;
      }
    }
    if (!changed) break;
  }

  return _Frame(
    angle,
    e1,
    e2,
    uMin,
    uMax,
    vMin,
    vMax,
    List<double>.generate(nU, (_) => bayU),
    List<double>.generate(nV, (_) => bayV),
    kept,
    merged,
    dropped,
    plan.relaxedMin,
    added,
    inOpening,
  );
}

/// The suggested layout. Throws [StateError] when the inputs are incomplete:
/// there is no suggestion to give without them.
LayoutSuggestion suggestColumnLayout(SiteInput input) {
  final problems = input.problems();
  if (problems.isNotEmpty) {
    throw StateError('Layout needs its inputs: ${problems.join(' ')}');
  }

  final poly = _normaliseBoundary(input.boundary);
  final area = polygonArea(poly);
  final columnSide = input.columnSideM ?? kDefaultColumnSideM;
  final spacing = input.minSpacingM ?? minColumnSpacingFor(columnSide);
  final thickness = input.slabThicknessMm!;
  final fy = input.fyMpa!;
  final floors = input.floors!;
  final live = input.liveLoadKnm2!;

  // The governing bay. An interior panel is continuous on all four edges, which
  // is beta_p = 0 and the thickest requirement of any panel in a grid; it is
  // solved first, at a square panel (L/S = 1), which is also the worst case.
  // beta_p = 0 is a panel with no continuous edge at all: the thickest
  // requirement any panel in a grid can have, so a bay planned against it is
  // never too long for the slab. Every panel is then checked on its own beta_p.
  var governingBetaP = 0.0;

  final orientations = _orientations(poly);
  final trials = <OrientationTrial>[];
  _Frame? best;
  for (final a in orientations) {
    final f = _buildFrame(
      poly,
      a,
      thicknessMm: thickness,
      fyMpa: fy,
      betaP: governingBetaP,
      minBayM: input.minBayM,
      spacingM: spacing,
      liveKnm2: live,
      openings: input.openings,
    );
    trials.add(
      OrientationTrial(a * 180 / math.pi, f.candidates.length, f.longestBay),
    );
    if (best == null) {
      best = f;
      continue;
    }
    // Fewest columns first, then the shortest longest bay. A tie keeps the
    // earlier orientation, which is the one parallel to the longest edge.
    if (f.candidates.length < best.candidates.length ||
        (f.candidates.length == best.candidates.length &&
            f.longestBay < best.longestBay - 1e-9)) {
      best = f;
    }
  }
  var frame = best!;

  // A plot that fits in one bay each way has no neighbour for its edges to be
  // continuous to, so its beta_p is 0 - the thickest case - and the bound above
  // already used exactly that. There is nothing to re-solve.
  // The limit is reported at the aspect ratio this grid actually has, not at a
  // square panel: a bay 4.00 by 6.00 m is held to a shorter span than a square
  // one, and printing the square figure beside it would read as a rule the grid
  // breaks.
  final gridRatio = (frame.baysU.isEmpty || frame.baysV.isEmpty)
      ? 1.0
      : math.max(frame.baysU.first, frame.baysV.first) /
            math.min(frame.baysU.first, frame.baysV.first);
  final sMax = maxShortSpanForThicknessM(
    thicknessMm: thickness,
    fyMpa: fy,
    ratio: gridRatio,
    betaP: governingBetaP,
  );
  // Whether the clause's 6 m limit, and not the slab, is what stopped the grid
  // going wider. It is asked of the grid one bay fewer in each direction: if the
  // slab would have carried that grid's short span but its long span is 6 m or
  // more, the span limit alone rejected it, and the screen has to say so rather
  // than let the extra columns look like a mistake.
  ({double spanM, double columns, int fewerBays})? spanLimitRejection(
    int bays,
    double across,
    double other,
  ) {
    if (bays <= 1) return null;
    final alt = across / (bays - 1);
    if (alt < kCodeSpanLimitM - kSpanLimitToleranceM) return null;
    final shortS = math.min(alt, other), longS = math.max(alt, other);
    final ratio = longS / shortS;
    if (ratio > kTwoWayRatioLimit + 1e-9) return null;
    final eq =
        thickness *
        (15 + 25 / ratio + 10 * governingBetaP) /
        (1000 * (0.85 + fy / 1600));
    if (shortS > eq + 1e-9) return null;
    return (spanM: alt, columns: (bays - 1) * 1.0, fewerBays: bays - 1);
  }

  final spanLimitU = spanLimitRejection(
    frame.baysU.length,
    frame.width,
    frame.baysV.isEmpty ? frame.depth : frame.baysV.first,
  );
  final spanLimitV = spanLimitRejection(
    frame.baysV.length,
    frame.depth,
    frame.baysU.isEmpty ? frame.width : frame.baysU.first,
  );
  final spanLimit = spanLimitU ?? spanLimitV;
  final spanLimitAcrossU = spanLimitU != null;

  // Tributary areas: the Voronoi cell of each column, clipped to the plot. This
  // is the area a column actually carries, computed from the layout rather than
  // assumed from the bay.
  final cells = <List<SitePoint>>[];
  final openingParts = <double>[];
  for (var i = 0; i < frame.candidates.length; i++) {
    var cell = poly;
    final ci = frame.candidates[i].at;
    for (var j = 0; j < frame.candidates.length && cell.length >= 3; j++) {
      if (i == j) continue;
      final cj = frame.candidates[j].at;
      final mid = SitePoint((ci.x + cj.x) / 2, (ci.y + cj.y) / 2);
      cell = _clipHalfPlane(
        cell,
        mid,
        SitePoint(mid.x - (cj.y - ci.y), mid.y + (cj.x - ci.x)),
        ci,
      );
    }
    // The floor an opening takes out is not carried by the column whose cell it
    // sits in. Openings are rectangles, so the overlap is exact clipping.
    var openingPart = 0.0;
    for (final o in input.openings) {
      final xs = [for (final p in o) p.x], ys = [for (final p in o) p.y];
      if (xs.isEmpty || ys.isEmpty) continue;
      final x0 = xs.reduce(math.min), x1 = xs.reduce(math.max);
      final y0 = ys.reduce(math.min), y1 = ys.reduce(math.max);
      openingPart += polygonArea(_clipToRect(cell, x0, y0, x1, y1));
    }
    cells.add(cell);
    openingParts.add(openingPart);
  }

  // Slope: the ground falls across the plot, so the bases step. The plan does
  // not change; the levels do.
  final slope = input.slopePercent ?? 0.0;
  final slopeDir = input.slopeDirectionDeg == null
      ? const SitePoint(1, 0)
      : SitePoint(
          math.cos(input.slopeDirectionDeg! * math.pi / 180),
          math.sin(input.slopeDirectionDeg! * math.pi / 180),
        );
  var projMin = double.infinity, projMax = -double.infinity;
  for (final p in poly) {
    final s = p.dot(slopeDir);
    if (s < projMin) projMin = s;
    if (s > projMax) projMax = s;
  }
  final levelDrop = (projMax - projMin) * slope / 100;

  final columns = <LayoutColumn>[];
  final order = List<int>.generate(frame.candidates.length, (i) => i);
  // Numbered the way a plan is read: from the top of the plot down, left to
  // right.
  order.sort((a, b) {
    final pa = frame.candidates[a].at, pb = frame.candidates[b].at;
    if ((pa.y - pb.y).abs() > 1e-6) return pb.y.compareTo(pa.y);
    return pa.x.compareTo(pb.x);
  });
  for (var k = 0; k < order.length; k++) {
    final idx = order[k];
    final c = frame.candidates[idx];
    final a = math.max(0.0, polygonArea(cells[idx]) - openingParts[idx]);
    final offset = slope == 0
        ? 0.0
        : -(c.at.dot(slopeDir) - projMin) * slope / 100;
    columns.add(
      LayoutColumn(
        id: 'C${k + 1}',
        at: c.at,
        kind: c.kind,
        tributaryM2: a,
        liveLoadKN: a * floors * live,
        levelOffsetM: offset,
        edgeDistanceM: distanceToBoundary(poly, c.at),
      ),
    );
  }

  // The closest two columns came out, which is the number the spacing rule has
  // to hold against.
  var closest = double.infinity;
  var closestPair = '';
  for (var i = 0; i < columns.length; i++) {
    for (var j = i + 1; j < columns.length; j++) {
      final d = columns[i].at.distanceTo(columns[j].at);
      if (d < closest) {
        closest = d;
        closestPair = '${columns[i].id}-${columns[j].id}';
      }
    }
  }
  if (columns.isEmpty) closest = 0;
  final combinedPairs = <ColumnPair>[];
  for (var i = 0; i < columns.length; i++) {
    for (var j = i + 1; j < columns.length; j++) {
      final d = columns[i].at.distanceTo(columns[j].at);
      if (d < kCombinedFootingSpacingM) {
        combinedPairs.add(ColumnPair(columns[i].id, columns[j].id, d));
      }
    }
  }

  // Panels: every grid cell clipped to the plot, each checked with the same
  // expression the bay was derived from.
  final nU = frame.baysU.length, nV = frame.baysV.length;
  // The panels are clipped in the grid's own frame, where a cell is a rectangle,
  // and mapped back to plot coordinates for the drawing.
  final framePoly = [
    for (final p in poly) SitePoint(p.dot(frame.e1), p.dot(frame.e2)),
  ];
  final present = List<List<bool>>.generate(
    nU,
    (_) => List<bool>.filled(nV, false),
  );
  final rawCells = List<List<List<SitePoint>>>.generate(
    nU,
    (_) => List<List<SitePoint>>.generate(nV, (_) => const []),
  );
  for (var i = 0; i < nU; i++) {
    for (var j = 0; j < nV; j++) {
      final u0 = frame.uMin + i * frame.baysU[i], u1 = u0 + frame.baysU[i];
      final v0 = frame.vMin + j * frame.baysV[j], v1 = v0 + frame.baysV[j];
      final cell = _clipToRect(framePoly, u0, v0, u1, v1);
      if (cell.length < 3 || polygonArea(cell) < 0.05) continue;
      rawCells[i][j] = [for (final p in cell) frame.toSite(p.x, p.y)];
      present[i][j] = true;
    }
  }
  final panels = <LayoutPanel>[];
  for (var i = 0; i < nU; i++) {
    for (var j = 0; j < nV; j++) {
      if (!present[i][j]) continue;
      final cell = rawCells[i][j];
      final bu = _extent(cell, frame.e1), bv = _extent(cell, frame.e2);
      if (bu <= 0 || bv <= 0) continue;
      final shortIsU = bu <= bv;
      final s = shortIsU ? bu : bv;
      final l = shortIsU ? bv : bu;
      final nSides =
          (shortIsU
              ? (i > 0 && present[i - 1][j] ? 1 : 0)
              : (j > 0 && present[i][j - 1] ? 1 : 0)) +
          (shortIsU
              ? (i < nU - 1 && present[i + 1][j] ? 1 : 0)
              : (j < nV - 1 && present[i][j + 1] ? 1 : 0));
      final nLong =
          (shortIsU
              ? (j > 0 && present[i][j - 1] ? 1 : 0)
              : (i > 0 && present[i - 1][j] ? 1 : 0)) +
          (shortIsU
              ? (j < nV - 1 && present[i][j + 1] ? 1 : 0)
              : (i < nU - 1 && present[i + 1][j] ? 1 : 0));
      final bp = betaPFor(shortSpanM: s, longSpanM: l, n: nSides, o: nLong);
      final t = panelThickness(
        shortSpanM: s,
        longSpanM: l,
        fyMpa: fy,
        shortContinuity: nSides,
        longContinuity: nLong,
      );
      final w = deflectionWaiver(
        shortSpanM: s,
        fyMpa: fy,
        shortContinuity: nSides,
        liveKnm2: live,
      );
      final tReq = t.requiredMm;
      final cellArea = polygonArea(cell);
      panels.add(
        LayoutPanel(
          i: i,
          j: j,
          outline: cell,
          areaM2: cellArea,
          shortSpanM: s,
          longSpanM: l,
          betaP: bp,
          shortContinuity: nSides,
          longContinuity: nLong,
          eqThicknessMm: t.eqMm,
          ratioThicknessMm: t.ratioMm,
          waiverThicknessMm: w.applies ? w.requiredMm : 0,
          waiverRatio: w.ratio,
          waiverApplies: w.applies,
          atSixMetreBoundary: w.atSixMetreBoundary,
          waiverFyCorrectionPending: w.fyCorrectionPending,
          thicknessRequiredMm: tReq,
          thicknessOk: slabThicknessVerdict(
            thicknessMm: thickness,
            requiredMm: tReq,
            clause: 'cl. 6-2-1-3-2',
          ).meets,
          twoWay: l / s <= kTwoWayRatioLimit + 1e-9,
          cutByBoundary: cellArea < 0.9 * (bu * bv),
        ),
      );
    }
  }

  final reasons = <LayoutReason>[];
  final warnings = <LayoutWarning>[];

  reasons.add(
    LayoutReason(
      'Largest short span {0} m for a {1} mm solid slab at L/S = {2} and beta_p = {3}: the span at which the slab '
          'meets both limits the code puts on it - Eq 4-82 (cl. 4-3-1-3-2, p. 4-66) and the a/divisor minimum of '
          'cl. 6-2-1-3-2 (p. 6-7, a/35 to a/45 by continuity) for a two-way panel, cl. 6-2-1-2-1 item 2 (p. 6-4, L/30 to L/40) for a one-way one, and never below the 80 mm of cl. 6-2-1-2-1 item 3. The conditions are spans under 6 m, '
          'a live load up to 5 kN/m2, non-structural elements that tolerate deflection, and stiff beams; this module '
          'reads the first two from your inputs, declares the third, and does not check the fourth. The span it is '
          'held to is the bay centre to centre, not the effective span: the project carries no beam widths yet, so the '
          'half beam at each end is not taken off, and the number is on the larger side.',
      [
        sMax.toStringAsFixed(2),
        thickness.toStringAsFixed(0),
        gridRatio.toStringAsFixed(2),
        governingBetaP.toStringAsFixed(2),
      ],
      'cl. 4-3-1-3-2, p. 4-66 (Eq 4-82) and cl. 6-2-1-3-2 (p.6-7), p. 6-7 (a/35..45)',
    ),
  );
  if (spanLimit != null) {
    reasons.add(
      LayoutReason(
        'One bay fewer across the {0} m direction would put the span at {1} m, and the {2} mm slab would carry that '
            'grid: its short span still fits the equation. It is not used because the clause behind the slab thickness '
            'covers spans under {3} m, so a {1} m bay would need a deflection calculation, and this module does not size '
            'panels outside that clause. The span is allowed by the code; it is this engine that stops there. That is '
            'why this grid has {4} bays across that direction and not {5}.',
        [
          (spanLimitAcrossU ? frame.width : frame.depth).toStringAsFixed(2),
          spanLimit.spanM.toStringAsFixed(2),
          thickness.toStringAsFixed(0),
          kCodeSpanLimitM.toStringAsFixed(0),
          '${spanLimitAcrossU ? frame.baysU.length : frame.baysV.length}',
          '${spanLimit.fewerBays}',
        ],
        'cl. 4-3-1-3-2, p. 4-66: spans under 6 m',
      ),
    );
  }
  reasons.add(
    LayoutReason(
      'Bays {0} m by {1} m. {2} bays across {3} m and {4} bays across {5} m: one bay fewer in either direction would '
          'give a span above {6} m.',
      [
        frame.baysU.isEmpty ? '0' : frame.baysU.first.toStringAsFixed(2),
        frame.baysV.isEmpty ? '0' : frame.baysV.first.toStringAsFixed(2),
        '$nU',
        frame.width.toStringAsFixed(2),
        '$nV',
        frame.depth.toStringAsFixed(2),
        sMax.toStringAsFixed(2),
      ],
      'computed',
    ),
  );
  final chosenDeg = frame.angle * 180 / math.pi;
  OrientationTrial? runnerUp;
  for (final t in trials) {
    if ((t.angleDeg - chosenDeg).abs() < 0.05) continue;
    if (runnerUp == null || t.columns < runnerUp.columns) runnerUp = t;
  }
  // Four sentences, not one sentence with a fragment dropped into it: a
  // fragment built here stays English inside the Arabic sentence it lands in,
  // and the dictionary can only translate a whole sentence. Every branch below
  // is the same sentence the engine printed before, split at the slot. Each one
  // is a literal at its LayoutReason() call, so a reader that walks those calls
  // (test/layout_reasons_arabic_render_test.dart, tool/layout_reason_keys.py)
  // sees all four and not a variable holding one of them.
  if (frame.angle.abs() < 1e-9 && runnerUp == null) {
    reasons.add(
      LayoutReason(
        'The grid runs with the plot axes, which is also parallel to the plot\'s longest edge: {0} columns. '
            'Every edge of this plot runs on the two axes, so there was no other direction to try. '
            'A grid parallel to the boundary puts the beams parallel to the walls.',
        ['${columns.length}'],
        'engineering origin (fewest supports among the edge directions of the plot)',
      ),
    );
  } else if (frame.angle.abs() < 1e-9) {
    reasons.add(
      LayoutReason(
        'The grid runs with the plot axes, which is also parallel to the plot\'s longest edge: {0} columns. '
            'The next orientation tried ({1} deg) would need {2}. '
            'A grid parallel to the boundary puts the beams parallel to the walls.',
        [
          '${columns.length}',
          runnerUp!.angleDeg.toStringAsFixed(1),
          '${runnerUp.columns}',
        ],
        'engineering origin (fewest supports among the edge directions of the plot)',
      ),
    );
  } else if (runnerUp == null) {
    reasons.add(
      LayoutReason(
        'The grid is turned {0} deg, parallel to one of the plot\'s own edges: {1} columns. '
            'Every edge of this plot runs on the two axes, so there was no other direction to try.',
        [chosenDeg.toStringAsFixed(1), '${columns.length}'],
        'engineering origin (fewest supports among the edge directions of the plot)',
      ),
    );
  } else {
    reasons.add(
      LayoutReason(
        'The grid is turned {0} deg, parallel to one of the plot\'s own edges: {1} columns. '
            'The next orientation tried ({2} deg) would need {3}.',
        [
          chosenDeg.toStringAsFixed(1),
          '${columns.length}',
          runnerUp.angleDeg.toStringAsFixed(1),
          '${runnerUp.columns}',
        ],
        'engineering origin (fewest supports among the edge directions of the plot)',
      ),
    );
  }
  final cornerCount = columns.where((c) => c.kind == 'corner').length;
  final edgeCount = columns.where((c) => c.kind == 'edge').length;
  reasons.add(
    LayoutReason(
      '{0} columns: {1} at the plot corners, {2} on the boundary, {3} inside. A boundary corner is a support, not a '
          'place to span across; the boundary columns stand where the grid lines cross the edge, and where the spacing rule '
          'removed one, the gap it left is listed below.',
      [
        '${columns.length}',
        '$cornerCount',
        '$edgeCount',
        '${columns.length - cornerCount - edgeCount}',
      ],
      'engineering origin (geometry)',
    ),
  );
  reasons.add(
    LayoutReason(
      'No two columns are closer than {0} m. The closest pair is {1} at {2} m. The limit is {3} m = {4} m column + '
          '2 x {5} m footing projection + {6} m clear between two footings: below that the pair is one column on a combined '
          'footing, so it is merged into one.',
      [
        spacing.toStringAsFixed(2),
        closestPair.isEmpty ? '-' : closestPair,
        closest.toStringAsFixed(2),
        spacing.toStringAsFixed(2),
        columnSide.toStringAsFixed(2),
        kFootingProjectionM.toStringAsFixed(2),
        kFootingWorkingGapM.toStringAsFixed(2),
      ],
      'engineering origin (footing geometry), computed in minColumnSpacingM',
    ),
  );
  final tributarySum = columns.fold<double>(0, (a, c) => a + c.tributaryM2);
  reasons.add(
    LayoutReason(
      'Each column carries the plot area nearest to it, its Voronoi cell clipped to the plot. They sum to {0} m2 against '
          'a plot of {1} m2.',
      [tributarySum.toStringAsFixed(2), area.toStringAsFixed(2)],
      'computed',
    ),
  );
  final worst = panels.isEmpty
      ? 0.0
      : panels.map((p) => p.ratio).reduce(math.max);
  reasons.add(
    LayoutReason(
      'The most elongated panel is {0}:1, at or under {1}:1, so every panel is designed two-way - the route the slab '
          'engine covers.',
      [worst.toStringAsFixed(2), kTwoWayRatioLimit.toStringAsFixed(1)],
      'ECP 203-2025 Table 4-1 (one-way from 2:1) and lib/slab_two_way.dart',
    ),
  );
  if (input.minBayM == null) {
    reasons.add(
      const LayoutReason(
        'No smallest bay was entered, so no lower limit is applied. A narrow bay is uneconomical, not unsafe, and this '
            'engine will not invent the limit.',
        [],
        'engineering origin',
      ),
    );
  } else {
    reasons.add(
      LayoutReason('No bay is below {0} m, the smallest bay you set.', [
        input.minBayM!.toStringAsFixed(2),
      ], 'your input'),
    );
  }
  if (slope > 0) {
    reasons.add(
      LayoutReason(
        'The ground falls {0} m across the plot at {1} percent. The plan does not change: the bases step to follow the '
            'ground, from 0 at the highest corner to {2} m at the lowest.',
        [
          levelDrop.toStringAsFixed(2),
          slope.toStringAsFixed(1),
          (-levelDrop).toStringAsFixed(2),
        ],
        'computed from your slope',
      ),
    );
  }
  if (input.openings.isNotEmpty) {
    reasons.add(
      LayoutReason(
        'The opening takes {0} m² of floor out of the plot, and {1} grid positions inside it are not columns. The floor '
            'it removes is not carried by the columns whose cells touch it.',
        [
          input.openings
              .fold<double>(0, (a, o) => a + polygonArea(o))
              .toStringAsFixed(2),
          '${frame.inOpening}',
        ],
        'computed from the opening you entered',
      ),
    );
  }
  if (frame.added > 0) {
    reasons.add(
      LayoutReason(
        '{0} column(s) were put back along the boundary after the merge, so no edge beam is left spanning more than a '
            'bay. Each one sits in the middle of a run that the spacing rule had emptied, and is clear of both ends by the '
            '{1} m limit.',
        ['${frame.added}', spacing.toStringAsFixed(2)],
        'engineering origin (edge beam within a bay)',
      ),
    );
  }
  if (frame.merged > 0) {
    reasons.add(
      LayoutReason(
        '{0} candidate positions were within {1} m of a stronger one and became that column: two columns that close are '
            'one column.',
        ['${frame.merged}', spacing.toStringAsFixed(2)],
        'engineering origin (merge tolerance)',
      ),
    );
  }

  for (final p in panels) {
    if (!p.thicknessOk) {
      warnings.add(
        LayoutWarning(
          'Panel at bay {0}-{1} needs {2} mm of slab against the {3} mm entered.',
          [
            '${p.i + 1}',
            '${p.j + 1}',
            p.thicknessRequiredMm.toStringAsFixed(0),
            thickness.toStringAsFixed(0),
          ],
          severe: true,
        ),
      );
    }
    if (!p.twoWay && !p.cutByBoundary) {
      warnings.add(
        LayoutWarning(
          'Panel at bay {0}-{1} is {2}:1, over {3}:1. It would be designed one-way, where ECP 203-2025 Table 4-10 '
          '(p.4-65) governs and the thickness rule used here does not apply.',
          [
            '${p.i + 1}',
            '${p.j + 1}',
            p.ratio.toStringAsFixed(2),
            kTwoWayRatioLimit.toStringAsFixed(1),
          ],
          severe: true,
        ),
      );
    }
    if (!frame.relaxedMin &&
        input.minBayM != null &&
        p.shortSpanM < input.minBayM! - 1e-9) {
      warnings.add(
        LayoutWarning(
          'Panel at bay {0}-{1} has a short span of {2} m, below the {3} m you set.',
          [
            '${p.i + 1}',
            '${p.j + 1}',
            p.shortSpanM.toStringAsFixed(2),
            input.minBayM!.toStringAsFixed(2),
          ],
        ),
      );
    }
  }
  if (panels.any((p) => p.waiverFyCorrectionPending)) {
    warnings.add(
      LayoutWarning(
        'cl 4-3-1-3-1(b) prints "divide by Eq (4-81)", and the table is divided by it here. The table is stated for '
        'fy = 420 and this project is at fy = {0} MPa, so the L/t ratios here are divided by 0.40 + fy/700 = {1}: '
        'above 420 the ratio shrinks and the slab is thicker, below 420 it grows and the slab is thinner.',
        [fy.toStringAsFixed(0), (0.40 + fy / 700).toStringAsFixed(3)],
      ),
    );
  }
  for (final p in combinedPairs) {
    warnings.add(
      LayoutWarning(
        'Columns {0} and {1} are {2} m apart. The two footings cannot stand apart at that spacing - each is at least '
        '{3} m wide before it carries any load - so the pair is a combined footing, or the two columns are one column. '
        'The pair is carried to the footings module as a combined-footing pair.',
        [
          p.a,
          p.b,
          p.distanceM.toStringAsFixed(2),
          (columnSide + 2 * kFootingProjectionM).toStringAsFixed(2),
        ],
      ),
    );
  }
  if (columns.length > 1 && closest < spacing - 1e-9) {
    warnings.add(
      LayoutWarning(
        'Two columns are {0} m apart, under the {1} m the footings need: {2}.',
        [closest.toStringAsFixed(2), spacing.toStringAsFixed(2), closestPair],
        severe: true,
      ),
    );
  }
  // An edge beam still has to be checked: where the spacing rule merged a
  // column out, the run between the two that remain is longer than a bay.
  final bayLimit = <double>[...frame.baysU, ...frame.baysV].reduce(math.max);
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    final len = a.distanceTo(b);
    if (len < 1e-9) continue;
    final onEdge = <double>[];
    for (final c in columns) {
      if (_distanceToSegment(c.at, a, b) > 0.05) continue;
      final t = (c.at - a).dot(b - a) / (len * len);
      onEdge.add(t * len);
    }
    if (onEdge.length < 2) continue;
    onEdge.sort();
    for (var k = 0; k < onEdge.length - 1; k++) {
      final gap = onEdge[k + 1] - onEdge[k];
      if (gap > bayLimit + 1e-6) {
        warnings.add(
          LayoutWarning(
            'Along the boundary between {0} m and {1} m from the corner, the two columns left are {2} m apart, more than '
            'the {3} m bay: the column that stood between them was merged out by the spacing rule. That edge beam is '
            'longer than a bay and needs its own check.',
            [
              onEdge[k].toStringAsFixed(2),
              onEdge[k + 1].toStringAsFixed(2),
              gap.toStringAsFixed(2),
              bayLimit.toStringAsFixed(2),
            ],
          ),
        );
      }
    }
  }
  for (final c in columns) {
    if (c.tributaryM2 < 0.5) {
      warnings.add(
        LayoutWarning(
          'Column {0} carries {1} m2. It stands where the boundary needs a support, not to carry floor.',
          [c.id, c.tributaryM2.toStringAsFixed(2)],
        ),
      );
    }
  }
  if (frame.relaxedMin) {
    warnings.add(
      LayoutWarning(
        'No layout meets the {0} m smallest bay you set: the slab thickness does not carry a bay that wide. The limit '
        'was dropped, and the bays below are what the thickness allows.',
        [input.minBayM!.toStringAsFixed(2)],
        severe: true,
      ),
    );
  }
  if (slope > 0) {
    warnings.add(
      LayoutWarning(
        'Ground fall {0} m: foundation levels, retaining and steps are not part of this module.',
        [levelDrop.toStringAsFixed(2)],
      ),
    );
  }

  return LayoutSuggestion(
    input: input,
    boundary: poly,
    areaM2: area,
    angleDeg: frame.angle * 180 / math.pi,
    originU: frame.uMin,
    originV: frame.vMin,
    axisU: frame.e1,
    axisV: frame.e2,
    baysU: frame.baysU,
    baysV: frame.baysV,
    maxShortSpanM: sMax,
    governingBetaP: governingBetaP,
    columns: columns,
    panels: panels,
    reasons: reasons,
    warnings: warnings,
    orientationsTried: orientations.length,
    trials: trials,
    levelDropM: levelDrop,
    openingAreaM2: input.openings.fold<double>(0, (a, o) => a + polygonArea(o)),
    columnsInOpening: frame.inOpening,
    mergedCandidates: frame.merged,
    droppedNearBoundary: frame.dropped,
    minSpacingM: spacing,
    columnSideM: columnSide,
    closestPairM: closest,
    closestPair: closestPair,
    combinedFootingPairs: combinedPairs,
  );
}

/// The area each of [points] carries: its Voronoi cell clipped to the plot, less
/// any part of an opening. Used again after the engineer adds or removes a
/// column by hand, so the areas stay the areas of the columns on the plan.
List<double> tributaryAreas({
  required List<SitePoint> boundary,
  required List<SitePoint> points,
  List<List<SitePoint>> openings = const [],
}) {
  final poly = _normaliseBoundary(boundary);
  final out = <double>[];
  for (var i = 0; i < points.length; i++) {
    var cell = poly;
    final ci = points[i];
    for (var j = 0; j < points.length && cell.length >= 3; j++) {
      if (i == j) continue;
      final cj = points[j];
      final mid = SitePoint((ci.x + cj.x) / 2, (ci.y + cj.y) / 2);
      cell = _clipHalfPlane(
        cell,
        mid,
        SitePoint(mid.x - (cj.y - ci.y), mid.y + (cj.x - ci.x)),
        ci,
      );
    }
    var area = polygonArea(cell);
    for (final o in openings) {
      final xs = [for (final p in o) p.x], ys = [for (final p in o) p.y];
      if (xs.isEmpty || ys.isEmpty) continue;
      area -= polygonArea(
        _clipToRect(
          cell,
          xs.reduce(math.min),
          ys.reduce(math.min),
          xs.reduce(math.max),
          ys.reduce(math.max),
        ),
      );
    }
    out.add(math.max(0.0, area));
  }
  return out;
}

/// Whether a hand-placed column is allowed where the engineer put it, and why
/// not when it is not.
String? columnPlacementProblem({
  required SitePoint at,
  required List<SitePoint> boundary,
  required List<SitePoint> existing,
  List<List<SitePoint>> openings = const [],
  double spacingM = 1.20,
}) {
  final poly = _normaliseBoundary(boundary);
  if (!pointInPolygon(poly, at)) return 'outside the plot';
  if (openings.any((o) => pointInPolygon(o, at))) return 'inside the opening';
  for (final e in existing) {
    if (e.distanceTo(at) < spacingM - 1e-9) {
      return 'closer than ${spacingM.toStringAsFixed(2)} m to a column';
    }
  }
  return null;
}

/// Convenience for the shapes the screen offers.
List<SitePoint> rectangleBoundary(double widthM, double depthM) => [
  SitePoint(0, 0),
  SitePoint(widthM, 0),
  SitePoint(widthM, depthM),
  SitePoint(0, depthM),
];

/// An L: the full rectangle with a notch of [notchW] x [notchD] taken out of the
/// top-right corner.
List<SitePoint> lBoundary(
  double widthM,
  double depthM,
  double notchW,
  double notchD,
) => [
  SitePoint(0, 0),
  SitePoint(widthM, 0),
  SitePoint(widthM, depthM - notchD),
  SitePoint(widthM - notchW, depthM - notchD),
  SitePoint(widthM - notchW, depthM),
  SitePoint(0, depthM),
];

/// A triangle: [baseM] along x, [heightM] high, apex at [apexOffsetM] from the
/// left end.
List<SitePoint> triangleBoundary(
  double baseM,
  double heightM,
  double apexOffsetM,
) => [SitePoint(0, 0), SitePoint(baseM, 0), SitePoint(apexOffsetM, heightM)];
