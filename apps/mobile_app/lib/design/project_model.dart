// The building a design screen computes on.
//
// A screen that designs slabs used to build its own model with five storeys at
// 3.1 m written into it, so a project with seven storeys at 3.5 m was designed
// as a five-storey building. The model is the project's, and the only number a
// screen adds is the load it is designing for.

import '../app_state.dart';
import '../building_model.dart';

/// The project's building with [wuKnm2] as its design load.
///
/// With no project open the app's own default building is returned, which is
/// what a screen with nothing to design has always opened on; the caller says so
/// on screen the way the rest of the app does.
BuildingModel projectModelForScreen(double? wuKnm2) {
  final project = AppState.instance.project;
  if (project == null) {
    return BuildingModel(
      designLoadKnm2: wuKnm2 ?? 0,
      floors: 5,
      storeyHeightM: 3.1,
    );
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
    designLoadKnm2: wuKnm2,
  );
}
