// Which module has a design guide, and how the guide is opened.
//
// The guides are generated one element at a time (slabs-guide.json,
// walls-guide.json, ...), and until now each one was reached from a button
// inside its own screen: a reader who wanted to know what the sheet says had to
// open the sheet first. The registry is the door from the module itself, and it
// is one table so a guide that exists cannot be a guide nobody can open.
//
// A module with no entry has no guide, and its card carries no book. That is
// the honest state: an icon that opens nothing is the dead button this app must
// not have.
//
// Two kinds of guide live in this app, and the door opens the one the module
// has:
//
//   - a step guide (lib/guide_steps.dart): every step of the design, its clause
//     and its page. That is the document a reader checks a number against, and
//     it is the one drawn like the wall guide.
//   - a usage guide (lib/design/usage_guide.dart): the flow in one line, then
//     what to touch first. That is the answer to "أعمل إيه هنا؟", which a step
//     guide does not give.
//
// A module can only open one of them from its card, so the registry says which.
// The other one keeps the door it already has inside its own screen.
import 'package:material_ui/material_ui.dart';

import '../combined_footing_guide.dart';
import '../guide_steps.dart';
import '../l10n.dart';
import '../loads_guide.dart';
import '../portal_frame_guide.dart';
import '../wall_guide.dart';
import '../waffle_guide.dart';
import '../panelled_guide.dart';
import '../ribbed_guide.dart';
import 'usage_guide.dart';
import 'usage_guide_screen.dart';

/// One module's guide: what it is called and what it draws.
class ModuleGuide {
  /// A step guide: steps, clauses, pages.
  const ModuleGuide.steps({
    required this.title,
    required this.subtitle,
    required List<GuideStepData> Function() steps,
    List<GuideGapData> Function()? gaps,
    List<GuideMoveData> Function()? moves,
    this.intro = const [],
    this.also = const [],
  })  : _steps = steps,
        _gaps = gaps,
        _moves = moves,
        usage = null;

  /// A usage guide: the flow, then the steps to work through it.
  const ModuleGuide.usage({
    required this.title,
    required this.subtitle,
    required UsageGuide guide,
    this.also = const [],
  })  : usage = guide,
        intro = const [],
        _steps = null,
        _gaps = null,
        _moves = null;

  final String title, subtitle;
  final UsageGuide? usage;

  /// Lines the guide says before its first step. Arabic by nature, so they are
  /// held as they are rather than translated.
  final List<String> intro;

  /// Guides that belong to the same module and would otherwise be unreachable.
  /// A module with one of these shows a choice before the guide; a module with
  /// none opens its guide straight away, which is every module but one.
  final List<ModuleGuide> also;

  /// This guide and the ones that share its module, in the order they are
  /// offered.
  List<ModuleGuide> get all => [this, ...also];

  final List<GuideStepData> Function()? _steps;
  final List<GuideGapData> Function()? _gaps;
  final List<GuideMoveData> Function()? _moves;

  bool get isSteps => _steps != null;

  /// Built per call, not held: the steps are the guide's own constants, but a
  /// list built once would keep the language it happened to be built in.
  List<GuideStepData> steps() => _steps?.call() ?? const [];
  List<GuideGapData> gaps() => _gaps?.call() ?? const [];
  List<GuideMoveData> moves() => _moves?.call() ?? const [];

  /// How many lines the guide holds, whichever kind it is. The card says the
  /// number so a reader knows the door is worth opening.
  int get count => isSteps ? steps().length : usage!.steps.length;

  /// The screen this guide opens, in the style its kind is drawn in.
  Widget screen() => isSteps
      ? GuideStepsScreen(
          title: tr(title),
          subtitle: tr(subtitle),
          steps: steps(),
          intro: intro,
          gaps: gaps(),
          moves: moves(),
        )
      : UsageGuideScreen(guide: usage!);
}

/// The guides the app can open from a module card, by module id.
final Map<String, ModuleGuide> kModuleGuides = {
  'slabs': const ModuleGuide.steps(
    title: 'Slabs',
    subtitle: 'SLAB / EVERY STEP, ITS CLAUSE AND ITS PAGE',
    steps: slabGuideStepData,
  ),
  'beams': const ModuleGuide.steps(
    title: 'Beam guide',
    subtitle: 'ECP 203/2025 · every step, its clause and its page',
    steps: beamGuideStepData,
  ),
  'columns': const ModuleGuide.steps(
    title: 'Column guide',
    subtitle: 'ECP 203/2025 · every step, its clause and its page',
    steps: columnGuideStepData,
  ),
  'footings': const ModuleGuide.steps(
    title: 'Footing guide',
    subtitle: 'ECP 203/2025 · every step, its clause and its page',
    steps: footingGuideStepData,
    gaps: footingGuideGapData,
    moves: footingGuideMoveData,
  ),
  'pile-cap': const ModuleGuide.steps(
    title: 'Pile cap guide',
    subtitle: 'ECP 203/2025 · every step, its clause and its page',
    steps: capGuideStepData,
    gaps: footingGuideGapData,
    moves: footingGuideMoveData,
  ),
  'stairs': const ModuleGuide.steps(
    title: 'Stair guide',
    subtitle: 'ECP 203/2025 · every step, its clause and its page',
    steps: stairGuideStepData,
  ),
  'walls': const ModuleGuide.steps(
    title: 'Wall guide',
    subtitle: 'ECP 203/2025 · every step, its clause and its page',
    steps: wallGuideStepData,
    intro: wallGuideIntro,
  ),
  // The hollow block module designs a ribbed slab and reads the waffle's
  // clauses too (6-2-3 p.6-15), and the app has no waffle screen: the waffle
  // guide is the only place those rules are together, so it hangs off the same
  // card rather than waiting for a module it may never get.
  'ribbed': const ModuleGuide.steps(
    title: 'Hollow block guide',
    subtitle: 'RIBBED SLAB / 6-2-2, EVERY STEP AND ITS PAGE',
    steps: ribbedGuideStepData,
    intro: ribbedGuideIntro,
    also: [
      ModuleGuide.steps(
        title: 'Waffle guide',
        subtitle: 'WAFFLE SLAB / 6-2-3, EVERY STEP AND ITS PAGE',
        steps: waffleGuideStepData,
        intro: waffleGuideIntro,
      ),
    ],
  ),
  'panelled': const ModuleGuide.steps(
    title: 'Panelled guide',
    subtitle: 'PANELLED BEAMS / 6-2-4, EVERY STEP AND ITS PAGE',
    steps: panelledGuideStepData,
    intro: panelledGuideIntro,
  ),
  'loads': ModuleGuide.usage(
    title: 'Loads',
    subtitle: 'LOAD SCREEN / HOW TO USE IT',
    guide: loadsGuide,
  ),
  'rigid-frame': ModuleGuide.usage(
    title: 'Rigid frame',
    subtitle: 'PORTAL FRAME / HOW TO USE IT',
    guide: portalFrameGuide,
  ),
  'combined-footing': ModuleGuide.usage(
    title: 'Combined footing',
    subtitle: 'COMBINED FOOTING / HOW TO USE IT',
    guide: combinedFootingGuide,
  ),
};

/// The guide for a module, or null when that module has none.
ModuleGuide? guideForModule(String id) => kModuleGuides[id];
