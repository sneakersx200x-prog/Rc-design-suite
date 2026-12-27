import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'bar_schedule.dart';
import 'load_model.dart';
import 'pile_cap_project.dart';
import 'building_chain.dart';
import 'load_chain.dart';
import 'levels.dart';
import 'loads_engine.dart';
import 'building_model.dart';
import 'frame3_for_model.dart';
import 'lateral_cases_for_project.dart';
import 'wind_project.dart';
import 'column_engine.dart';
import 'column_convergence.dart';
import 'footing_engine.dart';
import 'slab_self_weight.dart';
import 'footings_project.dart';
import 'seismic_project.dart';
import 'seismic_engine.dart';
import 'model_footings.dart';
import 'model_walls.dart';
import 'walls_store.dart';
import 'cover_inputs.dart';
import 'stairs_project.dart';
import 'app_settings.dart';
import 'beams_store.dart';
import 'wall_engine.dart';
import 'plan_columns.dart';
import 'columns_store.dart';
import 'project_store.dart';
import 'timeouts.dart';

// ---------------------------------------------------------------------------
// The one project the app is working on. Screens read their starting values
// from it and write every change back through touch(), which saves debounced.
// If no project has been loaded (as in a widget test that pumps the app
// directly), the screens fall back to their built-in defaults and nothing is
// written anywhere.
// ---------------------------------------------------------------------------

/// How close two axial loads have to be before they are the same load, in kN.
/// A kilogram: a settled row differs from its chain by rounding, not by design,
/// and a row rewritten on that difference never settles.
const int kSettlePasses = 5;
const double kLoadMatchKN = 0.001;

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

  /// The storey the drawings are of, 1-based.
  ///
  /// A beam, a slab and a wall repeat on every floor, so a level on their
  /// section has to name the floor it belongs to; this is the floor the
  /// engineer is looking at. It is a view setting, not project data: it changes
  /// nothing that is computed, only which storey's numbers are printed.
  final ValueNotifier<int> storey = ValueNotifier<int>(1);

  void setStorey(int s) {
    final n = model.floors;
    storey.value = s < 1 ? 1 : (s > n ? n : s);
  }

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

  /// How long a store read is allowed to take before the screen gives up on
  /// it. The number lives in `lib/timeouts.dart` with every other deadline;
  /// this name is kept so the call sites read as the state's own rule.
  static const Duration storeTimeout = kStoreTimeout;

  Future<void> ensureLoaded() async {
    // The app's own settings are read before anything else: the language and
    // the theme are decided from them, and the first frame already has to know
    // both. They were never read at startup, so the file was dead in the app -
    // every write went nowhere and every choice came back as the project's
    // value, which is the language changing on him.
    await AppSettings.instance.load();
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
    var projects = await store.list().timeout(storeTimeout);
    if (projects.isEmpty) {
      // No source stamp: a fresh project has no workbook behind it, and the
      // build and sha of his own file are his, not something to hand out.
      project = await store.create('مشروع جديد').timeout(storeTimeout);
    } else {
      project = projects.first;
      store.setActive(projects.first);
    }
    adoptStoredTheme();
    adoptStoredLanguage();
    adoptStoredDocumentLanguage();
    // Before the footings are seeded, so the chain they are sized on is the
    // one the project's own thickness gives.
    migrateSlabThickness();
    adoptFootings();
    loadStairs();
    seedFootingsFromModel();
    // Nothing of his ships. A fresh install opens on an empty project of its
    // own and no other: his building is his data, and a build handed out in
    // public must not carry it. His own copy lives in the app's storage on his
    // phone, where it was written the first time he opened the app, and an
    // update never removes it.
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
  }) async {
    try {
      final p = await store
          .createWithGeometry(
            name: name,
            xSpans: xSpans,
            ySpans: ySpans,
            floors: floors,
            storeyHeightM: storeyHeightM,
          )
          .timeout(storeTimeout);
      project = p;
      adoptStoredTheme();
      adoptStoredLanguage();
      adoptStoredDocumentLanguage();
      adoptFootings();
      loadStairs();
      seedFootingsFromModel();
      lastActionError = null;
      _bump();
      return p;
    } catch (e) {
      lastActionError = 'Could not create the project "$name": $e';
      _bump();
      rethrow;
    }
  }

  /// Make a project the one the app is working on.
  ///
  /// The Projects list used to mark the row active in the store and stop there:
  /// the chip said CURRENT, and every screen went on reading the project it was
  /// already on, because nothing had made this one the open project. Opening a
  /// project is the whole app switching to it - the numbers its screens read,
  /// the theme it was saved with, the footings and the stair, which live outside
  /// the project file - and the revision bump is what builds the page behind the
  /// list again. The write still owed to the project being left is landed first,
  /// so a keystroke from the last 400 ms is not dropped on the way out.
  Future<void> openProject(Project p) async {
    if (!identical(project, p)) await flush();
    project = p;
    store.setActive(p);
    adoptStoredTheme();
    adoptStoredLanguage();
    adoptStoredDocumentLanguage();
    migrateSlabThickness();
    adoptFootings();
    loadStairs();
    seedFootingsFromModel();
    startedOnOpen = false;
    lastActionError = null;
    _bump();
  }

  /// True when the open project was started because a module was opened with
  /// nothing open, so the module screen can say so in one line.
  bool startedOnOpen = false;

  /// The project a module screen works on, started if there is none.
  ///
  /// Every edit on a module screen goes through [touch], and touch returns at
  /// once when no project is open. So the screen looked alive and saved
  /// nothing: type a thickness, leave, come back, and the default was there
  /// again. Locking him out of the modules is the other wrong answer, because
  /// he taps Slabs and expects a slab. So opening a module with nothing open
  /// starts a project from the same numbers the New project form opens on, and
  /// the screen says in one line that it did.
  Project startProjectIfNone(String name) {
    final open = project;
    if (open != null) return open;
    final p = Project(name: name);
    p.setValue('model', 'xSpans', <double>[5, 5, 5]);
    p.setValue('model', 'ySpans', <double>[6, 6]);
    p.setValue('model', 'floors', 5);
    p.setValue('model', 'storeyHeightM', 3.1);
    p.setValue('model', 'storeyHeights', <double>[3.1, 3.1, 3.1, 3.1, 3.1]);
    p.setValue('model', 'columnSideM', 0.50);
    p.setValue('model', 'beamWidthM', 0.25);
    p.setValue('model', 'slabThicknessM', 0.14);
    project = p;
    adoptStoredTheme();
    adoptStoredLanguage();
    adoptStoredDocumentLanguage();
    adoptFootings();
    loadStairs();
    seedFootingsFromModel();
    startedOnOpen = true;
    store.setActive(p);
    store.saveSoon(p);
    _bump();
    return p;
  }

  /// The building the project holds, read from its own saved geometry. A screen
  /// that draws the model reads this rather than making a demo building, which
  /// is how the 3D came to show the same shape whatever he typed.
  BuildingModel get model {
    final p = project;
    if (p == null) return _withFootings(BuildingModel());

    // The members the plan drew, one list read once: they are not generated
    // from the spans, so nothing else in the model can stand in for them.
    final beams = projectBeams();
    final drawnBeams = beams == null
        ? null
        : [
            for (final b in beams)
              DrawnBeam(id: b.id, x0: b.x0, y0: b.y0, x1: b.x1, y1: b.y1),
          ];
    BuildingModel build(List<DrawnColumn>? drawn) => BuildingModel(
      walls: modelWalls(projectWalls()),
      xSpans: p.numbers('model', 'xSpans', const [5, 5, 5]),
      ySpans: p.numbers('model', 'ySpans', const [6, 6]),
      floors: p.number('model', 'floors', 5).round(),
      storeyHeightM: p.number('model', 'storeyHeightM', 3.1),
      storeyHeights: p.numbers('model', 'storeyHeights', const []).isEmpty
          ? null
          : p.numbers('model', 'storeyHeights', const []),
      columnSideM: p.number('model', 'columnSideM', 0.50),
      beamWidthM: p.number('model', 'beamWidthM', 0.25),
      slabThicknessM: p.number('model', 'slabThicknessM', 0.14),
      stairI: p.numbers('model', 'stair', const []).length == 2
          ? p.numbers('model', 'stair', const [])[0].round()
          : null,
      stairJ: p.numbers('model', 'stair', const []).length == 2
          ? p.numbers('model', 'stair', const [])[1].round()
          : null,
      // The areal load is the loads screen's own chain, computed from the
      // thickness, the finishes and the live load. It is not a stored total.
      loads: loads,
      // The columns the plan placed by hand, beside the ones the grid places.
      // The cells are cut against the grid's own columns, so the two sources
      // share one rule instead of standing next to each other as two lists.
      drawnColumns: drawn,
      drawnBeams: drawnBeams,
    );

    final grid = build(null);
    // Null when the drawing placed no column, and then this is the model it has
    // always been: the grid's columns, and nothing switched underneath him.
    final plan = planColumns(
      projectColumns(),
      grid: grid.columns,
      plot: grid.siteGeometry?.outline ?? const [],
    );
    // A column placed on a grid point is the grid's own column: the model is
    // the grid, not the grid plus an empty list, so nothing downstream reads a
    // source that added nothing.
    final added = plan?.columns ?? const <DrawnColumn>[];
    return _withFootings(added.isEmpty ? grid : build(added));
  }

  /// True when this project has footings of its own in its file. A project
  /// without them draws none: the pads under a building are a design he made,
  /// and the starter rows are what a screen opens on, not something to draw
  /// under his floors and call his.
  bool get projectHasFootings =>
      FootingsProject.fromProjectJson(project?.modules['footings']?['list']) !=
      null;

  /// The project's footings become the ones the screens and the drawing work
  /// from. A project that has none opens on the starter rows, which is the same
  /// thing the footings screen has always opened on, and nothing is drawn from
  /// them until he edits one and it is saved.
  void adoptFootings() {
    final saved = FootingsProject.fromProjectJson(
      project?.modules['footings']?['list'],
    );
    // A list the project kept is his: it is not the starter example, and the
    // seeding below must not replace it with rows made from the model.
    if (saved != null) saved.seededFromModel = true;
    FootingsProject.shared = saved ?? FootingsProject();
  }

  /// Writes the footings back into the project file. Called by the footings
  /// screen after every edit, so what he typed is what the project keeps and
  /// what the 3D draws - not a design that dies with the screen.
  void saveFootings() {
    final p = project;
    if (p == null) return;
    // The columns and the inputs he set, together: a project that keeps the
    // rows and forgets the soil reopens on a design that refuses.
    p.setValue(
      'footings',
      'list',
      jsonEncode(FootingsProject.shared.toProjectJson()),
    );
    store.saveSoon(p);
    valueRevision.value++;
  }

  /// The same model with the pads the app designed under it. Read-only for the
  /// view: the footings are the project's own list, placed on this model's grid,
  /// so the 3D screens can draw what the engine designed.
  BuildingModel _withFootings(BuildingModel m) => BuildingModel(
    xSpans: m.xSpans,
    ySpans: m.ySpans,
    loads: m.loads,
    floors: m.floors,
    storeyHeightM: m.storeyHeightM,
    storeyHeights: m.storeyHeights,
    columnSideM: m.columnSideM,
    beamWidthM: m.beamWidthM,
    slabThicknessM: m.slabThicknessM,
    stairI: m.stairI,
    stairJ: m.stairJ,
    walls: m.walls,
    drawnColumns: m.drawnColumns,
    drawnBeams: m.drawnBeams,
    footings: projectHasFootings
        ? modelFootings(m, FootingsProject.shared.design())
        : null,
  );

  /// Writes a geometry change back to the project, so the model a screen draws
  /// and the model the project keeps are the same model.
  void setGeometry({
    required List<double> xSpans,
    required List<double> ySpans,
    required int floors,
    // Null when the field he typed it in is empty: the project then keeps no
    // storey height rather than the app's 3.1 standing in for his decision.
    double? storeyHeightM,
    double? designLoadKnm2,
    List<double>? storeyHeights,
    List<double>? stair,
    double? columnSideM,
    double? beamWidthM,
    double? slabThicknessM,
  }) {
    final p = project;
    if (p == null) return;
    p.setValue('model', 'xSpans', xSpans);
    p.setValue('model', 'ySpans', ySpans);
    p.setValue('model', 'floors', floors);
    if (storeyHeightM != null) {
      p.setValue('model', 'storeyHeightM', storeyHeightM);
    }
    // One height per storey: a project with a list of one value per storey is
    // the same building a project with a single height was. Written only when
    // there is a height to write.
    final heights =
        storeyHeights ??
        (storeyHeightM == null
            ? null
            : List<double>.filled(floors, storeyHeightM));
    if (heights != null) p.setValue('model', 'storeyHeights', heights);
    // The bay he marked for the stair, as the two grid indices. An empty list
    // means he cleared it: no stair, and no opening drawn.
    if (stair != null) p.setValue('model', 'stair', stair);
    if (columnSideM != null) p.setValue('model', 'columnSideM', columnSideM);
    if (beamWidthM != null) p.setValue('model', 'beamWidthM', beamWidthM);
    if (slabThicknessM != null) {
      p.setValue('model', 'slabThicknessM', slabThicknessM);
    }
    store.saveSoon(p);
    _bump();
  }

  /// The project's name, for the home card.
  String? get projectName => project?.name;

  /// Reads the stair out of the open project. A project written before the
  /// stair was stored simply has no stair, and the module opens on its own
  /// defaults rather than inventing his.
  void loadStairs() {
    StairsProject.resetShared();
    final raw = project?.modules['stairs'];
    if (raw != null) {
      StairsProject.shared.loadJson(Map<String, dynamic>.from(raw));
    }
  }

  /// Writes the stair back into the project, so it survives closing the app.
  void saveStairs() {
    final p = project;
    if (p == null) return;
    StairsProject.shared.writeInto(p);
    store.saveSoon(p);
    valueRevision.value++;
  }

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

  /// True when the project holds this input: entered, not defaulted.
  bool hasInput(String module, String key) =>
      project?.has(module, key) ?? false;

  List<double> numbers(String module, String key, List<double> fallback) =>
      project?.numbers(module, key, fallback) ?? fallback;

  /// The project's one load model: the seven inputs of the Loads screen, the
  /// model's slab thickness, and the code's factors. Nothing here is read from
  /// a second key of its own: the loads have one home, and this is it built.
  LoadModel get loads => LoadModel.of(
    loadsInputs,
    slabThicknessM: number('model', 'slabThicknessM', 0.14),
    wallKnm2: number('loads', 'wallKnm2', 11.024 / 2.96),
    wallHeightM: number('loads', 'wallHeight', 2.96),
    // The floor this building has, and - on a hollow-block one - the geometry
    // the ribbed panel already holds and the block density he entered there.
    // One home per number: this reads the panel's own keys, it does not keep a
    // second copy of them.
    slabKind: text('ribbed', 'floorKind', 'solid') == 'hollowBlock'
        ? SlabKind.hollowBlock
        : SlabKind.solid,
    toppingMm: hasInput('ribbed', 'toppingMm')
        ? number('ribbed', 'toppingMm', 0)
        : null,
    ribWidthMm: hasInput('ribbed', 'ribWidthMm')
        ? number('ribbed', 'ribWidthMm', 0)
        : null,
    ribSpacingMm: hasInput('ribbed', 'ribSpacingMm')
        ? number('ribbed', 'ribSpacingMm', 0)
        : null,
    depthMm: hasInput('ribbed', 'depthMm')
        ? number('ribbed', 'depthMm', 0)
        : null,
    blockKnm3: hasInput('ribbed', 'blockKnm3')
        ? number('ribbed', 'blockKnm3', 0)
        : null,
  );

  void setLoad(String key, double v) => touch('loads', key, v);

  /// The piles under one cap, and what one pile may carry: the pile cap
  /// screen's own inputs, read here so the chain and the cap cannot disagree.
  int get pileCapPiles => PileCapProject.shared.input.pileCount;
  double? get pileCapCapacityKN {
    final c = PileCapProject.shared.input.pileCapacityKn;
    return c > 0 ? c : null;
  }

  /// Whether this project's footings stand on piles.
  ///
  /// The pile cap screen designs one cap; a chain that put every footing on
  /// nine piles because that screen says nine would be inventing a foundation
  /// the engineer never chose. So the chain asks this switch, and the switch is
  /// his: off, the footings bear on the soil directly.
  bool get foundationOnPiles => number('foundations', 'onPiles', 0) > 0;

  void setFoundationOnPiles(bool on) =>
      touch('foundations', 'onPiles', on ? 1 : 0);

  /// The survey he entered: the benchmark, the backsight, the two readings the
  /// building's levels hang off, and how deep the footings found.
  ///
  /// These live in the project beside every other input. The levels screen
  /// writes them, and [levels] reads them, so a benchmark he moved is a
  /// benchmark every drawing follows.
  LevelsInput get levelsInput {
    // Every number here is his or it is nothing. A project opens with no
    // survey, so each field is read only when the project holds it: the app's
    // own opening values are not a survey, and a level computed off them is a
    // level nobody set. The screen shows the empty box and the list says which
    // line is missing.
    double? entered(String key) =>
        hasInput('levels', key) ? number('levels', key, 0) : null;
    final points = <SurveyPoint>[
      SurveyPoint(
        label: 'Natural ground',
        readingM: entered('nglReading'),
        role: SurveyRole.naturalGround,
      ),
      SurveyPoint(
        label: 'Ground floor slab',
        readingM: entered('fflReading'),
        role: SurveyRole.groundFloor,
      ),
    ];
    return LevelsInput(
      benchmarkLabel: text('levels', 'bmLabel', 'BM1'),
      benchmarkLevelM: entered('bmLevel'),
      backsightM: entered('backsight'),
      points: points,
      foundingDepthM: entered('foundingDepth'),
      groundSlopeX: entered('slopeX'),
      groundSlopeY: entered('slopeY'),
    );
  }

  /// Each footing's code and thickness, in mm, so a level can be printed per
  /// footing rather than one for the deepest.
  List<(String, double)> footingsForTable() => [
    for (final r in FootingsProject.shared.design().results)
      (r.code, r.thicknessMm),
  ];

  /// The deepest footing the footings design produced, in metres: the thickness
  /// the top-of-footing level is built from.
  /// The thickness of the deepest footing the project designs, or null while
  /// it designs none.
  ///
  /// It used to answer 0.60 when there was no design, and that 0.60 was the
  /// assumed thickness the engine starts from, not a footing: the levels then
  /// printed a top of footing 114 mm below the one the design gives, and the
  /// column length with it. A number that reads as designed may not be a
  /// default, so a project with no allowable bearing pressure has no footing
  /// thickness and the levels say so.
  double? get deepestFootingThicknessM {
    final d = FootingsProject.shared.design();
    if (d.results.isEmpty) return null;
    return d.maxThicknessMm / 1000.0;
  }

  /// Gives the footings screen one row per column this model has, on the loads
  /// the chain computes, the first time the project is opened.
  ///
  /// Once only: after that the list is his, and a redesign must not overwrite a
  /// moment he typed. A project whose footings already came from a model keeps
  /// them; the starter example is only what an older project without one still
  /// opens on.
  /// How many passes the last reseed took, and whether it settled.
  ///
  /// The screen prints the drift either way. These two say whether the button
  /// closed it or ran out of passes, so "still differs" is not mistaken for
  /// "not tried again".
  int lastReseedPasses = 0;
  bool lastReseedSettled = false;

  /// Whether two passes agree: the size, the thickness **and the load**.
  ///
  /// The load is in here because the loop is chain and design together, not the
  /// chain alone. A pass can settle the sizes while the loads are still one
  /// step behind them - the thickness is the column's length is its weight is
  /// the load - and then the press after the press moves it again. Settled
  /// means all four numbers agree, which is the only state where pressing again
  /// changes nothing.
  static bool _sameSizes(
    Map<String, (double, double, double, double)> a,
    Map<String, (double, double, double, double)> b,
  ) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      final other = b[e.key];
      if (other == null) return false;
      if ((e.value.$1 - other.$1).abs() > 1e-9) return false;
      if ((e.value.$2 - other.$2).abs() > 1e-9) return false;
      if ((e.value.$3 - other.$3).abs() > 1e-9) return false;
      if ((e.value.$4 - other.$4).abs() > kLoadMatchKN) return false;
    }
    return true;
  }

  /// Re-designs every footing on the load the chain gives it now, replacing the
  /// number the row was seeded with.
  ///
  /// The chain grew two loads (the beams' own weight and the walls), so a
  /// project opened today holds rows designed on a smaller number and the
  /// screen says so. Saying so is not enough: without this the engineer can see
  /// the drift and has no way to act on it. The moments he typed are kept - the
  /// load is the chain's, the moments are his.
  /// Returns what changed, footing by footing, so the screen can show it:
  /// twelve footings changing size in silence is not a result he can check.
  List<
    ({
      String code,
      double oldB,
      double oldL,
      double oldT,
      double newB,
      double newL,
      double newT,
    })
  >
  reseedFootingsFromChain() {
    final m = model;
    if (m.columns.isEmpty) return const [];
    if (loadsResult == null) return const [];
    final old = FootingsProject.shared;
    // The sizes in the rows as they stand, not a fresh design of them: a
    // project whose design is refused has no results, so the diff came back
    // empty after twelve footings had been designed - the report said nothing
    // happened on the one press where everything did.
    // The footing's own size as the project stands, which is what the screen
    // shows - not the column's b and h. A row has no size of its own; the size
    // is the design's answer, so this is the design as it stands. Comparing a
    // column width in mm against a footing width in m reported a change on
    // every row of every press, so a settled project never read as settled.
    // A project whose design refused has no results: the row is still reported,
    // with no old size, which is the truth about it.
    final was = <String, (double, double, double)>{
      for (final r in old.design().results)
        r.code: (r.sizeBM, r.sizeLM, r.thicknessMm),
    };
    // The config the rows are designed on travels with them. `fromModel` hands
    // back a project with a default one - no soil, no founding depth, no
    // grades, no haunch - and this call used to take it: the button that
    // re-designs every footing on the chain's load left the screen with no
    // design at all, which reads as "nothing to see" rather than as a refusal.
    final carried = old.config;
    // And the load is read again after the rows are built, because the rows
    // change it: a footing has a thickness, the thickness gives the column a
    // length, the length gives the chain the column's own weight. One pass left
    // the footings designed on the load of the building before them - the drift
    // this button exists to close. It is iterated until the sizes stop moving,
    // and the loop is capped: a design that will not settle is a disagreement
    // the screen still prints, not a loop that never returns.
    var previous = <String, (double, double, double, double)>{};
    var settled = false;
    var passes = 0;
    for (var pass = 0; pass < 6; pass++) {
      final fresh = FootingsProject.fromModel(
        m,
        buildingChain,
        columnDesign: settledColumns,
      );
      fresh.config = carried;
      for (final row in fresh.columns) {
        for (final wasRow in old.columns) {
          if (wasRow.code != row.code || !wasRow.momentsEntered) continue;
          row.mxKNm = wasRow.mxKNm;
          row.myKNm = wasRow.myKNm;
          row.momentsEntered = true;
        }
      }
      FootingsProject.shared = fresh;
      // The config is synced to this project, not only carried. A carried
      // config can hold what the project no longer says - no grades, no ratio -
      // and then the design refuses inside this loop on every pass, which reads
      // as "nothing to report" for twelve rows. `seedFootingsFromModel` has
      // always done this; this loop did not.
      syncFootingsConfig();
      passes = pass + 1;
      final now = <String, (double, double, double, double)>{
        for (final r in fresh.design().results)
          r.code: (r.sizeBM, r.sizeLM, r.thicknessMm, r.puKN),
      };
      if (previous.isNotEmpty && _sameSizes(previous, now)) {
        settled = true;
        break;
      }
      previous = now;
    }
    lastReseedPasses = passes;
    lastReseedSettled = settled;
    saveFootings();
    final now = previous;
    // Every row is reported, and from the rows and not from the design: a
    // project whose design refused has no results at all, and reporting those
    // handed back an empty list - the button that had just rebuilt twelve rows
    // said it had done nothing. A row that could not be sized is reported with
    // no size, which is the truth about it.
    return [
      for (final row in FootingsProject.shared.columns)
        (
          code: row.code,
          oldB: was[row.code]?.$1 ?? 0,
          oldL: was[row.code]?.$2 ?? 0,
          oldT: was[row.code]?.$3 ?? 0,
          newB: now[row.code]?.$1 ?? 0,
          newL: now[row.code]?.$2 ?? 0,
          newT: now[row.code]?.$3 ?? 0,
        ),
    ];
  }

  void seedFootingsFromModel() {
    if (FootingsProject.shared.seededFromModel) return;
    // No loads, no chain, no footings: every row would carry Pu = 0, and a pad
    // designed on an axial load of zero comes out at the 0.50 m minimum looking
    // like a design. The rows stay the starter example - which the screen says
    // is an example - until the loads exist to seed from.
    if (loadsResult == null) return;
    final m = model;
    if (m.columns.isEmpty) return;
    // The soil, the founding depth, the allowable and the grades are the
    // project's, and the new list is a new object: seeding used to replace the
    // one that held them, so a project seeded after its soil was entered lost
    // the soil and the design refused for a reason the screen could not name.
    // The old config comes across, and the two values computed from this
    // project's loads are set on the new object rather than on the old one.
    final carried = FootingsProject.shared.config;
    // The chain the screen shows, not a bare one built from the model alone.
    // `LoadChain.build(m)` carries no walls and no beam weight, so a row seeded
    // from it is a footing sized for less than the column carries: 426.77 kN at
    // C1 where the chain says 766.71, and every row on the screen said the
    // difference. One chain, the one the screen compares against.
    final chain = buildingChain;
    final fresh = FootingsProject.fromModel(
      m,
      chain,
      columnDesign: settledColumns,
    );
    fresh.config = carried;
    // A project seeded before its loads were entered gets rows with no load in
    // them: the columns are there, which is what the screen needs, but the
    // seeding is not done. Leaving the flag set left twelve rows carrying zero
    // under twelve columns and nothing that would ever fill them.
    //
    // The test is the rows themselves - did this seeding get a load out of the
    // chain - and not the shape of the chain. A chain is the wrong thing to ask
    // about a project's loads: it was `links`, then `storeys` on another tree,
    // and either name can be empty for reasons that have nothing to do with
    // whether a footing has a load.
    fresh.seededFromModel = buildingChain.chainComputed;
    FootingsProject.shared = fresh;
    syncFootingsConfig();
  }

  /// The project's levels: the survey's datum, the model's heights, and the
  /// one place a level is computed. A drawing asks this, never its own copy.
  Levels get levels => Levels.of(
    model,
    input: levelsInput,
    footingThicknessM: deepestFootingThicknessM,
  );

  /// The holes in the floors: skylights, stair wells, ducts. Each is a
  /// rectangle in plan, and the load that would have stood on it reaches no
  /// beam.
  List<SlabOpening> get openings {
    final raw = project?.modules['model']?['openings'];
    if (raw is! List) return const [];
    final out = <SlabOpening>[];
    for (final e in raw) {
      if (e is! List || (e.length != 4 && e.length != 5)) continue;
      final n = e.whereType<num>().map((v) => v.toDouble()).toList();
      if (n.length < 4) continue;
      out.add(
        SlabOpening(
          x0: n[0],
          y0: n[1],
          x1: n[2],
          y1: n[3],
          level: n.length > 4 ? n[4].toInt() : 0,
        ),
      );
    }
    return out;
  }

  void setOpenings(List<SlabOpening> list) {
    final p = project;
    if (p == null) return;
    p.setValue('model', 'openings', [
      for (final o in list) [o.x0, o.y0, o.x1, o.y1, o.level],
    ]);
    store.saveSoon(p);
    valueRevision.value++;
  }

  /// The load chain over this project: the model's own grid and areal load,
  /// with the footings the footings screen designed under it. One graph, so a
  /// screen that shows a column's load shows the load the beams gave it.
  /// The footings read this project, so their config has to carry this
  /// project's numbers before anything designs with them.
  ///
  /// The footings screen set the service ratio and the grades, and nothing else
  /// did. A page that never opened that screen - the chain, the bar schedule, the
  /// DXF set, the report - designed with a ratio of null, and a footing with no
  /// ratio is not designed at all: the chain found no footings, so it had no
  /// column lengths, so no column had a self weight, and the footings screen
  /// printed no Pu until it had been opened once.
  void syncFootingsConfig() {
    FootingsProject.shared.setServiceRatio(serviceRatioFromAppState());
    final m = materialsFromAppState();
    FootingsProject.shared.setMaterials(fcu: m.fcu, fy: m.fy);
  }

  /// The building's load chain: one chain per storey, each from that storey's
  /// own slab and its own holes, stacked so a column carries what stands on it.
  ///
  /// It replaced a single chain multiplied by the number of storeys, which was
  /// right only while every floor was the same floor. There is one chain now,
  /// not two: a screen that shows a column's load shows the load the beams gave
  /// it, and a screen that shows a slab's area shows the area of the storey it
  /// is looking at.
  LoadChain get loadChain {
    final first = _buildChain();
    // The footings' load is written here, at the one point every reader passes:
    // a screen build must not write, and a founding depth or a grade that moves
    // the column's length has to reach the footing without a button.
    if (!syncFootingsLoads(first)) return first;
    // A row moved, so the chain the design runs on is no longer the chain that
    // was just built: the thickness of a footing is the length of a column and
    // the weight of that column is the load. Built once more, so what this
    // returns is the settled number and not the one before the write.
    return _buildChain();
  }

  /// The same chain with no factors in it.
  ///
  /// A crack width is checked at service load, and a service load derived by
  /// dividing a factored one is a number nobody computed. Every link is the
  /// same link: only the floor's areal weight changes, because it is the only
  /// part of the chain that carries factors.
  LoadChain get serviceChain => _buildChain(service: true);

  /// Writes the chain's own base load into every row that came from the model.
  ///
  /// A row he typed a load into is his: `loadFromChain` is false and the screen
  /// prints his number beside the chain's. Returns whether anything moved.
  bool syncFootingsLoads(LoadChain chain) {
    var moved = false;
    final service = serviceChain;
    for (final row in FootingsProject.shared.columns) {
      if (!row.loadFromChain) continue;
      // The service load goes on every row, whether or not the factored one
      // moved: it is the number the crack width is checked against, and it is
      // the same path with the floor's weight before the factors.
      final ps = service.baseLoadOf(row.code);
      if (ps > 0) row.serviceKN = ps;
      final base = chain.baseLoadOf(row.code);
      if (base <= 0) continue;
      if ((base - row.puKN).abs() <= kLoadMatchKN) continue;
      row.puKN = base;
      moved = true;
    }
    return moved;
  }

  LoadChain _buildChain({bool service = false}) {
    // No design load: no footing is designed. A footing sized on a load the
    // project does not have is a footing for another building, and the chain
    // says the load is missing instead of starting from one.
    syncFootingsConfig();
    final design = loadsResult == null
        ? FootingsDesign(FootingsProject.shared.config, const [])
        : FootingsProject.shared.design();
    final footings = <ChainFooting>[];
    for (final r in design.results) {
      final n = columnNumberIn(r.code);
      if (n == null) continue;
      footings.add(
        ChainFooting(
          code: r.code,
          columnId: 'C$n',
          sizeBM: r.sizeBM,
          sizeLM: r.sizeLM,
          designedPuKN: r.puKN,
        ),
      );
    }
    // The column lengths come from the levels: the ground falls across the
    // plan, so the footing under each column sits at its own level and the
    // column above it is its own length. A column whose length cannot be
    // computed is left out of the self weight rather than given a zero.
    final m = model;
    // A column's length is measured from the top of its footing, and before
    // anything is designed there is no thickness to measure from: the length
    // came out null, the self weight dropped out of the chain, and every
    // footing was seeded on a load short by the column's own weight. The
    // engine's own 600 mm assumption is what the sizing starts from, so the
    // chain starts there too - named as an assumption, not as a design.
    final lv = Levels.of(
      m,
      input: levelsInput,
      footingThicknessM:
          deepestFootingThicknessM ??
          FootingsProject.shared.config.assumedThicknessM,
    );
    final lengths = <String, double>{};
    for (final c in m.columns) {
      final len = lv.columnLengthAt(c.xM, c.yM);
      if (len != null && len > 0) lengths[c.id] = len;
    }
    // The wall on the exterior lines: 25 cm brick and plaster, which is the
    // 12 to 13 kN/m2 he works to, and the clear height the levels give between
    // one floor and the slab under the next.
    final storeyTop = lv.storeyLevelM(1);
    final clearHeight = storeyTop == null
        ? 0.0
        : storeyTop - (lv.groundFloorM ?? storeyTop) - m.slabThicknessM;
    return LoadChain.build(
      // The service chain runs on the floor's own weight before the factors.
      // The beams and the walls are at 1.0 in this chain already, so this is
      // the one number that has to change to make the whole chain unfactored.
      arealKnm2Override: service ? loadsResult?.service : null,
      m,
      footings: footings,
      columnLengthsM: lengths,
      loads: loads,
      openings: openings,
      // The wall is one input on the Loads screen - a weight per square metre
      // and a height - and the chain, the beams and the frame all read the
      // product. The height falls back to the levels when the input is zero.
      wallKnm2: loads.wallKnm2,
      wallHeightM: loads.wallHeightM > 0 ? loads.wallHeightM : clearHeight,
      // The piles the pile cap screen designs, when this project stands on
      // them. Its capacity is the geotechnical report's number; a cap screen
      // with none leaves it null and the chain prints the share without
      // claiming it is within a capacity nobody gave.
      pilesPerFooting: foundationOnPiles ? pileCapPiles : 0,
      pileCapacityKN: foundationOnPiles ? pileCapCapacityKN : null,
    );
  }

  BuildingChain get buildingChain {
    final first = _buildBuildingChain();
    // The footings' load is written here, at the one point every reader
    // passes: a screen build must not write, and a founding depth or a grade
    // that moves the column's length has to reach the footing without a button.
    if (!syncFootingsLoadsFromBuilding(first)) return first;
    // A row moved, so the chain the design runs on is no longer the chain that
    // was just built: the thickness of a footing is the length of a column and
    // the weight of that column is the load. Built once more, so what this
    // returns is the settled number and not the one before the write.
    return _buildBuildingChain();
  }

  /// Writes the building chain's own base load into every row that came from
  /// the model. The same rule as [syncFootingsLoads], on the chain the screens
  /// read: a row he typed a load into is his, and `loadFromChain` says which.
  bool syncFootingsLoadsFromBuilding(BuildingChain chain) {
    var moved = false;
    for (final row in FootingsProject.shared.columns) {
      if (!row.loadFromChain) continue;
      final base = chain.baseLoadOf(row.code);
      if (base <= 0) continue;
      if ((base - row.puKN).abs() <= kLoadMatchKN) continue;
      row.puKN = base;
      moved = true;
    }
    return moved;
  }

  /// The settled chain: built, written into the rows, built again, until the
  /// load stops moving.
  ///
  /// A footing's thickness is a column's length and a column's length is the
  /// load, so one write moves the next number. The loop closes on the
  /// difference, not on a pass count: a fixed number of passes is right for one
  /// building and wrong for the next, and it hides a chain that never settles.
  /// [kSettlePasses] is the ceiling, and a chain still moving at the ceiling is
  /// reported as unsettled rather than printed as if it had closed.
  BuildingChain settledBuildingChain() {
    var chain = _buildBuildingChain();
    lastSettlePasses = 0;
    lastSettled = false;
    for (var pass = 0; pass < kSettlePasses; pass++) {
      if (!syncFootingsLoadsFromBuilding(chain)) {
        lastSettlePasses = pass;
        lastSettled = true;
        return chain;
      }
      chain = _buildBuildingChain();
      lastSettlePasses = pass + 1;
    }
    return chain;
  }

  /// How many passes the last settling loop took, and whether it closed.
  int lastSettlePasses = 0;
  bool lastSettled = true;

  BuildingChain _buildBuildingChain() {
    // No design load: no footing is designed. A footing sized on a load the
    // project does not have is a footing for another building, and the chain
    // says the load is missing instead of starting from one.
    syncFootingsConfig();
    final design = loadsResult == null
        ? FootingsDesign(FootingsProject.shared.config, const [])
        : FootingsProject.shared.design();
    final footings = <ChainFooting>[];
    for (final r in design.results) {
      final n = columnNumberIn(r.code);
      if (n == null) continue;
      footings.add(
        ChainFooting(
          code: r.code,
          columnId: 'C$n',
          sizeBM: r.sizeBM,
          sizeLM: r.sizeLM,
          designedPuKN: r.puKN,
        ),
      );
    }
    // The column lengths come from the levels: the ground falls across the
    // plan, so the footing under each column sits at its own level and the
    // column above it is its own length. A column whose length cannot be
    // computed is left out of the self weight rather than given a zero.
    final m = model;
    // A column's length is measured from the top of its footing, and before
    // anything is designed there is no thickness to measure from: the length
    // came out null, the self weight dropped out of the chain, and every
    // footing was seeded on a load short by the column's own weight. The
    // engine's own 600 mm assumption is what the sizing starts from, so the
    // chain starts there too - named as an assumption, not as a design.
    final lv = Levels.of(
      m,
      input: levelsInput,
      footingThicknessM:
          deepestFootingThicknessM ??
          FootingsProject.shared.config.assumedThicknessM,
    );
    final lengths = <String, double>{};
    for (final c in m.columns) {
      final len = lv.columnLengthAt(c.xM, c.yM);
      if (len != null && len > 0) lengths[c.id] = len;
    }
    // The wall on the exterior lines: 25 cm brick and plaster, which is the
    // 12 to 13 kN/m2 he works to, and the clear height the levels give between
    // one floor and the slab under the next.
    final storeyTop = lv.storeyLevelM(1);
    final clearHeight = storeyTop == null
        ? 0.0
        : storeyTop - (lv.groundFloorM ?? storeyTop) - m.slabThicknessM;
    // The walls stand on the storeys they were drawn on. A project whose walls
    // are on two of its three storeys is not a project with walls on all three:
    // the chain would under-report the walls' own weight, and it would look
    // right because the balance still closes. A project with no wall rows at
    // all keeps the single wall input on every storey, which is what it had
    // before walls could be drawn on a sheet.
    final wallRows = projectWalls() ?? const <WallInput>[];
    final wallHeightPerStorey = <int, double>{};
    if (wallRows.isEmpty) {
      for (var f = 0; f < m.floors; f++) {
        wallHeightPerStorey[f] = loads.wallHeightM > 0
            ? loads.wallHeightM
            : clearHeight;
      }
    } else {
      for (final w in wallRows) {
        final level = w.level ?? 0;
        final h = (w.height ?? 0) / 1000;
        if (h <= 0) continue;
        final held = wallHeightPerStorey[level] ?? 0;
        if (h > held) wallHeightPerStorey[level] = h;
      }
    }
    return BuildingChain.build(
      m,
      footings: footings,
      columnLengthsM: lengths,
      loads: loads,
      // Every storey is solved from its own slab, with the holes drawn on it.
      openings: openings,
      wallKnm2: loads.wallKnm2,
      wallHeightPerStorey: wallHeightPerStorey,
      // The piles the pile cap screen designs, when this project stands on
      // them. Its capacity is the geotechnical report's number; a cap screen
      // with none leaves it null and the chain prints the share without
      // claiming it is within a capacity nobody gave.
      pilesPerFooting: foundationOnPiles ? pileCapPiles : 0,
      pileCapacityKN: foundationOnPiles ? pileCapCapacityKN : null,
    );
  }

  /// The areal loads he typed on the Loads screen, with his workbook's values
  /// behind any he has not touched. A screen that computes with loads reads
  /// this, so an edit there reaches the model instead of dying on the screen it
  /// was typed on.
  LoadsInputs get loadsInputs {
    final r = referenceLoadsInputs();
    // Each of the seven is his or it is nothing: a project opens with no
    // loads, so a field is read only when the project holds it. The factors
    // and the slab's thickness are not read here at all - the factors are the
    // code's constants, and the thickness is the model's one number.
    double? entered(String key) =>
        hasInput('loads', key) ? number('loads', key, 0) : null;
    return LoadsInputs(
      gConc: number('loads', 'gConc', r.gConc),
      tSlab: number('model', 'slabThicknessM', 0.14) * 1000,
      finishes: entered('finishes'),
      plaster: entered('plaster'),
      partitions: entered('partitions'),
      extra: entered('extra'),
      roofFinishes: entered('roofFinishes'),
      live: entered('live'),
      roofLive: entered('roofLive'),
    );
  }

  /// The slab's thickness in millimetres, from the model's one number. The
  /// loads screen used to hold a second copy of it, in mm, which is the same
  /// thickness with two homes and two answers.
  double get slabThicknessMm => number('model', 'slabThicknessM', 0.14) * 1000;

  /// The slab's thickness as the project holds it, or null when it holds none.
  ///
  /// One number, one key: the model's. The slab screen used to write its field
  /// to `slab/thickness` while the loads, the beams, the columns, the footings
  /// and the load chain all read `model/slabThicknessM`, so a slab typed at
  /// 160 was designed at 160 and every element under it designed on 140. That
  /// is the same two-key defect the cover had.
  double? get slabThicknessMmEntered {
    final p = project;
    if (p == null) return null;
    final m = p.modules['model']?['slabThicknessM'];
    if (m is! num || m <= 0) return null;
    return m.toDouble() * 1000;
  }

  /// The same number as a field shows it, or null when there is none.
  String? get slabThicknessTextMm {
    final mm = slabThicknessMmEntered;
    if (mm == null) return null;
    return mm == mm.roundToDouble() ? mm.toStringAsFixed(0) : mm.toString();
  }

  /// Writes the slab's thickness where every reader looks, and takes the old
  /// key out so it cannot outlive the number it stood for.
  ///
  /// Null, or a value that is not a thickness, clears it: a field he emptied
  /// leaves no thickness rather than the app's 140 standing in for his
  /// decision.
  void setSlabThicknessMm(double? mm) {
    final p = project;
    if (p == null) return;
    if (mm == null || mm <= 0) {
      p.clear('model', 'slabThicknessM');
    } else {
      p.setValue('model', 'slabThicknessM', mm / 1000);
    }
    p.clear('slab', 'thickness');
    store.saveSoon(p);
    valueRevision.value++;
  }

  /// Moves the thickness the slab screen used to write into the model's key,
  /// once, when a project opens.
  ///
  /// The old key only ever held a number he typed, and it is the number that
  /// project's slab was designed at, so it moves rather than being dropped: his
  /// building is the one it was yesterday, except that the loads under it now
  /// follow the slab instead of the model's 140. It runs before anything reads
  /// a thickness, so no reader can see the old key and the new one disagree.
  void migrateSlabThickness() {
    final p = project;
    if (p == null) return;
    final old = p.modules['slab']?['thickness'];
    if (old is! num || old <= 0) return;
    p.setValue('model', 'slabThicknessM', old.toDouble() / 1000);
    p.clear('slab', 'thickness');
    store.saveSoon(p);
    valueRevision.value++;
  }

  /// The loads the engine computed, or null while one of his seven inputs is
  /// missing. Everything that prints a design load asks this first.
  LoadsResult? get loadsResult => computeLoads(loadsInputs);

  /// The sections and loads he typed on the column cards, as the engine takes
  /// them: `C8-G1:b`, `C8-G1:h`, `C8-G1:pu`.
  ///
  /// They lived in the column screen and nowhere else, so the screen honoured
  /// them and every other reader - the report, the DXF set, the bar schedule,
  /// the 3D - designed the engine's own sections. A number he typed has to reach
  /// every page that prints it, so it is read here once and passed by all of
  /// them.
  Map<String, double> get columnOverrides {
    final p = project;
    if (p == null) return const {};
    // Read off the project's own keys, not off a design. The keys used to be
    // collected by walking `modelColumnDesign(model).groups`, and that call
    // designs on the default ColumnsConfig - which has no grades, on purpose,
    // because a column designed on the engine's own 30/400 is a column for
    // another building. So the design came back refused, `groups` was empty,
    // and this getter returned an empty map for every project: the number he
    // typed on the column card reached the column screen and nothing else,
    // which is the defect this getter was written to close.
    //
    // What a reader wants is the keys he typed, not the keys a design happens
    // to produce, so they are read from the project directly. A key whose
    // column is no longer in the plan is ignored by the design, which applies
    // overrides by code.
    final columns = p.modules['columns'];
    if (columns == null) return const {};
    final out = <String, double>{};
    for (final e in columns.entries) {
      final parts = e.key.split(':');
      if (parts.length != 2) continue;
      if (parts[1] != 'b' && parts[1] != 'h' && parts[1] != 'pu') continue;
      final v = e.value;
      if (v is num && v > 0) out[e.key] = v.toDouble();
    }
    return out;
  }

  /// The columns' design, as the columns screen and the report print it, or
  /// null when it did not settle.
  ///
  /// The footings take their section and their moments from this. A design that
  /// has not settled is not handed over: its moments come from sections it no
  /// longer adopts, which is the defect this round is about, so the footing
  /// rows keep saying the moments are missing instead of carrying a number from
  /// a column that does not exist.
  ColumnsDesign? get settledColumns {
    final m = model;
    if (m.columns.isEmpty) return null;
    final c = convergeColumns(
      m,
      overrides: columnOverrides,
      config: columnsConfigFromAppState(),
    );
    return c.converged ? c.design : null;
  }

  /// Renames a project, in the store and in the state that screens read.
  ///
  /// The screen used to call the store directly and then remember to bump the
  /// revision, which is two places to keep in step: a rename that changed the
  /// file but left the open project holding the old name reads as "the rename
  /// did nothing". A name that is empty, or only spaces, is refused here rather
  /// than written.
  Future<Project> renameProject(Project p, String newName) async {
    final name = newName.trim();
    if (name.isEmpty) {
      throw StorageFailure('rename', '', 'the name is empty');
    }
    final renamed = await store.rename(p, name).timeout(storeTimeout);
    if (identical(p, project)) {
      _bump();
    }
    valueRevision.value++;
    return renamed;
  }

  /// Deletes a project, and lets go of it when it is the one that is open.
  ///
  /// This is the line that crashed in his hand: the file was removed, the list
  /// was refreshed, and [project] still pointed at the project that no longer
  /// existed, so the next screen to read it read a project with nothing behind
  /// it. The open project is cleared in the same call that removes the file.
  Future<void> deleteProject(Project p) async {
    await store.delete(p).timeout(storeTimeout);
    if (identical(p, project)) {
      project = null;
      startedOnOpen = false;
      _bump();
    }
    valueRevision.value++;
  }

  /// The same write, several keys at once, with the footings seeded once at
  /// the end.
  ///
  /// `touch` re-seeds the footings on every load it writes, because a load that
  /// changes after the seed changes every pad's axial load. That is right for a
  /// field the reader is typing into and wrong for the eight fields of one
  /// module entered together: the fixture that enters the loads took 6.1
  /// seconds, and 5.9 of them were the same twelve footings designed again for
  /// each of eight keys. One write, one re-seed.
  void touchAll(String module, Map<String, Object?> values) {
    final p = project;
    if (p == null) return;
    for (final e in values.entries) {
      p.setValue(module, e.key, e.value);
    }
    store.saveSoon(p);
    if (module == 'loads' && loadsResult != null) {
      if (!FootingsProject.shared.seededFromModel) {
        seedFootingsFromModel();
      } else {
        reseedFootingsFromChain();
      }
    }
    valueRevision.value++;
  }

  void touch(String module, String key, Object? value) {
    final p = project;
    if (p == null) return;
    p.setValue(module, key, value);
    store.saveSoon(p);
    // The footings wait for the loads, so the moment the last one is entered is
    // the moment they can be seeded. Without this the seed never ran in the
    // real path: the project opens with no loads, the open-time seed returns,
    // and the pads stayed on the starter example until somebody pressed the
    // re-seed on the footings screen.
    if (module == 'loads' && loadsResult != null) {
      if (!FootingsProject.shared.seededFromModel) {
        seedFootingsFromModel();
      } else {
        // A load that changes after the seed changes every pad's axial load.
        // The re-seed recomputes Pu and the sizes from the chain and carries
        // over the moments somebody typed, so the design follows the loads
        // without wiping his edits.
        reseedFootingsFromChain();
      }
    }
    valueRevision.value++;
  }

  /// Takes an input back out of the project: the field was emptied, so the
  /// project no longer holds it and every number computed from it is unknown
  /// again. Writing zero instead would leave a zero standing where a decision
  /// used to be.
  void clearInput(String module, String key) {
    final p = project;
    if (p == null) return;
    p.clear(module, key);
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
    // No timeout here, and the reason is measured, not preferred: a `.timeout`
    // was added tonight and it left a twenty-second timer alive past the
    // widget, which failed every widget test that disposes a screen with
    // "Pending timers". The two callers are a screen's dispose() and the
    // lifecycle handler, and neither awaits the result: a timeout nothing can
    // react to is only a timer that outlives the widget - and, in the suite,
    // the test.
    await store.flush(p);
  }

  /// The interface language. Arabic is right to left and English is left to
  /// right.
  ///
  /// It is a session field with the project's value as its starting point, the
  /// same way the theme is, and for a sharper reason: a refusal that is written
  /// before a project exists has to print in the language he chose. Reading it
  /// out of the project alone made every such sentence English, because a
  /// project that is not open has no value to read.
  String? _languageOverride;

  /// The language: the one he picked this session if he picked one, and the
  /// project's own value until then.
  ///
  /// A plain session field defaulting to English took the language away from
  /// every project that carries 'ar' in its file: assigning the project never
  /// ran the adopt step, so six update-line tests and the Arabic refusals read
  /// English over an Arabic project. The field is the override, not the value.
  String get language {
    final picked = _languageOverride;
    if (picked != null) return picked;
    return project?.value<String>('app', 'language') == 'ar' ? 'ar' : 'en';
  }

  /// The theme the app opened on: read from the project once, when the project
  /// is loaded or opened, and held here from then on.
  ///
  /// It used to be read out of the project on every build, which made the
  /// palette a value that depended on when it was read rather than on what the
  /// reader chose: a widget built between the tap and the save painted the old
  /// theme. The stored value is now the session's starting point and nothing
  /// else; a change is this field, and it is the only thing the app reads.
  String _themeMode = 'dark';

  /// dark, light, or system.
  String get themeMode => _themeMode;

  /// Take the stored theme as the session's starting value. Called when a
  /// project is loaded or opened, never from a build.
  ///
  /// The app's own settings file is the source: the theme is a setting of the
  /// app, not a number of his building. A project that still carries one - every
  /// project written before the setting moved - seeds the session the first
  /// time, so his choice is not lost by the move.
  /// The fire period the open project set, or null when it set none. Null is
  /// not two hours: it is "nobody set it", and the beam verdict has a word for
  /// that which no screen could reach while every design was fed the app's own
  /// two hours.
  double? get projectFireHours =>
      project?.value<num>('cover', 'fireHours')?.toDouble();

  /// cl 6-8-2-2-2: whether the beams are part of a seismic frame, as a word in
  /// the project: 'seismic', 'gravity', or absent. Absent is nobody having
  /// said, and it is not 'gravity': one is a question nobody answered, the
  /// other is an answer, and the beam row prints the difference.
  String get beamSeismicState =>
      project?.value<String>('beams', 'seismic') ?? 'not stated';

  /// The same as a tri-state: true, false, or null for not stated.
  bool? get beamSeismic => switch (beamSeismicState) {
    'seismic' => true,
    'gravity' => false,
    _ => null,
  };

  void setBeamSeismic(String state) {
    touch('beams', 'seismic', state);
    _bump();
  }

  /// The frame's ductility grade, from the seismic module's own input.
  ///
  /// This is not [beamSeismic] asked twice. That flag says whether the beam is
  /// in a seismic frame at all; this says which clause the frame's detailing
  /// follows, and cl 6-8-2-2-2 (limited) and cl 6-8-2-3-1 (adequate) ask for
  /// different numbers. Null is the seismic page never having stated one, and
  /// it is not 'limited'.
  /// The lateral cases this project can produce for the space frame.
  ///
  /// Every lateral case the project can produce: seismic along both axes, and
  /// wind along both. Each page saves its own input under its own module key,
  /// so both can be built without a widget - a case that only exists on a
  /// screen cannot reach a design.
  ///
  /// The two are alternatives of one action, never a sum: the frame takes them
  /// as separate cases and the envelope takes the worst.
  List<LateralCase> get lateralCasesForFrame => [
    ...seismicLateralCases(
      decodeSeismicInput(
        project?.modules[kSeismicModule]?[kSeismicInputKey] as String?,
      ),
    ).cases,
    ..._windCases.cases,
  ];

  /// The reason a lateral case is missing, for each action that has none.
  ///
  /// Both reasons, joined: a project with neither wind nor seismic is missing
  /// two things, and naming one of them leaves the reader fixing the other
  /// forever.
  String? get lateralCaseMissing {
    final why = [
      seismicLateralCases(
        decodeSeismicInput(
          project?.modules[kSeismicModule]?[kSeismicInputKey] as String?,
        ),
      ).missing,
      _windCases.missing,
    ].whereType<String>().toList();
    return why.isEmpty ? null : why.join(' · ');
  }

  ({List<LateralCase> cases, String? missing}) get _windCases {
    final m = model;
    final heights =
        m.storeyHeights ??
        List<double>.filled(m.floors, m.storeyHeightM, growable: false);
    return windLateralCases(
      page: decodeWindPage(project?.modules[kWindModule]?[kWindInputKey] as String?),
      storeyHeightsM: heights,
      // A push along X meets the faces whose width is the plan's Y dimension.
      widthAcrossWindM: m.ySpans.fold(0.0, (a, b) => a + b),
      depthAlongWindM: m.xSpans.fold(0.0, (a, b) => a + b),
    );
  }

  DuctilityLevel? get frameDuctility => decodeSeismicInput(
    project?.modules[kSeismicModule]?[kSeismicInputKey] as String?,
  )?.ductility;

  /// cl 6-8-2-2-3, printed p.6-84, and cl 6-8-2-3-2, printed p.6-87: the
  /// columns of a limited-ductility frame and of an adequate one. Whether the
  /// columns are part of a seismic frame is asked in the same three states as
  /// the beams. Absent is nobody having said, and it is not 'gravity'.
  ///
  /// The clause number that stood here alongside 6-8-2-2-3 was 6-8-2-2-1, which
  /// is the flat slab of the same section (printed p.6-82) and says nothing
  /// about columns.
  ///
  /// One answer, three rules waiting on it: the confinement of 6-8-2-2-3, the
  /// ΣM_c ≥ 1.2 ΣM_g check of the strong-column weak-beam rule, and the top
  /// steel a footing needs over a column that can reverse into tension
  /// (6-7-5-1-3). None of the three can be computed while the answer is absent,
  /// and all three say so rather than passing.
  String get columnSeismicState =>
      project?.value<String>('columns', 'seismic') ?? 'not stated';

  bool? get columnSeismic => switch (columnSeismicState) {
    'seismic' => true,
    'gravity' => false,
    _ => null,
  };

  void setColumnSeismic(String state) {
    touch('columns', 'seismic', state);
    _bump();
  }

  /// The fire period the beams are judged against. A project that set none is
  /// not given the app's two hours: the cover was never checked against a
  /// period he entered, and the verdict says INPUT BLOCKED rather than passing
  /// a line on a number nobody set. The demo model has no project to set one
  /// in, so it keeps the app's own two hours.
  double? get beamFirePeriodHours =>
      project == null ? CoverInputs.firePeriodHours : projectFireHours;

  void adoptStoredTheme() {
    final stored =
        AppSettings.instance['theme'] ?? project?.value<String>('app', 'theme');
    _themeMode = switch (stored) {
      'light' => 'light',
      'system' => 'system',
      _ => 'dark',
    };
  }

  void setLanguage(String code) {
    final value = code == 'ar' ? 'ar' : 'en';
    // The session field first, so the frame after the tap paints in the
    // language he picked whether or not a project is open to write it into.
    _languageOverride = value;
    // The language is a setting of the app, not a number of his building, and
    // it is written where the theme is written: the small settings file. It
    // used to go through touch(), which encoded the whole project and queued a
    // write of it for every tap - the same defect the theme had, and the reason
    // a language switch was slow. Nothing of his building changes when the
    // words do.
    AppSettings.instance.set('language', value);
    // One bump, not two: touch() bumped the revision as well, so the whole
    // tree was rebuilt twice for one tap.
    _bump();
  }

  /// The language the app opens on, read once when a project is loaded or
  /// opened. It used to be read on every build, which made it depend on when
  /// it was read rather than on what he chose.
  ///
  /// The app's own setting comes first and the project is only the older
  /// carrier of it: a project saved before the language was a setting still
  /// seeds the first launch after the move, and from the first tap it is his
  /// setting that decides - opening another project cannot change it.
  void adoptStoredLanguage() {
    // The setting decides. A project written before the language was a setting
    // seeds it exactly once - on a phone that has never been told a language -
    // and that seed is written into the setting at once, so from then on there
    // is one source of truth and opening another project cannot move it.
    final setting = AppSettings.instance['language'];
    if (setting != null) {
      _languageOverride = setting == 'ar' ? 'ar' : 'en';
      return;
    }
    final fromProject = project?.value<String>('app', 'language');
    if (fromProject != null && (fromProject == 'ar' || fromProject == 'en')) {
      AppSettings.instance.set('language', fromProject);
      _languageOverride = fromProject;
      return;
    }
    _languageOverride = 'en';
  }

  /// The language the sheets print in, which is not [language].
  ///
  /// He asked for both: «التقارير تتعمل عربي و انجليزي و انا اختار». A man
  /// reading the app in English may hand a sheet to an Arabic-speaking site
  /// engineer, so the document carries its own choice. It is a setting of the
  /// app like the theme, and it starts from the interface language the first
  /// time - an Arabic app that printed English sheets would be the same defect
  /// in the other direction - and from then on it is only what he set.
  String? _documentLanguage;

  /// 'ar' or 'en'.
  String get documentLanguage =>
      _documentLanguage ?? (_languageOverride ?? _storedLanguage());

  String _storedLanguage() =>
      (AppSettings.instance['language'] ??
              project?.value<String>('app', 'language')) ==
          'ar'
      ? 'ar'
      : 'en';

  void setDocumentLanguage(String code) {
    final value = code == 'ar' ? 'ar' : 'en';
    _documentLanguage = value;
    // The settings file, like the theme: which language a sheet prints in is a
    // setting of the app and not an edit to his building, so it does not go
    // through touch() and does not rewrite the project on the frame he taps.
    AppSettings.instance.set('documentLanguage', value);
    _bump();
  }

  /// Read once when a project is loaded or opened, never from a build.
  void adoptStoredDocumentLanguage() {
    final stored =
        AppSettings.instance['documentLanguage'] ??
        project?.value<String>('app', 'documentLanguage');
    _documentLanguage = stored == 'ar' ? 'ar' : (stored == 'en' ? 'en' : null);
  }

  void setThemeMode(String mode) {
    // The session field first: the frame that follows the tap paints the theme
    // he picked, whether or not the write to disk has landed yet.
    _themeMode = switch (mode) {
      'light' => 'light',
      'system' => 'system',
      _ => 'dark',
    };
    // And only the settings file is written. This used to go through touch(),
    // which wrote the whole project: a theme tap is not an edit to his building,
    // and writing megabytes of JSON on the frame the palette changes is where
    // the dark/light switch's delay came from.
    AppSettings.instance.set('theme', _themeMode);
    _bump();
  }
}

/// The slab inputs as the project holds them, with no fallbacks.
///
/// A null means the project has not set that value. The screens show their own
/// defaults in the fields, but a sheet in the report is a page he signs, so it
/// says "not set" rather than printing a number nobody chose.
class SlabSettings {
  const SlabSettings({
    this.fcu,
    this.fy,
    this.cover,
    this.barDiameter,
    this.thicknessMm,
    this.durabilityCoverMm,
  });

  final double? fcu, fy, cover, barDiameter, thicknessMm, durabilityCoverMm;

  bool get complete =>
      fcu != null && fy != null && cover != null && barDiameter != null;

  /// What is missing, in words, for a sheet that has to say why it is blank.
  List<String> get missing => [
    if (fcu == null) 'fcu',
    if (fy == null) 'fy',
    if (cover == null) 'the cover',
    if (barDiameter == null) 'the bar diameter',
  ];
}

SlabSettings slabSettingsFromAppState() {
  final p = AppState.instance.project;
  double? v(String k) {
    final m = p?.modules['slab']?[k];
    return m is num ? m.toDouble() : null;
  }

  final covers = coverInputsFromAppState();
  // The cover comes from the cover module - module 'cover', key 'slab' - which
  // is what the cover card writes and what the stairs, the columns and the
  // footings read. The slab screen used to write module 'slab' key 'cover', so
  // the same cover had two keys and the app believed whichever one it read: the
  // cover card said 30 and the slab screen went on designing at 20. The old key
  // is read as a fallback so a project saved by the earlier build still opens,
  // and both writers now write the module's key.
  double? moduleCover() {
    final m = p?.modules['cover']?['slab'];
    return m is num ? m.toDouble() : null;
  }

  return SlabSettings(
    fcu: v('fcu'),
    fy: v('fy'),
    cover: moduleCover() ?? v('cover'),
    barDiameter: v('barDia'),
    // The thickness is the model's one number: the loads compute the slab's
    // self weight from it, and this screen designs on the same number the
    // elements under it are loaded from.
    thicknessMm: AppState.instance.slabThicknessMmEntered,
    durabilityCoverMm: covers.durabilityCoverMm > 0
        ? covers.durabilityCoverMm
        : null,
  );
}

/// The covers as the project holds them, and which of them it does not.
///
/// A cover is a durability and a fire requirement before it is a number. A
/// project that has not entered one gets no verdict on it: the screens print
/// the missing value instead of checking against 20/25/50 and calling the
/// answer the engineer's. The demo building - the app's own, with no project
/// open - carries the app's values, and [demo] says so.
class CoverReadiness {
  const CoverReadiness({
    required this.covers,
    required this.unset,
    required this.demo,
  });

  final CoverInputs covers;

  /// The values the project has not set, in words, for a strip that names them.
  final List<String> unset;

  /// True when no project is open, so the values are the app's own.
  final bool demo;

  bool get complete => unset.isEmpty;
}

CoverReadiness coverReadinessFromAppState() {
  final a = AppState.instance;
  final p = a.project;
  final unset = <String>[];

  /// A value the project holds, or null when it holds none. The placeholder is
  /// only ever used to keep a number in the field: with a project open and the
  /// value missing, the key is named in [unset] and the screens refuse.
  double read(String key, double placeholder, String label) {
    if (p == null) return placeholder; // demo building: the app's values
    final v = p.value<num>('cover', key)?.toDouble();
    if (v == null || v <= 0) {
      unset.add(label);
      return placeholder;
    }
    return v;
  }

  /// The fire period the project set, or null when it set none. A missing one
  /// is named in [unset] like any other value the project has not entered, and
  /// null travels on: a fire row is read at a period, and the app's own two
  /// hours is not this project's answer.
  double? readPeriod() {
    if (p == null) return CoverInputs.firePeriodHours;
    final v = p.value<num>('cover', 'fireHours')?.toDouble();
    if (v == null || v <= 0) {
      unset.add('fire period');
      return null;
    }
    return v;
  }

  // Exposure and aggregate decide the cover, so a guessed one is a guessed
  // requirement: a project that has not chosen them gets no cover verdict.
  String choice(String key, String fallback, String label) {
    if (p == null) return fallback;
    final v = p.value<String>('cover', key);
    if (v == null || v.isEmpty) {
      unset.add(label);
      return fallback;
    }
    return v;
  }

  /// The plaster route is a thickness and a type: 0.6 of the thickness for
  /// cement mortar, capped at 25 mm for lightweight insulating plaster. The
  /// thickness was stored and the type was not, so a chosen type came back as
  /// `none` on the next build and the equivalent cover changed under it.
  PlasterType plasterType(String key) {
    if (p == null) return PlasterType.none;
    final name = p.value<String>('cover', key);
    if (name == null || name.isEmpty) return PlasterType.none;
    return PlasterType.values.firstWhere(
      (t) => t.name == name,
      orElse: () => PlasterType.none,
    );
  }

  // The nominal maximum size has one home. A project that holds none gets no
  // number here: the cover card printed 20 mm as though it had been entered,
  // while the aggregate screen said it had not.
  double aggregateSizeMm;
  if (p == null) {
    aggregateSizeMm = 20;
  } else {
    final v =
        p.value<num>('aggregate', 'nominalMaxMm')?.toDouble() ??
        p.value<num>('cover', 'aggregateSize')?.toDouble();
    // Zero is "not entered" for the card to print. It is not added to the
    // missing list: the list gates every sheet on the cover card, and the size
    // feeds one check (the clear spacing of 7-3-3-1) whose own screen already
    // names it when it is missing. A card that blocked a beam design over a
    // value the design does not read would refuse work the project can do.
    if (v == null || v <= 0) {
      aggregateSizeMm = 0;
    } else {
      aggregateSizeMm = v;
    }
  }

  final exposureName = choice('exposure', 'carbonation', 'exposure class');
  // The code's aggregate type has one home, in the aggregate module, where the
  // aggregate screen and the settings screen write it. The cover card's own
  // copy under `cover/aggregate` is read only for a project saved before that,
  // so an old project keeps its answer and a new one has a single home.
  String aggregateName;
  if (p == null) {
    aggregateName = 'carbonate';
  } else {
    final stored =
        p.value<String>('aggregate', 'kind') ??
        p.value<String>('cover', 'aggregate');
    if (stored == null || stored.isEmpty) {
      unset.add('aggregate type');
      aggregateName = 'carbonate';
    } else {
      aggregateName = stored;
    }
  }

  final covers = CoverInputs(
    slabMm: read('slab', 20, 'slab cover'),
    beamMm: read('beam', 25, 'beam cover'),
    columnMm: read('column', 25, 'column cover'),
    footingMm: read('footing', 50, 'footing cover'),
    // The period the project set, or null when it set none. A project with
    // no fire period is not a two-hour building, and every fire row says so
    // rather than borrowing the app's own two hours.
    fireHours: readPeriod(),
    slabThicknessMm: read('slabThickness', 140, 'slab thickness'),
    slabPlasterMm: a.number('cover', 'slabPlaster', 0),
    beamPlasterMm: a.number('cover', 'beamPlaster', 0),
    columnPlasterMm: a.number('cover', 'columnPlaster', 0),
    footingPlasterMm: a.number('cover', 'footingPlaster', 0),
    // The beam's width is the beam's own and its case is continuous, because
    // the frame is solved as a continuous line: جدول ٢-٢٦ reads them, it is not
    // fed by a selection on a screen.
    // The project's beam width, read from the same model the screens design
    // from, not a default model's 250 mm.
    beamWidthMm: AppState.instance.model.beamWidthM * 1000,
    // The column's own least dimension, from the geometry the project is
    // designing, not a 300 mm placeholder: the code's minimum is computed from
    // the table (columnMinimumLeastDimensionMm), never assumed here.
    columnLeastDimensionMm:
        p?.value<num>('cover', 'columnLeast')?.toDouble() ??
        a.model.columnSideM * 1000,
    durabilityCoverMm: a.number('cover', 'durability', 0),
    prestressed: a.text('cover', 'prestressed', 'false') == 'true',
    fireProtectivePaint:
        a.text('cover', 'fireProtectivePaint', 'false') == 'true',
    slabPlasterType: plasterType('slabPlasterType'),
    beamPlasterType: plasterType('beamPlasterType'),
    columnPlasterType: plasterType('columnPlasterType'),
    footingPlasterType: plasterType('footingPlasterType'),
    exposure: ExposureClass.values.firstWhere(
      (e) => e.name == exposureName,
      orElse: () => ExposureClass.carbonation,
    ),
    aggregateSizeMm: aggregateSizeMm,
    aggregate: AggregateType.values.firstWhere(
      (t) => t.name == aggregateName,
      orElse: () => AggregateType.carbonate,
    ),
    beamContinuous: true,
  );
  return CoverReadiness(covers: covers, unset: unset, demo: p == null);
}

/// The haunch thickness of a footing, and whether the project has set it.
///
/// The footing engine carries 400 mm for a single footing and 300 mm for a
/// combined one as its own default, and no screen had a field for either, so the
/// number on the sheet was the engine's and nothing said so. A null here means
/// the project has not set it: the value is still the engine's, and a screen
/// that refuses on a missing input must not name this one until there is a field
/// to clear it with, or the screen locks.
class HaunchReadiness {
  const HaunchReadiness({
    required this.singleFootingMm,
    required this.combinedFootingMm,
    required this.unset,
    required this.demo,
  });

  final double? singleFootingMm, combinedFootingMm;

  /// The names the project has not set, for a strip once the fields exist.
  final List<String> unset;

  /// True when no project is open, so the numbers are the engine's own.
  final bool demo;
}

HaunchReadiness haunchFromAppState() {
  final p = AppState.instance.project;
  if (p == null) {
    return const HaunchReadiness(
      singleFootingMm: 400,
      combinedFootingMm: 300,
      unset: [],
      demo: true,
    );
  }
  final single = p.value<num>('footings', 'haunchSingle')?.toDouble();
  final combined = p.value<num>('footings', 'haunchCombined')?.toDouble();
  return HaunchReadiness(
    singleFootingMm: single,
    combinedFootingMm: combined,
    unset: [
      if (single == null || single <= 0) 'footing haunch thickness',
      if (combined == null || combined <= 0)
        'combined footing haunch thickness',
    ],
    demo: false,
  );
}

/// The project's concrete and steel, and whether it has set them.
///
/// Every element engine defaults to f_cu 30 and f_y 400 when it is not told
/// otherwise, and the screens did not tell it: a project that entered f_cu 40
/// was designed on 30 on the columns and the footings, and nothing said which.
/// A null here means the project has not set the value, and the screens refuse
/// rather than let the engine's default answer for it.
class MaterialsReadiness {
  const MaterialsReadiness({
    required this.fcu,
    required this.fy,
    required this.unset,
    required this.demo,
  });

  final double? fcu, fy;
  final List<String> unset;

  /// True when no project is open and the values are the app's own.
  final bool demo;

  bool get complete => fcu != null && fy != null;
}

/// The project's own loads, computed from the values on the loads screen.
///
/// Every input the loads engine needs is stored by key; an unset one falls back
/// to the sheet's reference value, which is what the loads screen itself shows
/// before anything is typed. Null when the engine cannot be built at all.
///
/// This exists so a screen can ask the project what its service-to-factored
/// ratio is, instead of carrying the number the sheet gave on one project.
LoadsResult? loadsFromAppState() {
  final p = AppState.instance.project;
  double? read(String key) =>
      p?.value<num>('loads', key)?.toDouble() ?? referenceInputs[key];
  final gConc = read('gConc');
  final tSlab = read('tSlab');
  final finishes = read('finishes');
  final plaster = read('plaster');
  final partitions = read('partitions');
  final extra = read('extra');
  final roofFinishes = read('roofFinishes');
  final live = read('live');
  final roofLive = read('roofLive');
  if ([
    gConc,
    tSlab,
    finishes,
    plaster,
    partitions,
    extra,
    roofFinishes,
    live,
    roofLive,
  ].any((v) => v == null)) {
    return null;
  }
  return computeLoads(
    LoadsInputs(
      gConc: gConc!,
      tSlab: tSlab!,
      finishes: finishes!,
      plaster: plaster!,
      partitions: partitions!,
      extra: extra!,
      roofFinishes: roofFinishes!,
      live: live!,
      roofLive: roofLive!,
    ),
  );
}

/// The service-to-factored ratio the footing design divides by, computed from
/// this project's loads and capped at the sheet's 1.5 (Tables!C101).
ServiceRatio? serviceRatioFromAppState() {
  final loads = loadsFromAppState();
  return loads == null ? null : serviceRatioOf(loads);
}

/// The demo building's numbers, declared once and named as the app's.
///
/// The app opens on a demo building when no project is open. Those grades are
/// the app's own, not a fallback for a project that has not set them: they are
/// written here under a name that says whose they are, and the screens that
/// show them say they are the demo's. A project's missing grade is still a
/// refusal - this is only the demo.
class DemoMaterials {
  const DemoMaterials._();

  static const double fcu = 30;
  static const double fy = 400;
  static const double coverMm = 20;
  static const double barMm = 10;
}

MaterialsReadiness materialsFromAppState() {
  final p = AppState.instance.project;
  if (p == null) {
    // No project, no grades. This used to hand back the app's own 30/400 with
    // demo: true, and a screen that did not read the flag designed a column, a
    // footing and a pile cap for a building nobody had entered - the numbers
    // looked plausible and nothing on the page said which building they were
    // for. A flag nobody reads is not a disclosure: the values are absent, and
    // the screen names them.
    return const MaterialsReadiness(
      fcu: null,
      fy: null,
      unset: ['f_cu', 'f_y'],
      demo: true,
    );
  }
  final fcu = p.value<num>('slab', 'fcu')?.toDouble();
  final fy = p.value<num>('slab', 'fy')?.toDouble();
  return MaterialsReadiness(
    fcu: fcu,
    fy: fy,
    unset: [
      if (fcu == null || fcu <= 0) 'f_cu',
      if (fy == null || fy <= 0) 'f_y',
    ],
    demo: false,
  );
}

/// The beam's two bar diameters: the project's own when it holds them, the
/// sheet's value when it does not.
///
/// The design and the schedule used to read the diameter from two places - the
/// design from BeamDesignInputs' own 16, the schedule from hisBeamTopMm (12) -
/// so the card designed at one diameter and printed the other. One function per
/// layer, called by both, is the only way a page can carry one number.
double beamBottomBarMmFromAppState() =>
    _beamBarMm('beamBottomBarMm', hisBeamBottomMm.first);

double beamTopBarMmFromAppState() =>
    _beamBarMm('beamTopBarMm', hisBeamTopMm.first);

double _beamBarMm(String key, double sheetMm) {
  final p = AppState.instance.project;
  final v = p?.value<num>('beam', key)?.toDouble();
  if (v != null && v > 0) return v;
  // Nothing entered: the sheet's diameter, which is what the drawing was built
  // on, and which the note beside it names as the sheet's and not the project's.
  return sheetMm;
}

/// The footings' config, from the project and from nowhere else.
///
/// The soil report's bearing pressure, the project's two grades, the dead/live
/// split its loads give, its exposure class, its bars and its haunch. Every
/// caller that designs footings - the schedule, the report, the DXF, the
/// building view - takes it from here, so no two of them can design the same
/// footing on different numbers, and none of them can design on a default.
/// The columns' config, from the project's materials and from nowhere else.
///
/// The convergence reads f_cu and f_y from here: a set that designs its columns
/// on the engine's own grades is a set for another building, and the columns
/// refused in the set and in the DXF because nothing handed them the project's.
ColumnsConfig columnsConfigFromAppState({
  // A caller that holds the grades itself - a frame solved on a pair handed in
  // - passes them; otherwise they are the project's, and a project with none
  // gives a config the engine refuses, which is the answer.
  double? fcu,
  double? fy,
  int? floorsPerGroup,
  bool braceWallsConcrete = false,
  bool braceSymmetric = false,
  bool braceNoLargeOpenings = false,
  bool braceNoSuddenStiffness = false,
  bool braceUniformLoads = false,
}) {
  final m = AppState.instance.model;
  final cover = coverInputsFromAppState();
  final heights = m.storeyHeights;
  return ColumnsConfig(
    fcu: fcu ?? materialsFromAppState().fcu,
    fy: fy ?? materialsFromAppState().fy,
    // The cover, from the project's own cover module. A column designed on the
    // engine's 25 mm when the project states 30 is a column for another
    // building, and the tie it prints is not the tie the drawing shows.
    coverMm: cover.columnMm,
    // The floor on the critical region for a column the seismic clause does not
    // govern. cl 6-8-2 gives a number only for a seismic column (500 mm), so
    // this one is the engineer's: 450 is where the app opens, and it is an
    // input now, not a constant nobody could reach.
    confineMinMm: AppState.instance.number('columns', 'confineMin', 450),
    // The fire period the project set, or null when it set none. The column's
    // fire cover row is read at a period; with no period the row claims
    // nothing, and the screen says so rather than checking against 2 h. The
    // period goes through as a double: `.round()` turned a 1.5 h project into
    // 2 h, which is the four-hour row's neighbour and not its own.
    fireHours: AppState.instance.projectFireHours,
    // The same three states the screen uses: a DXF or a schedule that does not
    // carry this flag draws the ordinary tie spacing on a column the screen
    // detailed as seismic, and the two documents disagree about one column.
    seismic: AppState.instance.columnSeismic,
    // The seismic case is the project's own: the seismic page saves its input,
    // the module turns it into storey forces, and lateral_cases_for_project
    // makes the two cases the frame is solved with. A project that is seismic
    // and has no case still refuses - and now it refuses only when the case is
    // genuinely absent, not because nothing could build one.
    seismicCaseComputed: AppState.instance.lateralCasesForFrame.any(
      (c) => c.isSeismic,
    ),
    // The geometry, from the project's own model. A config that carries its own
    // five storeys at 3.0 m and designs this building's columns is the same
    // defect one level down: the heights decide the slenderness and the axial
    // the column is sized for.
    nFloors: m.floors,
    floorsPerGroup: floorsPerGroup ?? 3,
    hGroundM: heights != null && heights.isNotEmpty
        ? heights.first
        : m.storeyHeightM,
    hTypicalM: heights != null && heights.isNotEmpty
        ? heights.last
        : m.storeyHeightM,
    // cl 6-8-2-2-3 (p.6-84): the brace conditions are the project's answers.
    // They live on the column screen, so the caller that has them passes them;
    // the default is "nobody said", which is what the config means by false.
    braceWallsConcrete: braceWallsConcrete,
    braceSymmetric: braceSymmetric,
    braceNoLargeOpenings: braceNoLargeOpenings,
    braceNoSuddenStiffness: braceNoSuddenStiffness,
    braceUniformLoads: braceUniformLoads,
  );
}

/// The walls' config, from the project's own numbers, or null when the project
/// has no grades to design them on.
///
/// The walls used to take `demoWallConfig` - 30/400 written into the screen -
/// from the walls screen, the building view, the charts, the DXF set and the
/// report. Five callers, one set of grades that belonged to none of them: a wall
/// designed on the app's 30/400 is a wall for another building, and the drawing
/// it produced looked finished. Null is the answer when the grades are absent,
/// and every caller names the missing input instead of designing.
WallConfig? wallConfigFromAppState() {
  final m = materialsFromAppState();
  if (m.fcu == null || m.fy == null) return null;
  final covers = coverInputsFromAppState();
  return WallConfig(
    fcu: m.fcu!,
    fy: m.fy!,
    // 0.67 fcu / 1.5 and fy / 1.15, the sheet's own two relations (Loads!C5,
    // Loads!C6): the design stress is not a constant of the engine.
    fcd: 0.67 * m.fcu! / 1.5,
    dc: 16,
    dcs: 8,
    ka: 0.8,
    cbd: 0.85,
    cover: covers.columnMm,
  );
}

FootingsConfig footingsConfigFromAppState() {
  final c = FootingsProject.shared.config;
  final m = materialsFromAppState();
  final ratio = serviceRatioFromAppState();
  return FootingsConfig(
    qAllow: c.qAllow,
    // The founding depth is the project's too: it is the overburden the net
    // pressure is taken with and the excavation the quantities are counted on.
    foundingDepth: c.foundingDepth,
    fcu: m.fcu,
    fy: m.fy,
    serviceRatio: ratio?.ratio ?? c.serviceRatio,
    serviceRatioCapped: ratio?.capped ?? c.serviceRatioCapped,
    exposureClass: c.exposureClass,
    coverOverrideMm: c.coverOverrideMm,
    correctedCover: c.correctedCover,
    columnBarMm: c.columnBarMm,
    footingBarMm: c.footingBarMm,
    minThicknessMm: haunchFromAppState().singleFootingMm ?? c.minThicknessMm,
  );
}

/// The covers as the project holds them, read in one place.
///
/// Every screen that prints a fire or a durability verdict takes its numbers
/// from here, so the cover card he edits and the element sheet that checks the
/// same cover cannot drift apart: one store, one reader. A screen that has to
/// refuse a design on a value the project has not set calls
/// [coverReadinessFromAppState] instead, which names what is missing.
CoverInputs coverInputsFromAppState() => coverReadinessFromAppState().covers;
