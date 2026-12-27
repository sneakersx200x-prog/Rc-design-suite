// The deepest beam that meets each column's joint, from the building's own
// geometry.
//
// A column's clear height is the storey height less the deepest beam the
// column meets at that joint: cl 6-5-1-2 and the slenderness it feeds both read
// the clear height, and a column surrounded by 300 mm beams has a longer one
// than a column meeting a 700 mm beam. `ColumnsConfig.beamMaxDepthMm` is one
// number for the whole building - 700 by default - and a single number cannot
// be the deepest beam at two joints that meet different beams.
//
// Pure Dart: no Flutter, no file.

import 'dart:math' as math;

import 'beam_loads.dart';
import 'building_model.dart';

/// The deepest beam meeting each column, in mm, by column code (`C1`, `C2`).
///
/// The value for a column is the larger of the designed depth of the two lines
/// that cross at it, because both meet the joint. A column whose line has no
/// design is **absent** from the map, not present with a zero: a joint nobody
/// solved has no beam depth, and a depth of zero would silently leave the clear
/// height at the full storey while a building-wide 700 shortens every column in
/// the building by the same amount.
///
/// [depthMmByLine] lets a caller that already has the depths - a convergence
/// pass, a screen with a settled design - hand them in instead of paying for
/// the beam designs again. Left null, the lines are designed here.
Map<String, double> beamDepthByJoint(
  BuildingModel model, {
  double? fcu,
  double? fy,
  Map<String, double>? depthMmByLine,
}) {
  final out = <String, double>{};
  final byName = <String, double>{};
  if (depthMmByLine != null) byName.addAll(depthMmByLine);

  double? depthOf(String lineName) {
    final known = byName[lineName];
    if (known != null) return known > 0 ? known : null;
    final line = model.beamLines.cast<BeamLine?>().firstWhere(
      (l) => l != null && l.name == lineName,
      orElse: () => null,
    );
    if (line == null) return null;
    final d = designBeamLineWithLoads(model, line, fcu: fcu, fy: fy);
    if (d == null || d.design.depthMm <= 0) return null;
    byName[lineName] = d.design.depthMm;
    return d.design.depthMm;
  }

  // The slab sits on the column whether or not a beam does. A joint with no
  // beam still has a slab above it, so the clear height is never the full
  // storey: the sheet says the same in its `sys_i = 3` branch, where a flat
  // slab deducts `t_slab` because there is no beam to deduct. Written as a
  // maximum it covers both, and needs no `sys_i` - a flat building takes the
  // slab because it has nothing deeper, a beamed one takes its beam because
  // the beam is deeper than any slab.
  final slabMm = model.slabThicknessM * 1000;

  for (final c in model.columns) {
    // The X line at this column's y and the Y line at its x: the two beams that
    // meet the joint.
    final x = depthOf('X${c.j + 1}');
    final y = depthOf('Y${c.i + 1}');
    if (x == null || y == null) {
      // No line at all: a building with no beams, where the slab is the only
      // thing above the column. A line that exists but has no design is a
      // different matter and stays absent, because then the joint was not
      // solved and a depth from the slab alone would read as a solved one.
      if (model.beamLines.isEmpty) out[c.id] = slabMm;
      continue;
    }
    out[c.id] = math.max(math.max(x, y), slabMm);
  }
  return out;
}

/// The deepest beam in the building, mm: the sheet's `bm_tmax`, computed from
/// the lines rather than stored.
///
/// `'Beams Beams'!$J$6` is `MAX` over the active beams' depths, and its value
/// in the sheet is 700 - the number `ColumnsConfig.beamMaxDepthMm` used to hold
/// frozen in the code. Frozen is the defect: a beam that changes depth changes
/// the sheet's number and not the app's.
///
/// Null when no line has a design. Not 700, and not zero: a building with no
/// active beam has no deepest beam, and the column design then has no clear
/// height to measure.
double? beamMaxDepthInBuilding(
  BuildingModel model, {
  double? fcu,
  double? fy,
}) {
  double? deepest;
  for (final line in model.beamLines) {
    final d = designBeamLineWithLoads(model, line, fcu: fcu, fy: fy);
    final depth = d?.design.depthMm ?? 0;
    if (depth <= 0) continue;
    if (deepest == null || depth > deepest) deepest = depth;
  }
  return deepest;
}
