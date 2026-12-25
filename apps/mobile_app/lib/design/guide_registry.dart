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
import '../guide_steps.dart';

/// One module's guide: what it is called and the steps it draws.
class ModuleGuide {
  const ModuleGuide({
    required this.title,
    required this.subtitle,
    required this.steps,
  });

  final String title, subtitle;

  /// Built per call, not held: the steps are the guide's own constants, but a
  /// list built once would keep the language it happened to be built in.
  final List<GuideStepData> Function() steps;
}

/// The guides the app can open from a module card, by module id.
final Map<String, ModuleGuide> kModuleGuides = {
  'slabs': ModuleGuide(
    title: 'Slabs',
    subtitle: 'SLAB / EVERY STEP, ITS CLAUSE AND ITS PAGE',
    steps: slabGuideStepData,
  ),
};

/// The guide for a module, or null when that module has none.
ModuleGuide? guideForModule(String id) => kModuleGuides[id];
