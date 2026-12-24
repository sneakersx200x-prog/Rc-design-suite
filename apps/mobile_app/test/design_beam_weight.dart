import 'package:astruct/building_model.dart';

/// The beams' own weight per floor, worked from the model's own depth.
///
/// The depth is not a constant: it comes out of the beam design, and it moves
/// with the spans and the loads. A hand number pinned to one depth goes stale
/// the next time a beam gets deeper, and the test then fails for a reason that
/// has nothing to do with what it checks. This reads the same two sources
/// load_chain.dart reads - the per-line depth, and the provisional depth when
/// no line could be sized - so the expectation follows the design instead of
/// pinning it.
///
/// The depth is the net depth below the slab: the slab's own weight is already
/// in the areal load, and the part of the beam inside the slab is slab.
double beamWeightPerFloor(BuildingModel m) {
  var total = 0.0;
  for (final line in m.beamLines) {
    final depthMm = m.beamDepthPerLine[line.name] ?? m.beamDepthM * 1000;
    final net = depthMm / 1000 - m.slabThicknessM;
    total += m.beamWidthM * (net > 0 ? net : 0.0) * 25.0 * line.totalSpanM;
  }
  return total;
}
