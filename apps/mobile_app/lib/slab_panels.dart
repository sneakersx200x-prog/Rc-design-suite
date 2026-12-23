import 'app_state.dart';
import 'building_model.dart';
import 'loads_engine.dart';
import 'slab_two_way.dart';

/// The slab panels of a model, designed, in one place.
///
/// The slab screen designed its panels itself, and the bar schedule was handed
/// no panels at all, so the schedule and the bill carried a slab steel of zero
/// in every project, not only in the demo: the number existed and nothing was
/// wired to it. One function now answers for all three, so a panel cannot be
/// designed twice and come out two ways.

/// The thickness the project holds, in millimetres.
double slabThicknessFromAppState() =>
    AppState.instance.project?.number('slab', 'thickness', 140) ?? 140;

/// Every panel the engine designs, with the design it produced.
///
/// A panel whose short span is zero, or whose long span is twice the short one,
/// is not a two-way solid panel and is left out - the same rule the slab screen
/// applies before it prints one.
List<({String id, TwoWayDesign design})> designedSlabPanels({
  required BuildingModel model,
  required double thicknessMm,
}) {
  final loads = computeLoads(referenceLoadsInputs());
  final wu = loads.ultimate;
  final out = <({String id, TwoWayDesign design})>[];
  for (final p in model.panels) {
    final lx = p.x1 - p.x0;
    final ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly;
    final short = lx > ly ? ly : lx;
    if (short <= 0 || long / short >= 2) continue;
    out.add((
      id: p.id,
      design: designTwoWaySolid(
        shortSpan: short,
        longSpan: long,
        wuKnm2: wu,
        wDeadKnm2: loads.deadFloor,
        wLiveKnm2: loads.liveFloor,
        fcu: 30,
        fy: 400,
        // His Inputs!C32 slab cover, and the 10 mm bar the sheet designs its
        // slabs with: the two values that reproduce his row 24 cells.
        coverMm: 20,
        barMm: 10,
        shortContinuity: 1,
        longContinuity: 1,
        thicknessOverrideMm: thicknessMm,
      ),
    ));
  }
  return out;
}
