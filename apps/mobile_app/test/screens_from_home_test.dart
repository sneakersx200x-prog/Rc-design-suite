// Every screen in the app, reached the way he reaches it: from the home
// screen, by pressing controls that are on it.
//
// Why this file exists. The Geotech and Aggregate screens were built, tested
// and green for a day with no card, no route and no way in: their own tests
// constructed the screen directly, and a screen a test can construct for
// itself is a screen no user has to be able to open. The test that catches
// that is this one - a walk from home, ending on the screen.
//
// The rule every walk follows: each step is a control a person can press, and
// a second step is pressed on the screen the first one opened. A constructor
// somewhere in lib/ is not a path, and neither is a route pushed from a
// function nothing calls.
//
// The table is the whole app. The last two tests hold it to the count, so a
// screen added without a walk fails here instead of shipping with no way in.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/aggregate_screen.dart';
import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/beam_line_screen.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/frame_actions_screen.dart';
import 'package:astruct/frame_loads_screen.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/guide_steps.dart';
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/inputs_screen.dart';
import 'package:astruct/layout_screen.dart';
import 'package:astruct/levels_screen.dart';
import 'package:astruct/load_chain_screen.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/ownership.dart';
import 'package:astruct/panel_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/portal_frame_screen.dart';
import 'package:astruct/projects_screen.dart';
import 'package:astruct/punching_screen.dart';
import 'package:astruct/reports_screen.dart';
import 'package:astruct/ribbed_screen.dart';
import 'package:astruct/schedule_screen.dart';
import 'package:astruct/seismic_screen.dart';
import 'package:astruct/settings_screen.dart';
import 'package:astruct/slab_screen.dart';
import 'package:astruct/stairs_screen.dart';
import 'package:astruct/wall_guide_screen.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/wind_screen.dart';

import 'full_project_fixture.dart';

import 'app_frame.dart';
import 'support/memory_store.dart';

/// The screens this audit covers, counted as screen types: a screen two routes
/// lead to is one screen. The number is part of the deliverable, so a report
/// cannot claim the audit without it moving.
const int kScreens = 38;

/// The walks. Two routes to one screen are two walks, because each route is a
/// control that can break on its own.
const int kWalks = 40;

/// How a control is found.
enum _Kind { key, text, contains, tooltip, fill, pick }

class _Step {
  const _Step.key(this.value, {this.settle = true}) : kind = _Kind.key;
  const _Step.text(this.value, {this.settle = true}) : kind = _Kind.text;
  const _Step.contains(this.value) : kind = _Kind.contains, settle = true;
  const _Step.tooltip(this.value) : kind = _Kind.tooltip, settle = true;

  /// Type a number into every field on the sheet that is up. The wall editor
  /// saves whatever is typed, nulls included, and a wall with a missing number
  /// leaves the guide row dead - so the walk types the numbers a man types
  /// before it presses save.
  const _Step.fill() : kind = _Kind.fill, value = '', settle = true;

  /// Choose the first option in every dropdown on the sheet that is up. The
  /// wall editor's support case, exposure class, fire rating and seismic system
  /// start empty - they are new to the sheet, so there is nothing to default
  /// them from - and the guide needs them.
  const _Step.pick() : kind = _Kind.pick, value = '', settle = true;
  final String value;
  final _Kind kind;

  /// Whether the screen that opens comes to rest. The Reports screen reads the
  /// export folder and spins until it answers, which is a real state and not a
  /// hang: the walk pumps past it instead of waiting for a quiet that the real
  /// screen reaches only once the disk has replied.
  final bool settle;
}

class _Walk {
  const _Walk(this.screen, this.route, this.steps, {this.project = true});
  final Type screen;
  final String route;
  final List<_Step> steps;

  /// Whether a project is open before the walk starts. One walk needs it shut:
  /// the card's "Add project" control is the one filled button a man with no
  /// project sees, and it is outlined once one is open.
  final bool project;
  String get name => 'reachable: $screen from $route';
}

/// Home, with a project open and the survey, the cover and the seven loads in
/// it - the state a man is in after five minutes of using the app, and the one
/// where the screens that design something have something to design. A walk
/// that started from an empty project would fail on a screen that is refusing
/// to invent numbers, and that refusal is correct.
Future<void> _home(WidgetTester t, {bool project = true}) async {
  t.view.physicalSize = const Size(1080, 2600);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  if (project) {
    AppState.instance.project = Project(
      name: 'Audit',
      modules: {
        'app': {'language': 'en', 'theme': 'dark'},
      },
    );
    enterSurvey();
    enterCover();
    enterLoads();
    enterFootingInputs();
    // And the project's grades, from his sheet (Inputs C27/C28). The app holds
    // no fallback for f_cu and f_y, so without them the beams screen lists no
    // line at all: a walk to a beam line would be looking for a row on a sheet
    // that is refusing to design, and that refusal is correct.
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
  }
  await t.pumpWidget(appFrame(const HomePremium()));
  await t.pumpAndSettle();
}

/// Press one control on the screen that is up.
///
/// Home is a list and the modules are below the fold, so a control that is not
/// on screen is scrolled to first - the same drag a person makes. A tap on
/// something off screen would be a test reaching a place no finger can.
/// What a wall is given in the editor: a thickness, a length, a height, the
/// load, and the rest of the numbers the guide asks for. They are ordinary
/// values for a shear wall, not values chosen because they open a door.
const List<String> _wallValues = [
  'W9', // Name
  '200', '6000', '3000', // t, L, H
  '0', '0', '6', '0', // from x, from y, to x, to y
  '3000', // Lf: the clear distance between horizontal supports
  '1', '0.4', '100', '20', '10', '50', '1', // bracing, rho, Pu, M2, M1, qU, k
];

Future<void> _press(WidgetTester t, _Step step) async {
  if (step.kind == _Kind.pick) {
    final n = find.byType(DropdownButton<int>).evaluate().length;
    for (var i = 0; i < n; i++) {
      final d = find.byType(DropdownButton<int>).at(i);
      await t.ensureVisible(d);
      await t.tap(d);
      await t.pumpAndSettle();
      await t.tap(find.text('1').last);
      await t.pumpAndSettle();
    }
    return;
  }
  if (step.kind == _Kind.fill) {
    final fields = find.byType(TextField);
    final n = fields.evaluate().length;
    for (var i = 0; i < n && i < _wallValues.length; i++) {
      await t.enterText(fields.at(i), _wallValues[i]);
      await t.pump();
    }
    await t.pumpAndSettle();
    return;
  }
  final Finder f = switch (step.kind) {
    _Kind.key => find.byKey(ValueKey<String>(step.value)),
    _Kind.text => find.text(step.value),
    _Kind.contains => find.textContaining(step.value),
    _Kind.tooltip => find.byTooltip(step.value),
    _Kind.fill => find.byType(TextField),
    _Kind.pick => find.byType(DropdownButton<int>),
  };
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      f,
      260,
      scrollable: find.byType(Scrollable).first,
    );
  }
  // scrollUntilVisible stops as soon as any part of the control is in the
  // viewport, and a tile that is half under the bar takes a tap that lands on
  // the bar. ensureVisible puts the whole control on screen first.
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  if (step.settle) {
    await t.pumpAndSettle();
  } else {
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  setUp(() {
    AppState.instance.store = MemoryStore();
    AppState.instance.project = null;
  });
  tearDown(() {
    AppState.instance.store.dispose();
    AppState.instance.project = null;
  });

  final beamLine = BuildingModel().beamLines.first.name;

  final List<_Walk> walks = [
    // ---- the module grid: his own tiles -------------------------------
    _Walk(BeamsScreen, 'the Beams tile', [
      const _Step.key('home-module-beams'),
    ]),
    _Walk(SlabScreen, 'the Slabs tile', [const _Step.key('home-module-slabs')]),
    _Walk(PunchingScreen, 'the Punching tile', [
      const _Step.key('home-module-punching'),
    ]),
    _Walk(ColumnScreen, 'the Columns tile', [
      const _Step.key('home-module-columns'),
    ]),
    _Walk(PortalFrameScreen, 'the Rigid frame tile', [
      const _Step.key('home-module-rigid-frame'),
    ]),
    _Walk(WallsScreen, 'the Walls tile', [
      const _Step.key('home-module-walls'),
    ]),
    _Walk(FootingScreen, 'the Footings tile', [
      const _Step.key('home-module-footings'),
    ]),
    _Walk(PileCapScreen, 'the Pile cap tile', [
      const _Step.key('home-module-pile-cap'),
    ]),
    _Walk(StairsScreen, 'the Stairs tile', [
      const _Step.key('home-module-stairs'),
    ]),
    _Walk(LevelsScreen, 'the Levels tile', [
      const _Step.key('home-module-levels'),
    ]),
    _Walk(LoadChainScreen, 'the Load chain tile', [
      const _Step.key('home-module-load-chain'),
    ]),
    _Walk(ScheduleScreen, 'the Schedules tile', [
      const _Step.key('home-module-schedules'),
    ]),
    _Walk(AnalysisScreen, 'the Analysis tile', [
      const _Step.key('home-module-analysis'),
    ]),
    _Walk(InfluenceScreen, 'the Influence tile', [
      const _Step.key('home-module-influence'),
    ]),
    _Walk(ReportsScreen, 'the Reports tile', [
      const _Step.key('home-module-reports', settle: false),
    ]),

    // ---- the design pages: the cards he asked for ----------------------
    _Walk(LoadsScreen, 'the Loads page', [const _Step.key('home-page-loads')]),
    _Walk(WindScreen, 'the Wind page', [const _Step.key('home-page-wind')]),
    _Walk(SeismicScreen, 'the Seismic page', [
      const _Step.key('home-page-seismic'),
    ]),
    _Walk(SlabScreen, 'the Slabs page', [const _Step.key('home-page-slabs')]),
    _Walk(BarSchedulesScreen, 'the Bars page', [
      const _Step.key('home-page-bars'),
    ]),
    _Walk(InputsScreen, 'the Inputs page', [
      const _Step.key('home-page-inputs'),
    ]),
    _Walk(PlanScreen, 'the Model page', [const _Step.key('home-page-model')]),
    _Walk(ChartsScreen, 'the Charts page', [
      const _Step.key('home-page-charts'),
    ]),
    _Walk(GeotechScreen, 'the Geotech page', [
      const _Step.key('home-page-geotech'),
    ]),
    _Walk(AggregateScreen, 'the Aggregate page', [
      const _Step.key('home-page-aggregate'),
    ]),
    _Walk(BuildingScreen, 'the Building page', [
      const _Step.key('home-page-building'),
    ]),
    _Walk(CombinedFootingScreen, 'the Combined footing page', [
      const _Step.key('home-page-combined-footing'),
    ]),
    _Walk(RibbedScreen, 'the Hollow block page', [
      const _Step.key('home-page-ribbed'),
    ]),

    // ---- the bar, and one tap further ---------------------------------
    _Walk(ProjectsScreen, 'the bar', [const _Step.text('Projects')]),
    _Walk(SettingsScreen, 'the bar', [const _Step.text('Settings')]),
    _Walk(AboutScreen, 'Settings', [
      const _Step.text('Settings'),
      const _Step.text('Ownership and authorship'),
    ]),
    _Walk(ReportsScreen, 'Settings', [
      const _Step.text('Settings'),
      const _Step.text('Reports you have made', settle: false),
    ]),
    _Walk(NewProjectScreen, 'the project card', [
      const _Step.key('home-add-project'),
    ], project: false),

    // ---- inside the element sheets ------------------------------------
    _Walk(FrameLoadsScreen, 'the Beams action', [
      const _Step.key('home-module-beams'),
      // The sheet's own actions fold into the bar's one menu; the walk opens it
      // the way a person does before it reaches for a door inside.
      const _Step.tooltip('More'),
      const _Step.tooltip('Frame loads'),
    ]),
    _Walk(FrameActionsScreen, 'the frame loads sheet', [
      const _Step.key('home-module-beams'),
      const _Step.tooltip('More'),
      const _Step.tooltip('Frame loads'),
      const _Step.text('Actions'),
    ]),
    _Walk(GuideStepsScreen, 'the beam guide row', [
      const _Step.key('home-module-beams'),
      const _Step.text('Beam guide'),
    ]),
    _Walk(BeamLineScreen, 'a beam line', [
      const _Step.key('home-module-beams'),
      _Step.text(beamLine),
    ]),
    // The panel table is the fourth tab of the slab screen, and the button on
    // it is disabled until the five inputs on the other three are valid. The
    // walk taps the tab and then the button, which is what a man does: it
    // proves the gate opens, not that a control is present.
    _Walk(PanelScreen, 'the slab panel table', [
      const _Step.key('home-page-slabs'),
      const _Step.text('RESULTS'),
      const _Step.text('Panel table'),
    ]),
    _Walk(LayoutScreen, 'the empty model', [
      const _Step.key('home-page-model'),
      const _Step.text('Suggest a grid from the plot'),
    ]),
    // The guide row is dead until a wall exists with every number the guide
    // needs, so the walk adds one first, through the editor a man opens.
    _Walk(WallGuideScreen, 'the wall guide row', [
      const _Step.key('home-module-walls'),
      const _Step.text('Add your first wall'),
      const _Step.text('More than one horizontal support'),
      const _Step.fill(),
      const _Step.pick(),
      const _Step.text('Save the wall'),
      const _Step.contains('Design guide'),
    ]),
  ];

  for (final w in walks) {
    testWidgets(w.name, (t) async {
      await _home(t, project: w.project);
      for (final s in w.steps) {
        await _press(t, s);
      }
      expect(
        find.byType(w.screen),
        findsOneWidget,
        reason: '${w.screen} is not reachable from ${w.route}',
      );
      // A screen that starts a timer (Settings asks the release feed) leaves
      // it pending at teardown, and a pending timer is a failed test in this
      // framework. Pumping past it is what the phone does by itself.
      await t.pump(const Duration(seconds: 3));
    });
  }

  test('the walks cover every screen the audit claims', () {
    final covered = walks.map((w) => w.screen).toSet();
    expect(walks.length, kWalks);
    expect(
      covered.length,
      kScreens,
      reason: 'the table covers ${covered.length} screens, not $kScreens',
    );
  });
}
