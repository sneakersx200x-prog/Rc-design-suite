// The concrete the building takes, from its own geometry.
//
// The materials card used to take the footings' volume alone, which is the
// concrete under the ground and nothing above it: on a five-storey building the
// cement computed from it was a third of the cement the sheet's bill carries,
// and a cost built on it would have been wrong in the direction that looks
// cheap. So the volume is summed from the model: the slabs by floor area and
// thickness, the beams by their own lines and designed depth, the columns by
// their count and height, and the footings from the design that sized them.
//
// What it does not count, and says so: stairs, the openings cut in a slab (the
// plan area is already net of them), and any element the model does not draw.
// A bill of a building is not a take-off of a building, and the page that
// prints this is a review page.

import '../building_model.dart';

/// The RC concrete of the building, m3, waste not included.
///
/// [footingsConcreteM3] is the design's own total for the pads, so the ground
/// storey is counted once: the columns here start at the top of the footings.
double buildingConcreteM3(
  BuildingModel model, {
  required double footingsConcreteM3,
}) {
  final floors = model.floors;
  final slab = model.planAreaM2 * model.slabThicknessM * floors;

  // Every beam line: the grid's own lines, one set per direction, at the depth
  // the engine designed for the heaviest line. A line that could not be sized
  // takes the model's fallback depth, which is the depth the drawings use too.
  final beamLength =
      (model.ySpans.length + 1) * model.widthM +
      (model.xSpans.length + 1) * model.depthM;
  final beams = beamLength * model.beamWidthM * model.beamDepthM * floors;

  // The columns the plan placed, each one a full storey tall on every floor.
  final columns =
      model.columns.length *
      model.columnSideM *
      model.columnSideM *
      model.storeyHeightM *
      floors;

  return slab + beams + columns + footingsConcreteM3;
}

/// The beam soffit the plaster area is taken on: two sides of every beam above
/// the slab, on every floor. The sheet adds it to the plaster area, so the
/// takeoff needs the same number.
double beamSoffitAreaM2(BuildingModel model) {
  final beamLength =
      (model.ySpans.length + 1) * model.widthM +
      (model.xSpans.length + 1) * model.depthM;
  final depthBelowSlab = model.beamDepthM - model.slabThicknessM;
  if (depthBelowSlab <= 0) return 0;
  return 2 * depthBelowSlab * beamLength * model.floors;
}
