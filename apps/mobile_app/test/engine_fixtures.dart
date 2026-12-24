// The project a test designs for, in one place.
//
// The app has no fallback for the two grades it designs on: a project with no
// f_cu and no f_y gets a refusal, on purpose, because a design on grades nobody
// entered is a design for another building. A test that opens a screen without
// a project therefore gets no design at all, the screen draws its refusal, and
// the test fails on `firstWhere` finding nothing or on a `!` that was handed
// null. The failure reads as a broken screen when what was missing was the
// project the screen was asked to draw.
//
// The grades here are his, from named cells of his own workbook: f_cu 30 N/mm2
// at Inputs C27 and f_y 400 N/mm2 at Inputs C28, the same two
// [hisProject] reads. They are not values chosen for a test.

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';

/// f_cu 30 N/mm2, his Inputs C27.
const double kFixtureFcu = 30;

/// f_y 400 N/mm2, his Inputs C28.
const double kFixtureFy = 400;

/// A project that carries the two grades and nothing else, so a screen that
/// designs an element has a building to design it for.
Project fixtureProject({String name = 'fixture'}) => Project(
  name: name,
  modules: <String, Map<String, dynamic>>{
    'slab': <String, dynamic>{'fcu': kFixtureFcu, 'fy': kFixtureFy},
  },
);

/// Put that project in place. Call it in `setUp`, or once at the top of `main`
/// when the whole file designs.
///
/// Not for a file that builds its own project: `startProjectIfNone` returns the
/// project that is already there, so a fixture installed behind a test that
/// means to open its own leaves it designing for the fixture's grades.
void installFixtureProject([Project? project]) {
  AppState.instance.project = project ?? fixtureProject();
}

/// Take it away again, so a later file or test does not design on it by
/// accident. Call it in `tearDown`.
void clearFixtureProject() => AppState.instance.project = null;

/// A building with spans: 3 x 5 m by 2 x 6 m. A model with no spans has no
/// beam lines, and a test that asserts about "the first line" of it is
/// asserting about nothing.
BuildingModel fixtureModel({
  List<double> xSpans = const [5, 5, 5],
  List<double> ySpans = const [6, 6],
}) => BuildingModel(xSpans: xSpans, ySpans: ySpans);

/// One bay, for a test that wants a single line and no neighbour to carry load
/// for it.
BuildingModel fixtureSingleSpanModel() =>
    BuildingModel(xSpans: const [5], ySpans: const [6]);

/// A span wide enough that no section fits the headroom, so the design refuses
/// instead of returning one. For the tests that prove the refusal path.
BuildingModel fixtureRefusingModel() =>
    BuildingModel(xSpans: const [8], ySpans: const [8]);

/// The first beam line of a model that has one.
BeamLine fixtureBeamLine(BuildingModel model) => model.beamLines.first;
