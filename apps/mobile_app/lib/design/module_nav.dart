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
import '../charts_screen.dart';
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
import '../ribbed_screen.dart';
import '../schedule_screen.dart';
import '../seismic_screen.dart';
import '../settings_screen.dart';
import '../slab_screen.dart';
import '../stairs_screen.dart';
import '../tools_screen.dart';
import '../walls_screen.dart';
import '../wind_screen.dart';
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
  const NavEntry(this.id, this.title, this.group, this.ink, this.builder);

  final String id;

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
  ),
  NavEntry(
    'slabs',
    'Slabs',
    NavGroup.modules,
    ModuleInk.slabs,
    (_) => const SlabScreen(),
  ),
  NavEntry(
    'punching',
    'Punching',
    NavGroup.modules,
    ModuleInk.punching,
    (_) => const PunchingScreen(),
  ),
  NavEntry(
    'columns',
    'Columns',
    NavGroup.modules,
    ModuleInk.columns,
    (_) => const ColumnScreen(),
  ),
  NavEntry(
    'walls',
    'Walls',
    NavGroup.modules,
    ModuleInk.walls,
    (_) => const WallsScreen(),
  ),
  NavEntry(
    'footings',
    'Footings',
    NavGroup.modules,
    ModuleInk.footings,
    (_) => const FootingScreen(),
  ),
  NavEntry(
    'pile-cap',
    'Pile cap',
    NavGroup.modules,
    ModuleInk.pileCap,
    (_) => const PileCapScreen(),
  ),
  NavEntry(
    'combined-footing',
    'Combined footing',
    NavGroup.modules,
    ModuleInk.combinedFooting,
    (_) => const CombinedFootingScreen(),
  ),
  NavEntry(
    'stairs',
    'Stairs',
    NavGroup.modules,
    ModuleInk.stairs,
    (_) => const StairsScreen(),
  ),
  NavEntry(
    'ribbed',
    'Hollow block',
    NavGroup.modules,
    ModuleInk.ribbed,
    (_) => const RibbedScreen(),
  ),
  NavEntry(
    'rigid-frame',
    'Rigid frame',
    NavGroup.modules,
    ModuleInk.rigidFrame,
    (_) => const PortalFrameScreen(),
  ),

  // ------------------------------------------------------------- inputs ---
  NavEntry(
    'inputs',
    'Inputs',
    NavGroup.inputs,
    ModuleInk.inputs,
    (_) => const InputsScreen(),
  ),
  NavEntry(
    'loads',
    'Loads',
    NavGroup.inputs,
    ModuleInk.loads,
    (_) => const LoadsScreen(),
  ),
  NavEntry(
    'wind',
    'Wind',
    NavGroup.inputs,
    ModuleInk.wind,
    (_) => const WindScreen(),
  ),
  NavEntry(
    'seismic',
    'Seismic',
    NavGroup.inputs,
    ModuleInk.seismic,
    (_) => const SeismicScreen(),
  ),
  NavEntry(
    'building',
    'The building',
    NavGroup.inputs,
    ModuleInk.building,
    (_) => const BuildingScreen(),
  ),
  NavEntry(
    'plan',
    'Plan',
    NavGroup.inputs,
    ModuleInk.plan,
    (_) => const PlanScreen(),
  ),
  NavEntry(
    'layout',
    'Layout',
    NavGroup.inputs,
    ModuleInk.layout,
    (_) => const LayoutScreen(),
  ),
  NavEntry(
    'levels',
    'Levels',
    NavGroup.inputs,
    ModuleInk.levels,
    (_) => const LevelsScreen(),
  ),
  NavEntry(
    'load-chain',
    'Load chain',
    NavGroup.inputs,
    ModuleInk.loadChain,
    (_) => const LoadChainScreen(),
  ),

  // -------------------------------------------------------------- tools ---
  NavEntry(
    'analysis',
    'Analysis',
    NavGroup.tools,
    ModuleInk.analysis,
    (_) => const AnalysisScreen(),
  ),
  NavEntry(
    'frame-loads',
    'Frame loads',
    NavGroup.tools,
    ModuleInk.frameLoads,
    (_) => const FrameLoadsScreen(),
  ),
  NavEntry(
    'straining-actions',
    'Straining actions',
    NavGroup.tools,
    ModuleInk.straining,
    (_) => const FrameActionsScreen(),
  ),
  NavEntry(
    'influence',
    'Influence lines',
    NavGroup.tools,
    ModuleInk.influence,
    (_) => const InfluenceScreen(),
  ),
  NavEntry(
    'charts',
    'Charts',
    NavGroup.tools,
    ModuleInk.charts,
    (_) => const ChartsScreen(),
  ),
  NavEntry(
    'geotech',
    'Geotech',
    NavGroup.tools,
    ModuleInk.geotech,
    (_) => const GeotechScreen(),
  ),
  NavEntry(
    'aggregate',
    'Aggregate',
    NavGroup.tools,
    ModuleInk.aggregate,
    (_) => const AggregateScreen(),
  ),
  NavEntry(
    'schedules',
    'Schedules',
    NavGroup.tools,
    ModuleInk.schedules,
    (_) => const ScheduleScreen(),
  ),
  NavEntry(
    'bar-schedules',
    'Bar schedules',
    NavGroup.tools,
    ModuleInk.barSchedules,
    (_) => const BarSchedulesScreen(),
  ),
  NavEntry(
    'reports',
    'Reports',
    NavGroup.tools,
    ModuleInk.reports,
    (_) => const ReportsScreen(),
  ),
  NavEntry(
    'tools',
    'Tools',
    NavGroup.tools,
    ModuleInk.tools,
    (_) => const ToolsScreen(),
  ),
  NavEntry(
    'projects',
    'Projects',
    NavGroup.tools,
    ModuleInk.projects,
    (_) => const ProjectsScreen(),
  ),
  NavEntry(
    'settings',
    'Settings',
    NavGroup.tools,
    ModuleInk.settings,
    (_) => const SettingsScreen(),
  ),
  NavEntry(
    'about',
    'About',
    NavGroup.tools,
    ModuleInk.about,
    (_) => const AboutScreen(),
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
