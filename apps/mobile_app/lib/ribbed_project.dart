// The ribbed panel the project holds, in one place.
//
// The screen and the schedule both design this panel, and a second copy of the
// assembly is a second panel: the screen would show one rib spacing and the
// schedule count another. So the inputs are read here, once, and both callers
// take the design from this function.
//
// The panel is the project's own only when its own inputs are all set: an
// unset input is not a default, it is a panel nobody has described, and the
// schedule says there is none rather than designing one on the starter numbers.
import 'app_state.dart';
import 'cover_inputs.dart';
import 'loads_engine.dart';
import 'ribbed_slab.dart';

/// A number the project holds for the ribbed module, or null when it holds none.
double? ribbedValue(String key) =>
    AppState.instance.project?.value<num>('ribbed', key)?.toDouble();

/// The names of this module's inputs that the project has not set.
List<String> ribbedUnsetInputs() => [
  if (ribbedValue('shortSpanM') == null) 'short span',
  if (ribbedValue('longSpanM') == null) 'long span',
  if (ribbedValue('liveKnm2') == null) 'live load',
  if (ribbedValue('ribSpacingMm') == null) 'rib spacing',
  if (ribbedValue('ribWidthMm') == null) 'rib width',
  if (ribbedValue('toppingMm') == null) 'topping thickness',
  if (ribbedValue('depthMm') == null) 'overall depth',
  if (ribbedValue('ccShortSpanM') == null)
    'centre-to-centre span, short direction',
  if (ribbedValue('ccLongSpanM') == null)
    'centre-to-centre span, long direction',
  if (ribbedValue('bearingMm') == null) 'bearing',
  if (ribbedValue('colAMm') == null) 'column width A',
  if (ribbedValue('colBMm') == null) 'column width B',
];

/// The panel, or null when this module's own inputs are not all set.
RibbedPanelDesign? ribbedPanelFromProject() {
  final materials = materialsFromAppState();
  final covers = coverReadinessFromAppState();
  if (ribbedUnsetInputs().isNotEmpty || !materials.complete) return null;
  final short = ribbedValue('shortSpanM')!;
  final long = ribbedValue('longSpanM')!;
  final flangeComplete =
      (AppState.instance.project?.value<String>('ribbed', 'flange') ??
          'incomplete') ==
      'complete';
  return ribbedPanelDesign(
    dimensions: RibbedDimensions(
      kind: RibbedKind.ribbed,
      ribSpacingMm: ribbedValue('ribSpacingMm')!,
      ribWidthMm: ribbedValue('ribWidthMm')!,
      toppingMm: ribbedValue('toppingMm')!,
      depthMm: ribbedValue('depthMm')!,
    ),
    shortSpanM: short,
    longSpanM: long,
    wuKnm2: computeLoads(referenceLoadsInputs()).ultimate,
    liveLoadKnm2: ribbedValue('liveKnm2')!,
    flangeComplete: flangeComplete,
    toppingMm: ribbedValue('toppingMm')!,
    coverMm: covers.covers.slabMm,
    barMm: 12,
    fcu: materials.fcu!,
    fy: materials.fy!,
    ccSpanShortM: ribbedValue('ccShortSpanM'),
    ccSpanLongM: ribbedValue('ccLongSpanM'),
    bearingMm: ribbedValue('bearingMm'),
    // The widths only check that the clear span and the centre-to-centre span
    // agree; they never replace the centre-to-centre span.
    columnWidthsShortMm: [ribbedValue('colAMm')!, ribbedValue('colBMm')!],
    columnWidthsLongMm: [ribbedValue('colAMm')!, ribbedValue('colBMm')!],
    oneWay: long / short >= 2,
  );
}
