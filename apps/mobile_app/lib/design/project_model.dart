// The building a design screen computes on.
//
// A screen that designs slabs used to build its own model with five storeys at
// 3.1 m written into it, so a project with seven storeys at 3.5 m was designed
// as a five-storey building. The model is the project's, and the only number a
// screen adds is the load it is designing for.

import '../app_state.dart';
import '../building_model.dart';

/// The project's building, with the loads the project holds.
///
/// The design load is not passed in any more: it is the loads' own factored
/// result, so a screen cannot hand the model a number of its own. With no
/// project open the app's default building is returned, and the caller says so
/// on screen the way the rest of the app does.
BuildingModel projectModelForScreen([double? _]) {
  final project = AppState.instance.project;
  if (project == null) {
    return BuildingModel(loads: AppState.instance.loads);
  }
  final m = AppState.instance.model;
  return BuildingModel(
    xSpans: m.xSpans,
    ySpans: m.ySpans,
    floors: m.floors,
    storeyHeightM: m.storeyHeightM,
    storeyHeights: m.storeyHeights,
    columnSideM: m.columnSideM,
    beamWidthM: m.beamWidthM,
    slabThicknessM: m.slabThicknessM,
    stairI: m.stairI,
    stairJ: m.stairJ,
    loads: AppState.instance.loads,
  );
}
