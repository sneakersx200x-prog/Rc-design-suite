// One bar schedule per element, every one of them built from the numbers the
// element's own engine already produced. Nothing in this file designs anything:
// it takes the steel, the diameter, the spacing and the count that the engine
// chose, and lays them out in the schedule's six columns.
//
// Where an element's engine has no count to give, the row says so in words
// instead of printing a plausible number. Those rows are listed at the end of
// the set, so a reader can see what is missing rather than assume the set is
// complete.
import 'dart:math' as math;

import 'app_state.dart';
import 'bar_schedule.dart';
import 'beam_loads.dart';
import 'building_model.dart';
import 'clear_spacing.dart';
import 'column_engine.dart';
import 'cover_inputs.dart';
import 'development_length.dart';
import 'stair_detailing.dart';
import 'stair_engine.dart';
import 'stair_space.dart';
import 'combined_footing_engine.dart';
import 'footing_engine.dart';
import 'l10n.dart';
import 'pile_cap_engine.dart';
import 'slab_engine.dart';
import 'slab_schedule.dart';
import 'slab_two_way.dart';
import 'wall_engine.dart';
import 'torsion_engine.dart';

/// The lap the column engine adds to a main bar, mm, from its own mainKg
/// expression: his 1040 mm column lap, which is the larger of the two terms
/// there. Named once so the schedule and the quantity cannot drift.
const double columnLapMm = 1040;

/// The splice the code asks of a column bar in tension: 1.3 L_d, item ج on
/// printed 4-58, read at 4x on the 2025 copy ("مساويا 1,3 طول التماسك").
///
/// L_d moves with the bar and with both grades, so all three are arguments: a
/// splice computed on the app's own 30/400 is a splice for another building, and
/// the schedule used to print exactly that. No grades, no splice.
double? columnSpliceMm(
  double barMm, {
  required double? fcu,
  required double? fy,
}) {
  if (fcu == null || fy == null) return null;
  // L_d is the printed table (4-9) on p.4-53 while fy <= 500: its footnote
  // sends Eq [4-66] to fy above 500, and γ_c is now read (1.50, Eq [3-15-a],
  // printed p.3-5), so the two agree - 55.9φ from the equation against 55φ in
  // the table at fcu 25. The 1.3 is not part of L_d: it is the code's factor on
  // the SPLICE where the section holds under twice what is required, item ج on
  // printed 4-58, and a column joint splices every bar at one section.
  final double? ld = lapTableGoverns(fy)
      ? lapLengthTable9Mm(fcu: fcu, fy: fy, diaMm: barMm)
      : developmentLengthMm(
          phiMm: barMm,
          fy: fy,
          fcu: fcu,
          surface: BarSurface.deformed,
        );
  if (ld == null) return null;
  return 1.3 * ld;
}

/// The bend diameter the hook table gives, printed 4-52: 4 phi for steel 240,
/// 6 phi for high-grade steel from 6 to 25 mm, 8 phi at 25 mm and above. All the
/// steel in these schedules is high grade. It is a diameter, so the radius is
/// D/2.
///
/// The rule itself lives in development_length.dart, because the stair module
/// needs it too and drew 4 phi on its own for a while. One function, one answer.
double bendDiameterMm(double phiMm) =>
    bendDiameterFor(phiMm: phiMm, fy: kStirrupFyMpa);

/// The developed length of one quarter-turn bend along the bar's centreline, at
/// the bend diameter of the table on printed 4-52: a quarter of a turn of radius
/// (D + phi) / 2. Taken as a quarter turn for every hook, which is what a 90
/// degree hook develops and less than a 135 degree one.
double hookBendMm(double phiMm) =>
    math.pi / 2 * (bendDiameterMm(phiMm) / 2 + phiMm / 2);

/// A closed link's cut length, mm: two sides each way inside the cover, plus a
/// 10 d hook at each end (never under 75 mm), plus the quarter turn of each
/// hook. The 10 d tail is the rule the column engine already uses for its
/// stirrup length; the bend is the table on printed 4-52. A cut that leaves the
/// bend out is a link that does not close on its cover.
double closedLinkCutMm({
  required double widthMm,
  required double depthMm,
  required double coverMm,
  required double linkDiaMm,
}) =>
    2 * ((widthMm - 2 * coverMm) + (depthMm - 2 * coverMm)) +
    2 * math.max(10 * linkDiaMm, 75) +
    2 * hookBendMm(linkDiaMm);

// ---------------------------------------------------------------------------
// Clause 7-3-3-1 item ب for every element
// ---------------------------------------------------------------------------

/// The nominal maximum aggregate the project holds, mm, or null when it holds
/// none.
///
/// The check this feeds asks whether the bars of a finished design leave a gap
/// wide enough for the stone that goes into this concrete, so the stone is the
/// project's own. The cover screen's 20 mm is a placeholder for a field nobody
/// has filled, and a spacing checked against it is a spacing about another
/// building: no default here.
double? projectAggregateMm() {
  final p = AppState.instance.project;
  // No project open is the demo building, and the app's own values are what
  // every other screen designs it from - the same 20 mm the cover screen shows.
  if (p == null) return coverInputsFromAppState().aggregateSizeMm;
  final mm = p.value<num>('cover', 'aggregateSize')?.toDouble();
  if (mm == null || mm <= 0) return null;
  return mm;
}

/// The schedule an element gets when the project holds no aggregate size: the
/// row names the input rather than printing a set of bars whose spacing was
/// never checked.
ElementSchedule noAggregateSchedule(
  String code,
  String kind,
  String basis,
) => ElementSchedule(
  code: code,
  kind: tr(kind),
  basis: basis,
  gap: GapKind.noProjectInput,
  rows: [
    BarScheduleRow.uncounted(
      mark: '$code-0',
      role: 'all bars',
      gap: GapKind.noProjectInput,
      cannotCount:
          'Not entered: the nominal maximum aggregate size (Inputs → Cover → '
          'aggregate size). cl. 7-3-3-1 item ب asks for a clear gap of at least '
          'one and a half times the aggregate, and the aggregate is this '
          'project\'s own, so no bar is printed until it is entered. A row '
          'checked against a 20 mm default would be a row about another '
          'building.',
    ),
  ],
);

/// The clause line an element prints when its own steel pours, and the row it
/// gets when it does not.
///
/// [moves] are the layouts a designer can reach - a larger bar at the same
/// area, then two layers - each with the effective depth it leaves. The row is
/// FAIL either way, because the steel as detailed cannot be poured; what
/// changes is whether the row can name a way out and what it costs in d.
/// One bar row of an element, its clause check, and - for a mesh - the steel it
/// carries per metre, which is the area a move has to hold.
class ClearSpacingRow {
  const ClearSpacingRow({
    required this.what,
    required this.check,
    this.asPerMetreMm2 = 0,
  });
  final String what;
  final ClearSpacingCheck check;
  final double asPerMetreMm2;
}

/// A clear-spacing verdict in the page's language.
///
/// The sentence is built from two templates - the verdict and its numbers - so
/// the Arabic page prints Arabic words with the numbers in their slots, instead
/// of an English verdict carrying Arabic numbers inside it.
String clearSpacingLineText(ClearSpacingCheck c) =>
    trf(c.lineTemplate, <String>[trf(c.numbersTemplate, c.numberArgs)]);

({String note, BarScheduleRow? failRow}) clearSpacingVerdict({
  required String code,
  required String element,
  required List<ClearSpacingRow> rows,
  required List<ClearSpacingMove> moves,
  required String dependent,
}) {
  if (rows.isEmpty) {
    return (
      note: trf(
        '{0}: no bar in this schedule is at centres, so cl. 7-3-3-1 '
        'item ب has no row to check.',
        [sym(element)],
      ),
      failRow: null,
    );
  }
  var worst = rows.first;
  for (final r in rows) {
    if (r.check.clearMm - r.check.requirement.requiredMm <
        worst.check.clearMm - worst.check.requirement.requiredMm) {
      worst = r;
    }
  }
  if (worst.check.pass) {
    return (
      note: trf('{0}: {1} - {2}.', [
        sym(element),
        sym(worst.what),
        clearSpacingLineText(worst.check),
      ]),
      failRow: null,
    );
  }
  final way = moves.isEmpty
      ? 'No larger bar and no second layer makes it pour at this section: the '
            'element itself has to change.'
      : 'The moves: ${moves.map((m) => m.line).join('; ')}. Each of them '
            'changes d, so $dependent has to be read again at the new one: '
            'this row does not take the move for him.';
  return (
    note: trf('{0}: {1} - {2}.', [
      sym(element),
      sym(worst.what),
      clearSpacingLineText(worst.check),
    ]),
    failRow: BarScheduleRow.uncounted(
      mark: '$code-SP',
      role: 'clear spacing, cl. 7-3-3-1 ب',
      cannotCount: trf('{0} {1}. {2}', [
        sym(worst.what),
        clearSpacingLineText(worst.check),
        sym(way),
      ]),
    ),
  );
}

// ---------------------------------------------------------------------------
// Slab panel
// ---------------------------------------------------------------------------

/// The slab's own schedule, moved into the shared row type. The numbers are
/// the ones [slabBarSchedule] produces: the drawing, the panel's total and this
/// row set all read the same source.
ElementSchedule slabElementSchedule(
  TwoWayDesign d, {
  String code = '',
  double coverMm = 20,

  /// The project's own nominal maximum aggregate, mm. Null - the default - is a
  /// project that holds none, and the panel then gets a row that names it
  /// instead of a schedule whose spacing was never checked.
  double? nominalMaxAggMm,
}) {
  // The grade the panel was designed on, from the design itself.
  final rows = slabBarSchedule(d);
  final id = code;
  if (nominalMaxAggMm == null) {
    return noAggregateSchedule(
      id.isEmpty ? 'S' : id,
      'Slab',
      trf('per panel, {0} × {1} m', [
        sym(d.shortSpan.toStringAsFixed(2)),
        sym(d.longSpan.toStringAsFixed(2)),
      ]),
    );
  }
  final spacingRows = <ClearSpacingRow>[];
  for (final r in rows) {
    if (r.bar.spacingMm <= 0) continue;
    spacingRows.add(
      ClearSpacingRow(
        what:
            '${r.mark}, ${r.role}, Ø${r.bar.diameter.toStringAsFixed(0)} at '
            '${r.bar.spacingMm.toStringAsFixed(0)} mm',
        asPerMetreMm2: r.bar.providedMm2 > 0
            ? r.bar.providedMm2
            : 1000 * barAreaMm2(r.bar.diameter) / r.bar.spacingMm,
        check: ClearSpacingCheck(
          clearMm: meshClearMm(
            spacingMm: r.bar.spacingMm,
            diaMm: r.bar.diameter,
          ),
          barMm: r.bar.diameter,
          aggregateMm: nominalMaxAggMm,
        ),
      ),
    );
  }
  // The mesh's own steel per metre at the governing pitch, so a move can be
  // counted at the same area: the bar the panel has, in fewer of them.
  final tightest = spacingRows.isEmpty
      ? null
      : spacingRows.reduce(
          (a, b) =>
              a.check.clearMm - a.check.requirement.requiredMm <
                  b.check.clearMm - b.check.requirement.requiredMm
              ? a
              : b,
        );
  final moves = tightest == null
      ? const <ClearSpacingMove>[]
      : meshMoves(
          asPerMetreMm2: tightest.asPerMetreMm2,
          thicknessMm: d.thickness,
          coverMm: coverMm,
          aggregateMm: nominalMaxAggMm,
          ladder: const [10, 12, 16, 20, 25, 32],
          fromBarMm: tightest.check.barMm,
        );
  final verdict = clearSpacingVerdict(
    code: id.isEmpty ? 'S' : id,
    element: tr('the panel'),
    rows: spacingRows,
    moves: moves,
    dependent: 'the panel\'s flexure and its d',
  );
  return ElementSchedule(
    code: id.isEmpty ? 'S' : id,
    kind: tr('Slab'),
    basis: trf('per panel, {0} × {1} m, {2} mm thick', [
      sym(d.shortSpan.toStringAsFixed(2)),
      sym(d.longSpan.toStringAsFixed(2)),
      sym(d.thickness.toStringAsFixed(0)),
    ]),
    rows: [
      for (final r in rows)
        BarScheduleRow(
          mark: id.isEmpty ? r.mark : '$id-${r.mark}',
          role: r.role,
          diameterMm: r.bar.diameter,
          spacingMm: r.bar.spacingMm,
          shape: switch (r.shape) {
            BarShape.straight => ScheduleShape.straight,
            BarShape.hookedOne => ScheduleShape.hookedOne,
            BarShape.hookedBoth => ScheduleShape.hookedBoth,
          },
          cutMm: r.cutMm,
          count: r.number,
          rule: '${r.rule} (${r.ruleSource})',
        ),
      if (verdict.failRow case final fail?) fail,
    ],
    notes: [
      verdict.note,
      tr(
        'The top marks are two strips, one at each support the bars serve, so '
        'the count of a top row is the strip count times two.',
      ),
      // The crack check of cl. 4-3-2-2, on the service moments this panel now
      // carries. It refuses by name until the panel's exposure section and Ec
      // are held, which is the state of every slab today: the schedule says so
      // instead of leaving the row silent.
      d.crackLine(),
    ],
  );
}

// ---------------------------------------------------------------------------
// Beam
// ---------------------------------------------------------------------------

/// A beam line's schedule, one element per span: the sagging bars, the top bars
/// over the support and the links, all of them the design's own numbers.
///
/// The bar lengths carry the code's end anchorage where it fits the column, and
/// say so where it does not: L_d + 0.30d past the critical section, cl. 4-2-5-3
/// on printed 4-54. The app has no hook detail read yet, so a bar that needs one
/// carries the number and the REVIEW rather than a length longer than its
/// column.
List<ElementSchedule> beamElementSchedules(
  BuildingModel model,
  BeamLine line,
  BeamLineDesign lineDesign, {

  /// The cover the section was measured with.
  ///
  /// Null - the ordinary case - takes it from the design's own inputs, which
  /// carry the cover card's beam field. It used to default to 25 here, so a
  /// project that states 30 had its bars laid out in a web 5 mm wider than the
  /// one the design measured: the layer count said one line where the section
  /// holds two, and the closed link was cut for a cover the drawing does not
  /// show.
  double? coverMm,

  /// The nominal maximum aggregate, mm, that the in-row clear spacing is
  /// checked against: cl. 7-3-3-1 item ب on printed p.7-6 asks for
  /// max(phi, 1.5 D) clear between single bars.
  ///
  /// Null is a project that holds no aggregate size, and the line then gets a
  /// row that names the missing input instead of a schedule. This parameter
  /// used to default to 20 mm, which is the aggregate screen's placeholder and
  /// not this project's stone, so every beam in the app was checked against a
  /// number nobody had entered.
  double? nominalMaxAggMm,

  /// The line's torsion design, when it carries any. Without it the schedule is
  /// the bending and shear steel only - which is what every beam in the app used
  /// to print, because nothing passed a torque to the design at all. The two
  /// torsion marks exist in lib/bar_schedule.dart and no schedule read them.
  TorsionDesign? torsion,
}) {
  final d = lineDesign.design;
  // The design's own cover, from the card, when the caller did not name one.
  final cover = coverMm ?? lineDesign.inputs.coverMm;
  final out = <ElementSchedule>[];
  if (nominalMaxAggMm == null) {
    for (var i = 0; i < line.beams.length; i++) {
      out.add(
        noAggregateSchedule(
          '${line.name}-${i + 1}',
          'Beam',
          trf('per span, {0} m, on line {1}', [
            sym(line.beams[i].spanM.toStringAsFixed(2)),
            sym(line.name),
          ]),
        ),
      );
    }
    return out;
  }
  for (var i = 0; i < line.beams.length; i++) {
    final span = line.beams[i].spanM;
    final spanMm = span * 1000;
    final code = '${line.name}-${i + 1}';
    final rows = <BarScheduleRow>[];

    // The rule is a length, and it is 4-2-5-3 item أ, printed 4-54:
    // a bar extends not less than (L_d + 0.30d) measured from the critical
    // section where its maximum stress occurs, and the strap from the bar's end
    // back to the section where it is no longer required is not less than the
    // greater of d and (0.3d + 10 phi).
    //
    // The critical section is the support face. The bars here stop at the
    // support axis, so what a bar has beyond the critical section is half the
    // column. The strap needs the moment diagram - the section where the bar is
    // no longer required - which the app does not carry, so that limb is stated
    // as a gap rather than guessed.
    ({double cut, String note}) anchored(
      double phi,
      double dEff,
      String steel, {
      required bool overSupport,
    }) {
      // The design's own two grades, not the app's 30/400. A bond length goes
      // with fy and against sqrt(fcu), so a C40/500 line printed the length a
      // C30/400 line would need, and the number stood beside a bar the design
      // had chosen for a concrete it was not built of.
      final ld = developmentLengthMm(
        phiMm: phi,
        fy: lineDesign.inputs.fy,
        fcu: lineDesign.inputs.fcu,
        surface: BarSurface.deformed,
      );
      final need = ld + 0.3 * dEff;
      final strap = math.max(dEff, 0.3 * dEff + 10 * phi);
      final columnMm = lineDesign.inputs.columnWidthM * 1000;
      // A bottom bar ends at the support axis: half the column past the face.
      // A top bar runs the whole span over the support, so it has the span.
      final have = overSupport ? spanMm : columnMm / 2;
      final short = need - have;
      // A hook is the answer someone reaches for first. It is not the answer:
      // alpha 0.75 cuts the bond length, and the bar still has to reach 0.30d
      // past the face, which the detail's half column does not do.
      final hookedNeed = 0.75 * ld + 0.3 * dEff;
      final hookedShort = hookedNeed - have;
      final rule =
          '4-2-5-3 item أ, printed 4-54: L_d + 0.30d = '
          '${need.toStringAsFixed(0)} mm past the critical section at the support face';
      return (
        cut: spanMm,
        note: short > 0
            ? '$steel; the span. $rule, and the detail stops the bar at the axis with '
                  '${have.toStringAsFixed(0)} mm, so it has to run a further '
                  '${short.toStringAsFixed(0)} mm past the axis, ${need.toStringAsFixed(0)} mm '
                  'past the face in all. The L_d behind it is the multiple in the TRANSCRIBED '
                  'table 4-9, which takes eta only and neither alpha nor beta, so applying '
                  'those would shorten the number. A '
                  'hook does not close it: at alpha 0.75 the same rule '
                  'needs ${hookedNeed.toStringAsFixed(0)} mm, still '
                  '${hookedShort.toStringAsFixed(0)} mm more than the detail has. The strap of '
                  '${strap.toStringAsFixed(0)} mm from the bar\'s end to where it is no longer '
                  'required needs the moment diagram the app does not carry. REVIEW'
            : '$steel; the span. $rule, and the bar has ${have.toStringAsFixed(0)} mm: clears it '
                  'by ${(-short).toStringAsFixed(0)} mm. The strap of '
                  '${strap.toStringAsFixed(0)} mm from the bar\'s end to where it is no longer '
                  'required needs the moment diagram the app does not carry: gap',
      );
    }

    // The call comes from the one function that works out its own rows, with
    // the diameters his sheet lists for this layer.
    final bottom = beamBarLayout(
      requiredMm2: d.asPosMm2,
      widthMm: d.widthMm > 0 ? d.widthMm : model.beamWidthM * 1000,
      coverMm: cover,
      // The link the design actually produced, not a constant: the links stand
      // inside the cover, so an 8 mm link leaves 184 mm of clear width in a
      // 250 mm web and a 10 mm link leaves 180 - and that 4 mm decides whether
      // a fifth bar stands in the row.
      stirrupMm: d.stirrupBarMm > 0 ? d.stirrupBarMm : hisBeamStirrupMm,
      nominalMaxAggMm: nominalMaxAggMm,
      sheetMm: [beamBottomBarMmFromAppState()],
    );
    rows.add(
      !bottom.counted
          ? BarScheduleRow.uncounted(
              mark: '$code-B1',
              role: 'bottom',
              cannotCount: bottom.cannotCount!,
            )
          : () {
              final a = anchored(
                bottom.diameterMm,
                d.dBottomMm,
                'the design\'s sagging steel, ${d.asPosMm2.toStringAsFixed(0)} mm²',
                overSupport: false,
              );
              return BarScheduleRow(
                mark: '$code-B1',
                role: 'bottom',
                diameterMm: bottom.diameterMm,
                cutMm: a.cut,
                count: bottom.count,
                shape: ScheduleShape.straight,
                rule: '${a.note} ${_layoutNote(bottom)}',
              );
            }(),
    );

    final top = beamBarLayout(
      requiredMm2: d.asNegMm2 > d.asMinMm2 ? d.asNegMm2 : d.asMinMm2,
      widthMm: d.widthMm > 0 ? d.widthMm : model.beamWidthM * 1000,
      coverMm: cover,
      stirrupMm: d.stirrupBarMm > 0 ? d.stirrupBarMm : hisBeamStirrupMm,
      nominalMaxAggMm: nominalMaxAggMm,
      sheetMm: [beamTopBarMmFromAppState()],
    );
    rows.add(
      !top.counted
          ? BarScheduleRow.uncounted(
              mark: '$code-T1',
              role: 'top over the support',
              cannotCount: top.cannotCount!,
            )
          : () {
              final a = anchored(
                top.diameterMm,
                d.dTopMm,
                d.asNegMm2 > d.asMinMm2
                    ? 'the design\'s hogging steel, ${d.asNegMm2.toStringAsFixed(0)} mm²'
                    : 'As,min governs at ${d.asMinMm2.toStringAsFixed(0)} mm², the design\'s '
                          'hogging steel being ${d.asNegMm2.toStringAsFixed(0)} mm²',
                overSupport: true,
              );
              return BarScheduleRow(
                mark: '$code-T1',
                role: 'top over the support',
                diameterMm: top.diameterMm,
                cutMm: a.cut,
                count: top.count,
                shape: ScheduleShape.straight,
                rule: '${a.note} ${_layoutNote(top)}',
              );
            }(),
    );

    // cl 6-3-1-9 (5) and (6): the side-face bars of a deep beam. The engine
    // computed them and nothing printed them, so the bar list left them out
    // and the drawing did not show them. A row that names the clause is better
    // than a number nobody sees; the drawing is the next step.
    if (d.sideBarsPerFace > 0 && d.sideBarDiaMm > 0) {
      final perFace = d.sideBarsPerFace;
      rows.add(
        BarScheduleRow(
          mark: '$code-SD1',
          role: 'side face, ${perFace.toStringAsFixed(0)} per face at '
              '${d.sideBarSpacingMm.toStringAsFixed(0)} mm centres',
          diameterMm: d.sideBarDiaMm,
          cutMm: spanMm,
          count: (perFace * 2).round(),
          spacingMm: d.sideBarSpacingMm,
          shape: ScheduleShape.straight,
          rule:
              'cl 6-3-1-9 (5) and (6): side bars at 300 mm or closer, of a '
              'diameter at least sqrt(S_b b / f_y) = '
              '${d.sideBarDiaMm.toStringAsFixed(1)} mm; the count is what the '
              'depth gives at that spacing, both faces',
        ),
      );
    }

    final spacing = d.stirrupSpacingMm;
    // No spacing means no row used to be added at all, so a footing whose
    // links the design did not detail lost its link row and looked like a
    // footing with no links rather than one nobody counted.
    if (!(spacing > 0 && d.stirrupBarMm > 0)) {
      rows.add(
        BarScheduleRow.uncounted(
          mark: 'LINKS',
          role: 'links',
          cannotCount:
              'the design gave no link spacing for this footing, so there is '
              'no link layout to schedule',
        ),
      );
    }
    if (spacing > 0 && d.stirrupBarMm > 0) {
      final positions = (spanMm / spacing).ceil() + 1;
      // A four-branch web is detailed as two closed links at each position, so
      // the schedule counts link units, not positions: the design gives the
      // branches, and this is how the branches are bought.
      final perPosition = (d.stirrupLegs / 2).ceil();
      final links = positions * perPosition;
      rows.add(
        BarScheduleRow(
          mark: '$code-S1',
          role: 'links',
          diameterMm: d.stirrupBarMm,
          cutMm: closedLinkCutMm(
            widthMm: d.widthMm > 0 ? d.widthMm : model.beamWidthM * 1000,
            depthMm: d.depthMm > 0 ? d.depthMm : model.beamDepthM * 1000,
            coverMm: cover,
            linkDiaMm: d.stirrupBarMm,
          ),
          count: links,
          shape: ScheduleShape.closedLink,
          rule:
              'the design\'s ${d.stirrupLegs.toStringAsFixed(0)} branches '
              'T${d.stirrupBarMm.toStringAsFixed(0)} at ${spacing.toStringAsFixed(0)} mm: span over '
              'spacing plus one gives $positions positions, times $perPosition link unit(s) a '
              'position because a web of ${d.widthMm.toStringAsFixed(0)} mm carries '
              '${d.stirrupLegs.toStringAsFixed(0)} branches as closed links',
        ),
      );
    } else {
      rows.add(
        BarScheduleRow.uncounted(
          mark: '$code-S1',
          role: 'links',
          cannotCount: 'the shear design produced no link spacing, so there is no link count',
        ),
      );
    }

    // The torsion detail, when the line carries any: the closed stirrup with
    // its 135 degree hooks, and the longitudinal bars around the perimeter.
    // Two marks of their own, because a bar added for torsion is checked
    // against a different limit from the bending steel and is not merged into
    // it - and because a schedule that leaves them out draws a beam that cannot
    // carry the torque it was designed for.
    final ts = torsion?.steel;
    if (ts != null) {
      rows.add(
        BarScheduleRow(
          mark: '$code-S2',
          role: 'torsion links',
          diameterMm: ts.stirrupBarMm,
          spacingMm: ts.spacingMm,
          shape: ScheduleShape.closedLink,
          cutMm: closedLinkCutMm(
            widthMm: d.widthMm > 0 ? d.widthMm : model.beamWidthM * 1000,
            depthMm: d.depthMm > 0 ? d.depthMm : model.beamDepthM * 1000,
            coverMm: cover,
            linkDiaMm: ts.stirrupBarMm,
          ),
          count: ts.stirrupCount.round(),
          rule: trf(
            'torsion: the closed link carries A_str/s of {0} mm2/mm provided '
            'against {1} required, at {2} mm centres',
            [
              sym(ts.providedAstrMm2PerMm.toStringAsFixed(4)),
              sym(ts.asvTotalMm2PerMm.toStringAsFixed(4)),
              sym(ts.spacingMm.toStringAsFixed(0)),
            ],
          ),
        ),
      );
      rows.add(
        BarScheduleRow(
          mark: '$code-T2',
          role: 'torsion bars',
          diameterMm: ts.longBarMm,
          shape: ScheduleShape.straight,
          cutMm: ts.longBarLengthM * 1000,
          count: ts.longBarCount.round(),
          rule: trf(
            'torsion: {0} mm2 of longitudinal steel around the perimeter against '
            '{1} mm2 required, at no more than {2} mm apart',
            [
              sym(ts.providedAslMm2.toStringAsFixed(0)),
              sym(ts.aslMm2.toStringAsFixed(0)),
              sym(ts.perimeterSpacingMm.toStringAsFixed(0)),
            ],
          ),
        ),
      );
    }

    out.add(
      ElementSchedule(
        code: code,
        kind: tr('Beam'),
        basis: trf('per span, {0} m, on line {1}', [
          sym(span.toStringAsFixed(2)),
          line.name,
        ]),
        rows: rows,
        notes: [
          trf(
            'Link length: two sides each way inside a {0} mm cover, plus a 10 d hook at '
            'each end, the same rule the column engine uses for its stirrups, plus the '
            'quarter turn of each hook at the bend diameter the hook table on printed '
            '4-52 gives for the bar: 6 phi under 25 mm, 8 phi at 25 mm and above.',
            [sym(cover.toStringAsFixed(0))],
          ),
          tr(
            'Every bond length here is above the floor the same chapter sets for a deformed '
            'bar in 4-2-5-1, printed 4-51, the greater of 40 phi and 300 mm, so the floor governs no '
            'row on this page. The same page allows a bond length in a flexural member to be '
            'shortened in the ratio of steel required to steel provided, and no such credit '
            'is taken on any row.',
          ),
        ],
      ),
    );
  }
  return out;
}

// ---------------------------------------------------------------------------
// Column
// ---------------------------------------------------------------------------

/// How many crossties a column section carries at each link position, from the
/// column engine's own rule: one for more than six bars, a second from twelve.
int crosstiesPerPosition(ColumnGroupResult g) =>
    (g.barCount > 6 ? 1 : 0) + (g.barCount >= 12 ? 1 : 0);

/// One column group: its main bars and its links, per column of the group.
ElementSchedule columnElementSchedule(
  ColumnGroupResult g, {
  double? fcu,
  double? fy,
  double coverMm = 25,
  double? nominalMaxAggMm,
}) {
  final base = _columnSchedule(g, fcu: fcu, fy: fy);
  final code = g.code;
  if (nominalMaxAggMm == null) {
    return noAggregateSchedule(code, 'Column', base.basis);
  }
  // The bars round a face: the group's own count on each face, inside the cover
  // and the link it already carries.
  final rows = <ClearSpacingRow>[
    for (final face in [
      (label: 'along b', widthMm: g.bMm, bars: g.barsPerFaceB),
      (label: 'along h', widthMm: g.hMm, bars: g.barsPerFaceH),
    ])
      if (face.bars >= 2)
        ClearSpacingRow(
          what:
              '${face.label}, ${face.bars} Ø${g.barDiaMm.toStringAsFixed(0)} on a '
              '${face.widthMm.toStringAsFixed(0)} mm face',
          check: ClearSpacingCheck(
            clearMm: rowClearMm(
              widthMm: face.widthMm,
              coverMm: coverMm,
              linkMm: g.stirrupDiaMm,
              diaMm: g.barDiaMm,
              bars: face.bars,
            ),
            barMm: g.barDiaMm,
            aggregateMm: nominalMaxAggMm,
          ),
        ),
  ];
  // A column's moves are a bar call, not a mesh: a larger diameter carries the
  // same area in fewer bars round the face, and a second layer halves the count
  // on the face and puts the outer steel one bar plus the clause's gap deeper.
  // A column's moves are a bar call, not a mesh: a larger diameter carries the
  // same area in fewer bars round the face, and a second layer halves the count
  // on the face and puts the outer steel one bar plus the clause's gap deeper.
  final moves = <ClearSpacingMove>[];
  for (final faceMm in [g.bMm, g.hMm]) {
    for (final m in faceMoves(
      asTotalMm2: g.asProvidedMm2,
      faceMm: faceMm,
      sectionMm: g.hMm,
      coverMm: coverMm,
      linkMm: g.stirrupDiaMm,
      aggregateMm: nominalMaxAggMm,
      ladder: const [16, 20, 25, 32],
      fromBarMm: g.barDiaMm,
    )) {
      if (moves.any((e) => e.barMm == m.barMm && e.layers == m.layers)) {
        continue;
      }
      moves.add(m);
    }
  }
  final verdict = clearSpacingVerdict(
    code: code,
    element: tr('the column'),
    rows: rows,
    moves: moves,
    dependent: 'the column\'s capacity and its slenderness',
  );
  return ElementSchedule(
    code: base.code,
    kind: base.kind,
    basis: base.basis,
    gap: base.gap,
    elements: base.elements,
    rows: [...base.rows, if (verdict.failRow case final fail?) fail],
    notes: [verdict.note, ...base.notes],
  );
}

ElementSchedule _columnSchedule(
  ColumnGroupResult g, {
  double? fcu,
  double? fy,
}) => ElementSchedule(
  code: g.code,
  kind: tr('Column'),
  basis: trf('per column, {0} × {1} mm, {2} m of height', [
    sym(g.bMm.toStringAsFixed(0)),
    sym(g.hMm.toStringAsFixed(0)),
    sym(g.groupHeightM.toStringAsFixed(2)),
  ]),
  rows: [
    BarScheduleRow(
      mark: '${g.code}-M',
      role: 'main',
      diameterMm: g.barDiaMm,
      // The sheet computes no column lap: its Lap column (J on Schedules) is a
      // dash in all twelve column rows. The cut is the column height, and the
      // engine's own 1040 mm a bar is a quantity expression, not a clause.
      cutMm: g.groupHeightM * 1000,
      count: g.barCount,
      shape: ScheduleShape.straight,
      rule:
          'the group\'s own bar count and diameter; the height plus the engine\'s '
          '${g.groupHeightM.toStringAsFixed(2)} m height, no lap: the sheet computes no column '
          'lap, its Lap column (J on Schedules) being a dash in all twelve column rows. The '
          'engine\'s own mainKg adds ${columnLapMm.toStringAsFixed(0)} mm a bar from a quantity '
          'expression, not a clause, so this row is under the engine by that much',
    ),
    BarScheduleRow(
      mark: '${g.code}-S',
      role: 'links',
      diameterMm: g.stirrupDiaMm,
      cutMm: g.stirrupLengthM * 1000,
      count: g.stirrupCount,
      shape: ScheduleShape.closedLink,
      rule:
          'the group\'s own link count, cut length and diameter, from its confinement '
          'length and the two spacings',
    ),
    // The sheet computes no column lap - its Lap column (J on Schedules) is a
    // dash in all twelve column rows - but the column is not one storey. Its
    // height in Columns!M10 is h_gf + (floors - 1) x h_fl = 3.5 + 2 x 3.0, so it
    // is continuous over three storeys and cast storey by storey. His schedule
    // computes the splice at every joint: column J of rows 41 to 64 reads 1040
    // mm and the sheet counts two laps a bar. The row reads that cell; when no
    // file is open there is no row here at all, because a proposed length is not
    // his and a silent one is worse.
    // The splice is the code's, and it moves with the bar: 1.3 L_d in tension,
    // item ج on printed 4-58. The sheet carries one 1040 mm for every diameter,
    // which is the code's answer at φ16 and wrong at every other size, so the
    // row computes it per group instead of copying the cell.
    // No grades, no splice: the row is left out rather than printed at a grade
    // the project never entered.
    if (columnSpliceMm(g.barDiaMm, fcu: fcu, fy: fy) case final splice?)
      BarScheduleRow(
        mark: '${g.code}-LP',
        role: 'column splice',
        diameterMm: g.barDiaMm,
        cutMm: 2 * splice,
        count: g.barCount,
        shape: ScheduleShape.straight,
        rule: trf(
          'a LAP splice at each casting joint, two laps a bar: 1.3 L_d from 4-2-5-4-1 item c on '
          'printed 4-58, computed at this group\'s own φ{0}. L_d at φ{0}, fcu 30 and fy 400 is '
          '{1} mm, so the splice is {2} mm and the two laps are {3} mm of bar. The sheet carries '
          'one 1040 mm for every diameter, which is this same rule at φ16 only',
          [
            sym(g.barDiaMm.toStringAsFixed(0)),
            sym((splice / 1.3).toStringAsFixed(0)),
            sym(splice.toStringAsFixed(0)),
            sym((2 * splice).toStringAsFixed(0)),
          ],
        ),
      ),
    // A closed link turns a quarter at each hook, and the engine's stirrup
    // length has no bend in it. The bend is real steel, so it is carried as its
    // own row rather than folded into a cut length the engine owns: the
    // millimetres missing are printed, and the engine is where they belong.
    BarScheduleRow(
      mark: '${g.code}-SB',
      role: 'link bend',
      diameterMm: g.stirrupDiaMm,
      cutMm: 2 * hookBendMm(g.stirrupDiaMm),
      count: g.stirrupCount,
      shape: ScheduleShape.hookedBoth,
      rule:
          'the quarter turn at each hook of the link, at the bend diameter the table on '
          'printed 4-52 gives, which the engine\'s stirrup length leaves out: '
          '${(2 * hookBendMm(g.stirrupDiaMm)).toStringAsFixed(0)} mm a link. This row carries '
          'it so the steel is in the total; the engine is where the length is computed, so '
          'the gap is closed there, not here',
    ),
    // The same class of row as a beam's links: the engine carries crosstie steel
    // as a factor on the link weight, one crosstie for a section of more than six
    // bars and a second from twelve, at 0.6 of a link's length. It is a count, so
    // it is printed as one rather than left inside a weight.
    if (crosstiesPerPosition(g) > 0)
      BarScheduleRow(
        mark: '${g.code}-C',
        role: 'crossties',
        diameterMm: g.stirrupDiaMm,
        // 0.6 of a link for the straight run, plus the 10 d hook the links
        // already use at each end, plus the quarter turn of each hook at the
        // bend diameter the table on printed 4-52 gives.
        cutMm:
            0.6 * g.stirrupLengthM * 1000 +
            2 * math.max(10 * g.stirrupDiaMm, 75) +
            2 * hookBendMm(g.stirrupDiaMm),
        count: g.stirrupCount * crosstiesPerPosition(g),
        shape: ScheduleShape.hookedBoth,
        rule:
            'the engine\'s own crosstie rule: ${crosstiesPerPosition(g)} a position for '
            '${g.barCount} bars, 0.6 of a link\'s length plus a 10 d hook at each end, over '
            'the same ${g.stirrupCount} positions. The hook is the app\'s own link rule, not '
            'a clause read on this branch; the bend diameter is the table on printed 4-52',
      ),
  ],
  notes: [
    trf(
      'The count is one column of this group: {0} bars on one face and {1} on the other, '
      '{2} in all.',
      [
        sym('${g.barsPerFaceB}'),
        sym('${g.barsPerFaceH}'),
        sym('${g.barCount}'),
      ],
    ),
  ],
);

// ---------------------------------------------------------------------------
// Isolated footing
// ---------------------------------------------------------------------------

/// One footing: the two mesh directions and the dowels, all from the footing
/// engine's own numbers, with the equation that governed its depth on the
/// element so a reader can see which punching clause the thickness answers.

/// The spacing the band's own steel needs, mm: the bar area over the steel per
/// metre the band carries.
ElementSchedule footingElementSchedule(
  FootingsConfig c,
  FootingResult f, {
  double? nominalMaxAggMm,
}) {
  if (nominalMaxAggMm == null) {
    return noAggregateSchedule(
      f.code,
      'Footing',
      trf('per footing, {0} × {1} m', [
        sym(f.sizeBM.toStringAsFixed(2)),
        sym(f.sizeLM.toStringAsFixed(2)),
      ]),
    );
  }
  final base = _footingSchedule(c, f);
  // Every direction the footing pours, at the pitch it is actually laid at: the
  // band is tighter than the edges, so it is the band that governs.
  final rows = <ClearSpacingRow>[
    for (final dir in [
      (
        label: 'B direction',
        spacingMm: f.hasBandB ? f.bandEdgeSpacingBMm : f.spacingB,
        asPerMetreMm2: f.asB / math.max(f.sizeBM, 1e-9),
      ),
      (
        label: 'L direction',
        spacingMm: f.hasBandL ? f.bandEdgeSpacingLMm : f.spacingL,
        asPerMetreMm2: f.asL / math.max(f.sizeLM, 1e-9),
      ),
      if (f.hasBandB)
        (
          label: 'central band, B direction',
          spacingMm: f.bandSpacingBMm,
          asPerMetreMm2: f.bandSteelBMm2 / math.max(f.bandWidthBMm, 1e-9),
        ),
      if (f.hasBandL)
        (
          label: 'central band, L direction',
          spacingMm: f.bandSpacingLMm,
          asPerMetreMm2: f.bandSteelLMm2 / math.max(f.bandWidthLMm, 1e-9),
        ),
    ])
      if (dir.spacingMm > 0)
        ClearSpacingRow(
          what:
              '${dir.label}, Ø${f.footingBarMm.toStringAsFixed(0)} at '
              '${dir.spacingMm.toStringAsFixed(0)} mm',
          asPerMetreMm2: dir.asPerMetreMm2,
          check: ClearSpacingCheck(
            clearMm: meshClearMm(
              spacingMm: dir.spacingMm,
              diaMm: f.footingBarMm,
            ),
            barMm: f.footingBarMm,
            aggregateMm: nominalMaxAggMm,
          ),
        ),
  ];
  final tightest = rows.isEmpty
      ? null
      : rows.reduce(
          (a, b) =>
              a.check.clearMm - a.check.requirement.requiredMm <
                  b.check.clearMm - b.check.requirement.requiredMm
              ? a
              : b,
        );
  final moves = tightest == null
      ? const <ClearSpacingMove>[]
      : meshMoves(
          asPerMetreMm2: tightest.asPerMetreMm2,
          thicknessMm: f.thicknessMm,
          coverMm: c.coverMm,
          aggregateMm: nominalMaxAggMm,
          ladder: const [10, 12, 16, 20, 25, 32],
          fromBarMm: f.footingBarMm,
        );
  final verdict = clearSpacingVerdict(
    code: f.code,
    element: tr('the footing'),
    rows: rows,
    moves: moves,
    dependent:
        'the footing\'s punching, one-way shear and flexure, all three of '
        'which read d',
  );
  return ElementSchedule(
    code: base.code,
    kind: base.kind,
    basis: base.basis,
    gap: base.gap,
    elements: base.elements,
    rows: [...base.rows, if (verdict.failRow case final fail?) fail],
    notes: [verdict.note, ...base.notes],
  );
}

ElementSchedule _footingSchedule(FootingsConfig c, FootingResult f) {
  // The two grades are what the dowel's development length is read from, and a
  // config without them has no design - the engine refuses it by name. This
  // function used to assume the caller had checked and crash on `c.fy!` when it
  // had not; a schedule that says which input is missing is the same answer the
  // engine gives, and it cannot be mistaken for a design.
  if (c.fy == null || c.fcu == null) {
    return footingsRefusedSchedule(c);
  }
  final minimumSteel =
      f.asB <= f.asMinTotalMm2 + 0.5 && f.asL <= f.asMinTotalMm2 + 0.5;
  // The dowel's embedment into the column is the compression development
  // length, not 12 d: Eq 4-66 at beta 0.45 for a compression bar, and item ج on
  // 4-58 makes a compression lap equal to it.
  // Only called for a design that exists, and a design exists only when the
  // project gave both grades - the engine refuses otherwise.
  final dowelEmbedMm = developmentLengthMm(
    phiMm: c.columnBarMm,
    fy: c.fy!,
    fcu: c.fcu!,
    surface: BarSurface.deformed,
    tension: false,
  );
  final dowelMm =
      (f.thicknessMm - c.coverMm - 2 * c.footingBarMm) + dowelEmbedMm;
  // Which requirement set the thickness. The engine takes the largest of these,
  // in this order, so the name is the one the engine would give: naming it is
  // what tells a reader where to look if he wants to slim the footing.
  final toThickness = c.coverMm + 1.5 * c.footingBarMm;
  final anchorageMm =
      (c.fy! <= 280 ? 35.0 : c.dowelCompressionFactor) * c.columnBarMm +
      toThickness;
  final depthName = f.dPunching >= f.dRequired - 1e-6
      ? 'punching'
      : (f.dShear >= f.dRequired - 1e-6 ? 'one-way shear' : 'flexure');
  final options = <(String, double)>[
    ('the 300 mm floor', 300),
    ('the column section', math.min(f.columnBMm, f.columnHMm)),
    ('the minimum thickness', c.minThicknessMm),
    ('the dowel anchorage', anchorageMm),
    (depthName, f.dRequired + toThickness),
  ];
  var governs = options.first.$1;
  var best = options.first.$2;
  for (final o in options.skip(1)) {
    if (o.$2 > best + 1e-9) {
      best = o.$2;
      governs = o.$1;
    }
  }
  return ElementSchedule(
    code: f.code,
    kind: tr('Footing'),
    basis: trf('per footing, {0} × {1} × {2} m, punching {3}', [
      sym(f.sizeBM.toStringAsFixed(2)),
      sym(f.sizeLM.toStringAsFixed(2)),
      sym((f.thicknessMm / 1000).toStringAsFixed(2)),
      sym(f.punchGovernedBy),
    ]),
    rows: [
      // With a band, this row is the two edge zones: the clause moves steel
      // from the edges into the strip, so the edges are what is left, at a
      // wider pitch than the uniform mesh. The row prints what is built, not
      // the average the whole direction works out to.
      // A zero-count edge row is not printed: when the band covers the whole
      // width the edges have nothing left, and the band row below carries the
      // direction's own 17 bars. A row that prints 0 reads as a missing bar.
      if (!f.hasBandB || f.bandEdgeBarsB > 0)
        BarScheduleRow(
          mark: '${f.code}-B',
          role: f.hasBandB
              ? 'bottom, B direction, outside the band'
              : 'bottom, B direction',
          diameterMm: f.footingBarMm,
          spacingMm: f.hasBandB ? f.bandEdgeSpacingBMm : f.spacingB,
          cutMm: f.barLengthB * 1000,
          count: f.hasBandB ? f.bandEdgeBarsB : f.barsB,
          shape: ScheduleShape.hookedBoth,
          rule: f.hasBandB
              ? 'the bars the band did not take, in the two edge zones: the count is '
                    'the direction\'s total less the band\'s, so the strip and the edges '
                    'add up to the uniform mesh rather than to more than it'
              : 'the engine\'s own bar count and length: the footing width, less the cover, '
                    'plus 12 d at each end',
        ),
      BarScheduleRow(
        mark: '${f.code}-L',
        role: f.hasBandL
            ? 'bottom, L direction, outside the band'
            : 'bottom, L direction',
        diameterMm: f.footingBarMm,
        spacingMm: f.hasBandL ? f.bandEdgeSpacingLMm : f.spacingL,
        cutMm: f.barLengthL * 1000,
        count: f.hasBandL ? f.bandEdgeBarsL : f.barsL,
        shape: ScheduleShape.hookedBoth,
        rule:
            'the engine\'s own bar count and length: the footing length, less the cover, '
            'plus 12 d at each end',
      ),
      // Eq [6-59], printed p.6-70: the short-direction steel is banded, and the
      // central band carries 2B/(A+B) of it. A schedule that lists one spacing
      // for a footing whose middle strip needs two thirds of the steel is a
      // schedule that will be built wrong, so the band is its own row and its
      // own spacing rather than a note under a uniform grid.
      if (f.hasBandB)
        BarScheduleRow(
          mark: '${f.code}-Bm',
          role: 'central band, B direction',
          diameterMm: f.footingBarMm,
          spacingMm: f.bandSpacingBMm,
          cutMm: f.barLengthB * 1000,
          count: f.bandBarsB,
          shape: ScheduleShape.hookedBoth,
          rule: trf(
            'cl 6-7-2-2-5, Eq [6-59], p.6-70: the central band of the short side carries '
            '{0} of the short-direction steel, banded rather than spread '
            'evenly. In the strip that is {1} mm²/m against the {2} mm²/m a '
            'uniform mesh gives there, {3} more; the steel comes out of the '
            'edges, which are over-provided instead.',
            [
              sym('${(f.bandShareB * 100).toStringAsFixed(0)}%'),
              sym(
                (f.bandSteelBMm2 / math.max(f.sizeBM, 1e-9)).toStringAsFixed(0),
              ),
              sym(f.asB.toStringAsFixed(0)),
              sym(
                '${((f.bandSteelBMm2 / math.max(f.sizeBM, 1e-9)) / math.max(f.asB, 1e-9) * 100 - 100).toStringAsFixed(0)}%',
              ),
            ],
          ),
        ),
      if (f.hasBandL)
        BarScheduleRow(
          mark: '${f.code}-Lm',
          role: 'central band, L direction',
          diameterMm: f.footingBarMm,
          spacingMm: f.bandSpacingLMm,
          cutMm: f.barLengthL * 1000,
          count: f.bandBarsL,
          shape: ScheduleShape.hookedBoth,
          rule: trf(
            'cl 6-7-2-2-5, Eq [6-59], p.6-70: the central band of the other side carries '
            '{0} of the L-direction steel: {1} mm²/m in the strip against '
            '{2} mm²/m spread evenly.',
            [
              sym('${(f.bandShareL * 100).toStringAsFixed(0)}%'),
              sym(
                (f.bandSteelLMm2 / math.max(f.sizeLM, 1e-9)).toStringAsFixed(0),
              ),
              sym(f.asL.toStringAsFixed(0)),
            ],
          ),
        ),
      BarScheduleRow(
        mark: '${f.code}-D',
        role: 'dowels',
        diameterMm: c.columnBarMm,
        cutMm: dowelMm,
        count: f.dowelCount,
        shape: ScheduleShape.straight,
        rule:
            'the engine\'s own dowel count and length: the thickness less the cover and two '
            'bar diameters, plus the compression development length into the column '
            '(${dowelEmbedMm.toStringAsFixed(0)} mm at φ${c.columnBarMm.toStringAsFixed(0)}, '
            'where 12 d gave 192). The 640 is the floor item ج of 4-2-5-1 sets on printed '
            '4-51, 40 φ, not a development length worked out for this bar',
      ),
    ],
    notes: [
      trf(
        'Punching: {0} governs, {1} N/mm² against 4-46-a {2} and 4-46-b {3}.',
        [
          sym(f.punchGovernedBy),
          sym(f.punchQcupNmm2.toStringAsFixed(3)),
          sym(f.punchQaNmm2.toStringAsFixed(3)),
          sym(f.punchQbNmm2.toStringAsFixed(3)),
        ],
      ),
      trf(
        '{0} mm, set by {1}; punching would have needed {2}, one-way shear {3} and '
        'flexure {4}.',
        [
          sym(f.thicknessMm.toStringAsFixed(0)),
          governs,
          sym(f.dPunching.toStringAsFixed(0)),
          sym(f.dShear.toStringAsFixed(0)),
          sym(f.dFlexure.toStringAsFixed(0)),
        ],
      ),
      minimumSteel
          ? trf(
              'The steel is the minimum, {0} mm² each way; bending asked for less.',
              [sym(f.asMinTotalMm2.toStringAsFixed(0))],
            )
          : trf(
              'The steel comes from bending: {0} mm² in B and {1} in L, against the minimum {2}.',
              [
                sym(f.asB.toStringAsFixed(0)),
                sym(f.asL.toStringAsFixed(0)),
                sym(f.asMinTotalMm2.toStringAsFixed(0)),
              ],
            ),
    ],
  );
}

/// A model with no footings in it: the page says so rather than printing a set
/// of numbers that belongs to no building.
ElementSchedule noFootingsInModelSchedule() => ElementSchedule(
  code: 'F—0',
  kind: tr('Footing'),
  basis: tr('per footing'),
  rows: [
    BarScheduleRow.uncounted(
      mark: 'F—01',
      role: 'all footing bars',
      gap: GapKind.notBuiltYet,
      cannotCount:
          'the model has no column locations for footings yet, so there is nothing to '
          'schedule',
    ),
  ],
);

/// The footings when the project has not given the design what it needs.
///
/// This is the row that replaced the `qAllow: 250` the schedule used to build a
/// config with. Base area is service load over the allowable, so a pad designed
/// on 250 kPa over a 150 kPa soil report is 40 % small in area and carries the
/// depth and the steel of that smaller pad. Nothing is counted here: the row
/// names the input the project is missing, in the words the screen uses, so a
/// reader is told where to enter it instead of being handed a plausible pad.
ElementSchedule footingsRefusedSchedule(
  FootingsConfig config, {
  String? reason,
}) {
  final missing = [
    if (config.qAllow == null) 'قدرة التحمل من تقرير الجسات',
    if (config.fcu == null) 'رتبة الخرسانة f_cu',
    if (config.fy == null) 'رتبة الحديد f_y',
    if (config.serviceRatio == null) 'نسبة الأحمال الميتة إلى الحية',
  ];
  return ElementSchedule(
    code: 'F—0',
    kind: tr('Footing'),
    gap: GapKind.noProjectInput,
    basis: tr('per footing'),
    rows: [
      BarScheduleRow.uncounted(
        mark: 'F—01',
        role: 'all footing bars',
        gap: GapKind.noProjectInput,
        cannotCount: trf(
          'Not entered: {0}. No footing is scheduled, because a footing is sized '
          'on a number the project does not hold: {1}. The bearing pressure '
          'comes from the soil report and the grades from the project, and '
          'both are entered on the footings screen. A pad printed on a value '
          'nobody entered is a pad for another building, so none is printed.',
          [
            sym(missing.join(' · ')),
            sym(reason ?? 'the design refuses without it'),
          ],
        ),
      ),
    ],
  );
}

/// A cap the project has set but not given the grades for.
///
/// The cap's capacity goes with sqrt(fcu / gamma_c) and its steel with 1/fy, so
/// a schedule counted from a cap with no grades is a schedule for a cap of some
/// other concrete. The row names the missing input instead.
ElementSchedule noPileCapGradesSchedule(PileCapInput i) => ElementSchedule(
  code: 'PC—0',
  kind: tr('Pile cap'),
  gap: GapKind.noProjectInput,
  basis: tr('per cap'),
  rows: [
    BarScheduleRow.uncounted(
      mark: 'PC—01',
      role: 'all cap bars',
      gap: GapKind.noProjectInput,
      cannotCount: trf(
        'Not entered: {0}. No cap is scheduled: the capacity is q_cup ~ '
        'sqrt(fcu / gamma_c) and the steel is As ~ 1/fy, so a cap without its '
        'grades has no bars to count. Enter them on the pile cap screen.',
        [
          sym(
            [
              if (i.fcu == null) 'رتبة الخرسانة f_cu',
              if (i.fy == null) 'رتبة الحديد f_y',
            ].join(' · '),
          ),
        ],
      ),
    ),
  ],
);

/// A combined footing the project has set but given no soil report or grades
/// for. Its size comes from the bearing pressure, so a schedule counted from it
/// is a schedule for a footing on somebody else's soil.
ElementSchedule noCombinedFootingValuesSchedule(
  CombinedFootingInput i,
) => ElementSchedule(
  code: 'CF—0',
  kind: tr('Combined footing'),
  gap: GapKind.noProjectInput,
  basis: tr('per footing'),
  rows: [
    BarScheduleRow.uncounted(
      mark: 'CF—01',
      role: 'all footing bars',
      gap: GapKind.noProjectInput,
      cannotCount: trf(
        'Not entered: {0}. No combined footing is scheduled: its size comes '
        'from the soil report\'s bearing pressure and its steel from the '
        'two grades, and the project holds none of them for it yet.',
        [
          sym(
            [
              if (i.qAllKnm2 == null) 'قدرة التحمل من تقرير الجسات',
              if (i.fcu == null) 'رتبة الخرسانة f_cu',
              if (i.fy == null) 'رتبة الحديد f_y',
            ].join(' · '),
          ),
        ],
      ),
    ),
  ],
);

/// A project with no cap in it: the page says so rather than printing the
/// starter cap as if the engineer had designed it.
ElementSchedule noPileCapInProjectSchedule() => ElementSchedule(
  code: 'PC—0',
  kind: tr('Pile cap'),
  basis: tr('per cap'),
  rows: [
    BarScheduleRow.uncounted(
      mark: 'PC—01',
      role: 'all cap bars',
      gap: GapKind.notBuiltYet,
      cannotCount: 'there is no pile cap in the project yet, so there is nothing to schedule',
    ),
  ],
);

/// The same for a project with no combined footing of its own.
ElementSchedule noCombinedFootingInProjectSchedule() => ElementSchedule(
  code: 'CF—0',
  kind: tr('Combined footing'),
  basis: tr('per footing'),
  rows: [
    BarScheduleRow.uncounted(
      mark: 'CF—01',
      role: 'all combined-footing bars',
      gap: GapKind.notBuiltYet,
      cannotCount: 'there is no combined footing in the project yet, so there is nothing to schedule',
    ),
  ],
);

/// A project with no walls in it: the page says so rather than printing the
/// four demo walls as if they were his building. The demo rows exist so the
/// walls screen has something to open on; they are not a project's walls.
ElementSchedule noWallsInProjectSchedule() => ElementSchedule(
  code: 'W—0',
  kind: tr('Wall'),
  basis: tr('per wall'),
  rows: [
    BarScheduleRow.uncounted(
      mark: 'W—01',
      role: 'all wall bars',
      gap: GapKind.notBuiltYet,
      cannotCount: 'there are no walls in the project yet, so there is nothing to schedule',
    ),
  ],
);

// ---------------------------------------------------------------------------
// Pile cap
// ---------------------------------------------------------------------------

/// One cap: the bottom bars the engine counts, and the top mesh it sizes by
/// area but does not choose bars for.
ElementSchedule pileCapElementSchedule(
  PileCapInput i,
  PileCapResult r,
) => ElementSchedule(
  code: 'PC1',
  kind: tr('Pile cap'),
  gap: GapKind.sampleInput,
  basis: trf('per cap, {0} × {1} × {2} m, {3} piles', [
    sym((i.b / 1000).toStringAsFixed(2)),
    sym((i.l / 1000).toStringAsFixed(2)),
    sym((i.t / 1000).toStringAsFixed(2)),
    sym('${i.pileCount}'),
  ]),
  rows: [
    BarScheduleRow(
      mark: 'PC1-B',
      role: 'bottom, across the cap',
      diameterMm: i.barDia,
      spacingMm: r.barSpacing,
      cutMm: i.l - 2 * i.coverMm,
      count: r.barCount,
      shape: ScheduleShape.straight,
      rule:
          'the engine\'s own bar count and spacing in one direction; the length is the cap face '
          'to face less the cover, with no anchorage added',
    ),
    BarScheduleRow.uncounted(
      mark: 'PC1-T',
      role: 'top mesh',
      gap: GapKind.noBarCall,
      cannotCount: trf(
        'the engine sizes the top mesh by area only, {0} mm²/m, and chooses no bar and no '
        'spacing for it, so there is no count here',
        [sym(r.asTop.toStringAsFixed(0))],
      ),
    ),
  ],
  notes: [
    'This cap is the app\'s sample input, not a cap in the building. His file does carry a cap '
        'sheet, and the pile-cap screen reads its length, width, depth and pile count from C7, '
        'C8, C9 and C24; this schedule does not read those cells yet, so these bars are the '
        'engine\'s answer for the sample and do not pass for his cap.',
    'The cap\'s bottom bars are counted in one direction only: the engine sizes one '
        'direction, and a second direction would be a number this file invented.',
    trf(
      'Anchorage: the engine needs {0} mm and has {1} mm, so the bottom bars are straight.',
      [sym(r.ld.toStringAsFixed(0)), sym(r.ldAvailable.toStringAsFixed(0))],
    ),
    // The same check at the code's L_d: a cap bar lies under more than 300 mm of
    // concrete, so eta is 1.30 and the length grows by that factor.
    () {
      // Only reached for a cap whose design exists, and a design exists only
      // when the project gave both grades.
      final ldCode = developmentLengthMm(
        phiMm: i.barDia,
        fy: i.fy!,
        fcu: i.fcu!,
        surface: BarSurface.deformed,
        position: BarPosition.belowThreeHundredMm,
      );
      final short = ldCode - r.ldAvailable;
      return short > 0
          ? trf(
              'At the code L_d the same bar needs {0} mm at eta 1.30 and has {1}: short '
              '{2} mm, so it needs a hook the app has not detailed: REVIEW.',
              [
                sym(ldCode.toStringAsFixed(0)),
                sym(r.ldAvailable.toStringAsFixed(0)),
                sym(short.toStringAsFixed(0)),
              ],
            )
          : trf(
              'At the code L_d the same bar needs {0} mm at eta 1.30 and has {1}, so it '
              'clears it.',
              [
                sym(ldCode.toStringAsFixed(0)),
                sym(r.ldAvailable.toStringAsFixed(0)),
              ],
            );
    }(),
    trf(
      'Clear spacing {0} mm between the bottom bars; crack width {1} against {2}.',
      [
        sym(r.clearSpacing.toStringAsFixed(0)),
        sym(r.wk.toStringAsFixed(3)),
        sym(r.wMax.toStringAsFixed(2)),
      ],
    ),
  ],
);

// ---------------------------------------------------------------------------
// Identical elements
// ---------------------------------------------------------------------------

/// One schedule for elements that are the same element repeated.
///
/// Six panels of 5.00 x 6.00 at different positions are one bar shape and one
/// bar call: five detail sheets for the same bar is five times the steel fixer's
/// reading for no information, and a mark is meant to follow the shape and the
/// steel, not the position on the plan. The merged element keeps the first
/// code, multiplies every count by how many there are, and says how many and
/// which.
///
/// Two elements are the same when every row matches: same role, diameter,
/// spacing, shape and cut, and the same bar call once the code is taken off the
/// mark. A row that differs anywhere keeps the elements apart.
bool sameSchedule(ElementSchedule a, ElementSchedule b) {
  if (a.kind != b.kind || a.rows.length != b.rows.length) return false;
  for (var i = 0; i < a.rows.length; i++) {
    final x = a.rows[i];
    final y = b.rows[i];
    if (x.role != y.role ||
        x.diameterMm != y.diameterMm ||
        x.spacingMm != y.spacingMm ||
        x.shape != y.shape ||
        (x.cutMm - y.cutMm).abs() > 1e-6 ||
        x.count != y.count ||
        x.cannotCount != y.cannotCount) {
      return false;
    }
  }
  return true;
}

/// [group] is never empty. The first element's schedule is the shape; the counts
/// are multiplied by the size of the group.
ElementSchedule mergeIdentical(List<ElementSchedule> group) {
  final first = group.first;
  if (group.length == 1) return first;
  final codes = group.map((e) => e.code).join(', ');
  final n = group.length;
  return ElementSchedule(
    code: first.code,
    kind: first.kind,
    gap: first.gap,
    elements: first.elements * n,
    basis: trf('{0} identical, {1}', [sym('$n'), sym(first.basis)]),
    rows: [
      for (final r in first.rows)
        r.count == 0
            ? r
            : BarScheduleRow(
                mark: r.mark,
                role: r.role,
                diameterMm: r.diameterMm,
                spacingMm: r.spacingMm,
                shape: r.shape,
                cutMm: r.cutMm,
                count: r.count * n,
                rule: r.rule,
                gap: r.gap,
              ),
    ],
    notes: [
      trf(
        'This is one schedule for {0} elements that are the same element: {1}. Their marks differ '
        'because their positions do, not because the bar does, so the count below is the count for '
        'one of them multiplied by {0}',
        [sym('$n'), sym(codes)],
      ),
      ...first.notes,
    ],
  );
}

// ---------------------------------------------------------------------------
// Waste
// ---------------------------------------------------------------------------

/// His allowance, as a row of its own.
///
/// The waste allowance is an input of the app's, not a cell: the app reads no
/// workbook, so 8% on steel and 3% on concrete are practice stated as practice,
/// never a code value and never a cell reference. They are not applied to any
/// element row - a factor folded into a cut length is invisible, and a reader
/// cannot tell whether a bar is long or the number is inflated. The row states
/// the allowance and what it would be, and the elements stay as they are.
ElementSchedule wasteAllowanceSchedule(double steelKg) => ElementSchedule(
  code: 'WASTE',
  kind: tr('Waste allowance'),
  basis: tr('the waste allowance, as a row of its own'),
  rows: [
    BarScheduleRow.uncounted(
      mark: 'WASTE-S',
      role: 'steel',
      cannotCount: trf(
        'the steel waste allowance, {0}% of the steel in these rows: {1} kg. The percentage is '
        'the app\'s own input - practice, not a code value - and it is not folded into any '
        'element row above',
        [sym('8'), sym((steelKg * 0.08).toStringAsFixed(1))],
      ),
    ),
    BarScheduleRow.uncounted(
      mark: 'WASTE-C',
      role: 'concrete',
      cannotCount: trf(
        'the concrete waste allowance, {0}%, is the app\'s own input - practice, not a code '
        'value. No row in this set carries a concrete volume, so there is nothing here for the '
        'percentage to act on',
        [sym('3')],
      ),
    ),
  ],
  notes: const [
    'The percentages are practice, stated as practice, and they are shown rather than applied: '
        'no cut length above is inflated by them.',
  ],
);

// ---------------------------------------------------------------------------
// Elements the app cannot count yet
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// One-way slab panel
// ---------------------------------------------------------------------------

/// A one-way panel, scheduled the way the two-way one is: the engine's steel per
/// metre becomes a bar call through the app's own slab chooser, and the lengths
/// are his slab rules, the same cells the two-way schedule cites.
ElementSchedule oneWayPanelSchedule(
  PanelResult r, {
  required double shortSpan,
  required double longSpan,
  String code = '',
}) {
  // The grade the panel was designed on, from the design itself.
  final fcu = r.fcu;
  final id = code;
  final prefix = id.isEmpty ? '' : '$id-';
  final shortMm = shortSpan * 1000;
  final longMm = longSpan * 1000;
  final rows = <BarScheduleRow>[];

  final bottom = chooseBar(r.asPos);
  final ldBottom = anchorageLengthMm(barMm: bottom.diameter, fcu: fcu);
  final embed = 0.75 * ldBottom;
  rows.add(
    BarScheduleRow(
      mark: '${prefix}B1',
      role: 'bottom, the span direction',
      diameterMm: bottom.diameter,
      spacingMm: bottom.spacingMm,
      cutMm: shortMm + 2 * embed,
      count: (longMm / bottom.spacingMm).floor() + 1,
      shape: ScheduleShape.hookedBoth,
      rule:
          'the engine\'s sagging steel turned into bars by the app\'s slab chooser; '
          'span + 2 x 0.75 Ld, hooked (Bars!I46)',
    ),
  );

  if (r.asNeg > 0) {
    final top = chooseBar(r.asNeg);
    rows.add(
      BarScheduleRow(
        mark: '${prefix}T1',
        role: 'top, over the supports',
        diameterMm: top.diameter,
        spacingMm: top.spacingMm,
        cutMm: shortMm / 4 + 150,
        count: 2 * ((longMm / top.spacingMm).floor() + 1),
        shape: ScheduleShape.hookedOne,
        rule:
            'the engine\'s hogging steel; span/4 + 0.15 m past the support axis, two strips '
            '(Bars!I42)',
      ),
    );
  } else {
    rows.add(
      BarScheduleRow.uncounted(
        mark: '${prefix}T1',
        role: 'top, over the supports',
        cannotCount:
            'the one-way engine gives no hogging steel for this panel, so there is no top '
            'bar call to schedule',
      ),
    );
  }

  return ElementSchedule(
    code: id.isEmpty ? 'S' : id,
    kind: tr('Slab'),
    basis: trf('per panel, {0} × {1} m', [
      sym(shortSpan.toStringAsFixed(2)),
      sym(longSpan.toStringAsFixed(2)),
    ]),
    rows: rows,
    notes: const [
      'The distribution steel across the span direction is not in the engine, so it is not '
          'scheduled here: a count for it would be a rule the app does not have.',
    ],
  );
}

// ---------------------------------------------------------------------------
// Combined footing
// ---------------------------------------------------------------------------

/// The combined footing, from its own engine: the bottom bars and the top bars
/// are counted there, and the transverse steel is sized by area with no bar call.
///
/// [fromCells] is set when the input was read out of his own file, and names the
/// cells it came from. It is null when no file is open, and then the element is
/// the engine's default footing and says SAMPLE INPUT: the two must never look
/// alike, because only one of them is his.
ElementSchedule combinedFootingElementSchedule(
  CombinedFootingDesign d, {
  String? fromCells,
}) {
  final i = d.i;
  final cut = d.lengthMm - 2 * i.coverMm;
  return ElementSchedule(
    code: 'CF1',
    kind: tr('Combined footing'),
    gap: fromCells == null ? GapKind.sampleInput : null,
    basis: trf('per footing, {0} × {1} × {2} m', [
      sym((i.widthMm / 1000).toStringAsFixed(2)),
      sym((d.lengthMm / 1000).toStringAsFixed(2)),
      sym((i.thicknessMm / 1000).toStringAsFixed(2)),
    ]),
    rows: [
      d.barsLongitudinal > 0 && d.barSpacingMm > 0
          ? BarScheduleRow(
              mark: 'CF1-B',
              role: 'bottom, along the length',
              diameterMm: i.bottomBarMm,
              spacingMm: d.barSpacingMm,
              cutMm: cut,
              count: d.barsLongitudinal,
              shape: ScheduleShape.straight,
              rule:
                  'the engine\'s own bar count and spacing; the length is the footing length '
                  'less the cover, with no anchorage added',
            )
          : BarScheduleRow.uncounted(
              mark: 'CF1-B',
              role: 'bottom, along the length',
              cannotCount:
                  'the engine produced no bottom bar count for this footing, so there is '
                  'no layout to schedule',
            ),
      d.barsTop > 0 && d.barSpacingTopMm > 0
          ? BarScheduleRow(
              mark: 'CF1-T',
              role: 'top, along the length',
              diameterMm: i.topBarMm,
              spacingMm: d.barSpacingTopMm,
              cutMm: cut,
              count: d.barsTop,
              shape: ScheduleShape.straight,
              rule:
                  'the engine\'s own top bar count and spacing, designed from the top face; the '
                  'length is the footing length less the cover',
            )
          : BarScheduleRow.uncounted(
              mark: 'CF1-T',
              role: 'top, along the length',
              cannotCount:
                  'the engine produced no top bar count for this footing, so there is no '
                  'layout to schedule',
            ),
      BarScheduleRow.uncounted(
        mark: 'CF1-R',
        role: 'transverse',
        gap: GapKind.noBarCall,
        cannotCount: trf(
          'the engine sizes the transverse steel by area only, {0} mm²/m, and chooses no bar '
          'and no spacing, so there is no count here',
          [sym(d.asTransverseAdoptedPerM.toStringAsFixed(0))],
        ),
      ),
    ],
    notes: [
      'This is the app\'s default combined-footing input, not a footing in the building. His '
          'file carries a combined-footing sheet, and the footing screen reads its stored cells '
          'from C7 to C45; this schedule does not read them yet, so these bars are the engine\'s '
          'answer for the default and do not pass for his footing.',
    ],
  );
}

// ---------------------------------------------------------------------------
// Wall
// ---------------------------------------------------------------------------

/// One wall. The engine gives the steel each face; it chooses no diameter and no
/// spacing, so the row says that instead of printing a bar call the engine never
/// made.
ElementSchedule wallElementSchedule(WallDesign w) {
  final i = w.input;
  final perFace = w.asPerFace;
  final id = i.id.isEmpty ? 'W' : i.id;
  return ElementSchedule(
    code: id,
    kind: tr('Wall'),
    basis: trf('per wall, {0} mm thick, {1} m long, {2} m high', [
      sym((i.t ?? 0).toStringAsFixed(0)),
      sym(((i.length ?? 0) / 1000).toStringAsFixed(2)),
      sym(((i.height ?? 0) / 1000).toStringAsFixed(2)),
    ]),
    rows: [
      // The chooser: the engine gives the area each face has to carry, and this
      // picks the bar and the spacing that carry it, the way the slab chooser
      // does. Smallest bar first, spacing floored to 25 mm, capped at 300, and
      // the row prints the area it came from so the call can be checked.
      if (perFace == null || perFace <= 0)
        BarScheduleRow.uncounted(
          mark: '$id-V',
          role: 'vertical, each face',
          gap: GapKind.noBarCall,
          cannotCount: tr(
            'the wall design produced no steel area, so there is nothing to choose a bar from',
          ),
        )
      else
        ...() {
          final lengthMm = i.length ?? 0;
          // The engine's As/face is the total for the face, not per metre: it is
          // half of rho% times the section's concrete area. The chooser works per
          // metre, so the total is spread over the wall's length first.
          final perMetre = lengthMm > 0 ? perFace / (lengthMm / 1000) : perFace;
          final pick = chooseWallBar(perMetre);
          final heightMm = i.height ?? 0;
          final perFaceCount = (lengthMm / pick.spacingMm).ceil() + 1;
          return [
            BarScheduleRow(
              mark: '$id-V',
              role: 'vertical, each face',
              diameterMm: pick.diaMm,
              spacingMm: pick.spacingMm,
              cutMm: heightMm,
              count: 2 * perFaceCount,
              shape: ScheduleShape.straight,
              rule: trf(
                'the chooser\'s call from the engine\'s steel each face, {0} mm² in all, {6} mm² a '
                'metre over the {4} m length: phi {1} at {2} '
                'mm, {3} bars a face over the {4} m length, both faces. The area the call puts in '
                'is {5} mm², which is what the engine asked for or more',
                [
                  sym(perFace.toStringAsFixed(0)),
                  sym(pick.diaMm.toStringAsFixed(0)),
                  sym(pick.spacingMm.toStringAsFixed(0)),
                  sym('$perFaceCount'),
                  sym((lengthMm / 1000).toStringAsFixed(2)),
                  sym(pick.providedMm2.toStringAsFixed(0)),
                  sym(perMetre.toStringAsFixed(0)),
                ],
              ),
            ),
          ];
        }(),
    ],
  );
}

/// A wall bar call chosen from the area the engine asks for.
///
/// The engine gives As each face and chooses no diameter and no spacing; this is
/// the one place that choice is made, so the drawing and the schedule print the
/// same call. Smallest bar first, because a wall's steel is usually a minimum and
/// a small bar at a close spacing is what a wall is built from; the spacing is
/// floored to 25 mm and never wider than 300, which is the width a wall bar has
/// to hold. The area the call provides is computed from the bar and the spacing,
/// never copied from the requirement.
class WallBarChoice {
  const WallBarChoice({
    required this.diaMm,
    required this.spacingMm,
    required this.providedMm2,
  });

  final double diaMm;
  final double spacingMm;
  final double providedMm2;
}

WallBarChoice chooseWallBar(double asPerFaceMm2) {
  // The smallest bar that still carries the area at the widest spacing a wall
  // bar may have. The other way round - the widest spacing first - would put a
  // 16 mm bar at 100 mm in every wall, because a small bar at 300 mm "fails" a
  // spacing test it should never have been given.
  const sizes = [8.0, 10.0, 12.0, 16.0];
  const widest = 300.0;
  for (final dia in sizes) {
    final barArea = math.pi * dia * dia / 4;
    if (barArea * 1000 / widest < asPerFaceMm2) continue;
    final raw = barArea * 1000 / asPerFaceMm2;
    final spacing = math.min(widest, (raw / 25).floorToDouble() * 25);
    return WallBarChoice(
      diaMm: dia,
      spacingMm: spacing,
      providedMm2: barArea * 1000 / spacing,
    );
  }
  // Too much steel for a 100 mm spacing on the largest bar: the closest spacing
  // a wall can be built at, and the row prints what it provides so the reader
  // sees the call is short rather than being told a spacing that does not fit.
  const dia = 16.0;
  final barArea = math.pi * dia * dia / 4;
  return WallBarChoice(
    diaMm: dia,
    spacingMm: 100,
    providedMm2: barArea * 1000 / 100,
  );
}

/// An element the app does not design yet, named so its absence is on the page
/// and not in a reader's assumption. [sheetTab] is where his workbook designs
/// it: naming it is what tells a reader the gap is the app's, not a feature the
/// product never had.
ElementSchedule notDesignedElementSchedule(
  String kind,
  String code, {
  required String note,
  GapKind gap = GapKind.notBuiltYet,
}) => ElementSchedule(
  code: code,
  kind: tr(kind),
  gap: gap,
  basis: tr('per element'),
  rows: [
    BarScheduleRow.uncounted(
      mark: '$code-1',
      role: 'all bars',
      gap: gap,
      cannotCount: note,
    ),
  ],
);

/// The stair the app holds, designed and detailed, ready for the schedule.
///
/// The stair is its own module: it takes the room it has to live in and the
/// flight's materials, solves the space, designs each flight and details the
/// worst one. This is that one call, so the schedule reads the same numbers the
/// stair's own screens and drawings read.
StairDetail stairDetailForSchedule({
  double floorHeightMm = 3100,
  required double fcu,
  required double fy,
}) {
  final space = StairSpaceInput(floorHeightMm: floorHeightMm);
  // The cover is the cover module's, not the stair's own default: the stair is
  // a slab-shaped member inside the building, and the module's slab field is
  // the one that governs it (fire first, durability when it is set).
  final base = StairInput(fcu: fcu, fy: fy, coverMm: slabCoverMm());
  return StairDetailer.detail(
    spaceInput: space,
    base: base,
    space: StairSpaceSolver.solve(space),
  );
}

/// The stair's element for this building: the model's storey height, the app's
/// own concrete, and the cover module's slab cover, all in one call so the rows
/// and the notes that describe them cannot be built from different numbers.
/// The stair's element for this building.
///
/// The grade is passed in, not defaulted. It used to default to 30/400 while
/// the beams and columns of the same BBS were designed on the project's own
/// grade, so one set counted two concretes and its own note admitted it («no
/// fcu is read from the project file yet»). The caller now hands it the same
/// values it hands the beams.
ElementSchedule stairScheduleForBuilding({
  double floorHeightMm = 3100,
  required double fcu,
  required double fy,
}) {
  final space = StairSpaceInput(floorHeightMm: floorHeightMm);
  final base = StairInput(fcu: fcu, fy: fy, coverMm: slabCoverMm());
  final solved = StairSpaceSolver.solve(space);
  // The stair is the one element whose design starts with whether it fits the
  // room it has. When the space refuses it there are no flights to design, and
  // the schedule says which input refused it instead of printing bars for a
  // stair the drawing cannot hold.
  if (!solved.fits) {
    return ElementSchedule(
      code: 'ST1',
      kind: tr('Stair'),
      gap: GapKind.notBuiltYet,
      basis: trf('per stair, {0} m floor to floor', [
        sym((floorHeightMm / 1000).toStringAsFixed(2)),
      ]),
      rows: [
        BarScheduleRow.uncounted(
          mark: 'ST1-1',
          role: 'all bars',
          gap: GapKind.notBuiltYet,
          cannotCount: trf(
            'the stair has no design to count because its space refuses it: {0}. The floor to floor is this building\'s own {1} m; the opening is the stair module\'s own {2} m, and no stair opening is read from the project yet, so the missing input is the opening, not the steel',
            [
              sym(solved.verdict),
              sym((floorHeightMm / 1000).toStringAsFixed(2)),
              sym((space.openingLengthMm / 1000).toStringAsFixed(2)),
            ],
          ),
        ),
      ],
      notes: [
        trf(
          'The cover this stair would be built to is {0} mm, set by fire at {1} hours ({2}); the durability value is not set, so fire governs. It is the cover module\'s slab field, the same module the columns and footings read.',
          [
            sym(slabCoverMm().toStringAsFixed(0)),
            sym(CoverInputs.firePeriodHours.toStringAsFixed(0)),
            sym(slabCoverField().table),
          ],
        ),
        trf(
          'fcu {0} and fy {1} are this project\'s grades, the same two the beams and columns of this set are designed on.',
          [sym(fcu.toStringAsFixed(0)), sym(fy.toStringAsFixed(0))],
        ),
      ],
    );
  }
  final d = StairDetailer.detail(spaceInput: space, base: base, space: solved);
  return stairElementSchedule(d, space: space, base: base);
}

/// The cover the slab-shaped members of this building are built to, mm, and the
/// field it came from: the greater of the fire requirement and the durability
/// one, from the app's cover module rather than a number typed here.
CoverField slabCoverField() =>
    const CoverInputs().fields.firstWhere((f) => f.key == 'slab');

double slabCoverMm() => slabCoverField().governingCoverMm;

/// The stair, in the same six columns as every other element: the marks the
/// stair engine returns, each with its own cut length and count, and the checks
/// that failed printed as notes rather than dropped.
ElementSchedule stairElementSchedule(
  StairDetail d, {
  StairSpaceInput space = const StairSpaceInput(),
  required StairInput base,
  String code = 'ST1',
}) {
  final rows = <BarScheduleRow>[
    for (final m in d.marks)
      BarScheduleRow(
        mark: '$code-${m.mark}',
        role: '${m.role}, ${m.position}',
        diameterMm: m.diameterMm,
        spacingMm: m.spacingMm,
        cutMm: m.cutLengthMm,
        count: m.count,
        shape: switch (m.shape) {
          'crank' => ScheduleShape.cranked,
          _ => ScheduleShape.straight,
        },
        rule: trf("the stair engine's own mark: {0}", [m.source]),
      ),
  ];
  final failing = d.checks.where((c) => !c.passes).toList();
  return ElementSchedule(
    code: code,
    kind: tr('Stair'),
    basis: trf(
      'per stair, {0} flights, {1} m floor to floor, {2} mm riser and {3} mm going',
      [
        sym('${d.flights.length}'),
        sym((space.floorHeightMm / 1000).toStringAsFixed(2)),
        sym(base.riserMm.toStringAsFixed(0)),
        sym(base.goingMm.toStringAsFixed(0)),
      ],
    ),
    rows: rows,
    notes: [
      // Which of the two requirements governs is a fact about this member, not
      // a phrase: with no durability value read off the table, fire governs and
      // the line says so rather than leaving a reader to work it out.
      if (slabCoverField().durabilitySet)
        trf(
          'The cover is {0} mm: the greater of the fire requirement {1} mm at {2} hours ({3}) and the durability one {4} mm, from the cover module the columns and footings read. Durability governs here. Cover is measured to the outside of the links.',
          [
            sym(d.coverMm.toStringAsFixed(0)),
            sym(slabCoverField().fireMinimumMm.toStringAsFixed(0)),
            sym(CoverInputs.firePeriodHours.toStringAsFixed(0)),
            sym(slabCoverField().table),
            sym(slabCoverField().durabilityMinimumMm.toStringAsFixed(0)),
          ],
        )
      else
        trf(
          'The cover is {0} mm, and fire governs it: fire asks {1} mm at {2} hours ({3}). The durability value is not set, so no durability requirement is claimed and none competes with the fire one. The cover is the cover module\'s, the same module the columns and footings read, and it is measured to the outside of the links.',
          [
            sym(d.coverMm.toStringAsFixed(0)),
            sym(slabCoverField().fireMinimumMm.toStringAsFixed(0)),
            sym(CoverInputs.firePeriodHours.toStringAsFixed(0)),
            sym(slabCoverField().table),
          ],
        ),
      trf(
        'fcu {0} and fy {1} are this project\'s grades: the same two the beams, columns and slabs of this set are designed on, not a stair default.',
        [sym(base.fcu!.toStringAsFixed(0)), sym(base.fy!.toStringAsFixed(0))],
      ),
      trf(
        'The stair is the app\'s own stair input: {0} m floor to floor, a {1} m opening, {2} mm riser and {3} mm going, fcu {4} and fy {5}, phi {6} at {7} mm cover. It is not read from the project file yet, so these are the module\'s own numbers and not a stair typed from this building.',
        [
          sym((space.floorHeightMm / 1000).toStringAsFixed(2)),
          sym((space.openingLengthMm / 1000).toStringAsFixed(2)),
          sym(base.riserMm.toStringAsFixed(0)),
          sym(base.goingMm.toStringAsFixed(0)),
          sym(base.fcu!.toStringAsFixed(0)),
          sym(base.fy!.toStringAsFixed(0)),
          sym(d.barDiaMm.toStringAsFixed(0)),
          sym(d.coverMm.toStringAsFixed(0)),
        ],
      ),
      for (final c in failing)
        trf('REVIEW: {0} - {1}', [sym(c.name), sym(c.detail)]),
      for (final n in d.notes)
        trf("the stair engine's own note: {0}", [sym(n)]),
    ],
  );
}

/// The stair, which the app does not design, sized rather than blanked: what the
/// module needs before a schedule of its bars can exist at all.
ElementSchedule stairGapSchedule() => ElementSchedule(
  code: 'ST1',
  kind: tr('Stair'),
  gap: GapKind.notBuiltYet,
  basis: tr('per element'),
  rows: [
    BarScheduleRow.uncounted(
      mark: 'ST1-1',
      role: 'all bars',
      gap: GapKind.notBuiltYet,
      cannotCount:
          'the stair bars are chosen by the app\'s own stair engine; this row carries no length '
          'and no weight yet, because the stair\'s marks and their cut lengths are not wired into '
          'this schedule. That is a wiring gap, not a missing design; his workbook designs '
          'stairs on tab 29 «السلالم Stairs», a real design sheet that cites 6-2-1-1-1, '
          '6-2-1-2 and 6-2-1-3 (pages 6-3 to 6-7) and returns a verdict, so this is a gap in '
          'the app, not a feature the product never had',
    ),
  ],
  notes: [
    'A stair module would need four things the app does not have: the flight geometry, the '
        'loads, the design itself, and the bar layout rules.',
  ],
);

// ---------------------------------------------------------------------------
// The call a drawing writes
// ---------------------------------------------------------------------------

/// The bars of one element as a drawing writes them: the count and the
/// diameter of each group, and the links' diameter and spacing.
///
/// It is read off the schedule's own rows, never computed a second time. A
/// drawing that works out its own call and a table that works out another is
/// two answers to one question, and the site cuts to whichever it read first.
class DrawnCalls {
  const DrawnCalls({
    required this.bottomLabel,
    required this.topLabel,
    required this.linkLabel,
    required this.bottomCount,
    required this.topCount,
    required this.bottomDiaMm,
    required this.topDiaMm,
    required this.linkDiaMm,
    required this.linkSpacingMm,
  });

  final String bottomLabel, topLabel, linkLabel;
  final int bottomCount, topCount;
  final double bottomDiaMm, topDiaMm, linkDiaMm, linkSpacingMm;
}

/// The call for a beam element, from its own rows. A row that carries no number
/// prints as NOT BUILT YET rather than as an empty label.
DrawnCalls drawnBeamCalls(ElementSchedule e) {
  BarScheduleRow? find(String suffix) {
    for (final r in e.rows) {
      if (r.mark.endsWith(suffix)) return r;
    }
    return null;
  }

  final bottom = find('-B1');
  final top = find('-T1');
  final links = find('-S1');
  String label(BarScheduleRow? r) => r == null
      ? 'NOT SCHEDULED'
      : (r.counted
            ? '${r.count}Ø${r.diameterMm.toStringAsFixed(0)}'
            : 'NOT BUILT YET');
  return DrawnCalls(
    bottomLabel: label(bottom),
    topLabel: label(top),
    linkLabel: links == null
        ? 'NOT SCHEDULED'
        : (links.counted
              ? 'Ø${links.diameterMm.toStringAsFixed(0)}@${links.spacingMm.toStringAsFixed(0)}'
              : 'NOT BUILT YET'),
    bottomCount: bottom?.count ?? 0,
    topCount: top?.count ?? 0,
    bottomDiaMm: bottom?.diameterMm ?? 0,
    topDiaMm: top?.diameterMm ?? 0,
    linkDiaMm: links?.diameterMm ?? 0,
    linkSpacingMm: links?.spacingMm ?? 0,
  );
}

/// The same for a column group: the main bars of one column and its links.
DrawnCalls drawnColumnCalls(ElementSchedule e) {
  BarScheduleRow? find(String suffix) {
    for (final r in e.rows) {
      if (r.mark.endsWith(suffix)) return r;
    }
    return null;
  }

  final main = find('-M');
  final links = find('-S');
  String label(BarScheduleRow? r) => r == null
      ? 'NOT SCHEDULED'
      : (r.counted
            ? '${r.count}Ø${r.diameterMm.toStringAsFixed(0)}'
            : 'NOT BUILT YET');
  return DrawnCalls(
    bottomLabel: label(main),
    topLabel: '',
    linkLabel: links == null
        ? 'NOT SCHEDULED'
        : (links.counted
              ? 'Ø${links.diameterMm.toStringAsFixed(0)}'
              : 'NOT BUILT YET'),
    bottomCount: main?.count ?? 0,
    topCount: 0,
    bottomDiaMm: main?.diameterMm ?? 0,
    topDiaMm: 0,
    linkDiaMm: links?.diameterMm ?? 0,
    linkSpacingMm: links?.spacingMm ?? 0,
  );
}

/// The rows a call stands in, and the reason a larger diameter was used when
/// the sheet's own could not be laid out. Printed on the row, so the sheet says
/// what it did instead of leaving a number to be discovered.
String _layoutNote(BeamBarLayout l) {
  final rows = l.rows == 1
      ? 'one row of ${l.perRow}'
      : '${l.rows} rows of ${l.perRow}';
  final at =
      'the ${l.stirrupMm.toStringAsFixed(0)} mm link leaves room for $rows, '
      '${l.actualClearMm.toStringAsFixed(0)} mm clear in the fullest row against the '
      '${l.requiredClearMm.toStringAsFixed(0)} mm cl. 7-3-3-1 asks for at a '
      '${l.nominalMaxAggMm.toStringAsFixed(0)} mm aggregate';
  return l.escalated == null ? '$at.' : '$at. ${l.escalated}.';
}
