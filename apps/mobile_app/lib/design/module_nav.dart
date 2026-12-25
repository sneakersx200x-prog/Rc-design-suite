// The drawer's list: every screen the app can open without being handed a
// particular element, in the three groups the direction names, each module with
// its own named ink.
//
// One catalogue, not two. The home grid, the drawer and the tools page all read
// this list, so a screen cannot appear in one place and be missing from another,
// and a colour cannot be right in the drawer and wrong on the tab: the ink is a
// token (ModuleInk), and this file is the only place a module is given one.
//
// The ink is never the only thing a row says. A row that is not built yet keeps
// its name and loses its ink; a row that is built carries its name, its ink and
// the word for which engine answers. Colour-blind or in bright sun, the words
// still read.
import 'package:material_ui/material_ui.dart';

import '../aggregate_screen.dart';
import '../analysis_screen.dart';
import '../bar_schedules_screen.dart';
import '../beams_screen.dart';
import '../building_screen.dart';
import '../cad_screen.dart';
import '../charts_screen.dart';
import '../climate_screen.dart';
import '../column_screen.dart';
import '../combined_footing_screen.dart';
import '../footing_screen.dart';
import '../frame_actions_screen.dart';
import '../frame_loads_screen.dart';
import '../geotech_screen.dart';
import '../influence/influence_screen.dart';
import '../inputs_screen.dart';
import '../layout_screen.dart';
import '../l10n.dart';
import '../levels_screen.dart';
import '../load_chain_screen.dart';
import '../loads_screen.dart';
import '../ownership.dart';
import '../pile_cap_screen.dart';
import '../plan_screen.dart';
import '../portal_frame_screen.dart';
import '../projects_screen.dart';
import '../punching_screen.dart';
import '../reports_screen.dart';

import 'package:astruct/panelled_screen.dart';

import '../ribbed_screen.dart';
import '../schedule_screen.dart';
import '../seismic_screen.dart';
import '../settings_screen.dart';
import '../slab_screen.dart';
import '../stairs_screen.dart';
import '../tools_screen.dart';
import '../walls_screen.dart';
import '../wind_screen.dart';
import '../design/project_data_screen.dart';
import 'module_state.dart';
import 'tokens.dart';

/// The three groups of the drawer, in the direction's order and words.
enum NavGroup {
  modules('الموديولات', 'MODULES'),
  inputs('المدخلات', 'INPUTS'),
  tools('الأدوات', 'TOOLS');

  const NavGroup(this.labelAr, this.labelEn);
  final String labelAr, labelEn;

  /// The group's word in the language he chose.
  ///
  /// It used to ask `Localizations.localeOf(context)`, which is the framework's
  /// locale and not his: the app carries its own dictionary and sets no locale,
  /// so that lookup answered English on every screen whatever language the app
  /// was painting in. The drawer's three headings were the visible half of it.
  /// [context] is kept so the call sites read the same.
  String label(BuildContext context) => isArabic ? labelAr : labelEn;
}

/// One row of the drawer.
class NavEntry {
  const NavEntry(
    this.id,
    this.title,
    this.group,
    this.ink,
    this.builder, {
    this.blurb = '',
  });

  /// How far this module has got, read from assets/module_state.json rather
  /// than typed on its card. Unknown reads inProgress.
  ModuleState get state => moduleStateOf(id);

  final String id;

  /// The line under the module's name on the home screen and its card: what
  /// the module works out, in the fewest words that still say it.
  ///
  /// It lives here rather than on the home screen's own list, because the home
  /// screen is not the only place a module is named: a module whose name is on
  /// the drawer, the page and the home screen has to carry one description, or
  /// three lists describe it three ways.
  final String blurb;

  /// The screen's own name, already translated where the screen has a word for
  /// it in the dictionary.
  final String title;
  final NavGroup group;

  /// The module's ink, from [ModuleInk]. Never the only thing the row says.
  final Color ink;

  /// The screen, or null for a row that is named and not built. A row that
  /// looks tappable and does nothing is the dead button this app must not have.
  final WidgetBuilder? builder;

  bool get built => builder != null;
}

/// Every screen the app opens on its own - no element chosen first.
///
/// The screens that take an argument are not here on purpose, and they are not
/// missing: a beam line is opened from the beams list, a panel from the slab
/// screen, a guide from the screen it guides. They are doors inside a module,
/// not doors of their own.
final List<NavEntry> kNavCatalogue = [
  // ------------------------------------------------------------ modules ---
  NavEntry(
    'beams',
    'Beams',
    NavGroup.modules,
    ModuleInk.beams,
    (_) => const BeamsScreen(),
    blurb: 'Flexure, shear, stirrups',
  ),
  NavEntry(
    'slabs',
    'Slabs',
    NavGroup.modules,
    ModuleInk.slabs,
    (_) => const SlabScreen(),
    blurb: 'Solid, flat, panel tables',
  ),
  NavEntry(
    'punching',
    'Punching',
    NavGroup.modules,
    ModuleInk.punching,
    (_) => const PunchingScreen(),
    blurb: 'Critical perimeter, both methods',
  ),
  NavEntry(
    'columns',
    'Columns',
    NavGroup.modules,
    ModuleInk.columns,
    (_) => const ColumnScreen(),
    blurb: 'Axial and biaxial',
  ),
  NavEntry(
    'walls',
    'Walls',
    NavGroup.modules,
    ModuleInk.walls,
    (_) => const WallsScreen(),
    blurb: 'Shear walls, both routes',
  ),
  NavEntry(
    'footings',
    'Footings',
    NavGroup.modules,
    ModuleInk.footings,
    (_) => const FootingScreen(),
    blurb: 'Isolated footings',
  ),
  NavEntry(
    'pile-cap',
    'Pile cap',
    NavGroup.modules,
    ModuleInk.pileCap,
    (_) => const PileCapScreen(),
    blurb: 'Caps and anchorage',
  ),
  NavEntry(
    'combined-footing',
    'Combined footing',
    NavGroup.modules,
    ModuleInk.combinedFooting,
    (_) => const CombinedFootingScreen(),
    blurb: 'Two columns on one base',
  ),
  NavEntry(
    'stairs',
    'Stairs',
    NavGroup.modules,
    ModuleInk.stairs,
    (_) => const StairsScreen(),
    blurb: 'One flight, one-way slab',
  ),
  NavEntry(
    'ribbed',
    'Hollow block',
    NavGroup.modules,
    ModuleInk.ribbed,
    (_) => const RibbedScreen(),
    blurb: 'Hollow block, one way',
  ),
  NavEntry(
    'panelled',
    'Panelled',
    NavGroup.modules,
    ModuleInk.panelled,
    (_) => const PanelledScreen(),
    blurb: 'Crossing beams, both ways',
  ),
  NavEntry(
    'rigid-frame',
    'Rigid frame',
    NavGroup.modules,
    ModuleInk.rigidFrame,
    (_) => const PortalFrameScreen(),
    blurb: 'One bay, monolithic joint',
  ),

  // ------------------------------------------------------------- inputs ---
  // First under the inputs, because it is the page the rest of them are
  // read on: every number the project holds, each line a door to the
  // screen that owns it.
  NavEntry(
    'project-data',
    'Project data',
    NavGroup.inputs,
    ModuleInk.projectData,
    (_) => const ProjectDataScreen(),
    blurb: 'Every number the project holds, each line a door to its screen',
  ),
  NavEntry(
    'inputs',
    'Inputs',
    NavGroup.inputs,
    ModuleInk.inputs,
    (_) => const InputsScreen(),
    blurb: 'Cover and fire',
  ),
  NavEntry(
    'loads',
    'Loads',
    NavGroup.inputs,
    ModuleInk.loads,
    (_) => const LoadsScreen(),
    blurb: 'Area loads, computed',
  ),
  NavEntry(
    'place',
    'The place',
    NavGroup.inputs,
    ModuleInk.place,
    (_) => const ClimateScreen(),
    blurb: 'The governorate to V, the zone and the temperature',
  ),
  NavEntry(
    'wind',
    'Wind',
    NavGroup.inputs,
    ModuleInk.wind,
    (_) => const WindScreen(),
    blurb: 'V to q to the pressure',
  ),
  NavEntry(
    'seismic',
    'Seismic',
    NavGroup.inputs,
    ModuleInk.seismic,
    (_) => const SeismicScreen(),
    blurb: 'Zone to the base shear',
  ),
  NavEntry(
    'building',
    'The building',
    NavGroup.inputs,
    ModuleInk.building,
    (_) => const BuildingScreen(),
    blurb: 'Grid, columns, floors',
  ),
  NavEntry(
    'plan',
    'Plan',
    NavGroup.inputs,
    ModuleInk.plan,
    (_) => const PlanScreen(),
    blurb: 'The drawing, on the grid',
  ),
  NavEntry(
    'layout',
    'Layout',
    NavGroup.inputs,
    ModuleInk.layout,
    (_) => const LayoutScreen(),
    blurb: 'The grid from the plot',
  ),
  NavEntry(
    'levels',
    'Levels',
    NavGroup.inputs,
    ModuleInk.levels,
    (_) => const LevelsScreen(),
    blurb: 'Benchmark and the survey',
  ),
  NavEntry(
    'load-chain',
    'Load chain',
    NavGroup.inputs,
    ModuleInk.loadChain,
    (_) => const LoadChainScreen(),
    blurb: 'Slab to beam to column to soil',
  ),

  // -------------------------------------------------------------- tools ---
  NavEntry(
    'analysis',
    'Analysis',
    NavGroup.tools,
    ModuleInk.analysis,
    (_) => const AnalysisScreen(),
    blurb: 'The frame, line by line',
  ),
  // The frame is a tool of its own and gets its own door: it was a tab inside
  // the influence lines, so a reader looking for a frame in the tools found
  // beams and trusses and said there was no frame. The rigid frame below is a
  // different thing - a design module for a portal frame, not this analysis.
  NavEntry(
    'frame',
    'Frame',
    NavGroup.tools,
    ModuleInk.analysis,
    (_) => const InfluenceScreen(initialTab: 2),
    blurb: 'Joints and members, loads on both, N, Q, M and a member line',
  ),
  NavEntry(
    'frame-loads',
    'Frame loads',
    NavGroup.tools,
    ModuleInk.frameLoads,
    (_) => const FrameLoadsScreen(),
    blurb: 'Frame loads, per member',
  ),
  NavEntry(
    'straining-actions',
    'Straining actions',
    NavGroup.tools,
    ModuleInk.straining,
    (_) => const FrameActionsScreen(),
    blurb: 'Actions in the frame',
  ),
  NavEntry(
    'influence',
    'Influence lines',
    NavGroup.tools,
    ModuleInk.influence,
    (_) => const InfluenceScreen(),
    blurb: 'N, Q, M and influence lines',
  ),
  NavEntry(
    'charts',
    'Charts',
    NavGroup.tools,
    ModuleInk.charts,
    (_) => const ChartsScreen(),
    blurb: 'Interaction, live',
  ),
  NavEntry(
    'geotech',
    'Geotech',
    NavGroup.tools,
    ModuleInk.geotech,
    (_) => const GeotechScreen(),
    blurb: 'Boreholes, piles',
  ),
  NavEntry(
    'aggregate',
    'Aggregate',
    NavGroup.tools,
    ModuleInk.aggregate,
    (_) => const AggregateScreen(),
    blurb: 'Every element in one place',
  ),
  NavEntry(
    'schedules',
    'Schedules',
    NavGroup.tools,
    ModuleInk.schedules,
    (_) => const ScheduleScreen(),
    blurb: 'Bars, counts, weights',
  ),
  NavEntry(
    'bar-schedules',
    'Bar schedules',
    NavGroup.tools,
    ModuleInk.barSchedules,
    (_) => const BarSchedulesScreen(),
    blurb: 'A schedule per element',
  ),
  NavEntry(
    'autocad',
    'AutoCAD',
    NavGroup.tools,
    ModuleInk.autocad,
    (_) => const CadScreen(),
  ),
  NavEntry(
    'reports',
    'Reports',
    NavGroup.tools,
    ModuleInk.reports,
    (_) => const ReportsScreen(),
    blurb: 'The set, as one PDF',
  ),
  NavEntry(
    'tools',
    'Tools',
    NavGroup.tools,
    ModuleInk.tools,
    (_) => const ToolsScreen(),
    blurb: 'Analysis, loads, checks, charts',
  ),
  NavEntry(
    'projects',
    'Projects',
    NavGroup.tools,
    ModuleInk.projects,
    (_) => const ProjectsScreen(),
    blurb: 'The projects on this phone',
  ),
  NavEntry(
    'settings',
    'Settings',
    NavGroup.tools,
    ModuleInk.settings,
    (_) => const SettingsScreen(),
    blurb: 'Units and the workbook',
  ),
  NavEntry(
    'about',
    'About',
    NavGroup.tools,
    ModuleInk.about,
    (_) => const AboutScreen(),
    blurb: 'Who made it',
  ),
];

/// The rows of one group, in the catalogue's order.
List<NavEntry> navEntriesIn(NavGroup group) =>
    kNavCatalogue.where((e) => e.group == group).toList(growable: false);

/// The ink a module answers to, by id. A screen that wants its module's colour
/// asks here instead of carrying a hex of its own.
Color moduleInkOf(String id) => kNavCatalogue
    .firstWhere((e) => e.id == id, orElse: () => kNavCatalogue.first)
    .ink;
