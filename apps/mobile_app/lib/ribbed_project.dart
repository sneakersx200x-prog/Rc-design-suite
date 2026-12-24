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
import 'ribbed_slab.dart';

/// A number the project holds for the ribbed module, or null when it holds none.
double? ribbedValue(String key) =>
    AppState.instance.project?.value<num>('ribbed', key)?.toDouble();

/// The support state the engineer entered, or null when the field is empty.
///
/// Null is not a default: a panel whose support is not entered has no support
/// moment, and both the screen and the schedule ask for the field.
RibbedSupportState? ribbedSupport() {
  final raw = AppState.instance.project?.value<String>('ribbed', 'support');
  if (raw == null || raw.isEmpty) return null;
  for (final st in RibbedSupportState.values) {
    if (st.name == raw) return st;
  }
  return null;
}

/// The spacings the project's own grid carries in one direction, in metres.
///
/// Read from what the project stores, not from [AppState.model]: that getter
/// falls back to a default grid, and a default grid is not the engineer's
/// building. Empty when the project has no grid of its own in this direction.
List<double> ribbedStoredSpans(String key) {
  final p = AppState.instance.project;
  if (p == null) return const [];
  final values = p.numbers('model', key, const []).where((e) => e > 0);
  final distinct = <double>[];
  for (final v in values) {
    if (!distinct.any((d) => (d - v).abs() < 1e-6)) distinct.add(v);
  }
  return distinct;
}

/// The centre-to-centre span the grid gives one direction, or null.
///
/// Only when the direction carries a single spacing: a grid with several
/// spacings does not say which bay this panel is, and picking one would be a
/// guess dressed as a project value.
double? ribbedGridCc(String key) {
  final spans = ribbedStoredSpans(key);
  return spans.length == 1 ? spans.first : null;
}

/// Where the centre-to-centre span of a direction came from.
String ribbedCcSource(String gridKey, String typedKey) {
  if (ribbedGridCc(gridKey) != null) return 'the project grid';
  if (ribbedValue(typedKey) != null) return 'entered on this screen';
  return 'not set';
}

/// The names of this module's inputs that the project has not set, and the
/// loads it cannot design without: the ribbed panel used to be designed on the
/// workbook's reference loads, so it was a panel for the sheet's building
/// rather than this one.
List<String> ribbedUnsetInputs() => [
  if (AppState.instance.loadsResult == null) 'the design load',
  if (ribbedValue('shortSpanM') == null) 'short span',
  if (ribbedValue('longSpanM') == null) 'long span',
  if (ribbedValue('liveKnm2') == null) 'live load',
  if (ribbedValue('ribSpacingMm') == null) 'rib spacing',
  if (ribbedValue('ribWidthMm') == null) 'rib width',
  if (ribbedValue('toppingMm') == null) 'topping thickness',
  if (ribbedValue('depthMm') == null) 'overall depth',
  if (ribbedGridCc('xSpans') == null && ribbedValue('ccShortSpanM') == null)
    'centre-to-centre span, short direction',
  if (ribbedGridCc('ySpans') == null && ribbedValue('ccLongSpanM') == null)
    'centre-to-centre span, long direction',
  if (ribbedValue('bearingMm') == null) 'bearing',
  if (ribbedValue('colAMm') == null) 'column width A',
  if (ribbedValue('colBMm') == null) 'column width B',
  if (ribbedSupport() == null) 'support state',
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
    wuKnm2: AppState.instance.loadsResult!.ultimate,
    liveLoadKnm2: ribbedValue('liveKnm2')!,
    flangeComplete: flangeComplete,
    toppingMm: ribbedValue('toppingMm')!,
    coverMm: covers.covers.slabMm,
    barMm: 12,
    fcu: materials.fcu!,
    fy: materials.fy!,
    // The grid's own spacing wins over a number typed here: it is the
    // project's, and the panel is one of its bays. A typed value is used only
    // when the grid does not give one.
    ccSpanShortM: ribbedGridCc('xSpans') ?? ribbedValue('ccShortSpanM'),
    ccSpanLongM: ribbedGridCc('ySpans') ?? ribbedValue('ccLongSpanM'),
    bearingMm: ribbedValue('bearingMm'),
    // The widths only check that the clear span and the centre-to-centre
    // span agree; they never replace the centre-to-centre span.
    columnWidthsShortMm: [ribbedValue('colAMm')!, ribbedValue('colBMm')!],
    columnWidthsLongMm: [ribbedValue('colAMm')!, ribbedValue('colBMm')!],
    oneWay: long / short >= 2,
    support: ribbedSupport(),
  );
}
