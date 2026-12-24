// Reinforcement as real bars: a mark, a diameter, a shape, a cut length, a
// count and a weight, chosen from the area the design requires. The area comes
// from the element's own engine; nothing here re-derives it.
//
// One row type and one table serve every element in the app, so the slab, the
// beam, the column, the footing and the pile cap read as one document: the same
// six columns in the same order, the same units, the same shape letters.
//
// Deliberately absent, and named on screen rather than guessed: anchorage and
// lap lengths are not added to every length, because his Ld table is not
// transcribed for every element. A bar length that quietly carried a guessed Ld
// would be worse than a bar length that says it stops at the support.

import 'aggregate_engine.dart';
import 'torsion_engine.dart';

class BarChoice {
  const BarChoice({
    required this.mark,
    required this.count,
    required this.diameterMm,
    required this.areaMm2,
    required this.requiredMm2,
    required this.lengthM,
    required this.weightKg,
    required this.position,
    this.cannotCount,
  });

  final String mark;
  final int count;
  final double diameterMm;
  final double areaMm2;
  final double requiredMm2;
  final double lengthM;
  final double weightKg;
  final String position;

  /// Why this call has no count, when it has none. A zero-count row with a
  /// reason is a refusal; a zero-count row without one is a number nobody
  /// printed, and the schedule cannot tell the two apart.
  final String? cannotCount;

  String get label => '$count T${diameterMm.toStringAsFixed(0)}';
}

/// A beam's whole schedule, in one place, so the screen, the PDF and the test
/// read the same list: the bottom bars, the top bars, and — when the beam
/// carries torsion — the closed stirrup and the longitudinal torsion bars.
///
/// A test holds this list to a rule that cannot be waved away: if a torsion
/// design exists, its two marks must be in the schedule. A beam with torsion and
/// a schedule without it fails there.
List<BarChoice> beamBarSchedule({
  required String name,
  required double spanM,
  required double asBottomMm2,
  required double asTopMm2,
  required double asMinMm2,
  required List<double> bottomDiameters,
  required List<double> topDiameters,
  required double widthMm,
  required double coverMm,
  required double nominalMaxAggMm,
  double stirrupMm = hisBeamStirrupMm,
  TorsionDesign? torsion,
  int maxBars = 12,
  int maxRows = 2,
}) {
  final rows = <BarChoice>[
    chooseBars(
      requiredMm2: asBottomMm2,
      lengthM: spanM,
      position: 'bottom',
      mark: '$name-B1',
      allowedMm: bottomDiameters,
      maxBars: maxBars,
      widthMm: widthMm,
      coverMm: coverMm,
      nominalMaxAggMm: nominalMaxAggMm,
      stirrupMm: stirrupMm,
      maxRows: maxRows,
    ),
    chooseBars(
      requiredMm2: asTopMm2 > asMinMm2 ? asTopMm2 : asMinMm2,
      lengthM: spanM,
      position: 'top over the support',
      mark: '$name-T1',
      allowedMm: topDiameters,
      maxBars: maxBars,
      widthMm: widthMm,
      coverMm: coverMm,
      nominalMaxAggMm: nominalMaxAggMm,
      stirrupMm: stirrupMm,
      maxRows: maxRows,
    ),
  ];
  final steel = torsion?.steel;
  if (steel != null) {
    rows.addAll(torsionBarChoices(steel: steel, markPrefix: name));
  }
  return rows;
}

/// The torsion items as schedule rows: the closed stirrup and the longitudinal
/// torsion bars, each its own mark. They are separate rows because they are
/// separate steel: the closed stirrup is not the shear stirrup, and the
/// longitudinal torsion bars are added to the bending steel, not merged into it.
List<BarChoice> torsionBarChoices({
  required TorsionSteel steel,
  required String markPrefix,
}) => [
  BarChoice(
    mark: '$markPrefix-S2',
    count: steel.stirrupCount.round(),
    diameterMm: steel.stirrupBarMm,
    areaMm2: steel.providedAstrMm2PerMm * steel.spacingMm,
    requiredMm2: steel.asvTotalMm2PerMm * steel.spacingMm,
    lengthM: steel.stirrupLengthM,
    weightKg: steel.stirrupKg,
    position: 'torsion, closed stirrup with 135 deg hooks',
  ),
  BarChoice(
    mark: '$markPrefix-T2',
    count: steel.longBarCount.round(),
    diameterMm: steel.longBarMm,
    areaMm2: steel.providedAslMm2,
    requiredMm2: steel.aslMm2,
    lengthM: steel.longBarLengthM,
    weightKg: steel.longBarKg,
    position: 'torsion, longitudinal around the perimeter',
  ),
];

/// The diameters a family may design with, from his own Inputs sheet. His sheet
/// fixes one diameter per position and lets the count move; a diameter he never
/// listed is not ours to introduce, so a family's list is what it designs with.
/// Slab main 10 (Inputs C37), slab secondary 8 (C38), rib bottom 12 (C39),
/// beam bottom 16 (C40), beam top continuous 12 (C41), beam extra top 16 (C42),
/// beam stirrup 8 (C43), column bar 16 (C44), column tie 8 (C45), footing 16
/// (C46).
const hisBeamBottomMm = <double>[16];
const hisBeamTopMm = <double>[12];
const hisBeamExtraTopMm = <double>[16];
const hisBeamStirrupMm = 8.0;
const hisColumnBarMm = 16.0;
const hisColumnTieMm = 8.0;
const hisSlabMainMm = 10.0;
const hisSlabSecondaryMm = 8.0;
const hisFootingBarMm = 16.0;

/// Every diameter his Inputs list carries, for a caller that has no family.
const barDiameters = <double>[10, 12, 16, 19, 22, 25, 28, 32];

/// The unit weight of a bar, kg/m, from its diameter: d^2/162.2 as his
/// workbook's own weight formula uses.
double barKgPerM(double d) => d * d / 162.2;

/// The fewest bars of one diameter that carry [requiredMm2], preferring the
/// smallest diameter that needs no more than [maxBars] bars, and never fewer
/// than two in a bottom or top layer.
BarChoice chooseBars({
  required double requiredMm2,
  required double lengthM,
  required String position,
  required String mark,
  required double widthMm,
  required double coverMm,
  required double nominalMaxAggMm,
  double stirrupMm = hisBeamStirrupMm,
  int minBars = 2,
  int maxBars = 8,
  int maxRows = 2,
  List<double> allowedMm = barDiameters,
}) {
  // The count has to stand in the web. This function used to pick the smallest
  // area that fitted maxBars, with no row geometry at all, so it could hand the
  // layout a call the layout then had to escalate - an escalation caused by the
  // caller never looking, which is the kind of warning that stops meaning
  // anything. The row now goes through the same cl 7-3-3-1 spacing the layout
  // uses, and a call that cannot be placed is refused with its reason.
  String? refuse(String why) => why;
  final clear = beamClearWidthMm(
    widthMm: widthMm,
    coverMm: coverMm,
    stirrupMm: stirrupMm,
  );
  final String? blocked;
  if (nominalMaxAggMm <= 0) {
    blocked = refuse(
      'the nominal maximum aggregate size is not entered, so the clear spacing '
      'between bars (cl 7-3-3-1) is not known and the bars in a row cannot be '
      'counted',
    );
  } else if (clear <= 0) {
    blocked = refuse(
      'a ${widthMm.toStringAsFixed(0)} mm web leaves no clear width inside '
      '${coverMm.toStringAsFixed(0)} mm of cover and a '
      '${stirrupMm.toStringAsFixed(0)} mm link, so no bar fits',
    );
  } else {
    blocked = null;
  }
  if (blocked != null) {
    return BarChoice(
      mark: mark,
      count: 0,
      diameterMm: 0,
      areaMm2: 0,
      requiredMm2: requiredMm2,
      lengthM: 0,
      weightKg: 0,
      position: position,
      cannotCount: blocked,
    );
  }
  var bestCount = 0;
  var bestD = 0.0;
  var bestArea = 0.0;
  final reasons = <String>[];
  for (final d in allowedMm) {
    final one = 3.141592653589793 * d * d / 4;
    var n = (requiredMm2 / one).ceil();
    if (n < minBars) n = minBars;
    if (n > maxBars) {
      reasons.add(
        '${n}T${d.toStringAsFixed(0)} is more than the $maxBars a mark carries',
      );
      continue;
    }
    final perRow = barsPerRow(
      clearMm: clear,
      diameterMm: d,
      nominalMaxAggMm: nominalMaxAggMm,
    );
    if (perRow <= 0) {
      reasons.add(
        'T${d.toStringAsFixed(0)} does not stand in the '
        '${clear.toStringAsFixed(0)} mm clear width at the clause\'s spacing',
      );
      continue;
    }
    final rows = (n / perRow).ceil();
    if (rows > maxRows) {
      reasons.add(
        '${n}T${d.toStringAsFixed(0)} needs $rows rows at $perRow a row, and a '
        'beam carries $maxRows',
      );
      continue;
    }
    final area = n * one;
    if (bestD == 0 || area < bestArea) {
      bestD = d;
      bestCount = n;
      bestArea = area;
    }
  }
  if (bestD == 0) {
    // Nothing fits: say so with a zero-length, zero-count entry and the reason,
    // rather than an invented layout.
    return BarChoice(
      mark: mark,
      count: 0,
      diameterMm: 0,
      areaMm2: 0,
      requiredMm2: requiredMm2,
      lengthM: 0,
      weightKg: 0,
      position: position,
      cannotCount:
          'no diameter carries ${requiredMm2.toStringAsFixed(0)} mm2 inside '
          '$maxRows rows of ${clear.toStringAsFixed(0)} mm clear at the '
          'clause\'s spacing: ${reasons.join("; ")}',
    );
  }
  return BarChoice(
    mark: mark,
    count: bestCount,
    diameterMm: bestD,
    areaMm2: bestArea,
    requiredMm2: requiredMm2,
    lengthM: lengthM,
    weightKg: bestCount * lengthM * barKgPerM(bestD),
    position: position,
  );
}

// ---------------------------------------------------------------------------
// The schedule itself.
// ---------------------------------------------------------------------------

/// The shape a bar is bent to, as one letter in the table. The slab's schedule
/// has always printed U, L and ST; a closed link joins them so a column's
/// stirrup is in the same column of the same table as a slab's bottom bar.
enum ScheduleShape {
  /// A straight bar, no hook.
  straight,

  /// Hooked at one end.
  hookedOne,

  /// Hooked at both ends.
  hookedBoth,

  /// A closed link around a section: a stirrup or a tie.
  closedLink,

  /// A bar bent at both ends: a stair's main bar, cranked at each kink rather
  /// than hooked, so its shape is neither straight nor a hook.
  cranked,
}

extension ScheduleShapeLetter on ScheduleShape {
  String get letter => switch (this) {
    ScheduleShape.straight => 'ST',
    ScheduleShape.hookedOne => 'L',
    ScheduleShape.hookedBoth => 'U',
    ScheduleShape.closedLink => 'CL',
    ScheduleShape.cranked => 'CR',
  };
}

/// Why a row or an element carries no number: the three kinds of gap the set
/// can honestly have. Naming the kind is what stops a gap in the app reading as
/// a property of the building.
enum GapKind {
  /// The app has no design for this element yet, though his sheet designs it.
  notBuiltYet,

  /// Neither product designs this element: his workbook has no design sheet for
  /// it either, so there is no gap to close.
  notInEither,

  /// The app designs the element, but the engine chooses no bar for this steel.
  noBarCall,

  /// The app designs the element from a sample or a default input, not from the
  /// building itself.
  sampleInput,

  /// The project carries no concrete grade or no steel grade, so the element
  /// cannot be designed from it at all. Nothing is printed for that element:
  /// this page is where steel is cut from, and a row built on a grade the
  /// project does not hold is a row for another building.
  noMaterials,

  /// The project carries no design load - one of the loads is not entered - so
  /// the element cannot be designed at all. The row names the load that is
  /// missing instead of designing the building on the app's own number.
  noLoads,
}

extension GapKindLabel on GapKind {
  String get label => switch (this) {
    GapKind.notBuiltYet => 'NOT BUILT YET',
    GapKind.notInEither => 'NOT IN EITHER',
    GapKind.noBarCall => 'NO BAR CALL',
    GapKind.sampleInput => 'SAMPLE INPUT',
    GapKind.noMaterials => 'NO MATERIALS',
    GapKind.noLoads => 'NO LOADS',
  };

  /// What the label means, in one clause. The page's legend is built from these
  /// so it cannot describe a label the rows no longer print.
  String get description => switch (this) {
    GapKind.notBuiltYet =>
      'the app has no design for that element yet, and the row names the workbook '
          'tab where his does design it',
    GapKind.notInEither =>
      'neither product designs it, so there is no gap to close',
    GapKind.noBarCall =>
      'the element is designed, but its engine chooses no bar for that steel',
    GapKind.sampleInput =>
      'the element is designed from a sample or a default input, not from this '
          'building',
    GapKind.noMaterials =>
      'the project carries no concrete grade or no steel grade, so no steel is '
          'printed for that element',
    GapKind.noLoads =>
      'the project carries no design load, so no steel is printed for that '
          'element until the loads are entered',
  };
}

/// One line of the schedule. Every bar the app can count is one of these; a bar
/// it cannot count is also one of these, with [cannotCount] saying why in
/// words, so the row is never silently absent and never carries a number the
/// design did not produce.
class BarScheduleRow {
  const BarScheduleRow({
    required this.mark,
    required this.role,
    required this.diameterMm,
    required this.shape,
    required this.cutMm,
    required this.count,
    this.spacingMm = 0,
    this.rule = '',
    this.cannotCount = '',
    this.gap,
  });

  /// A row that states, in words, why it has no number.
  const BarScheduleRow.uncounted({
    required this.mark,
    required this.role,
    required this.cannotCount,
    this.rule = '',
    this.gap,
  }) : diameterMm = 0,
       shape = ScheduleShape.straight,
       cutMm = 0,
       count = 0,
       spacingMm = 0;

  /// The mark, unique inside its element: S1-B1, X1-B1, C1-G1-M, F1-B.
  final String mark;

  /// Where the bar sits, in words: 'bottom, short', 'main, per column'.
  final String role;

  final double diameterMm;

  /// The spacing when the bar is a layer at centres; 0 when the count is the
  /// bar call itself (a column's main bars, a stirrup).
  final double spacingMm;

  final ScheduleShape shape;

  /// The cut length of one bar, mm.
  final double cutMm;

  /// How many bars this row is. For a layer it is the count across the element;
  /// for a link it is every link in the element.
  final int count;

  /// Where the length and the count come from, in words, with the cell or the
  /// engine that produced them.
  final String rule;

  /// Empty when the row carries a number; otherwise the sentence that says why
  /// it does not.
  final String cannotCount;

  /// Which kind of gap the row is, when it is one. Null on a counted row.
  final GapKind? gap;

  bool get counted => cannotCount.isEmpty && count > 0 && diameterMm > 0;

  /// Ø16, or Ø10@150 for a layer.
  String get barLabel => spacingMm > 0
      ? 'Ø${diameterMm.toStringAsFixed(0)}@${spacingMm.toStringAsFixed(0)}'
      : 'Ø${diameterMm.toStringAsFixed(0)}';

  /// The weight of the row, kg, from his own d^2/162.2 on the bar's diameter.
  double get weightKg =>
      counted ? count * (cutMm / 1000) * barKgPerM(diameterMm) : 0;
}

/// One element's schedule: its rows, what they are counted per, and the notes
/// that belong under its table.
class ElementSchedule {
  const ElementSchedule({
    required this.code,
    required this.kind,
    required this.basis,
    required this.rows,
    this.notes = const [],
    this.gap,
    this.elements = 1,
  });

  /// S1, X1, C1-G1, F1, PC1, CF1: the element's own name in the app.
  final String code;

  /// Slab, Beam, Column, Footing, Pile cap, Combined footing.
  final String kind;

  /// What one row set is: 'per panel', 'per column of the group', 'per footing'.
  final String basis;

  final List<BarScheduleRow> rows;
  final List<String> notes;

  /// Set when the element itself is designed from a sample or default input, so
  /// its counted rows cannot pass for the building's own.
  final GapKind? gap;

  /// How many elements of the building this one schedule stands for. One, until
  /// identical elements are merged into a single schedule: then it is the size
  /// of that group and the row counts are already multiplied by it. It is a
  /// field rather than a number inside the basis sentence, so a reader - and a
  /// test - can add the schedules up and land on the building's element count.
  final int elements;

  /// The element's steel, kg: the sum of the weights the rows print, to the
  /// tenth they print them to. Computed from the printed values, not from the
  /// unrounded ones, so a reader adding the column by eye lands on the same
  /// number the page prints and never has to be told about a rounding
  /// difference.
  double get totalKg => rows.fold(
    0.0,
    (a, r) =>
        a + (r.counted ? double.parse(r.weightKg.toStringAsFixed(1)) : 0.0),
  );
  int get countedRows => rows.where((r) => r.counted).length;
  bool get allCounted => rows.every((r) => r.counted);
}

// ---------------------------------------------------------------------------
// One call, worked out once, with its rows
// ---------------------------------------------------------------------------

/// How a beam's steel is laid out: how many bars, of which diameter, in how
/// many rows, and - when the sheet's own diameter could not be laid out - why a
/// larger one was used.
///
/// A count without its rows is a count that may not be buildable. Ten 12 mm
/// bars in a 250 mm web is 184 mm of clear width and one row holds five, so the
/// call is two rows or another diameter, and the sheet has to say which.
class BeamBarLayout {
  const BeamBarLayout({
    required this.count,
    required this.diameterMm,
    required this.perRow,
    required this.rows,
    required this.stirrupMm,
    this.escalated,
    this.cannotCount,
  });

  /// Nothing could be laid out. The reason is in [cannotCount].
  const BeamBarLayout.uncounted(String this.cannotCount)
    : count = 0,
      diameterMm = 0,
      perRow = 0,
      rows = 0,
      stirrupMm = 0,
      escalated = null;

  final int count;
  final double diameterMm;

  /// Bars that fit in one row at this diameter, in this width.
  final int perRow;
  final int rows;

  /// The link diameter the row width was measured with: the links stand inside
  /// the cover, so a thicker link leaves less room for the bars.
  final double stirrupMm;

  /// Set when the sheet's diameter could not be laid out and a larger one was
  /// used. Null when the sheet's own diameter is the one printed.
  final String? escalated;

  final String? cannotCount;

  bool get counted => count > 0;

  String get label =>
      counted ? '$countØ${diameterMm.toStringAsFixed(0)}' : 'NOT BUILT YET';

  /// The line the sheet prints when a larger diameter was used.
  String get escalationNote => escalated ?? '';
}

/// The clear width between the links: the web less the two covers and the two
/// link legs.
double beamClearWidthMm({
  required double widthMm,
  required double coverMm,
  required double stirrupMm,
}) => widthMm - 2 * coverMm - 2 * stirrupMm;

/// How many bars of [diameterMm] stand in one row across [clearMm], with the
/// clause's clear spacing between neighbours: (n-1)*s + n*d <= clear.
///
/// The spacing is cl 7-3-3-1's, max(bar diameter, 1.5 x the nominal maximum
/// aggregate), from aggregate_engine.spacingRequirement. It used to be a flat
/// 25 mm, and the clause has no flat 25 mm: at a 16 mm bar and a 20 mm aggregate
/// the clause wants 30, so a row the app called four bars wide held three it
/// could place. A zero aggregate is not entered and returns 0 bars: the answer
/// is not a count, and the caller says so.
int barsPerRow({
  required double clearMm,
  required double diameterMm,
  required double nominalMaxAggMm,
}) {
  if (diameterMm <= 0 || nominalMaxAggMm <= 0) return 0;
  final clearSpacingMm = spacingRequirement(
    barDiaMm: diameterMm,
    nominalMaxAggMm: nominalMaxAggMm,
  ).requiredMm;
  var n = 0;
  while (true) {
    final need = n * clearSpacingMm + (n + 1) * diameterMm;
    if (need > clearMm) break;
    n++;
  }
  return n;
}

/// The call for one layer of a beam, worked out from the sheet's diameters
/// first and its own rows.
///
/// The order is the order the geometry forces: the link diameter is settled
/// first, because it eats into the clear width; then the width; then how many
/// bars stand in a row; then how many rows the count needs. A diameter the
/// sheet lists is used while it can be laid out inside [maxRows]; only then is
/// the next diameter up tried, and [BeamBarLayout.escalated] carries the reason.
BeamBarLayout beamBarLayout({
  required double requiredMm2,
  required double widthMm,
  required double coverMm,
  required List<double> sheetMm,
  double stirrupMm = hisBeamStirrupMm,
  double nominalMaxAggMm = 0,
  int maxRows = 2,
  int minBars = 2,
}) {
  // cl 7-3-3-1 needs the aggregate size, and there is no default for it here:
  // 1.5 x the aggregate sets the clear spacing between bars, so without it the
  // row width is a guess and the count is a guess with it. The row is refused
  // and says which value is missing, the way a beam refuses without its steel.
  if (nominalMaxAggMm <= 0) {
    return const BeamBarLayout.uncounted(
      'the nominal maximum aggregate size is not entered, so cl 7-3-3-1\'s '
      'clear spacing between bars - max(bar diameter, 1.5 x the aggregate) - is '
      'not known, and the bars in a row cannot be counted',
    );
  }
  if (requiredMm2 <= 0) {
    return const BeamBarLayout.uncounted(
      'no steel is required here, so there is no layout to schedule',
    );
  }
  final clear = beamClearWidthMm(
    widthMm: widthMm,
    coverMm: coverMm,
    stirrupMm: stirrupMm,
  );
  if (clear <= 0) {
    return BeamBarLayout.uncounted(
      'a ${widthMm.toStringAsFixed(0)} mm web leaves no clear width inside '
      '${coverMm.toStringAsFixed(0)} mm of cover and a '
      '${stirrupMm.toStringAsFixed(0)} mm link, so no bar fits',
    );
  }
  // The sheet's own diameters first, then the ones above the largest of them.
  final order = <double>[
    ...sheetMm,
    ...barDiameters.where((d) => d > (sheetMm.isEmpty ? 0 : sheetMm.last)),
  ];
  final reasons = <String>[];
  for (final d in order) {
    final one = 3.141592653589793 * d * d / 4;
    var n = (requiredMm2 / one).ceil();
    if (n < minBars) n = minBars;
    final perRow = barsPerRow(
      clearMm: clear,
      diameterMm: d,
      nominalMaxAggMm: nominalMaxAggMm,
    );
    if (perRow <= 0) {
      reasons.add(
        'Ø${d.toStringAsFixed(0)} does not stand in a row: ${clear.toStringAsFixed(0)} mm '
        'of clear width does not hold one bar with the clause\'s '
        '${spacingRequirement(barDiaMm: d, nominalMaxAggMm: nominalMaxAggMm).requiredMm.toStringAsFixed(0)} '
        'mm clear beside the next (cl 7-3-3-1)',
      );
      continue;
    }
    final rows = (n / perRow).ceil();
    if (rows > maxRows) {
      reasons.add(
        '$nØ${d.toStringAsFixed(0)} needs $rows rows at $perRow a row, and a beam '
        'carries $maxRows',
      );
      continue;
    }
    return BeamBarLayout(
      count: n,
      diameterMm: d,
      perRow: perRow,
      rows: rows,
      stirrupMm: stirrupMm,
      escalated: d == sheetMm.firstOrNull && reasons.isEmpty
          ? null
          : (sheetMm.contains(d)
                ? null
                : 'the sheet lists Ø${sheetMm.map((e) => e.toStringAsFixed(0)).join('/')} '
                      'for this layer, and it could not be laid out: '
                      '${reasons.join('; ')}. The call prints Ø'
                      '${d.toStringAsFixed(0)} instead'),
    );
  }
  return BeamBarLayout.uncounted(
    'nothing in ${order.map((e) => e.toStringAsFixed(0)).join('/')} can be laid out '
    'in $maxRows rows of $clear mm clear: ${reasons.join('; ')}',
  );
}
