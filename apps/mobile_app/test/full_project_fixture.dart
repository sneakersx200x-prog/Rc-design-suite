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
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';
import 'schedule_materials_fixture.dart';

Project fullFixtureProject({
  double fcu = 30,
  double fy = 420,
  double columnCoverMm = 25,
  double fireHours = 2,
}) {
  final p = Project(name: 'full fixture');
  // The geometry, as the New project form writes it.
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
  // A borehole, because a project with none draws the geotech screen's refusal
  // and nothing else: the recommendation, the layer table and the pile rows are
  // never rendered, so a render test of that screen measures an empty page and
  // reports it clean.
  p.setValue(
    'geotech',
    'state',
    '{"holes":[{"id":"BH-1","x":0,"y":0,"gwt":4,"groundLevel":12,'
        '"layers":[{"from":0,"to":6,"kind":4,"cu":80,"gamma":18},'
        '{"from":6,"to":15,"kind":1,"spt":20,"phi":32,"gamma":19}]}],'
        '"founding":2,"qAll":150,"pileDiameterMm":600,"pileLengthM":15}',
  );
  return p;
}

/// Put the full project in place. Call it in `setUp`.
void installFullFixtureProject([Project? project]) {
  AppState.instance.project = project ?? fullFixtureProject();
}

/// Take it away again, so a later test does not design on it by accident.
void clearFullFixtureProject() => AppState.instance.project = null;

/// A project that carries every input the screens design from.
///
/// Built with [projectWithMaterials]'s two grades so they have one source, then given the
/// geometry, the cover, the survey and the loads the same helpers the app's own
/// form writes.
Project fullProject({String name = 'full'}) {
  // One definition of the project, the shared one: the grades, the geometry,
  // the cover and the loads are `fullFixtureProject`'s, and this function only
  // exists so the install below can name it.
  final p = fullFixtureProject();
  if (name != 'full') return p;
  // The building: the geometry the New project form opens on. Without spans and
  // storeys there are no beam lines, no columns and no load chain, and a screen
  // that draws a building draws an empty one.
  // The panel's bar and thickness, the two the slab screen reads for itself.
  p.setValue('slab', 'barDia', 12.0);
  p.setValue('slab', 'thickness', 140.0);
  return p;
}

/// Put that project in place, with everything that hangs off it.
///
/// The order matters twice. The survey, the cover and the loads are written
/// through `AppState.touch`, which writes to the project that is open, so the
/// project goes in first. The footings are seeded from the model's own columns
/// before the project's soil is written into the shared object, because seeding
/// replaces that object and would take the soil with it.
void installFullProject({String name = 'full'}) {
  AppState.instance.project = fullProject(name: name);
  enterSurvey();
  enterCover();
  enterLoads();
  AppState.instance.seedFootingsFromModel();
  enterFootingInputs();
  AppState.instance.touch('footings', 'haunchSingle', 250.0);
  AppState.instance.touch('footings', 'haunchCombined', 300.0);
  // The pile cap keeps its own object and reads nothing from AppState, so a
  // project that holds both grades still leaves the cap refusing.
  PileCapProject.shared = PileCapProject(
    input: const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
  );
}

/// Take it all away again, so the next test does not design on it by accident.
///
/// Three of these are singletons that outlive a test: the project, the footings
/// and the cap. A test that installed one and left it made the next test's shot
/// differ from the same shot run alone.
void clearFullProject() {
  AppState.instance.project = null;
  FootingsProject.resetShared();
  PileCapProject.resetShared();
}
