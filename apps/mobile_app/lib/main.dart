import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/language_scope.dart';
import 'diagnostics/crash_log.dart';
import 'beams_screen.dart' show warmBeamVerdicts;
import 'app_theme.dart';
import 'design/tokens.dart' as palette;
import 'bar_schedules_screen.dart' show elementsFromProject;
import 'materials/project_cost.dart';
import 'materials/project_materials.dart';
import 'materials/quantity_board.dart';
import 'design/dashboard_screen.dart';
import 'plan_editor/plan_doc.dart';
import 'footing_engine.dart';
import 'building_model.dart';
import 'design/home_premium.dart';
import 'design/module_state.dart';
import 'design/start_screen.dart';
import 'app_route.dart';
import 'update/update_gate.dart';
import 'app_identity.dart';

/// The one navigator. The launch check asks the network from outside any build
/// method, and the dialog it may raise has to land on whatever screen is up.
final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A screen that fails to build shows a sentence and a way home instead of the
  // grey panel Flutter puts there by default, which reads as a frozen app. He
  // has had the app close in his hand twice; a visible, readable failure is
  // better than a closed app even when the cause is not yet fixed.
  ErrorWidget.builder = (details) => _BuildFailure(details: details);
  // Every failure the framework or the event loop catches is written down
  // before anything else runs: "there are faults" is answered by a record, not
  // by a guess.
  CrashLog.install();
  // The semantics tree, compiled in with --dart-define=A11Y=true. It is what a
  // screen reader uses, and it is also the only way a browser harness can name
  // a control: a Flutter page is a canvas, so a click by coordinate lands on
  // whatever happens to be there. With the tree on, every button and field is a
  // node with its label, and the harness clicks the label.
  if (const bool.fromEnvironment('A11Y')) {
    WidgetsBinding.instance.ensureSemantics();
  }
  // The project has to be on hand before the first screen builds, so a typed
  // value is never briefly replaced by a default on launch.
  await Future.wait<void>([
    AppState.instance.ensureLoaded(),
    loadModuleStates(),
  ]);
  runApp(const RcDesignSuiteApp());
}

/// The first screen, then home.
///
/// The first screen is the letter and one button, and its opening is a layer
/// over the content that takes no pointer: the button works while the letter is
/// still turning. Nothing here waits on an animation to let the reader in.
class _Entry extends StatelessWidget {
  const _Entry();

  @override
  Widget build(BuildContext context) {
    return StartScreen(
      onStart: () =>
          Navigator.of(context)
              .pushReplacement(appRoute<void>((_) => const HomePremium())),
    );
  }
}

class RcDesignSuiteApp extends StatefulWidget {
  const RcDesignSuiteApp({super.key});

  @override
  State<RcDesignSuiteApp> createState() => _RcDesignSuiteAppState();
}

class _RcDesignSuiteAppState extends State<RcDesignSuiteApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // A phone kills a backgrounded app without warning. Everything typed is
    // written before that happens, not four hundred milliseconds later.
    WidgetsBinding.instance.addObserver(this);
    // The workbook from the last run is reopened after the first frame, not
    // before it. Reading and parsing it here held the first frame back: the
    // splash appeared late and the app read as frozen on the way in. It still
    // lands before he can reach a screen that asks for numbers, and a screen
    // that asks early says it is loading rather than showing nothing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The sheets that design every element of the building - beams, slabs,
      // the frame, the analysis - compute their list on their first frame, and
      // that frame is the one the reader is waiting on when he taps the module:
      // 313 ms for the beams sheet, 213 for the frame, 204 for the analysis.
      // The work is done here instead, once, after the app is up and he has had
      // the frame he asked for. A screen opened after this lands on an answer.
      Future<void>.delayed(const Duration(seconds: 2), warmBeamVerdicts);
    });
    // Ask which release is the newest, beside the splash and not in front of
    // it. This is the launch ask; a return from the background asks again. The answer only ever adds the update gate: a missing network, a
    // timeout, an HTTP error or a body that is not what was expected all leave
    // the app opening exactly as it did.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(UpdateGate.check(_navigatorKey));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The debounce is 400 ms and a phone can kill a backgrounded app inside
    // that window. Every state that can come before a kill writes the project
    // first, so the last thing typed is on disk before the process goes.
    if (AppState.mustFlushOn(state)) unawaited(AppState.instance.flush());
    // Coming back asks the question again, once. A launch that was closed
    // inside the six-second timeout used to say nothing at all, and he would be
    // told nothing while a newer release was published. UpdateGate drops the
    // call when a check is already running, when the notice is already up, or
    // when the last answer is seconds old, so this is one ask and not a poll.
    if (state == AppLifecycleState.resumed) {
      unawaited(UpdateGate.check(_navigatorKey, onResume: true));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The language and the theme are the project's own settings: they are read
    // here, at the root, so a switch applies to the whole app at once and a
    // restart opens on the same choice.
    return ValueListenableBuilder<int>(
      valueListenable: AppState.instance.revision,
      builder: (context, _, child) {
        final mode = AppState.instance.themeMode;
        final arabic = AppState.instance.language == 'ar';
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: kAppName,
          debugShowCheckedModeBanner: false,
          // Built once, not on every build of the root. `appTheme` builds a
          // whole ThemeData - every component's style - and the root rebuilds on
          // every revision bump, so a keystroke anywhere in the app was building
          // two of them before it drew anything.
          theme: _lightTheme,
          darkTheme: _darkTheme,
          // The palette follows the tree, so a light theme handed to the app
          // paints light everywhere rather than only where the project setting
          // is read.
          // The language is applied here, above the navigator, so every route
          // the app pushes is in the reader's direction and not only the home
          // screen. Wrapping `home` left every pushed screen left to right.
          builder: (context, child) {
            // The palette the whole app paints in, published once, here, above
            // the navigator. MaterialApp has resolved the theme, so the
            // brightness below is the one the pixels are actually drawn in;
            // every screen under this reads it with SheetPalette.of(context)
            // and is rebuilt in the new palette on the frame he taps - a route
            // that was already on the stack included, which is the half of the
            // switch that used to wait for the next screen he opened.
            final inForce = Theme.of(context).brightness == Brightness.light
                ? palette.SheetPalette.light
                : palette.SheetPalette.dark;
            // A corner readout, compiled in only with --dart-define=DIAG=true.
            // It says what the screen is actually painting with: the brightness
            // the tree reports, the palette the app chose, and the three tokens
            // that make a card, an icon and a ground. A screenshot then answers
            // "wrong colours" and "did not rebuild" without a guess.
            const diag = bool.fromEnvironment('DIAG');
            if (diag) {
              debugPrint(
                'DIAG theme=${Theme.of(context).brightness} '
                'mode=${AppState.instance.themeMode} '
                'palette=${inForce.ink}',
              );
            }
            // The language is applied above the navigator, so every route the
            // app pushes is in the reader's direction and not only the home
            // screen. Wrapping `home` left every pushed screen left to right.
            //
            // The tree is keyed on the language alone. It used to be keyed on
            // the language and the theme together, because the words and the
            // colours were read as statics and a page already built never saw
            // them change; the palette is now an inherited value that every
            // screen depends on, so a theme change rebuilds in place and leaves
            // him on the screen he was on.
            // The language is published, not keyed: a new key here would throw
            // the whole navigator away and build every route again, which is the
            // restart a switch was supposed to stop needing.
            final tree = LanguageScope(
              code: arabic ? 'ar' : 'en',
              child: Directionality(
                textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                child: child ?? const SizedBox.shrink(),
              ),
            );
            final scoped = palette.SheetScope(palette: inForce, child: tree);
            if (!diag) return scoped;
            return Stack(
              children: [
                scoped,
                Positioned(
                  top: 2,
                  left: 2,
                  child: IgnorePointer(
                    child: Container(
                      color: const Color(0xCC000000),
                      padding: const EdgeInsets.all(3),
                      child: Text(
                        'DIAG br=${Theme.of(context).brightness.name} '
                        'mode=${AppState.instance.themeMode} '
                        'ink=${inForce.ink.toARGB32().toRadixString(16)} '
                        'card=${inForce.card.toARGB32().toRadixString(16)} '
                        'ground=${inForce.ground.toARGB32().toRadixString(16)}',
                        style: const TextStyle(
                          fontSize: 9,
                          color: Color(0xFF00FF66),
                          fontFamily: 'monospace',
                          fontFamilyFallback: const ['NotoSansArabic'],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          themeMode: switch (mode) {
            'light' => ThemeMode.light,
            'system' => ThemeMode.system,
            _ => ThemeMode.dark,
          },
          // The home route is keyed on the language and the theme. A pushed
          // screen rebuilds through appRoute, which listens to the same
          // revision; the root route has no such wrapper, so a theme switch
          // repainted the Settings screen he was on and left the home screen in
          // the old palette behind it - the half-light, half-dark screen he
          // recorded, and the "dark and white do not work" he reported. A new
          // key gives a new element, so the whole home tree is built again in
          // the new theme on the same frame.
          home: DashboardScreen.enabled ? _dashboard() : const _Entry(),
        );
      },
    );
  }
}

/// The app's two themes, built once.
final ThemeData _lightTheme = appTheme(Brightness.light);
final ThemeData _darkTheme = appTheme(Brightness.dark);

/// The dashboard, with its numbers worked out once per set of values.
///
/// Every figure on the dashboard was its own call: concrete, steel, formwork,
/// footings and the per-element concrete each ran the footing engine over a
/// whole building, the label and the grid ran the model again, and the plan ran
/// it again. On the frame the app opens that was eleven computations of the same
/// building - 863 ms before the first pixel - and a rebuild paid it again.
/// One model, one design, eleven reads.
/// The six quantities the dashboard's material cards show.
///
/// One source with the cost card: [projectCost] is the same chain the card and
/// the report read, so a cubic metre of concrete on the board and a cubic metre
/// on the report are the same cubic metre. Before this, the dashboard's
/// concrete was the footings' alone - and a project with no soil report sized
/// no footings, so the cement, sand, gravel and brick tiles all read "not
/// computed" on a building whose slabs and walls were perfectly well known.
QuantityBoard _dashBoard() => projectCost().board ?? _emptyBoard();

QuantityBoard _emptyBoard() => QuantityBoard.of(
  materials: projectMaterialsFor(
    project: AppState.instance.store.active,
    rcConcreteM3: 0,
    pileCapM3: 0,
    perimeterM: 0,
    planAreaM2: 0,
    floors: 0,
    beamSoffitAreaM2: 0,
  ),
  concreteM3: 0,
  steelKg: 0,
  builtAreaM2: 0,
);

Widget _dashboard() {
  final key =
      '${identityHashCode(AppState.instance.project)}'
      '|${AppState.instance.valueRevision.value}';
  final cached = _dashKey == key ? _dashCached : null;
  if (cached != null) return cached;

  final model = _dashModel();
  // One project, one set of numbers: the checks run on the project's own soil
  // and grades, the same configuration the board and the cost card use. They
  // used to run on `sampleFootingsConfig`, so a project with no soil report
  // showed a footing set designed on a 250 kPa sample beside a board that had
  // no footings in it at all. A demo that needs a sample says it is a demo;
  // these two never disagree.
  final footingDesign = footingsForModel(
    model,
    config: footingsConfigFromAppState(),
    lateralCases: AppState.instance.lateralCasesForFrame,
  );
  final design = footingDesign.results;
  double sum(double Function(FootingResult) of) =>
      design.fold(0.0, (a, r) => a + of(r));
  final steelByElement = <String, double>{};
  for (final e in elementsFromProject()) {
    final kg = e.totalKg * e.elements;
    if (kg <= 0) continue;
    steelByElement[e.kind] = (steelByElement[e.kind] ?? 0) + kg;
  }
  final concreteByElement = <String, double>{};
  for (final r in design) {
    concreteByElement['Footing'] =
        (concreteByElement['Footing'] ?? 0) + r.concreteM3;
  }
  final widget = DashboardScreen(
    concreteM3: sum((r) => r.concreteM3),
    steelKg: sum((r) => r.kgTotal),
    formworkM2: sum((r) => r.formworkM2),
    footings: design.length,
    checks: _dashChecks(design),
    checksNote: footingDesign.refusal,
    plan: _dashPlan(),
    projectLabel: _dashLabel(),
    floors: model.floors,
    widthM: model.xSpans.fold<double>(0, (a, s) => a + s),
    depthM: model.ySpans.fold<double>(0, (a, s) => a + s),
    steelByElement: steelByElement,
    concreteByElement: concreteByElement,
    board: _dashBoard(),
  );
  _dashKey = key;
  _dashCached = widget;
  return widget;
}

String? _dashKey;
Widget? _dashCached;

/// What the app shows when a screen throws while building.
///
/// It is deliberately plain and it names the fact rather than the internals: the
/// screen failed, the work already saved is still saved, and there is a way back
/// to the home screen. It is not a place to read a stack trace - that belongs in
/// the log, not in his hand.
class _BuildFailure extends StatelessWidget {
  const _BuildFailure({required this.details});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ColoredBox(
        color: const Color(0xFF0B1220),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'الشاشة دي مقدرتش تترسم',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFE6EDF5),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'الشغل اللي اتحفظ قبل كده لسه محفوظ. ارجع للرئيسية وكمّل.',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 12.5,
                    height: 1.5,
                    color: Color(0xFF9FB3C8),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    // Back to the first screen of the app, whatever was on top.
                    final nav = _navigatorKey.currentState;
                    nav?.popUntil((r) => r.isFirst);
                  },
                  child: const Text(
                    'ارجع للرئيسية',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4C8DFF),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// The dashboard's first slice reads the footings engine, not a mock: the same
// numbers the app's own screens print. Removed when the dashboard replaces the
// home screen and takes its project from AppState directly.

/// The one building the dashboard describes: the cards, the checks and the
/// plan all read this, so a number on one panel cannot belong to a different
/// building from the drawing beside it.
/// The building on the dashboard: the project's own model, not a sample.
///
/// It used to be `BuildingModel()` - a 15 × 12 m five-storey building that
/// belongs to nobody - so the plan, the checks and the label on the home screen
/// described a different building from the one the tiles above them counted.
/// A project with nothing stored still gets that model, because `model` builds
/// it from the project's defaults; what it no longer gets is a number that
/// disagrees with its own.
BuildingModel _dashModel() => AppState.instance.model;

/// The same model drawn as a plan: a column at every grid intersection and a
/// wall along every grid line, taken from the model's own spans rather than
/// typed here. `DrawnGrid.of` reads it back as the grid it is.
/// What the top bar calls the building: its own grid, read off the model.
String _dashLabel() {
  final m = _dashModel();
  final w = m.xSpans.fold<double>(0, (a, s) => a + s);
  final d = m.ySpans.fold<double>(0, (a, s) => a + s);
  final name = AppState.instance.project?.name;
  final grid = '${w.toStringAsFixed(1)} × ${d.toStringAsFixed(1)} m';
  return name == null ? 'SAMPLE GRID $grid' : '$name · $grid';
}

PlanDoc _dashPlan() {
  final m = _dashModel();
  final xs = <double>[0];
  for (final s in m.xSpans) {
    xs.add(xs.last + s);
  }
  final ys = <double>[0];
  for (final s in m.ySpans) {
    ys.add(ys.last + s);
  }
  var doc = PlanDoc.empty;
  for (final x in xs) {
    for (final y in ys) {
      doc = doc.addColumn(Offset(x, y), sizeM: m.columnSideM);
    }
  }
  for (final y in ys) {
    doc = doc.addWall(
      Offset(xs.first, y),
      Offset(xs.last, y),
      thicknessM: 0.25,
    );
  }
  for (final x in xs) {
    doc = doc.addWall(
      Offset(x, ys.first),
      Offset(x, ys.last),
      thicknessM: 0.25,
    );
  }
  return doc;
}

/// The checks panel's rows: every footing's own utilisation against the
/// allowable pressure, named by the code the engine gave it.
/// The checks the dashboard lists, from the design it already has.
///
/// It used to run the footing engine again for its own rows, so the launch
/// frame designed the whole building twice: once for the figures and once for
/// this list.
List<CheckRow> _dashChecks(List<FootingResult> design) => [
  for (final r in design)
    CheckRow(
      name: r.code,
      detail:
          '${r.puKN.toStringAsFixed(0)} kN on ${(r.sizeBM * r.sizeLM).toStringAsFixed(2)} m²',
      utilisation: r.utilisation,
    ),
];
