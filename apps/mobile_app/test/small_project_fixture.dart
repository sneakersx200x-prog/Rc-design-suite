// The smallest project that still has a building in it: two columns, one bay,
// one storey, one slab.
//
// `full_project_fixture` was built for the screens that need every input - the
// survey, the cover, seven loads, footings and a pile cap - and it hangs a
// widget test that opens the punching screen on it. A screen that only needs to
// know there IS a building should not be handed all of that: the chain it reads
// needs columns and a load, and this is the fewest of each.
//
// Two columns come from one span in x and no span in y: the grid is the
// intersections, so xSpans [5] x ySpans [] is a single line of two columns.
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

/// The project, not yet installed.
Project smallProject({String name = 'small', double fcu = 30, double fy = 420}) {
  final p = Project(name: name);
  // The two grades: every design screen refuses without them.
  p.setValue('slab', 'fcu', fcu);
  p.setValue('slab', 'fy', fy);
  // One slab, one bay, one storey.
  p.setValue('model', 'slabThicknessM', 0.14);
  p.setValue('slab', 'slabThickness', 140);
  p.setValue('model', 'xSpans', <double>[5]);
  p.setValue('model', 'ySpans', <double>[]);
  p.setValue('model', 'floors', 1);
  p.setValue('model', 'storeyHeightM', 3.1);
  p.setValue('model', 'columnSideM', 0.50);
  p.setValue('model', 'beamWidthM', 0.25);
  // The one load: the slab's own weight and the live load on it.
  for (final e in <String, double>{
    'gConc': 25,
    'finishes': 2,
    'plaster': 0.4,
    'partitions': 1,
    'extra': 0,
    'roofFinishes': 2,
    'live': 2,
    'roofLive': 2,
  }.entries) {
    p.setValue('loads', e.key, e.value);
  }
  // The cover, so the sheet is a design and not a list of missing inputs.
  p.setValue('cover', 'exposure', 'carbonation');
  p.setValue('cover', 'aggregate', 'carbonate');
  p.setValue('cover', 'slab', 20);
  p.setValue('cover', 'beam', 25);
  p.setValue('cover', 'column', 25);
  p.setValue('cover', 'footing', 50);
  p.setValue('cover', 'fireHours', 2);
  return p;
}

/// Put it in place. Call it in `setUp`.
void installSmallProject([Project? project]) {
  AppState.instance.project = project ?? smallProject();
}

/// Take it away again, so a later test does not design on it by accident.
void clearSmallProject() => AppState.instance.project = null;
