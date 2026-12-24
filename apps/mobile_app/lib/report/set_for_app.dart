import '../app_state.dart';
import '../punching_screen.dart';
import '../schedule_engine.dart';
import '../walls_screen.dart';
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
    walls: designWalls(walls ?? const <WallInput>[], demoWallConfig),
    wallConfig: demoWallConfig,
    schedule: scheduleForModel(model),
    // The punching sheet was never in the app's own set: appSet() did not pass
    // a design, and setForModel dropped the member when it was null. So the
    // block the punch screen shows had no page in the file he exports. It is
    // passed now, and a project without a grade gets the refusal page rather
    // than a missing sheet.
    punching: projectPunching(),
    slab: slabSettingsFromAppState(),
  );
}

/// The file name the set is saved under: the member name and the project, in
/// the same shape every other export uses.
String appSetFileName() {
  final name = AppState.instance.projectName ?? 'Default model (demo)';
  return 'Design report - $name.pdf';
}
