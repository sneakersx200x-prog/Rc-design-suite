import 'package:flutter/widgets.dart';

import 'load_model.dart';
import 'loads_engine.dart';
import 'building_model.dart';
import 'cover_inputs.dart';
import 'his_project.dart';
import 'project_store.dart';

// ---------------------------------------------------------------------------
// The one project the app is working on. Screens read their starting values
// from it and write every change back through touch(), which saves debounced.
// If no project has been loaded (as in a widget test that pumps the app
// directly), the screens fall back to their built-in defaults and nothing is
// written anywhere.
// ---------------------------------------------------------------------------

class AppState {
  AppState._();
  static final AppState instance = AppState._();

  ProjectStore store = ProjectStore();
  Project? project;

  /// Bumped on every change the interface has to follow: the language and the
  /// theme, and a project being opened or created.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// Bumped on every value written into the project. A screen that can also be
  /// changed from elsewhere listens to this, so it shows the stored number
  /// rather than rebuilding the whole app on every keystroke.
  final ValueNotifier<int> valueRevision = ValueNotifier<int>(0);
  void _bump() => revision.value++;

  /// False when there is nowhere to write: a browser, or a device whose
  /// documents directory cannot be reached. The app still runs and still
  /// computes, and it says so rather than pretending the work is kept.
  bool persistent = true;

  /// Why storage failed, in words a person can act on: the step, the path the
  /// app tried, and what the platform said. Null when nothing has failed.
  /// A silent fallback to memory is what turned three defects into five rounds
  /// of guesswork, so the failure is kept and shown rather than swallowed.
  String? storageError;

  /// The last action that failed, in the same shape, for a screen to print
  /// beside the button that failed.
  String? lastActionError;

  Future<void> ensureLoaded() async {
    try {
      await _load();
      storageError = null;
    } catch (e) {
      // No storage: work in memory so the app is usable, and say on screen
      // that nothing will be kept and why.
      persistent = false;
      storageError = 'Could not open the app folder: $e';
      project = Project(name: 'مشروع جديد');
    }
  }

  Future<void> _load() async {
    var projects = await store.list();
    if (projects.isEmpty) {
      project = await store.create(
        'مشروع جديد',
        sourceBuild: 'build311',
        sourceSha:
            '28718e2cb740cd227f16c52ce693b3411db707fed2100665847ada485a4337fa',
      );
    } else {
      project = projects.first;
      store.setActive(projects.first);
    }
    // His building, once, beside whatever else is here: the demo stays and both
    // are openable, because he will want to look at each of them. The project
    // is seeded from his own workbook and says so.
    if (!projects.any((p) => p.name == hisProjectName)) {
      final his = hisProject();
      final before = project;
      final seeded = await store.createWithGeometry(
        name: hisProjectName,
        xSpans: his.model.xSpans,
        ySpans: his.model.ySpans,
        floors: his.model.floors,
        storeyHeightM: his.model.storeyHeightM,
        designLoadKnm2: his.model.designLoadKnm2,
      );
      seeded.sourceBuild = hisWorkbookBuild;
      seeded.sourceSha = hisWorkbookSha;
      await store.save(seeded);
      // Seeding must not take the app off the project it opened with.
      if (before != null) {
        project = before;
        store.setActive(before);
      }
    }
  }

  /// A project the user made, with the geometry they typed. It becomes the
  /// active project at once, so the screens that read AppState see it without a
  /// restart.
  Future<Project> createProject({
    required String name,
    required List<double> xSpans,
    required List<double> ySpans,
    required int floors,
    required double storeyHeightM,
    required double designLoadKnm2,
  }) async {
    try {
      final p = await store.createWithGeometry(
        name: name,
        xSpans: xSpans,
        ySpans: ySpans,
        floors: floors,
        storeyHeightM: storeyHeightM,
        designLoadKnm2: designLoadKnm2,
      );
      project = p;
      lastActionError = null;
      _bump();
      return p;
    } catch (e) {
      lastActionError = 'Could not create the project "$name": $e';
      _bump();
      rethrow;
    }
  }

  /// The building the project holds, read from its own saved geometry. A screen
  /// that draws the model reads this rather than making a demo building, which
  /// is how the 3D came to show the same shape whatever he typed.
  BuildingModel get model {
    final p = project;
    if (p == null) return BuildingModel();
    return BuildingModel(
      xSpans: p.numbers('model', 'xSpans', const [5, 5, 5]),
      ySpans: p.numbers('model', 'ySpans', const [6, 6]),
      floors: p.number('model', 'floors', 5).round(),
      storeyHeightM: p.number('model', 'storeyHeightM', 3.1),
      designLoadKnm2: p.number('model', 'designLoadKnm2', 12.853),
    );
  }

  /// Writes a geometry change back to the project, so the model a screen draws
  /// and the model the project keeps are the same model.
  void setGeometry({
    required List<double> xSpans,
    required List<double> ySpans,
    required int floors,
    required double storeyHeightM,
    required double designLoadKnm2,
  }) {
    final p = project;
    if (p == null) return;
    p.setValue('model', 'xSpans', xSpans);
    p.setValue('model', 'ySpans', ySpans);
    p.setValue('model', 'floors', floors);
    p.setValue('model', 'storeyHeightM', storeyHeightM);
    p.setValue('model', 'designLoadKnm2', designLoadKnm2);
    store.saveSoon(p);
    _bump();
  }

  /// The project's name, for the home card.
  String? get projectName => project?.name;

  String text(String module, String key, Object fallback) {
    final v = project?.modules[module]?[key];
    if (v == null) return '$fallback';
    if (v is num) {
      return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    }
    return v.toString();
  }

  double number(String module, String key, double fallback) =>
      project?.number(module, key, fallback) ?? fallback;

  List<double> numbers(String module, String key, List<double> fallback) =>
      project?.numbers(module, key, fallback) ?? fallback;

  /// The project's one load model, read from the project and written back
  /// through [setLoad] so every screen sees the same loads.
  LoadModel get loads => LoadModel(
    slabSelfKnm2: number('loads', 'slabSelf', 3.500),
    sdlKnm2: number('loads', 'sdl', 3.395),
    liveKnm2: number('loads', 'live', 2.000),
    deadFactor: number('loads', 'deadFactor', 1.400),
    liveFactor: number('loads', 'liveFactor', 1.600),
    wallKnm: number('loads', 'wall', 11.024),
  );

  void setLoad(String key, double v) => touch('loads', key, v);

  /// The areal loads he typed on the Loads screen, with his workbook's values
  /// behind any he has not touched. A screen that computes with loads reads
  /// this, so an edit there reaches the model instead of dying on the screen it
  /// was typed on.
  LoadsInputs get loadsInputs {
    final r = referenceLoadsInputs();
    return LoadsInputs(
      gConc: number('loads', 'gConc', r.gConc),
      tSlab: number('loads', 'tSlab', r.tSlab),
      finishes: number('loads', 'finishes', r.finishes),
      plaster: number('loads', 'plaster', r.plaster),
      partitions: number('loads', 'partitions', r.partitions),
      extra: number('loads', 'extra', r.extra),
      roofFinishes: number('loads', 'roofFinishes', r.roofFinishes),
      live: number('loads', 'live', r.live),
      roofLive: number('loads', 'roofLive', r.roofLive),
      gammaD: number('loads', 'gammaD', r.gammaD),
      gammaL: number('loads', 'gammaL', r.gammaL),
    );
  }

  void touch(String module, String key, Object? value) {
    final p = project;
    if (p == null) return;
    p.setValue(module, key, value);
    store.saveSoon(p);
    valueRevision.value++;
  }

  /// The states in which the phone may kill the app without another word. In
  /// any of them everything typed is written first.
  static bool mustFlushOn(AppLifecycleState state) =>
      state == AppLifecycleState.paused ||
      state == AppLifecycleState.inactive ||
      state == AppLifecycleState.hidden ||
      state == AppLifecycleState.detached;

  /// Write the open project now, not on the debounce. Called when a screen is
  /// left and when the app is paused, so an edit cannot be lost to a kill.
  Future<void> flush() async {
    final p = project;
    if (p == null) return;
    await store.flush(p);
  }

  /// The interface language, persisted with the project so it survives a
  /// restart. Arabic is right to left and English is left to right.
  String get language => project?.value<String>('app', 'language') ?? 'en';

  /// dark, light, or system.
  String get themeMode => project?.value<String>('app', 'theme') ?? 'dark';

  void setLanguage(String code) {
    touch('app', 'language', code);
    _bump();
  }

  void setThemeMode(String mode) {
    touch('app', 'theme', mode);
    _bump();
  }
}

/// The covers as the project holds them, read in one place.
///
/// Every screen that prints a fire or a durability verdict takes its numbers
/// from here, so the cover card he edits and the element sheet that checks the
/// same cover cannot drift apart: one store, one reader.
CoverInputs coverInputsFromAppState() {
  final a = AppState.instance;
  return CoverInputs(
    slabMm: a.number('cover', 'slab', 20),
    beamMm: a.number('cover', 'beam', 25),
    columnMm: a.number('cover', 'column', 25),
    footingMm: a.number('cover', 'footing', 50),
    slabPlasterMm: a.number('cover', 'slabPlaster', 0),
    beamPlasterMm: a.number('cover', 'beamPlaster', 0),
    columnPlasterMm: a.number('cover', 'columnPlaster', 0),
    footingPlasterMm: a.number('cover', 'footingPlaster', 0),
    slabThicknessMm: a.number('cover', 'slabThickness', 140),
    // The beam's width is the beam's own and its case is continuous, because
    // the frame is solved as a continuous line: جدول ٢-٢٦ reads them, it is not
    // fed by a selection on a screen.
    beamWidthMm: BuildingModel().beamWidthM * 1000,
    columnLeastDimensionMm: a.number('cover', 'columnLeast', 300),
    durabilityCoverMm: a.number('cover', 'durability', 0),
    fireHours: a.number('cover', 'fireHours', 2),
    prestressed: a.text('cover', 'prestressed', 'false') == 'true',
    exposure: ExposureClass.values.firstWhere(
      (e) => e.name == a.text('cover', 'exposure', 'carbonation'),
      orElse: () => ExposureClass.carbonation,
    ),
    aggregate: AggregateType.values.firstWhere(
      (t) => t.name == a.text('cover', 'aggregate', 'carbonate'),
      orElse: () => AggregateType.carbonate,
    ),
    beamContinuous: true,
  );
}
