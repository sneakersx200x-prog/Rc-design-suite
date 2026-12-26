// Ribbed and hollow-block slabs (الهوردي) and waffle slabs: the dimensional
// limits of 6-2-2 and the branch that decides which α/β table a two-way panel
// is distributed with.
//
// Pure Dart: no Flutter, no file, no AppState.
//
// The limits are read from 203-2025:
//   6-2-2-1 p.6-14  ribbed: clear space between ribs e ≤ 700 mm;
//                   rib width b ≥ 100 mm or t/3, whichever is larger;
//                   topping ts ≥ 50 mm or e/10, whichever is larger.
//   6-2-3 p.6-15     waffle: spacing between rib centres ≤ 1500 mm;
//                   ts ≥ 50 mm or e/12; b ≥ 100 mm or t/4.
// A third of the depth in the ribbed slab and a quarter in the waffle: two
// different numbers for the same dimension in two different slabs, and reading
// the wrong one gives a rib too thin.
//
// The branch is read from 6-2-2-3 p.6-15, the ribbed clause: type 1 (a
// complete compression flange) splits on the live load, type 2 (incomplete)
// goes to table (6-2-b) at any live load. 6-2-1-5-2 p.6-9 is the solid slab
// clause and is not cited for a ribbed panel.
//   flange incomplete (type 2)  → table (6-2-b), α + β = 1, at any live load.
//   flange complete (type 1), live load ≤ 5 kN/m² → table (6-2-a), α + β < 1.
//   flange complete, live load > 5 kN/m² → the code sends this case to table
//   (6-3), and table (6-3) is the flat slab's minimum **thickness** table, not
//   an α/β table. There is no printed α/β for it, so it is refused here rather
//   than distributed with (6-2-a), which is a different assumption.
import 'dart:math' as math;

import 'development_length.dart';
import 'slab_engine.dart';
import 'slab_ribbed_two_way_tables.dart';

/// Which ribbed slab the limits are being checked against.
enum RibbedKind {
  /// 6-2-2-1: hollow blocks between ribs. Rib width a third of the depth.
  ribbed,

  /// 6-2-3 p.6-15: waffle. Rib width a quarter of the depth.
  waffle,
}

/// One dimensional requirement that is not met, with the clause that states it.
class RibLimitFailure {
  const RibLimitFailure({
    required this.clause,
    required this.what,
    required this.required,
    required this.given,
    required this.unit,
  });

  final String clause;

  /// The dimension, as the clause names it.
  final String what;

  /// The limit, as a sentence with the number in it.
  final String required;
  final double given;
  final String unit;

  @override
  String toString() =>
      '$clause: $what is $given $unit, the code requires '
      '$required';
}

/// The figures the ribbed and waffle checks compare against, and the clause each
/// one is printed in.
///
/// Every one of them is the print's, read on the page by the citation owner:
/// 6-2-2-1 on p.6-14, 6-2-3 on pp.6-15 and 6-16, and 6-2-2-4 on p.6-15. What
/// the engine had wrong was not the figures but the clause they were filed
/// under, and the measurement two of them are taken on - see
/// [RibbedDimensions.spacingMeasuredMm]. They are still project inputs, because
/// a project may design to a tighter figure than the code's, and the inputs tab
/// prints the clause under each box.
///
/// The defaults are the printed figures, so no design moves when a project has
/// not touched them.
class RibbedLimits {
  const RibbedLimits({
    this.spacingRibbedMm = 700,
    this.spacingWaffleMm = 1500,
    this.ribWidthFloorMm = 100,
    this.toppingFloorMm = 50,
    this.bearingMm = 200,
  });

  /// The largest clear space between ribs in a ribbed slab, and the largest
  /// spacing between rib centres in a waffle.
  final double spacingRibbedMm, spacingWaffleMm;

  /// The floor on the rib width, before the fraction of the depth is taken.
  final double ribWidthFloorMm;

  /// The floor on the topping, before the fraction of the spacing is taken.
  final double toppingFloorMm;

  /// The smallest bearing a panel is designed on.
  final double bearingMm;

  double spacingFor(RibbedKind kind) =>
      kind == RibbedKind.ribbed ? spacingRibbedMm : spacingWaffleMm;

  /// Where each figure is printed, in the reader's language.
  String source(String field, {required bool arabic}) {
    final clause = switch (field) {
      'spacingRibbed' => '6-2-2-1',
      'spacingWaffle' => '6-2-3',
      'ribWidthRibbed' || 'ribWidthWaffle' => '6-2-2-1',
      'toppingRibbed' => '6-2-2-1',
      'toppingWaffle' => '6-2-3',
      'bearing' => '6-2-2-4',
      _ => '6-2-2-1',
    };
    return clause;
  }
}

/// The dimensions of a ribbed panel that the code puts limits on.
class RibbedDimensions {
  const RibbedDimensions({
    required this.kind,
    required this.ribSpacingMm,
    required this.ribWidthMm,
    required this.toppingMm,
    required this.depthMm,
    this.stirrupMm = 8,
    this.limits = const RibbedLimits(),
  });

  final RibbedKind kind;

  /// The spacing as this kind of panel states it: the clear space between ribs,
  /// e, for a ribbed slab; the spacing between rib centres, S, for a waffle.
  ///
  /// One field with two meanings is a trap, and it caught this engine twice:
  /// the rib's own steel took its tributary width from this number (so a ribbed
  /// panel at e = 250 was designed for 250 mm of load instead of the 400 mm
  /// between centres), and the sub-slab subtracted the rib width from it (so
  /// the slab between ribs was designed for 250 - 120 = 130 mm when the clear
  /// space was 250). Both are read through the two getters below now, and the
  /// screen shows both numbers with their names on them.
  final double ribSpacingMm;

  /// The clear space between two ribs, e, whatever the kind was entered as.
  double get clearSpaceMm =>
      kind == RibbedKind.ribbed ? ribSpacingMm : ribSpacingMm - ribWidthMm;

  /// The spacing between rib centres, S = e + b, whatever the kind was entered
  /// as. This is the width of slab one rib carries.
  double get centreSpacingMm =>
      kind == RibbedKind.ribbed ? ribSpacingMm + ribWidthMm : ribSpacingMm;

  /// The rib's own width, b.
  final double ribWidthMm;

  /// The topping, ts.
  final double toppingMm;

  /// The overall depth, t.
  final double depthMm;

  /// The link diameter, phi_link. Eight unless the project says otherwise.
  ///
  /// A rib has a link, and the cover is measured to the link's surface, so the
  /// effective depth is t - cover - phi_link - phi_bar/2. Leaving the link out
  /// makes d larger, and a larger d asks for less steel: the error is in the
  /// unsafe direction. At t = 300, cover 25, phi 12 it was 269 mm instead of
  /// 261, and the steel came out 3.5 per cent light.
  final double stirrupMm;

  /// e/10 for a ribbed slab, e/12 for a waffle: the topping the spacing asks
  /// for before the 50 mm floor.
  double get toppingFromSpacingMm =>
      ribSpacingMm / (kind == RibbedKind.ribbed ? 10 : 12);

  /// t/3 in the ribbed slab, t/4 in the waffle.
  double get ribWidthFromDepthMm =>
      depthMm / (kind == RibbedKind.ribbed ? 3 : 4);

  /// The figures this panel is held against: the project's, or the defaults
  /// when it has set none.
  final RibbedLimits limits;

  /// The largest spacing the panel is held to: 700 mm ribbed, 1500 mm waffle
  /// by default, and the project's own figure when it has one.
  double get spacingLimitMm => limits.spacingFor(kind);

  /// True where the clause measures the spacing CENTRE TO CENTRE rather than as
  /// the clear space between ribs.
  ///
  /// The two are different measurements and the print says so in different
  /// words: 6-2-2-1 on p.6-14 limits «المسافة الخالصة بين الأعصاب (e)» - the
  /// CLEAR space - to 700 mm, and 6-2-3 on p.6-15 lets the distance between rib
  /// axes «(b + e)» rise to 1.5 m. Comparing a waffle's clear space with 1500
  /// let a panel through with its centres 120 mm over the limit.
  bool get spacingIsCentres => kind == RibbedKind.waffle;

  /// The number the spacing limit is compared against, measured the way the
  /// clause measures it: e for a ribbed slab, b + e for a waffle.
  double get spacingMeasuredMm =>
      spacingIsCentres ? ribSpacingMm + ribWidthMm : ribSpacingMm;

  /// The two floors the clause puts on the rib width and the topping: 100 mm or
  /// a fraction of the depth, 50 mm or a fraction of the spacing, whichever is
  /// larger. Exposed so the verification tab can print the limit each
  /// dimension was held against instead of a pass with no number behind it.
  double get widthFloorMm => limits.ribWidthFloorMm > ribWidthFromDepthMm
      ? limits.ribWidthFloorMm
      : ribWidthFromDepthMm;

  double get toppingFloorMm => limits.toppingFloorMm > toppingFromSpacingMm
      ? limits.toppingFloorMm
      : toppingFromSpacingMm;

  /// Every limit this panel does not meet. Empty means it meets all of them.
  List<RibLimitFailure> failures() {
    final out = <RibLimitFailure>[];
    final clause = kind == RibbedKind.ribbed
        ? '6-2-2-1 p.6-14'
        : '6-2-3 p.6-15';
    if (spacingMeasuredMm > spacingLimitMm) {
      out.add(
        RibLimitFailure(
          clause: clause,
          what: kind == RibbedKind.ribbed
              ? 'the clear space between ribs, e'
              : 'the spacing between rib centres, b + e',
          required: 'not more than ${spacingLimitMm.toStringAsFixed(0)} mm',
          given: spacingMeasuredMm,
          unit: 'mm',
        ),
      );
    }
    final widthFloor = widthFloorMm;
    if (ribWidthMm < widthFloor) {
      out.add(
        RibLimitFailure(
          clause: clause,
          what: 'the rib width',
          required:
              'at least ${widthFloor.toStringAsFixed(0)} mm '
              '(100 mm or ${kind == RibbedKind.ribbed ? 't/3' : 't/4'}, '
              'whichever is larger)',
          given: ribWidthMm,
          unit: 'mm',
        ),
      );
    }
    final toppingFloor = toppingFloorMm;
    if (toppingMm < toppingFloor) {
      out.add(
        RibLimitFailure(
          clause: clause,
          what: 'the topping',
          required:
              'at least ${toppingFloor.toStringAsFixed(1)} mm '
              '(50 mm or ${kind == RibbedKind.ribbed ? 'e/10' : 'e/12'}, '
              'whichever is larger)',
          given: toppingMm,
          unit: 'mm',
        ),
      );
    }
    return out;
  }
}

/// Which α/β table a two-way ribbed panel is distributed with.
enum RibbedTwoWayTable {
  /// Table (6-2-a) p.6-9: complete compression flange, α + β < 1.
  completeFlange,

  /// Table (6-2-b) p.6-15: incomplete compression flange, α + β = 1.
  incompleteFlange,
}

/// The branch, or the reason there is none.
class RibbedTwoWayBranch {
  const RibbedTwoWayBranch({
    this.table,
    this.refusal,
    required this.clause,
    required this.caseInWords,
  });

  /// Null when the code prints no α/β table for this case.
  final RibbedTwoWayTable? table;

  /// Why there is no table, in words the screen can print.
  final String? refusal;

  /// The clause the answer comes from. The page prints 6-2-2-3 as «3-2-2-6»,
  /// and the two cases under its item «ب» are numbered 1 and 2 in a plain list,
  /// so there is no printed sub-item number to quote: the case is described in
  /// words instead.
  final String clause;

  /// The case in words, for the screen: which flange, which live load, which
  /// table. A printed sub-item number does not exist for either case.
  final String caseInWords;

  bool get hasTable => table != null;
}

/// The live load above which the code stops pointing at table (6-2-a).
const double kRibbedHeavyLiveKnm2 = 5.0;

/// Which table, and from which clause. See the file header for the reading.
RibbedTwoWayBranch ribbedTwoWayBranch({
  required double liveLoadKnm2,
  required bool flangeComplete,
}) {
  if (!flangeComplete) {
    // Type 2: the incomplete flange, table (6-2-b), whatever the live load.
    return const RibbedTwoWayBranch(
      table: RibbedTwoWayTable.incompleteFlange,
      clause: '6-2-2-3, p.6-15 \u00b7 case (ب)(2)',
      caseInWords:
          'incomplete compression flange, any live load \u2192 Table (6-2 b)',
    );
  }
  if (liveLoadKnm2 <= kRibbedHeavyLiveKnm2) {
    // The page prints this table as (أ-2-6). The print's clause numbers are
    // set in mirror, so that reads 6-2-a, and the printed title names two-way
    // ribbed slabs whose compression flange is complete as well as solid slabs
    // on walls. Read again at 450 dpi on 24 Dec 2026, and the numbers match the
    // transcription row for row.
    return const RibbedTwoWayBranch(
      table: RibbedTwoWayTable.completeFlange,
      clause: '6-2-2-3, p.6-15 \u00b7 case (ب)(1)',
      caseInWords:
          'full compression flange, live load 5 kN/m\u00b2 or less \u2192 '
          'Table (6-2)',
    );
  }
  // The heavy live load with a complete flange: case (ب)(1) of 6-2-2-3
  // sends it to table
  // (6-3), and (6-3) is the flat slab's minimum thickness table. No α/β is
  // printed for this case, and (6-2-a) is a different assumption.
  return const RibbedTwoWayBranch(
    clause: '6-2-2-3, p.6-15 \u00b7 case (ب)(1)',
    caseInWords:
        'full compression flange, live load above 5 kN/m\u00b2 \u2192 '
        'Table (6-3)',
    refusal:
        'The code sends a complete compression flange with a live load above '
        '5 kN/m² to table (6-3), and table (6-3) is the flat slab minimum '
        'thickness table, not an α/β table. No α/β values are printed for this '
        'case, and table (6-2-a) is not used for it: the two rest on different '
        'assumptions. Design the panel as a flat slab, or state the flange as '
        'incomplete and use table (6-2-b).',
  );
}

/// α and β for a two-way ribbed panel, or null when the case has no table or r
/// is outside the printed range.
TwoWayAlphaBeta? ribbedTwoWayAlphaBeta({
  required double r,
  required double liveLoadKnm2,
  required bool flangeComplete,
}) {
  final branch = ribbedTwoWayBranch(
    liveLoadKnm2: liveLoadKnm2,
    flangeComplete: flangeComplete,
  );
  final table = branch.table;
  if (table == null) return null;
  return twoWayAlphaBeta(
    r,
    flange: table == RibbedTwoWayTable.incompleteFlange
        ? CompressionFlange.incomplete
        : CompressionFlange.complete,
  );
}

/// The two-way moments of a ribbed panel, from the table its flange gives it.
class RibbedTwoWayMoments {
  const RibbedTwoWayMoments({
    required this.alpha,
    required this.beta,
    required this.shortSpanM,
    required this.longSpanM,
    required this.mShortKNmPerM,
    required this.mLongKNmPerM,
    required this.interpolated,
    required this.basis,
    required this.factor,
    required this.momentCase,
    required this.momentClause,
  });

  final double alpha, beta;
  final double shortSpanM, longSpanM;

  /// α·wu·Ls²/denominator and β·wu·Ll²/denominator, kNm per metre.
  final double mShortKNmPerM, mLongKNmPerM;

  /// True when α and β were interpolated between two printed rows.
  final bool interpolated;

  /// The table the pair came from.
  final String basis;

  /// The coefficient the moment was taken with, and the case and clause it came
  /// from. All three travel with the moment, so the sheet prints the number and
  /// where it came from: a coefficient the reader cannot trace is a number he
  /// has to take on trust.
  final double factor;
  final SlabMomentCase momentCase;
  final String momentClause;

  /// α + β: below 1 for table (6-2-a), exactly 1 for (6-2-b).
  double get sum => alpha + beta;
}

/// The moment in each direction for a two-way ribbed panel.
///
/// [denominator] is the span denominator the moments are taken with, from
/// 6-2-1-1-1. It is a parameter and not a constant here: this module has not
/// read that clause, and a denominator invented in the engine would be a number
/// with no source behind it.
///
/// Null when the case has no printed α/β (a complete flange above 5 kN/m²), or
/// when the ratio is outside the tables' 1.0 to 2.0.
RibbedTwoWayMoments? ribbedTwoWayMoments({
  required double shortSpanM,
  required double longSpanM,
  required double wuKnm2,
  required double liveLoadKnm2,
  required bool flangeComplete,
  required SlabMomentCase momentCase,
}) {
  if (shortSpanM <= 0 || longSpanM <= 0) return null;
  final f = slabMomentFactorFor(momentCase);
  final r = longSpanM / shortSpanM;
  final ab = ribbedTwoWayAlphaBeta(
    r: r,
    liveLoadKnm2: liveLoadKnm2,
    flangeComplete: flangeComplete,
  );
  if (ab == null) return null;
  return RibbedTwoWayMoments(
    alpha: ab.alpha,
    beta: ab.beta,
    shortSpanM: shortSpanM,
    longSpanM: longSpanM,
    mShortKNmPerM: ab.alpha * f.factor * wuKnm2 * shortSpanM * shortSpanM,
    mLongKNmPerM: ab.beta * f.factor * wuKnm2 * longSpanM * longSpanM,
    interpolated: ab.interpolated,
    basis: ab.basis,
    factor: f.factor,
    momentCase: momentCase,
    momentClause: f.clause,
  );
}

/// The sub-slab the blocks sit under: the topping spanning between the ribs.
///
/// 6-2-2-1 p.6-14 says the blocks are not effective statically, so the load
/// between ribs is carried by the topping over the clear width, designed as a
/// one-way slab on that span. That is the same steel [toppingSteelFor] gives:
/// this record names the span and the moment it is designed for, so the sheet
/// can say which sub-slab it is. The note in 6-2-2-4 that the blocks must be
/// designed as sub-slabs is not read in this app; what is designed is the
/// topping, and the block carries nothing.
class HollowBlockSubSlab {
  const HollowBlockSubSlab({
    required this.clearSpanMm,
    required this.momentKNmPerM,
    required this.steelMm2PerM,
    required this.caveat,
  });

  /// The clear width between the faces of two ribs, mm.
  final double clearSpanMm;

  /// The moment per metre on that span: w l^2 / 8.
  final double momentKNmPerM;

  /// The steel the sub-slab needs, mm2/m.
  final double steelMm2PerM;

  /// What this is and what it is not. Never empty.
  final String caveat;
}

/// The sub-slab between two ribs.
///
/// It spans the CLEAR space between two ribs, e - the slab between the blocks -
/// so this takes e and does not subtract the rib width again. It used to be
/// handed the spacing field and subtract b from it, which on a ribbed panel at
/// e = 500 gave 380 mm: a sub-slab designed for a span 120 mm shorter than the
/// one it has, in the unconservative direction.
HollowBlockSubSlab? hollowBlockSubSlabFor({
  required double clearSpaceMm,
  required double ribWidthMm,
  required double toppingMm,
  required double wuKnm2,
  required double coverMm,
  required double barMm,
  required double fcu,
  required double fy,
}) {
  final clearMm = clearSpaceMm;
  if (clearMm <= 0 || toppingMm <= 0 || wuKnm2 <= 0) return null;
  final clearM = clearMm / 1000;
  final moment = wuKnm2 * clearM * clearM / 8;
  final steel = toppingSteelFor(
    clearBetweenRibsM: clearM,
    toppingMm: toppingMm,
    coverMm: coverMm,
    barMm: barMm,
    wuKnm2: wuKnm2,
    fcu: fcu,
    fy: fy,
    momentCase: SlabMomentCase.simplySupported,
  );
  if (steel == null) return null;
  final provided = steel.asFlexureMm2PerM > steel.asMinMm2PerM
      ? steel.asFlexureMm2PerM
      : steel.asMinMm2PerM;
  return HollowBlockSubSlab(
    clearSpanMm: clearMm,
    momentKNmPerM: moment,
    steelMm2PerM: provided,
    caveat:
        'The blocks are not effective statically (6-2-2-1 p.6-14), so the '
        'sub-slab between two ribs is the topping: '
        '${clearMm.toStringAsFixed(0)} mm clear, w l^2/8 = '
        '${moment.toStringAsFixed(1)} kNm/m, and the steel above is what it '
        'needs. The note in 6-2-2-4 that the blocks must be designed as '
        'sub-slabs is not read in this app, so the block itself carries '
        'nothing here.',
  );
}

/// What the rib's bottom bars are, and where they may stop.
///
/// The note on curtailment in 6-2-2-4 is not read in this app, so nothing here
/// is that note. What is computed is the bar count the steel asks for, the
/// development length the app already has (4-2-5-4-1), and a cut-off point only
/// where the moment along the span is known: a one-way panel on a uniform load
/// has M(x) = w x (L - x) / 2, so a bar may stop where the bars that run on can
/// still carry M(x), plus the development length. A two-way panel's α and β give
/// the mid-span and support moments and not the distribution between them, so no
/// cut-off is claimed there.
class RibCurtailment {
  const RibCurtailment({
    required this.barsRequired,
    required this.barsToSupport,
    required this.developmentMm,
    required this.cutOffFromFaceMm,
    required this.caveat,
  });

  /// The bars one rib needs for the steel the design asks for.
  final int barsRequired;

  /// The bars that run the whole span to the support.
  final int barsToSupport;

  /// The development length of one bar, mm.
  final double developmentMm;

  /// Where the bars that do not run to the support may stop, measured from the
  /// face of the support. Null when the app does not know the moment along the
  /// span.
  final double? cutOffFromFaceMm;

  /// What this is and what it is not. Never empty.
  final String caveat;
}

/// The bottom bars of a rib and where they may stop.
RibCurtailment? ribCurtailment({
  required double asRequiredMm2,
  required double barMm,
  required double spanMm,
  required double wuKnm2,
  required double ribSpacingM,
  required double ribWidthMm,
  required double depthMm,
  required double coverMm,
  required double stirrupMm,
  required double fy,
  required double fcu,
  required bool oneWay,
  required bool continuous,
}) {
  if (asRequiredMm2 <= 0 || barMm <= 0 || spanMm <= 0) return null;
  final barArea = math.pi * barMm * barMm / 4;
  final bars = (asRequiredMm2 / barArea).ceil();
  if (bars <= 0) return null;
  final ld = developmentLengthMm(
    phiMm: barMm,
    fy: fy,
    fcu: fcu,
    surface: BarSurface.deformed,
  );
  // Two bars run the whole span: the least this app can ask for without the
  // clause that says how many must continue.
  final toSupport = math.min(2, bars);
  if (!oneWay || continuous) {
    return RibCurtailment(
      barsRequired: bars,
      barsToSupport: bars,
      developmentMm: ld,
      cutOffFromFaceMm: null,
      caveat:
          'The note on curtailment in 6-2-2-4 is not read in this app, and a '
          'two-way or continuous panel has no moment diagram along the span '
          'here: the tables give the mid-span and support moments, not the '
          'distribution between them. Every bar runs the whole span, and the '
          'development length of ${ld.toStringAsFixed(0)} mm is the only '
          'anchorage this app claims.',
    );
  }
  // One-way, simply supported: the moment at x from the face is
  // w x (L - x) / 2, and the bars that run on carry what is left at the point
  // the others stop.
  final capacity = _ribCapacityKNm(
    bars: toSupport,
    barArea: barArea,
    ribWidthMm: ribWidthMm,
    depthMm: depthMm,
    coverMm: coverMm,
    stirrupMm: stirrupMm,
    barMm: barMm,
    fcu: fcu,
    fy: fy,
  );
  final wPerRib = wuKnm2 * ribSpacingM;
  // Walk out from the face of the support: the moment rises towards mid-span,
  // and the bars that run on stop being enough at the first point where it
  // passes their capacity. The bars that stop are anchored past that point by
  // the development length.
  double? cutOff;
  for (var x = 0.0; x <= spanMm / 2; x += 5) {
    final m = wPerRib * (x / 1000) * ((spanMm - x) / 1000) / 2;
    if (m > capacity) {
      cutOff = math.max(0, x - 5) + ld;
      break;
    }
  }
  return RibCurtailment(
    barsRequired: bars,
    barsToSupport: toSupport,
    developmentMm: ld,
    cutOffFromFaceMm: cutOff == null ? null : math.min(cutOff, spanMm),
    caveat:
        'The note on curtailment in 6-2-2-4 is not read in this app. What is '
        'computed is where the bars that do not run to the support stop '
        'carrying the moment of a uniform load, plus the development length of '
        '${ld.toStringAsFixed(0)} mm, on a span of '
        '${(spanMm / 1000).toStringAsFixed(2)} m.',
  );
}

/// The moment one rib carries with this many bars, kNm.
double _ribCapacityKNm({
  required int bars,
  required double barArea,
  required double ribWidthMm,
  required double depthMm,
  required double coverMm,
  required double stirrupMm,
  required double barMm,
  required double fcu,
  required double fy,
}) {
  final as = bars * barArea;
  final d = depthMm - coverMm - stirrupMm - barMm / 2;
  final a = as * fy / (0.67 * fcu * ribWidthMm);
  return as * fy / 1.15 * (d - a / 2) / 1e6;
}

/// How the panel's ends are held, as the engineer enters it.
///
/// The moment cases of 6-2-2 p.6-5 hang off this: a simply supported panel has
/// no support moment, a continuous one has Eq [6-2] (-w l^2/16), and an end
/// span partly fixed at one end has Eq [6-3] (-w l^2/24). The state is entered,
/// never assumed: null here is a panel whose support is not known, and a panel
/// whose support is not known has no support moment.
enum RibbedSupportState {
  simplySupported,
  continuous,
  endSpan;

  /// The hogging case this state gives, or null when it has none.
  SlabMomentCase? get hoggingCase => switch (this) {
    RibbedSupportState.simplySupported => null,
    RibbedSupportState.continuous => SlabMomentCase.continuousSupportHogging,
    RibbedSupportState.endSpan => SlabMomentCase.partiallyFixedEndHogging,
  };

  /// The clause the case comes from.
  String get clause => switch (this) {
    RibbedSupportState.simplySupported => 'no support moment: 6-4-a p.6-5',
    RibbedSupportState.continuous => 'Eq [6-2] p.6-5',
    RibbedSupportState.endSpan => 'Eq [6-3] p.6-5',
  };

  /// The word the screen shows.
  String get label => switch (this) {
    RibbedSupportState.simplySupported => 'simply supported',
    RibbedSupportState.continuous => 'continuous',
    RibbedSupportState.endSpan => 'end span',
  };
}

/// The least bearing 6-2-2-4 p.6-15 allows a ribbed slab to sit on, in mm.
const double kRibbedBearingMm = 200;

/// What the spans entered for a panel give the design, under 6-2-1-1-1 p.6-3.
class RibbedSpanCheck {
  const RibbedSpanCheck({
    required this.clearSpanM,
    required this.ccSpanM,
    required this.effectiveSpanM,
    required this.governedBy,
    required this.impossible,
    required this.inconsistent,
    this.fromColumnWidthsMm,
  });

  /// The clear span the engineer entered, in metres.
  final double clearSpanM;

  /// The centre-to-centre span: from the project grid, or entered.
  final double ccSpanM;

  /// The effective span the design is taken on, in metres.
  final double effectiveSpanM;

  /// Which term of 6-2-1-1-1 set the effective span.
  final String governedBy;

  /// The clear span is longer than the centre-to-centre span.
  final bool impossible;

  /// The column widths given do not add up to the centre-to-centre span.
  final bool inconsistent;

  /// What the column widths give, when they were given.
  final double? fromColumnWidthsMm;

  /// The design span is longer than the entered clear span, which is the
  /// ordinary case: the moment taken on the clear span alone is the smaller.
  bool get underConservative => effectiveSpanM > clearSpanM + 1e-9;

  /// How far under, in per cent of the clear span's moment. The moment goes
  /// with the span squared.
  double get underPercent {
    if (clearSpanM <= 0) return 0;
    final r = effectiveSpanM / clearSpanM;
    return (r * r - 1) * 100;
  }

  /// The sentence for the screen. Never empty.
  String get caveat {
    if (impossible) {
      return 'the clear span ${clearSpanM.toStringAsFixed(2)} m is longer than '
          'the centre-to-centre span ${ccSpanM.toStringAsFixed(2)} m: that '
          'cannot be built, so the panel is not designed.';
    }
    final parts = <String>[
      'the design span is the effective span of 6-2-1-1-1, '
          '${(effectiveSpanM * 1000).toStringAsFixed(0)} mm '
          '(${governedBy}), not the clear span '
          '${(clearSpanM * 1000).toStringAsFixed(0)} mm',
    ];
    if (underConservative) {
      parts.add(
        'a moment taken on the clear span alone would be '
        '${underPercent.toStringAsFixed(1)}% under this one',
      );
    }
    if (inconsistent) {
      parts.add(
        'the centre-to-centre span ${(ccSpanM * 1000).toStringAsFixed(0)} mm '
        'is not the clear span plus half of each column: the widths give '
        '${fromColumnWidthsMm!.toStringAsFixed(0)} mm, so one of the two is '
        'wrong',
      );
    }
    // Each part after the first starts a sentence, so it starts with a capital.
    final out = <String>[parts.first];
    for (final part in parts.skip(1)) {
      out.add('${part[0].toUpperCase()}${part.substring(1)}');
    }
    return '${out.join('. ')}.';
  }
}

/// The span check of a panel, from the clear span, the centre-to-centre span
/// and the column widths when they are known.
///
/// The centre-to-centre span is the project grid's when it has one; the widths
/// are only used to check that the two agree, never to replace the grid.
RibbedSpanCheck? ribbedSpanCheck({
  required double clearSpanM,
  required double ccSpanM,
  required double depthMm,
  List<double> columnWidthsMm = const [],
}) {
  if (clearSpanM <= 0 || ccSpanM <= 0 || depthMm <= 0) return null;
  final impossible = clearSpanM > ccSpanM + 1e-9;
  double? fromWidths;
  var inconsistent = false;
  if (columnWidthsMm.length >= 2) {
    fromWidths =
        clearSpanM * 1000 + (columnWidthsMm.first + columnWidthsMm.last) / 2;
    inconsistent = (fromWidths - ccSpanM * 1000).abs() > 5;
  }
  final span = effectiveSpanMm(
    clearSpanMm: clearSpanM * 1000,
    slabThicknessMm: depthMm,
    centreToCentreMm: ccSpanM * 1000,
  );
  return RibbedSpanCheck(
    clearSpanM: clearSpanM,
    ccSpanM: ccSpanM,
    effectiveSpanM: (span?.mm ?? clearSpanM * 1000) / 1000,
    governedBy: span?.governedBy ?? 'the clear span',
    impossible: impossible,
    inconsistent: inconsistent,
    fromColumnWidthsMm: fromWidths,
  );
}

/// A transverse rib requirement and the clause line that goes with it.
class TransverseRibs {
  const TransverseRibs({required this.count, required this.basis});

  /// How many transverse ribs the clause asks for at mid-span.
  final int count;

  /// The clause and page the count comes from. The clause prints its spans in
  /// METRES - «5.00 م», and «4.00 م و7.00 م» - so there is no reading to warn
  /// about here: this is the code's own sentence, printed as it prints it.
  final String basis;
}

/// The transverse ribs of 6-2-2-2, printed pp.6-14 and 6-15, from the live load
/// and the span.
///
/// One rib at mid-span when the live load is 3 kN/m² or less. Above it, one rib
/// for a span of 4.00 to 7.00 m and three for a span over 7.00 m.
///
/// CODE, not an inference: the clause prints ٣ كيلو نيوتن/م٢ and the spans
/// ٥٫٠٠ م / ٤٫٠٠ م و٧٫٠٠ م, and these thresholds are that sentence. An earlier
/// version carried a caveat saying the print was in millimetres and that
/// reading it as metres was an inference; the print is in metres, so the caveat
/// was wrong and it is gone.
TransverseRibs transverseRibsFor({
  required double liveLoadKnm2,
  required double spanM,
}) {
  const basis =
      'CODE | 6-2-2-2 pp.6-14, 6-15: live load 3 kN/m² or less, one transverse '
      'rib at mid-span; above it, one rib for 4.00-7.00 m and three over 7.00 m.';
  if (liveLoadKnm2 <= 3.0) {
    return const TransverseRibs(count: 1, basis: basis);
  }
  if (spanM > 7.0) {
    return const TransverseRibs(count: 3, basis: basis);
  }
  return const TransverseRibs(count: 1, basis: basis);
}

/// The steel of one rib, and whether the minimum governs it.
class RibSteel {
  const RibSteel({
    required this.momentPerRibKNm,
    required this.momentLimitKNm,
    required this.effectiveDepthMm,
    required this.asRequiredMm2,
    required this.asMinMm2,
    required this.governedByMinimum,
    required this.overStressed,
    required this.basis,
  });

  /// The moment one rib carries: the moment per metre times its tributary
  /// width, which is the rib spacing.
  final double momentPerRibKNm;

  /// The moment at which this rib section reaches the end of its singly
  /// reinforced range, f_cd b d^2 / 2. It is the same number [flexureAs]
  /// answers infinity from, written out so the row that reports
  /// [overStressed] can print the two moments it compared instead of a word.
  final double momentLimitKNm;

  final double effectiveDepthMm;

  /// The steel the moment asks for, or the minimum when that is larger.
  final double asRequiredMm2;
  final double asMinMm2;

  /// True when the minimum, not the moment, set [asRequiredMm2].
  final bool governedByMinimum;

  /// True when the section cannot carry the moment at all: the concrete is
  /// exhausted before the steel yields, so there is no area to report.
  final bool overStressed;

  /// The clause and the reading the minimum comes from.
  final String basis;
}

/// The steel of a rib at one section.
///
/// The moment per metre becomes a moment per rib through the rib's tributary
/// width, which is the spacing between ribs. The flexure steel and the minimum
/// use the app's own slab functions (flexureAs, and the four-term floor of
/// 6-2-1-2-3 read on the gross rib section b·t, not on d), so a rib and a solid
/// strip of the same depth cannot end up with two different minimums.
///
/// The width the minimum is taken on has been raised twice as a defect and is
/// settled here so it is not raised a third time. The note under 4-2-1-2-ح
/// item 1, p.4-10, read at 600 dpi - «فى حالة القطاعات بشكل T و L يتم حساب
/// الحد الأدنى لصلب التسليح باستخدام عرض الجذع» - puts a T or L section's
/// minimum on the WEB width, not the flange; that word was first read as
/// «الجناح» at 120 dpi and corrected on a 600 dpi crop, which is recorded in
/// docs/references/ecp203-readings.md. And that note belongs to the beam
/// clause: the floor here is 6-2-1-2-3, a slab clause, and no reading of it
/// carries a T or L note at all. The rib IS the web and the topping is the
/// flange, so the web reading is the one both clauses give.
///
/// Reading it as the flange instead was measured on a 500 mm clear / 120 mm rib
/// / 250 mm deep / f_cu 30 / f_y 400 section: the floor goes from 45.0 mm2 to
/// 232.5 mm2, a normally loaded rib is built at 232.5 instead of its moment's
/// 168.1, and a lightly loaded one at 232.5 instead of 45.0. That is +38 per
/// cent of steel on every normal rib and 5.2 times on a light one, and it moves
/// the row from "the moment governs" to "the minimum governs" on every panel.
/// Safe to be wrong about, and still the user's money on every rib.
///
/// WHERE THIS STRING BELONGS ON SCREEN: not under the rib row. He wants the
/// design screen uncluttered and a source line under every row is the opposite
/// of that, and he still will not accept a number he cannot trace. So this
/// basis is what the per-element verification tab shows for the ribbed slab's
/// minimum - the tab is where he goes to trace a number - and it is written
/// here in full so that tab can take it rather than rewrite it.
///
/// Null when a dimension is not positive: a section that is not described
/// cannot be designed, and a zero here would print a number that looks like a
/// design.
RibSteel? ribSteelFor({
  required double momentKNmPerM,
  required double ribSpacingM,
  required double ribWidthMm,
  required double depthMm,
  required double coverMm,
  required double stirrupMm,
  required double barMm,
  required double fcu,
  required double fy,
}) {
  if (ribSpacingM <= 0 ||
      ribWidthMm <= 0 ||
      depthMm <= 0 ||
      coverMm < 0 ||
      stirrupMm < 0 ||
      barMm <= 0 ||
      fcu <= 0 ||
      fy <= 0) {
    return null;
  }
  final d = depthMm - coverMm - stirrupMm - barMm / 2;
  if (d <= 0) return null;
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  final mRib = momentKNmPerM * ribSpacingM;
  // The four-term floor of 6-2-1-2-3, on the gross rib section b·t.
  final asMin = [
    0.6 * ribWidthMm * depthMm / fy,
    0.0015 * ribWidthMm * depthMm,
    0.6 * ribWidthMm * depthMm / fy,
    rhoSFor(fy, fcu) * ribWidthMm * depthMm,
  ].reduce((a, b) => a > b ? a : b);
  final asFlex = flexureAs(mRib, d, fcd, fyd, b: ribWidthMm);
  final over = asFlex.isInfinite || asFlex.isNaN;
  return RibSteel(
    momentPerRibKNm: mRib,
    momentLimitKNm: fcd * ribWidthMm * d * d / 2e6,
    effectiveDepthMm: d,
    asRequiredMm2: over ? double.infinity : (asFlex > asMin ? asFlex : asMin),
    asMinMm2: asMin,
    governedByMinimum: !over && asFlex <= asMin,
    overStressed: over,
    basis:
        'flexure: the app\'s flexureAs at b = the rib; minimum: the four-term '
        'floor of 6-2-1-2-3 on b·t, b = the rib width. The rib is the web and '
        'the topping is the flange. The note under 4-2-1-2-ح item 1 p.4-10, a '
        'T or L section\'s minimum taken on the web width, says the same and '
        'belongs to the beam clause; 6-2-1-2-3 carries no such note, so reading '
        'it as the flange here would take a beam\'s word to a slab and move a '
        'number that word does not govern.',
  );
}

/// The moment cases the code prints a coefficient for, as a closed set.
///
/// A free denominator was the wrong shape: it let any number in, and a number a
/// caller chose is a number nobody can trace. These four are the ones the code
/// writes, and there is no fifth.
enum SlabMomentCase {
  /// +w·l²/8, Eq [6-4-a] p.6-5: the largest positive moment of a single span.
  simplySupported,

  /// -w·l²/16, Eq [6-2] p.6-5: hogging over a continuous support.
  continuousSupportHogging,

  /// -w·l²/24, Eq [6-3] p.6-5: hogging at the end of a slab partly fixed on a
  /// beam.
  partiallyFixedEndHogging,

  /// +w·l²/16, clause 3 p.6-5: the positive moment is never less than this.
  continuousSaggingMinimum,
}

/// A coefficient and the clause it is printed in.
class SlabMomentFactor {
  const SlabMomentFactor({
    required this.factor,
    required this.clause,
    required this.isHogging,
  });

  /// The signed coefficient the moment is taken with: w·l²·factor.
  final double factor;
  final String clause;
  final bool isHogging;
}

/// The coefficient of a moment case. Every case in the enum has one: there is
/// no unresolved case to answer with a zero, because the enum is the table.
SlabMomentFactor slabMomentFactorFor(SlabMomentCase c) => switch (c) {
  SlabMomentCase.simplySupported => const SlabMomentFactor(
    factor: 1 / 8,
    clause: 'Eq 6-4-a p.6-5',
    isHogging: false,
  ),
  SlabMomentCase.continuousSupportHogging => const SlabMomentFactor(
    factor: -1 / 16,
    clause: 'Eq 6-2 p.6-5',
    isHogging: true,
  ),
  SlabMomentCase.partiallyFixedEndHogging => const SlabMomentFactor(
    factor: -1 / 24,
    clause: 'Eq 6-3 p.6-5',
    isHogging: true,
  ),
  SlabMomentCase.continuousSaggingMinimum => const SlabMomentFactor(
    factor: 1 / 16,
    clause: 'clause 3 p.6-5',
    isHogging: false,
  ),
};

/// The effective span of a slab, and which of the three limits governed it.
class EffectiveSpan {
  const EffectiveSpan({
    required this.mm,
    required this.governedBy,
    required this.caveat,
  });

  final double mm;

  /// Which term set the value: the clear span plus the slab, 1.05 times the
  /// clear span, or the centre-to-centre distance.
  final String governedBy;

  /// The reading this was computed on, in words, for the sheet.
  final String caveat;
}

/// The effective span of 6-2-1-1-1 p.6-3.
///
/// The clause adds the **slab thickness** to the clear span, not the beam's
/// width: the beam's width only enters the centre-to-centre ceiling.
///
/// The printed sentence is "the clear span between supports plus the slab
/// thickness or 1.05 times the clear span, whichever is **greater**, and not
/// more than the centre-to-centre distance". "Whichever is greater" stands
/// between two whole expressions, so the value is the larger of
/// (clear + t) and (1.05 * clear), capped by centre to centre. Read on the 2025
/// scan at 600 dpi. A reading of "whichever is smaller" is possible in other
/// printings and would give a span 2 per cent shorter and moments 4 per cent
/// lower; that is recorded as a printing conflict, not as a reading of this one.
EffectiveSpan? effectiveSpanMm({
  required double clearSpanMm,
  required double slabThicknessMm,
  required double centreToCentreMm,
}) {
  if (clearSpanMm <= 0 || slabThicknessMm <= 0 || centreToCentreMm <= 0) {
    return null;
  }
  final plusSlab = clearSpanMm + slabThicknessMm;
  final byRatio = 1.05 * clearSpanMm;
  var value = plusSlab;
  var governed = 'clear span plus the slab thickness';
  if (byRatio > value) {
    value = byRatio;
    governed = '1.05 times the clear span';
  }
  if (centreToCentreMm < value) {
    value = centreToCentreMm;
    governed = 'the centre-to-centre distance';
  }
  return EffectiveSpan(
    mm: value,
    governedBy: governed,
    caveat:
        '6-2-1-1-1 p.6-3: the greater of the clear span plus the slab thickness '
        'and 1.05 times the clear span, never more than centre to centre. The '
        'slab thickness is the number added; the beam width only enters the '
        'ceiling.',
  );
}

/// The topping's steel and the distribution mesh of 6-2-2-2 p.6-14.
class ToppingSteel {
  const ToppingSteel({
    required this.momentKNmPerM,
    required this.asFlexureMm2PerM,
    required this.asMinMm2PerM,
    required this.governedByMinimum,
    required this.distributionMeshMm2PerM,
    required this.basis,
    required this.missing,
  });

  /// The moment the topping carries between two ribs, per metre of width.
  final double momentKNmPerM;
  final double asFlexureMm2PerM;

  /// The floor the topping's own steel is taken against.
  final double asMinMm2PerM;
  final bool governedByMinimum;

  /// The distribution mesh parallel to the ribs: 3 φ6 per metre, the clause's
  /// own floor, 84.8 mm²/m.
  final double distributionMeshMm2PerM;

  final String basis;

  /// What this does not include, in words, so the sheet can print it.
  final String missing;
}

/// The topping between two ribs, designed as a one-metre strip spanning the
/// clear space between ribs.
///
/// The distribution mesh is the clause's own floor of 3 φ6 per metre. The
/// clause also points at the distribution-steel rule of 6-1 (one clause with lettered items, no numbered sub-clauses) for the perpendicular distribution steel,
/// and that clause is not read here, so the result says so rather than taking a
/// number for it.
ToppingSteel? toppingSteelFor({
  required double clearBetweenRibsM,
  required double toppingMm,
  required double coverMm,
  required double barMm,
  required double wuKnm2,
  required double fcu,
  required double fy,
  required SlabMomentCase momentCase,
}) {
  if (clearBetweenRibsM <= 0 ||
      toppingMm <= 0 ||
      barMm <= 0 ||
      fcu <= 0 ||
      fy <= 0) {
    return null;
  }
  final d = toppingMm - coverMm - barMm / 2;
  if (d <= 0) return null;
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  final f = slabMomentFactorFor(momentCase);
  final m = f.factor * wuKnm2 * clearBetweenRibsM * clearBetweenRibsM;
  final asFlex = flexureAs(m.abs(), d, fcd, fyd);
  final asMin = [
    0.6 * 1000 * toppingMm / fy,
    0.0015 * 1000 * toppingMm,
    rhoSFor(fy, fcu) * 1000 * toppingMm,
  ].reduce((a, b) => a > b ? a : b);
  final over = asFlex.isInfinite || asFlex.isNaN;
  return ToppingSteel(
    momentKNmPerM: m,
    asFlexureMm2PerM: over ? double.infinity : asFlex,
    asMinMm2PerM: asMin,
    governedByMinimum: !over && asFlex <= asMin,
    distributionMeshMm2PerM: 3 * 3.141592653589793 * 3 * 3,
    basis:
        'topping: the app flexureAs on a one-metre strip spanning the clear '
        'space between ribs, ${f.clause}; mesh: 6-2-2-2 p.6-14, 3 phi 6 per '
        'metre',
    missing:
        'the distribution steel perpendicular to the ribs is the distribution-steel rule of 6-1 (one clause with lettered items, no numbered sub-clauses) and '
        'that clause is not read in this app, so it is not included',
  );
}

/// The transverse rib of 6-2-2-2 p.6-15, sized from the main rib it crosses.
///
/// The clause asks for one transverse rib at mid-span, and for its section and
/// its bottom steel to be no less than the main ribs', with its top steel at
/// least half its bottom. Nothing here is a new calculation: the numbers are the
/// main rib's own, so a transverse rib cannot come out lighter than the ribs it
/// ties.
class TransverseRib {
  const TransverseRib({
    required this.count,
    required this.bottomSteelMm2,
    required this.topSteelMm2,
    required this.widthMm,
    required this.depthMm,
    required this.caveat,
    required this.spanM,
    required this.spanLabel,
  });

  final int count;

  /// The span the count was taken on, in metres, and which span that is in
  /// words: 6-2-2-2 counts on the span of the MAIN ribs, and in a one-way slab
  /// the ribs run the short way. The screen prints this, because a count with
  /// no span beside it is a count the reader has to guess at.
  final double spanM;
  final String spanLabel;
  final double bottomSteelMm2;
  final double topSteelMm2;
  final double widthMm;
  final double depthMm;
  final String caveat;
}

/// The transverse ribs for this panel: how many, and the steel each carries.
///
/// Null when the main rib has no steel to copy, which is a panel that was not
/// designed rather than a panel that needs nothing.
TransverseRib? transverseRibFor({
  required RibSteel mainRib,
  required double mainRibWidthMm,
  required double mainRibDepthMm,
  required double liveLoadKnm2,
  required double spanM,
  String spanLabel = 'the span of the main ribs',
}) {
  if (mainRib.overStressed || !mainRib.asRequiredMm2.isFinite) return null;
  if (mainRibWidthMm <= 0 || mainRibDepthMm <= 0) return null;
  final ribs = transverseRibsFor(liveLoadKnm2: liveLoadKnm2, spanM: spanM);
  return TransverseRib(
    count: ribs.count,
    bottomSteelMm2: mainRib.asRequiredMm2,
    topSteelMm2: mainRib.asRequiredMm2 / 2,
    widthMm: mainRibWidthMm,
    depthMm: mainRibDepthMm,
    caveat: ribs.basis,
    spanM: spanM,
    spanLabel: spanLabel,
  );
}

/// One ribbed panel, designed or refused, in one object.
class RibbedPanelDesign {
  const RibbedPanelDesign({
    required this.dimensions,
    required this.limitFailures,
    required this.branch,
    required this.moments,
    required this.rib,
    required this.topping,
    required this.transverse,
    required this.oneWay,
    this.spanCheck,
    this.bearingMm,
    this.support,
    this.topSteel,
    this.hoggingKNmPerM,
    this.curtailment,
    this.subSlab,
  });

  final RibbedDimensions dimensions;

  /// The figures this panel was held against - the project's, or the defaults
  /// when the project has set none. Carried here so the refusal sentence and
  /// the verification row read the same numbers the design did.
  RibbedLimits get limits => dimensions.limits;

  /// The dimensional limits this panel does not meet. Empty means it meets all
  /// of them; the panel is still designed, because a limit is a code question
  /// the engineer answers, not a crash.
  final List<RibLimitFailure> limitFailures;

  /// The effective span of 6-2-1-1-1 and what it costs the moment, when the
  /// centre-to-centre span is known.
  final RibbedSpanCheck? spanCheck;

  /// The bearing the panel sits on, when it is known. 6-2-2-4 asks for 200 mm.
  final double? bearingMm;

  /// How the panel's ends are held, or null when it has not been entered.
  final RibbedSupportState? support;

  /// The steel over the support, from the hogging case the support state
  /// gives. Null when the panel has no support moment, or no support is known.
  final RibSteel? topSteel;

  /// The hogging moment per metre over the support, or null.
  final double? hoggingKNmPerM;

  /// The rib's bottom bars and where they may stop.
  final RibCurtailment? curtailment;

  /// The sub-slab between two ribs: the topping over the clear width.
  final HollowBlockSubSlab? subSlab;

  /// The two-way branch, when the panel is two-way. Null for a one-way panel.
  final RibbedTwoWayBranch? branch;
  final RibbedTwoWayMoments? moments;
  final RibSteel? rib;
  final ToppingSteel? topping;
  final TransverseRib? transverse;

  /// True when the panel runs in one direction only.
  final bool oneWay;

  /// True when nothing could be designed: a value the panel needs is missing,
  /// the code prints no α/β for its case, or the transverse rib has no main rib
  /// to copy. All three leave the panel without a number a sheet can carry.
  /// Refused when a part is missing, and when a clause or an identified table
  /// stops the design: a panel that cannot be designed shows no figure at all,
  /// so the reason has to reach the screen the same way a missing part does.
  bool get refused =>
      rib == null ||
      topping == null ||
      transverse == null ||
      refusalReason.isNotEmpty;

  /// Everything the sheet must say above the numbers, in the order it matters:
  /// what is not included, what was inferred, and what was interpolated.
  ///
  /// The screen prints these at the top. A caveat under a table is a caveat the
  /// reader has already used the table without.
  List<String> get caveats => [
    if (spanCheck != null) spanCheck!.caveat,
    if (topping != null && topping!.missing.isNotEmpty) topping!.missing,
    if (transverse != null) transverse!.caveat,
    if (moments != null && moments!.interpolated)
      'alpha and beta were interpolated between two printed rows of '
          '${moments!.basis}: the sheet says so because the code prints no '
          'value for this ratio.',
  ];

  /// Why it is refused, in words for the screen. Empty when it is not.
  String get refusalReason {
    if (spanCheck != null && spanCheck!.impossible) return spanCheck!.caveat;
    if (bearingMm != null && bearingMm! < limits.bearingMm) {
      return 'The bearing is ${bearingMm!.toStringAsFixed(0)} mm. 6-2-2-4 '
          'p.6-15 asks for a bearing of at least '
          '${limits.bearingMm.toStringAsFixed(0)} mm, so the panel is not '
          'designed on this one.';
    }
    if (rib != null && topping != null && transverse != null) return '';
    if (rib != null && topping != null && transverse == null) {
      return 'The transverse rib cannot be sized: the main rib it copies has no '
          'steel, because the panel itself was not designed.';
    }
    if (branch != null && !branch!.hasTable) return branch!.refusal ?? '';
    return 'The panel has no design: a dimension or a material it needs is '
        'missing or not positive.';
  }
}

/// The whole ribbed panel: the limits, the branch, the moments, the rib, the
/// topping and the transverse ribs.
///
/// [oneWay] takes the panel down one direction: the moment is the short span's
/// alone and no α/β is read, which is what a panel whose long side is twice the
/// short side or more is.
RibbedPanelDesign ribbedPanelDesign({
  required RibbedDimensions dimensions,
  required double shortSpanM,
  required double longSpanM,
  required double wuKnm2,
  required double liveLoadKnm2,
  required bool flangeComplete,
  required double toppingMm,
  required double coverMm,
  required double barMm,
  required double fcu,
  required double fy,
  required bool oneWay,
  double? ccSpanShortM,
  double? ccSpanLongM,
  List<double> columnWidthsShortMm = const [],
  List<double> columnWidthsLongMm = const [],
  double? bearingMm,
  RibbedSupportState? support,
}) {
  final spanCheck = ccSpanShortM == null
      ? null
      : ribbedSpanCheck(
          clearSpanM: shortSpanM,
          ccSpanM: ccSpanShortM,
          depthMm: dimensions.depthMm,
          columnWidthsMm: columnWidthsShortMm,
        );
  final spanCheckLong = ccSpanLongM == null
      ? null
      : ribbedSpanCheck(
          clearSpanM: longSpanM,
          ccSpanM: ccSpanLongM,
          depthMm: dimensions.depthMm,
          columnWidthsMm: columnWidthsLongMm,
        );
  // The moment is taken on the effective span, not the clear span: the clear
  // span is the smaller of the two and gives the smaller moment.
  final designShortM = spanCheck == null || spanCheck.impossible
      ? shortSpanM
      : spanCheck.effectiveSpanM;
  final designLongM = spanCheckLong == null || spanCheckLong.impossible
      ? longSpanM
      : spanCheckLong.effectiveSpanM;
  final branch = oneWay
      ? null
      : ribbedTwoWayBranch(
          liveLoadKnm2: liveLoadKnm2,
          flangeComplete: flangeComplete,
        );
  final moments = oneWay
      ? null
      : ribbedTwoWayMoments(
          shortSpanM: designShortM,
          longSpanM: designLongM,
          wuKnm2: wuKnm2,
          liveLoadKnm2: liveLoadKnm2,
          flangeComplete: flangeComplete,
          momentCase: SlabMomentCase.simplySupported,
        );
  // One-way: the rib carries the short span's moment on its own.
  final momentPerM = oneWay
      ? wuKnm2 * designShortM * designShortM / 8
      : (moments?.mShortKNmPerM.abs() ?? 0);
  final rib = oneWay || moments != null
      ? ribSteelFor(
          momentKNmPerM: momentPerM,
          ribSpacingM: dimensions.centreSpacingMm / 1000,
          ribWidthMm: dimensions.ribWidthMm,
          depthMm: dimensions.depthMm,
          coverMm: coverMm,
          stirrupMm: dimensions.stirrupMm,
          barMm: barMm,
          fcu: fcu,
          fy: fy,
        )
      : null;
  // The support moment: the case the entered support state gives, and none
  // when the state is not entered. A panel whose support is unknown has no
  // support moment, and the screen names the missing field rather than
  // designing the support on a guess.
  final hoggingCase = support?.hoggingCase;
  final hoggingPerM = hoggingCase == null
      ? null
      : oneWay
      ? wuKnm2 *
            designShortM *
            designShortM *
            slabMomentFactorFor(hoggingCase).factor.abs()
      : ribbedTwoWayMoments(
          shortSpanM: designShortM,
          longSpanM: designLongM,
          wuKnm2: wuKnm2,
          liveLoadKnm2: liveLoadKnm2,
          flangeComplete: flangeComplete,
          momentCase: hoggingCase,
        )?.mShortKNmPerM.abs();
  final topSteel = hoggingPerM == null
      ? null
      : ribSteelFor(
          momentKNmPerM: hoggingPerM,
          ribSpacingM: dimensions.centreSpacingMm / 1000,
          ribWidthMm: dimensions.ribWidthMm,
          depthMm: dimensions.depthMm,
          coverMm: coverMm,
          stirrupMm: dimensions.stirrupMm,
          barMm: barMm,
          fcu: fcu,
          fy: fy,
        );
  final curtailment = rib == null
      ? null
      : ribCurtailment(
          asRequiredMm2: rib.asRequiredMm2,
          barMm: barMm,
          spanMm: designShortM * 1000,
          wuKnm2: wuKnm2,
          ribSpacingM: dimensions.centreSpacingMm / 1000,
          ribWidthMm: dimensions.ribWidthMm,
          depthMm: dimensions.depthMm,
          coverMm: coverMm,
          stirrupMm: dimensions.stirrupMm,
          fy: fy,
          fcu: fcu,
          oneWay: oneWay,
          continuous: support == RibbedSupportState.continuous,
        );
  final subSlab = hollowBlockSubSlabFor(
    clearSpaceMm: dimensions.clearSpaceMm,
    ribWidthMm: dimensions.ribWidthMm,
    toppingMm: toppingMm,
    wuKnm2: wuKnm2,
    coverMm: coverMm,
    barMm: barMm,
    fcu: fcu,
    fy: fy,
  );
  final topping = toppingSteelFor(
    clearBetweenRibsM: dimensions.clearSpaceMm / 1000,
    toppingMm: toppingMm,
    coverMm: coverMm,
    barMm: barMm,
    wuKnm2: wuKnm2,
    fcu: fcu,
    fy: fy,
    momentCase: SlabMomentCase.simplySupported,
  );
  return RibbedPanelDesign(
    dimensions: dimensions,
    limitFailures: dimensions.failures(),
    branch: branch,
    moments: moments,
    rib: rib,
    topping: topping,
    transverse: rib == null
        ? null
        : transverseRibFor(
            mainRib: rib,
            mainRibWidthMm: dimensions.ribWidthMm,
            mainRibDepthMm: dimensions.depthMm,
            liveLoadKnm2: liveLoadKnm2,
            // 6-2-2-2 counts the transverse ribs on the span of the MAIN ribs,
            // and in a one-way panel the ribs run the SHORT way. This passed
            // longSpanM unconditionally, so a one-way slab 5 m by 9 m was
            // counted on 9 m - the span its ribs do not span - and got three
            // ribs where the clause asks for one.
            spanM: oneWay ? shortSpanM : longSpanM,
            spanLabel: oneWay
                ? 'the short span, which is the way the ribs run in a one-way '
                      'panel'
                : 'the long span, which is the way the main ribs run',
          ),
    oneWay: oneWay,
    spanCheck: spanCheck,
    bearingMm: bearingMm,
    support: support,
    topSteel: topSteel,
    hoggingKNmPerM: hoggingPerM,
    curtailment: curtailment,
    subSlab: subSlab,
  );
}
