// A project a screen can design on: the geometry, the two grades, the seven
// loads, and the cover.
//
// engine_fixtures.dart's fixtureProject carries the two grades and nothing
// else, which is right for an engine test and not enough for a screen: the
// columns sheet answers it with "INVALID INPUT - Not computed: exposure class is
// not set, and 7 more" and "No column is designed yet: this project has no
// spans or no storeys". A test that opens a screen and reads what the screen
// drew needs all of it, so it is built here and not in the shared fixture -
// twenty other files design on that one, and widening it would move their
// numbers under them.
//
// Every value is the one the app's own New project form writes
// (startProjectIfNone), so a sheet built on this fixture is the sheet the app
// opens on, not a test building.
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

Project fullFixtureProject({
  double fcu = 30,
  double fy = 420,
  double columnCoverMm = 25,
  double fireHours = 2,
}) {
  final p = Project(name: 'full fixture');
  // The geometry, as the New project form writes it.
  p.setValue('model', 'xSpans', <double>[5, 5, 5]);
  p.setValue('model', 'ySpans', <double>[6, 6]);
  p.setValue('model', 'floors', 5);
  p.setValue('model', 'storeyHeightM', 3.1);
  p.setValue('model', 'storeyHeights', <double>[3.1, 3.1, 3.1, 3.1, 3.1]);
  p.setValue('model', 'columnSideM', 0.50);
  p.setValue('model', 'beamWidthM', 0.25);
  p.setValue('model', 'slabThicknessM', 0.14);
  // The two grades: the beam and the column are not designed without them.
  p.setValue('slab', 'fcu', fcu);
  p.setValue('slab', 'fy', fy);
  // The seven loads his workbook holds, so the figures the suite already has do
  // not move.
  for (final e in <String, double>{
    'gConc': 25,
    'finishes': 1.995,
    'plaster': 0.4,
    'partitions': 1,
    'extra': 0,
    'roofFinishes': 2,
    'live': 2,
    'roofLive': 2,
  }.entries) {
    p.setValue('loads', e.key, e.value);
  }
  // The cover, which is what the sheet's REVIEW is about: without an exposure
  // class the cover requirement is not computed and the sheet says so.
  p.setValue('cover', 'exposure', 'carbonation');
  p.setValue('cover', 'aggregate', 'carbonate');
  p.setValue('cover', 'slab', 20);
  p.setValue('cover', 'beam', 25);
  p.setValue('cover', 'column', columnCoverMm);
  p.setValue('cover', 'footing', 50);
  p.setValue('cover', 'fireHours', fireHours);
  p.setValue('cover', 'slabThickness', 140);
  return p;
}

/// Put the full project in place. Call it in `setUp`.
void installFullFixtureProject([Project? project]) {
  AppState.instance.project = project ?? fullFixtureProject();
}

/// Take it away again, so a later test does not design on it by accident.
void clearFullFixtureProject() => AppState.instance.project = null;
