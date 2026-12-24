import 'dart:math' as math;

/// His Beams sheet's reduction of a slab panel's load onto the beams that edge
/// it, transcribed from the cells rather than restated from a textbook.
///
/// The cells: `Beams!P` is the moment-equivalent line load and `Beams!Q` the
/// shear-equivalent one, both kN/m, summed over the panels beside a span. The
/// geometry they index is `Slabs!I` (short side S), `Slabs!J` (long side L),
/// `Slabs!K` (r = L/S), `Slabs!M` (which direction is short) and `Slabs!S`
/// (the one-way flag); the load is `Loads!C34` = MAX(wu_f, wu_r).
///
/// For a panel of short side S, long side L, r = L/S, at factored load w:
///
///   beam along the short direction:
///     P = MAX(w S/3,            w L/2 / (1 + r^4))
///     Q = MAX(w S/4,            w L/2 / (1 + r^4))
///   beam along the long direction:
///     P = MAX(w S/6 (3-(S/L)^2), w S/2 r^4 / (1 + r^4))
///     Q = MAX(w S/4 (2-S/L),     w S/2 r^4 / (1 + r^4))
///   one-way panel (r >= 2): the beam along the short direction carries
///   nothing, the beam across it carries w S/2.
///
/// Checked against the sheet's own cells at w = 12.853: a 5.0 x 6.0 panel
/// gives P = 21.4216666666667 on an X beam (`Beams!P8`) and Q = 16.06625
/// (`Beams!Q8`); the same panel gives P = 24.6944212962963 on a Y beam
/// (`Beams!P50`) and Q = 21.6781467985424 (`Beams!Q50`).
///
/// One thing the cells do not do, and it matters: P and Q are not the panel's
/// load divided out. P is inflated by 4/3 to preserve the peak moment of a
/// non-uniform load, so the four edge beams carrying P sum to 1.32 times the
/// panel. Q is the equilibrium one only while its first branch governs: once
/// r^4/(1+r^4) passes (2 - S/L)/2, which is r above about 1.06, the second
/// branch is larger and the four edges sum to more than the panel. On a
/// 5.0 x 6.0 panel Q sums to 1.091 times the panel; on a square panel it sums
/// to exactly 1.000. That is the sheet's rule, not an error here.
class SlabBeamShare {
  const SlabBeamShare({
    required this.momentKnm,
    required this.shearKnm,
    required this.fromPanels,
  });

  /// `Beams!P`: the moment-equivalent share, what a beam's moment is sized on.
  final double? momentKnm;

  /// `Beams!Q`: the shear-equivalent share, what a beam's shear is sized on
  /// and the one that reaches the frame and the columns.
  final double? shearKnm;

  /// False when no panel touches the span, so the share is not a slab load at
  /// all rather than a zero one.
  final bool fromPanels;

  static const SlabBeamShare none =
      SlabBeamShare(momentKnm: null, shearKnm: null, fromPanels: false);
}

/// One slab panel's plan geometry, so the rule can be applied without the
/// model it came from.
class SlabPanelGeometry {
  const SlabPanelGeometry({
    required this.x0,
    required this.x1,
    required this.y0,
    required this.y1,
  });

  final double x0, x1, y0, y1;

  double get widthM => x1 - x0;
  double get depthM => y1 - y0;
  double get areaM2 => widthM * depthM;

  /// `Slabs!I`: the short side.
  double get shortM => math.min(widthM, depthM);

  /// `Slabs!J`: the long side.
  double get longM => math.max(widthM, depthM);

  /// `Slabs!M`: true when the short side runs along X, which is the sheet's
  /// sl_sdir = 1.
  bool get shortIsX => widthM <= depthM;
}

/// The share one panel puts on one beam, by the sheet's own expressions.
///
/// [beamAlongX] is the sheet's B: 1 for a beam running in X, 2 for Y.
SlabBeamShare slabShareOnBeam({
  required double wuKnm2,
  required double panelWidthM,
  required double panelDepthM,
  required bool beamAlongX,
}) {
  final s = math.min(panelWidthM, panelDepthM);
  final l = math.max(panelWidthM, panelDepthM);
  if (s <= 0 || l <= 0) {
    return const SlabBeamShare(momentKnm: 0, shearKnm: 0, fromPanels: true);
  }
  final shortIsX = panelWidthM <= panelDepthM;
  final beamAlongShort = beamAlongX == shortIsX;
  final r = l / s;
  // Slabs!S, the one-way flag, at sys_i <> 2: a panel twice as long as it is
  // wide spans the short way and gives the long beams nothing.
  if (r >= 2) {
    final w = beamAlongShort ? 0.0 : wuKnm2 * s / 2;
    return SlabBeamShare(momentKnm: w, shearKnm: w, fromPanels: true);
  }
  final r4 = math.pow(r, 4).toDouble();
  final double moment;
  final double shear;
  if (beamAlongShort) {
    moment = math.max(wuKnm2 * s / 3, wuKnm2 * l / 2 / (1 + r4));
    shear = math.max(wuKnm2 * s / 4, wuKnm2 * l / 2 / (1 + r4));
  } else {
    moment = math.max(
      wuKnm2 * s / 6 * (3 - math.pow(s / l, 2).toDouble()),
      wuKnm2 * s / 2 * r4 / (1 + r4),
    );
    shear = math.max(
      wuKnm2 * s / 4 * (2 - s / l),
      wuKnm2 * s / 2 * r4 / (1 + r4),
    );
  }
  return SlabBeamShare(momentKnm: moment, shearKnm: shear, fromPanels: true);
}

/// True when his Beams!Q is set by the r^4 branch on this panel's long edges,
/// which is the case where the four edges carry more than the panel itself.
///
/// It is a property of the ratio alone: the r^4 term beats the trapezoid once
/// r^4/(1+r^4) passes (2 - S/L)/2, which is r above about 1.06. A square panel
/// is exactly the boundary, and a one-way panel is not this branch at all.
bool r4BranchGoverns({
  required double panelWidthM,
  required double panelDepthM,
}) {
  final s = math.min(panelWidthM, panelDepthM);
  final l = math.max(panelWidthM, panelDepthM);
  if (s <= 0 || l <= 0 || l / s >= 2) return false;
  final r4 = math.pow(l / s, 4).toDouble();
  return s / 2 * r4 / (1 + r4) > s / 4 * (2 - s / l);
}

/// The shares on every span of one grid line, one per span in order.
///
/// A span with a panel on each side carries the sum of the two: that is what
/// the sheet does with its N and O columns, one per adjacent panel.
List<SlabBeamShare> beamLineShares({
  required List<double> xLines,
  required List<double> yLines,
  required bool alongX,
  required int gridIndex,
  required List<SlabPanelGeometry> panels,
  required double? wuKnm2,
}) {
  // The beams run along one set of grid lines and sit on a line of the other:
  // an X beam spans between X lines and stands on a Y line.
  final parallel = alongX ? xLines : yLines;
  final perpendicular = alongX ? yLines : xLines;
  if (gridIndex < 0 || gridIndex >= perpendicular.length) return const [];
  final here = perpendicular[gridIndex];
  final spans = <double>[
    for (var i = 0; i + 1 < parallel.length; i++)
      parallel[i + 1] - parallel[i],
  ];
  final out = <SlabBeamShare>[];
  var start = parallel.first;
  for (var k = 0; k < spans.length; k++) {
    var moment = 0.0, shear = 0.0;
    var found = false;
    for (final p in panels) {
      final bool adjacent;
      if (alongX) {
        adjacent = ((p.y0 - here).abs() < 1e-9 ||
                (p.y1 - here).abs() < 1e-9) &&
            (p.x0 - start).abs() < 1e-9;
      } else {
        adjacent = ((p.x0 - here).abs() < 1e-9 ||
                (p.x1 - here).abs() < 1e-9) &&
            (p.y0 - start).abs() < 1e-9;
      }
      if (!adjacent) continue;
      found = true;
      if (wuKnm2 == null) continue;
      final share = slabShareOnBeam(
        wuKnm2: wuKnm2,
        panelWidthM: p.widthM,
        panelDepthM: p.depthM,
        beamAlongX: alongX,
      );
      moment += share.momentKnm ?? 0;
      shear += share.shearKnm ?? 0;
    }
    out.add(
      found && wuKnm2 != null
          ? SlabBeamShare(momentKnm: moment, shearKnm: shear, fromPanels: true)
          : SlabBeamShare.none,
    );
    start += spans[k];
  }
  return out;
}
