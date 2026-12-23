import '../app_state.dart';
import '../schedule_engine.dart';
import '../slab_panels.dart';
import '../walls_screen.dart';
import '../wall_engine.dart';
import 'set_from_model.dart';
import 'set_pdf.dart';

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
    projectName: name,
    revision: 'A',
    date: date ?? DateTime.now(),
    isDemo: AppState.instance.project == null,
    walls: designWalls(walls ?? demoWalls, demoWallConfig),
    wallConfig: demoWallConfig,
    // The panels are designed here, once, from the same thickness and the same
    // engine the slab screen uses: without them the schedule carries no slab
    // mark and the bill prints a slab steel of zero.
    schedule: scheduleForModel(
      model,
      panels: designedSlabPanels(
        model: model,
        thicknessMm: slabThicknessFromAppState(),
      ),
    ),
    slab: slabSettingsFromAppState(),
  );
}

/// The file name the set is saved under: the member name and the project, in
/// the same shape every other export uses.
String appSetFileName() {
  final name = AppState.instance.projectName ?? 'Default model (demo)';
  return 'Design report - $name.pdf';
}
