import '../app_state.dart';
import '../punching_screen.dart';
import '../schedule_engine.dart';
import '../wall_engine.dart';
import 'set_from_model.dart';
import 'set_pdf.dart';
import '../walls_store.dart';

/// The whole set for the project that is open, assembled from the app's own
/// engines. One place, so the button that makes the file and the test that
/// holds it make the same document.
///
/// A sheet that a screen disclaims stays disclaimed here: the member verdicts
/// come from the same designs the sheets print, and the cover counts them.
SetPdfReport appSet({DateTime? date}) {
  final model = AppState.instance.model;
  final name = AppState.instance.projectName ?? 'Default model (demo)';
  final walls = projectWalls();
  return setForModel(
    model,
    lang: AppState.instance.documentLanguage,
    projectName: name,
    revision: 'A',
    date: date ?? DateTime.now(),
    isDemo: AppState.instance.project == null,
    // His walls, or none: a set that prints the demo rows is a set for a
    // building nobody designed.
    walls: designWalls(walls ?? const <WallInput>[], wallConfigFromAppState()),
    wallConfig: wallConfigFromAppState(),
    // The grades the set designs on, handed to the schedule too: the set's beam
    // sheets are designed on the slab grades, and a schedule built without them
    // had no beam row, so the bill printed 0.0 kg of beam steel beside seven
    // drawn beams.
    schedule: scheduleForModel(
      model,
      fcu: slabSettingsFromAppState().fcu,
      fy: slabSettingsFromAppState().fy,
    ),
    // The punching sheet was never in the app's own set: appSet() did not pass
    // a design, and setForModel dropped the member when it was null. So the
    // block the punch screen shows had no page in the file he exports. It is
    // passed now, and a project without a grade gets the refusal page rather
    // than a missing sheet.
    punching: projectPunching(),
    slab: slabSettingsFromAppState(),
    // The survey the project holds: every element sheet prints its level from
    // this datum, and a project with no survey prints "level not entered"
    // rather than a number computed off a storey height.
    levels: AppState.instance.levels,
  );
}

/// The file name the set is saved under: the member name and the project, in
/// the same shape every other export uses.
String appSetFileName() {
  final name = AppState.instance.projectName ?? 'Default model (demo)';
  // The language is in the name because the two files are different papers with
  // the same title: two "Design report - X.pdf" in the downloads folder is one
  // file the reader has to open to tell from the other.
  final lang = AppState.instance.documentLanguage;
  return 'Design report - $name - $lang.pdf';
}
