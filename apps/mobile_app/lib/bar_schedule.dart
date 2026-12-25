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

import 'aggregate_engine.dart' show spacingRequirement;

// ---- anchorage and laps, cl. 4-2-5 ----------------------------------------
// Transcribed from ECP 203-2025:
//   Ld itself comes from lib/influence/development_length.dart, which carries
//   the transcribed Table 4-9 row and eqs [4-66]/[4-67] behind it.
//   cl. 4-2-5-3-a p.4-54: a stopped bar extends Ld + 0.30 d
//   cl. 4-2-5-4-1 p.4-57, p.4-58: tension lap = Ld, and 1.3 Ld when the section
//     holds under twice what is required or more than half is spliced;
//     compression lap = Ld in compression, and above fy 420 the larger of that
//     and max(24 phi, 0.13 fy phi). p.4-58 item e forbids a lap in a member in
//     axial tension; p.4-58 item h forbids a lap above 32 mm.

/// Ld + 0.30 d, the extension a stopped bar carries, cl. 4-2-5-3-a p.4-54.
double stoppedBarExtensionM({required double ldM, required double dMm}) =>
    ldM + 0.30 * dMm / 1000;

/// Lap length, cl. 4-2-5-4-1 p.4-57 and p.4-58. Null when a lap is not allowed.
double? lapLengthM({
  required bool tension,
  required bool memberInAxialTension,
  required double ldTensionM,
  required double ldCompressionM,
  required double phiMm,
  required double fy,
  double asRequired = 0,
  double asProvided = 0,
  bool moreThanHalfSpliced = false,
}) {
  if (memberInAxialTension) return null;
  final underTwice =
      asRequired > 0 && asProvided > 0 && asProvided < 2 * asRequired;
  final stagger = underTwice || moreThanHalfSpliced;
  if (tension) return ldTensionM * (stagger ? 1.3 : 1.0);
  var lap = ldCompressionM;
  if (fy > 420) {
    final t = ldTensionM * (stagger ? 1.3 : 1.0);
    final alt =
        (24 * phiMm > 0.13 * fy * phiMm ? 24 * phiMm : 0.13 * fy * phiMm) /
        1000;
    lap = t > alt ? t : alt;
    if (lap < ldCompressionM) lap = ldCompressionM;
  }
  return lap;
}

/// The same bar with its anchorage added once its diameter is known.
BarChoice withAnchorage(
  BarChoice b, {
  required double ldM,
  required double dMm,
  double lapTotalM = 0,
}) {
  final extra = 2 * stoppedBarExtensionM(ldM: ldM, dMm: dMm) + lapTotalM;
  return BarChoice(
    mark: b.mark,
    count: b.count,
    diameterMm: b.diameterMm,
    areaMm2: b.areaMm2,
    requiredMm2: b.requiredMm2,
    lengthM: b.lengthM + extra,
    weightKg: b.count * (b.lengthM + extra) * barKgPerM(b.diameterMm),
    position: b.position,
    lengthBasis:
        'anchorage Ld ${(ldM * 1000).round()} mm + 0.30 d each end'
        '${lapTotalM > 0 ? ', lap ${(lapTotalM * 1000).round()} mm' : ', no lap'}',
  );
}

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
    this.lengthBasis = '',
  });

  final String mark;
  final int count;
  final double diameterMm;
  final double areaMm2;
  final double requiredMm2;
  final double lengthM;
  final double weightKg;
  final String position;

  /// Which length rule the row used, in words. A schedule that prints one rule
  /// and cuts another is the failure this field exists to prevent.
  final String lengthBasis;

  String get label => '$count T${diameterMm.toStringAsFixed(0)}';
}

/// A beam's whole schedule, in one place, so the screen, the PDF and the test
/// read the same list: the bottom bars, the top bars, and — when the beam
/// carries torsion — the closed stirrup and the longitudinal torsion bars.
///
/// A test holds this list to a rule that cannot be waved away: if a torsion
/// design exists, its two marks must be in the schedule. A beam with torsion and
/// a schedule without it fails there.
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
  int minBars = 2,
  int maxBars = 8,
  List<double> allowedMm = barDiameters,
}) {
  var bestCount = 0;
  var bestD = 0.0;
  var bestArea = 0.0;
  for (final d in allowedMm) {
    final one = 3.141592653589793 * d * d / 4;
    var n = (requiredMm2 / one).ceil();
    if (n < minBars) n = minBars;
    if (n > maxBars) continue;
    final area = n * one;
    if (bestD == 0 || area < bestArea) {
      bestD = d;
      bestCount = n;
      bestArea = area;
    }
  }
  if (bestD == 0) {
    // Nothing fits inside the bar count: say so with a zero-length, zero-count
    // entry rather than an invented layout.
    return BarChoice(
      mark: mark,
      count: 0,
      diameterMm: 0,
      areaMm2: 0,
      requiredMm2: requiredMm2,
      lengthM: 0,
      weightKg: 0,
      position: position,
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

  /// The element is designed from an input the project does not hold, and it is
  /// neither a grade nor a load: the soil report's bearing pressure, the
  /// dead/live split the footing divides by. The row names which one.
  ///
  /// This state exists because the two above were the only ones the page had,
  /// and a footing with no soil report was labelled NO MATERIALS. A man reads
  /// that label to find out what to type: he would go and check his grades, find
  /// them right, and conclude the app was broken - and he would be right, just
  /// not about the grades.
  noProjectInput,
}

extension GapKindLabel on GapKind {
  String get label => switch (this) {
    GapKind.notBuiltYet => 'NOT BUILT YET',
    GapKind.notInEither => 'NOT IN EITHER',
    GapKind.noBarCall => 'NO BAR CALL',
    GapKind.sampleInput => 'SAMPLE INPUT',
    GapKind.noMaterials => 'NO MATERIALS',
    GapKind.noLoads => 'NO LOADS',
    GapKind.noProjectInput => 'NOT ENTERED',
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
    GapKind.noProjectInput =>
      'an input the element is designed from is not entered in the project, '
          'and the row names which one',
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
    this.laps = 0,
    this.anchorages = 0,
  });

  /// A row that states, in words, why it has no number.
  const BarScheduleRow.uncounted({
    required this.mark,
    required this.role,
    required this.cannotCount,
    this.rule = '',
    this.gap,
    this.laps = 0,
    this.anchorages = 0,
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

  /// How many laps each bar of this row carries, and how many of its ends are
  /// anchored in a support. Two facts the bill needs and the design does not:
  /// the cut length is what the bar is made to, and these are what the site
  /// adds on top - a column's main bar is spliced at every floor, a beam's
  /// bottom bar is anchored at both ends.
  ///
  /// They are counts on the row rather than a rule in the quantity code because
  /// only the builder knows: a slab's mesh is lapped at the panel edge and a
  /// footing's bars are anchored at the face, and no reading of the role text
  /// can tell those apart. Zero is the default and means the builder has not
  /// stated it, which the bill reports as not computed rather than as no laps.
  final int laps;
  final int anchorages;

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
    required this.requiredClearMm,
    required this.actualClearMm,
    required this.nominalMaxAggMm,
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
      requiredClearMm = 0,
      actualClearMm = 0,
      nominalMaxAggMm = 0,
      escalated = null;

  final int count;
  final double diameterMm;

  /// Bars that fit in one row at this diameter, in this width.
  final int perRow;
  final int rows;

  /// The link diameter the row width was measured with: the links stand inside
  /// the cover, so a thicker link leaves less room for the bars.
  final double stirrupMm;

  /// The clear spacing the code asks for between the bars of a row, at
  /// [diameterMm] and [nominalMaxAggMm]: cl. 7-3-3-1 item ب, printed p.7-6,
  /// max(phi, 1.5 D) for single bars.
  final double requiredClearMm;

  /// The clear gap the fullest row actually has: (clear - n*d)/(n-1) for the
  /// n bars standing in it. This is the number the clause is compared with, and
  /// it is the number the sheet prints - not the 25 mm the search used to assume.
  final double actualClearMm;

  /// The nominal maximum aggregate, mm, the requirement was taken at.
  final double nominalMaxAggMm;

  /// Whether the row as laid out meets cl. 7-3-3-1. Always true when the
  /// spacing came from the clause, because [perRow] is searched at exactly that
  /// spacing; it is a real question only for a caller that overrides the spacing.
  bool get spacingOk => counted && actualClearMm + 1e-9 >= requiredClearMm;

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

/// How many bars of [diameterMm] stand in one row across [clearMm], with
/// [clearSpacingMm] clear between neighbours: (n-1)*s + n*d <= clear.
///
/// [clearSpacingMm] has no default on purpose. It used to default to a bare
/// 25 mm, which is not a number the code prints anywhere: cl. 7-3-3-1 item ب,
/// printed p.7-6, asks for max(phi, 1.5 D) clear between single bars, and at
/// D = 20 mm that is 30 mm, not 25. A caller now has to name the spacing it is
/// using, and the beam's caller takes it from that clause through
/// [spacingRequirement].
int barsPerRow({
  required double clearMm,
  required double diameterMm,
  required double clearSpacingMm,
}) {
  if (diameterMm <= 0) return 0;
  var n = 0;
  while (true) {
    final need = n * clearSpacingMm + (n + 1) * diameterMm;
    if (need > clearMm) break;
    n++;
  }
  return n;
}

/// The depth from the tension face to the centroid of the bars as they are
/// actually laid out.
///
/// The engine used to assume the rows instead of reading them: one row at the
/// bottom with the sheet's bar diameter, and two at the top with a 25 mm gap.
/// For a 250 x 500 beam with 7T12 in 5+2 at the top that gave 440.5 mm where
/// the laid-out bars give 448.4, and at the bottom 459 where one row of 3T16
/// gives 457 - one number too low, one too high, neither read off the drawing.
///
/// The gap between the rows is the same clause's b, max(phi, 1.5 D), because a
/// row of bars is a row of single bars as far as pouring is concerned.
double beamLayerDepthMm({
  required double depthMm,
  required double coverMm,
  required BeamBarLayout layout,
}) {
  if (!layout.counted) return depthMm - coverMm;
  final first = coverMm + layout.stirrupMm + layout.diameterMm / 2;
  if (layout.rows <= 1) return depthMm - first;
  final between = spacingRequirement(
    barDiaMm: layout.diameterMm,
    nominalMaxAggMm: layout.nominalMaxAggMm,
  ).requiredMm;
  final second = first + layout.diameterMm + between;
  final inFirst = layout.perRow < layout.count ? layout.perRow : layout.count;
  final inSecond = layout.count - inFirst;
  final centroid = (inFirst * first + inSecond * second) / layout.count;
  return depthMm - centroid;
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

  /// The nominal maximum aggregate, mm. The app's aggregate screen carries it
  /// as an input with 20 mm as its stated default, and 20 is what a caller that
  /// has no input of its own passes here - named, so the row check is never run
  /// on an aggregate nobody chose.
  double nominalMaxAggMm = 20,

  /// Overrides the clear spacing cl. 7-3-3-1 asks for. Null - the default -
  /// takes it from the clause, which is the only number the sheet should print.
  double? clearSpacingMm,
  int maxRows = 2,
  int minBars = 2,
}) {
  // A required area that is not a number is a design that has not settled - a
  // torque with no type yet, for one - and there is no layout to work out for
  // it. Dividing by it would put Infinity into a row count.
  if (!requiredMm2.isFinite || requiredMm2 <= 0) {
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
    // The clear spacing is the clause's, not a constant: max(phi, 1.5 D) for a
    // single bar, cl. 7-3-3-1 item ب on printed p.7-6. At D = 20 mm a 12 mm bar
    // needs 30 mm clear, so a 250 mm web with 25 mm cover and an 8 mm link - 184
    // mm clear - holds four of them and not five.
    final requirement = spacingRequirement(
      barDiaMm: d,
      nominalMaxAggMm: nominalMaxAggMm,
    );
    final spacing = clearSpacingMm ?? requirement.requiredMm;
    final perRow = barsPerRow(
      clearMm: clear,
      diameterMm: d,
      clearSpacingMm: spacing,
    );
    if (perRow <= 0) {
      reasons.add(
        'Ø${d.toStringAsFixed(0)} does not stand in a row: ${clear.toStringAsFixed(0)} mm '
        'of clear width does not hold one bar with '
        '${spacing.toStringAsFixed(0)} mm clear beside the next',
      );
      continue;
    }
    // The clear gap the fullest row really has, with that row's bars in it.
    final inRow = n < perRow ? n : perRow;
    final actual = inRow > 1 ? (clear - inRow * d) / (inRow - 1) : clear - d;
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
      requiredClearMm: spacing,
      actualClearMm: actual,
      nominalMaxAggMm: nominalMaxAggMm,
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
