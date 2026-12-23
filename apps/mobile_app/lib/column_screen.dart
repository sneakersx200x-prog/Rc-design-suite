import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'building_model.dart';
import 'app_state.dart';
import 'column_biaxial_check.dart';
import 'column_convergence.dart';
import 'column_engine.dart';
import 'column_reference.dart';
import 'cover_inputs.dart';
import 'design/sheet_scaffold.dart';
import 'design/sheet_stored_values.dart';
import 'design/slab_drawings.dart';
import 'design/tie_detail_drawing.dart';
import 'design/tokens.dart';
import 'eval/workbook_service.dart';
import 'l10n.dart';
import 'stirrup_detail.dart';

// ---- columns --------------------------------------------------------------
// One row per active column and storey group, from the column engine, which is
// rebuilt in the app and checked against the Columns sheet's cached cells; it
// is not the evaluator. The screen opens on the governing row, the one with the
// highest utilisation of either kind, and every number says what it is.
class ColumnScreen extends StatefulWidget {
  const ColumnScreen({super.key});

  @override
  State<ColumnScreen> createState() => _ColumnScreenState();
}

class _ColumnScreenState extends State<ColumnScreen> {
  /// The app's own design, from its own model: the axial load is the two plane
  /// frames' support reactions at that column, each carrying the beam's own
  /// reaction correction factor computed from this model's loads, and the
  /// moments are the joint moments the same frames share with the column. His
  /// sheet has no frame in it, so his rows are shown beside these rather than
  /// underneath them.
  /// The design follows what he typed: the overrides live in the project, so a
  /// section or a load he sets is the one the checks use, and it survives a
  /// restart with the rest of the project.
  late ColumnConvergence convergence = _converge();
  late ColumnsDesign design = convergence.design;

  Map<String, double> get _overrides {
    final out = <String, double>{};
    for (final g in _base.groups) {
      for (final k in ['b', 'h', 'pu']) {
        final v = AppState.instance.number('columns', '${g.code}:$k', 0);
        if (v > 0) out['${g.code}:$k'] = v;
      }
    }
    return out;
  }

  late final ColumnsDesign _base = modelColumnDesign(BuildingModel());

  /// Analyse, design, re-solve on the sections the design chose, until a pass
  /// changes nothing. The screen refuses a design from a pass that did not
  /// settle: a design whose moments came from sections it no longer uses is the
  /// defect his workbook had, and printing it with a warning would be the same
  /// defect with a note on it.
  ColumnConvergence _converge() =>
      convergeColumns(BuildingModel(), overrides: _overrides);

  void _set(String code, String key, double v) {
    AppState.instance.touch('columns', '$code:$key', v);
    setState(() {
      convergence = _converge();
      design = convergence.design;
    });
  }

  late int _selected = _governingRow();
  int _tab = 0;

  int _governingRow() {
    var best = 0;
    var worst = -1.0;
    for (var i = 0; i < design.groups.length; i++) {
      final g = design.groups[i];
      final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
      if (u > worst) {
        worst = u;
        best = i;
      }
    }
    return best;
  }

  ColumnGroupResult get _row => design.groups[_selected];

  /// His printed row for the selected column and group.
  ///
  /// The codes do line up: his site numbering and the app's both run i-major
  /// over the same zero-based grid, so his C8 is the app's C8. What differs
  /// between the two rows is the design, not the column: his upper group at
  /// C8 is 300 x 300 where the app keeps 500 x 500, because his sheet shrinks
  /// the section down the building and the app's engine carries it down.
  ColumnReferenceRow? get _ref {
    for (final r in columnReference) {
      if (r.code == _row.code) return r;
    }
    return null;
  }

  double get _worstUtil {
    final g = _row;
    return g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
  }

  /// Utilisation is a ratio the engine compares against 1. Above 1 is a
  /// failure of that check, and the screen says so in red.
  Color get _wordColor => _worstUtil > 1.0 ? Sheet.p.fail : Sheet.p.review;

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: tr('Columns'),
      subtitle: tr('COLUMNS / STOREY GROUPS'),
      stateWord: _worstUtil > 1.0 ? 'FAIL' : 'REVIEW',
      stateColor: _wordColor,
      tabs: [tr('GROUPS'), tr('DETAIL')],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: _tab == 0 ? _groups() : _detail(),
    );
  }

  /// The pass count, whether it settled, and whether the moments the design was
  /// built on came from the sections it adopted.
  Widget _convergenceLine(List<ColumnGroupResult> groups) {
    final c = convergence;
    final ok = c.converged;
    final text = ok
        ? trf(
            'Analysis and design settled in {0} passes; the moments come from the sections the design '
            'adopted, so they are FRESH.',
            ['${c.passCount}'],
          )
        : trf(
            'NOT CONVERGED after {0} passes: the design moved {1} columns in the last pass, so its moments '
            'come from sections it no longer uses and the design is refused, not shown with a caveat.',
            ['${c.passCount}', '${c.passes.isEmpty ? 0 : c.passes.last.moved}'],
          );
    // The distribution is over the rows this strip sits above, not over the
    // columns behind them: a man reads the strip and then counts the list, and
    // the two must be the same population.
    final tally = groupSizeTally(groups);
    final sizes = tally.entries
        .map(
          (e) => trf('{0} at {1}', [
            isArabic ? '\u2068${e.value}\u2069' : '${e.value}',
            isArabic ? '\u2068${e.key}\u2069' : e.key,
          ]),
        )
        .join(isArabic ? '، ' : ', ');
    final stale = groups
        .where((g) => !c.isFresh(g.code.split('-').first))
        .length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: (ok ? Sheet.p.pass : Sheet.p.review).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: (ok ? Sheet.p.pass : Sheet.p.review).withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            softWrap: true,
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10,
              height: 1.4,
              color: ok ? Sheet.p.pass : Sheet.p.review,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            trf(
              '{0} groups from {1} columns. Sizes over the {2} groups: {3}. Highest bending utilisation {4}. '
              '{5} of {6} groups STALE.',
              [
                '${groups.length}',
                '${c.sectionsMm.length}',
                '${groups.length}',
                sizes,
                sym(c.maxBendingUtilisation.toStringAsFixed(3)),
                '$stale',
                '${groups.length}',
              ],
            ),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 9.5,
              height: 1.4,
              color: Sheet.p.muted,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _groups() {
    final groups = design.groups;
    return [
      _convergenceLine(groups),
      const SizedBox(height: 4),
      _basisLine(),
      const SizedBox(height: 6),
      SectionLabel(
        trf('{0} GROUPS', ['${groups.length}']),
        trailing: tr('tap a row'),
      ),
      const SizedBox(height: 8),
      for (var i = 0; i < groups.length; i++) _groupRow(i, groups[i]),
      const SizedBox(height: 14),
      Text(
        tr(
          'The list opens on the governing row: the group with the higher of its two utilisations.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          height: 1.4,
          color: Sheet.p.muted,
        ),
      ),
    ];
  }

  /// FRESH or STALE on the row's own moment: whether the frame that produced it
  /// was solved on the section this row ends up with.
  Widget _freshChip(String code) {
    final fresh = convergence.isFresh(code);
    final tone = fresh ? Sheet.p.pass : Sheet.p.review;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: tone.withValues(alpha: 0.45)),
      ),
      child: Text(
        fresh ? tr('FRESH') : tr('STALE'),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 8,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w700,
          color: tone,
        ),
      ),
    );
  }

  /// Rule: the frame's limits travel with its numbers. Wherever a frame moment is
  /// read, the basis is beside it.
  Widget _basisLine() => Text(
    tr(
      'Frame basis: a 2-D frame in the plane of each grid line, gross EI, fixed base, envelope over '
      'pattern loading. Interior supports are the soft end of what a 3-D frame would give.',
    ),
    textAlign: TextAlign.start,
    textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
    style: TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 9,
      height: 1.4,
      color: Sheet.p.mutedDeep,
    ),
  );

  Widget _groupRow(int i, ColumnGroupResult g) {
    final selected = i == _selected;
    final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
    final tone = u > 1.0 ? Sheet.p.fail : Sheet.p.review;
    return GestureDetector(
      onTap: () => setState(() {
        _selected = i;
        _tab = 1;
      }),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Sheet.p.fill.withValues(alpha: selected ? 0.07 : 0.03),
          border: Border.all(
            color: selected
                ? MColors.blue500.withValues(alpha: 0.55)
                : Sheet.p.fill.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 54,
              child: Text(
                g.code,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Sheet.p.ink,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trf('{0} × {1}   ·   {2}   ·   {3}', [
                      _n(g.bMm),
                      _n(g.hMm),
                      trf('{0} bars', ['${g.barCount}']),
                      sym('${g.steelPct.toStringAsFixed(2)} %'),
                    ]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 10.5,
                      color: Sheet.p.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    trf('group {0}   ·   {1} m', [
                      '${g.group}',
                      g.groupHeightM.toStringAsFixed(2),
                    ]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 8.5,
                      letterSpacing: 0.8,
                      color: Sheet.p.mutedDeep,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // The tie on the row itself: what a man buying steel needs from the
                  // list without opening the detail - the bar, the two spacings, how
                  // many, and how long each one is cut.
                  Text(
                    trf('tie {0} @ {1}/{2}   ·   {3} no.   ·   {4} m', [
                      sym('Ø${mm(g.tie.diaMm)}'),
                      sym(mm(g.tie.spacingMidMm)),
                      sym(mm(g.tie.spacingEndMm)),
                      sym('${g.tie.count}'),
                      sym(g.tie.cutLengthM.toStringAsFixed(2)),
                    ]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 8.5,
                      color: Sheet.p.muted,
                    ),
                  ),
                ],
              ),
            ),
            _freshChip(g.code),
            const SizedBox(width: 8),
            Text(
              u.toStringAsFixed(3),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: tone,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Two methods, two numbers, neither presented as the answer.
  ///
  /// Ours is the joint moment out of a 2-D frame solve: the column takes what
  /// the joint cannot pass to the beams and to the columns above and below. His
  /// is the beam's own end moment at that support, from a continuous-beam
  /// three-moment solution enveloped over four pattern cases, handed to the
  /// column whole. The two differ by an order of magnitude at an interior
  /// support and that is a property of the methods, not an error in either.
  Widget _twoMethods(ColumnGroupResult g) {
    final his = hisBeamEndMoments[g.code];
    if (his == null) return const SizedBox.shrink();
    final line = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 9.5,
      height: 1.45,
      color: Sheet.p.muted,
    );
    final strong = line.copyWith(color: Sheet.p.inkSoft);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Sheet.p.fill.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Sheet.p.fill.withValues(alpha: 0.10)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr('Two methods, two numbers. Neither is the answer to the other.'),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: strong,
          ),
          const SizedBox(height: 4),
          Text(
            trf('This app, frame joint moment: Mx {0}, My {1} kN·m.', [
              sym(g.mxKNm.toStringAsFixed(1)),
              sym(g.myKNm.toStringAsFixed(1)),
            ]),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: line,
          ),
          Text(
            trf('His sheet, beam-end moment: Mx {0}, My {1} kN·m.', [
              sym(his.mx.toStringAsFixed(1)),
              sym(his.my.toStringAsFixed(1)),
            ]),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: line,
          ),
          Text(
            trf(
              'Difference: Mx {0}, My {1} kN·m. Frame equilibrium designs this app; the beam-end '
              'moment is shown as the other method.',
              [
                sym((his.mx - g.mxKNm).abs().toStringAsFixed(1)),
                sym((his.my - g.myKNm).abs().toStringAsFixed(1)),
              ],
            ),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: line,
          ),
        ],
      ),
    );
  }

  List<Widget> _detail() {
    final g = _row;
    // The four-part shape: what this is and what it resolved to, then what drove
    // it, then what it decided, then the detail. A designer reads the top two
    // blocks for the decision and only comes down here for the rest.
    return [
      _Hero(g: g, util: _worstUtil),
      const SizedBox(height: 14),
      _twoMethods(g),
      const SizedBox(height: 24),
      // Only when his file is open: a heading with nothing under it is worse
      // than no heading.
      if (WorkbookService.source != null) ...[
        SectionLabel(
          tr('WHAT DROVE IT'),
          trailing: tr('his row, cell by cell'),
        ),
        const SizedBox(height: 8),
      ],
      SheetStoredValues(
        sheet: 'الأعمدة Columns',
        nameColumn: 'H',
        name: g.code,
        refs: const ['H', 'I', 'J', 'K', 'L', 'M', 'N', 'Y', 'DD'],
        labels: {'H': tr('Group'), 'DD': tr('Status, his own words')},
      ),
      const SizedBox(height: 24),
      if (_ref != null) ...[
        SectionLabel(
          tr('HIS SHEET, BUILD374, FROZEN'),
          trailing: tr('not his current file'),
        ),
        const SizedBox(height: 4),
        SheetValue(
          label: tr('Section'),
          value: sizePair(_n(_ref!.b), _n(_ref!.h)),
        ),
        if (hisBuild399Sections[_ref!.code] case final now?)
          SheetValue(
            label: tr('His current file, build399'),
            value: sizePair(_n(now.b), _n(now.h)),
          ),
        SheetValue(
          label: tr('Axial utilisation  Pd / P cap'),
          value: _ref!.axialUtil.toStringAsFixed(3),
        ),
        SheetValue(
          label: tr('Bending utilisation  max of the two axes'),
          value: _ref!.bendingUtil.toStringAsFixed(3),
        ),
        SheetValue(
          label: tr('Governing (derived)'),
          value: _ref!.governing.toStringAsFixed(3),
        ),
        SheetValue(label: tr('Rebar'), value: _ref!.rebar),
        SheetValue(
          label: tr('As provided'),
          value: _ref!.asProvided.toStringAsFixed(0),
          unit: 'mm²',
        ),
        const SizedBox(height: 6),
        Text(
          trf(
            'Cover, our own check: {0} mm against {1} mm required for {2} h ({4}). {3}',
            [
              design.config.coverMm.toStringAsFixed(0),
              design.config.fireCoverRequired.toStringAsFixed(0),
              design.config.fireHours.toString(),
              design.fireCoverPass ? tr('Passes.') : tr('Fails.'),
              arName('جدول\u00A0٢-٢٨'),
            ],
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 9.5,
            height: 1.4,
            color: design.fireCoverPass ? Sheet.p.pass : Sheet.p.review,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr(
            'His row for the same column and group, as his file prints it. The codes line up because both '
            'number the grid the same way, so this is the same column and the difference is the method. '
            'His sheet has no frame in it: on the solid-slab system it takes the edge column moment as the '
            'beam\'s simple-span wL squared over 8 straight through, and gives an interior column none at '
            'all, so this interior column\'s design moment is its minimum-eccentricity floor. This card '
            'takes the joint moment the plane frame shares with the column. Two methods, not two frames '
            'disagreeing.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 9.5,
            height: 1.4,
            color: Sheet.p.mutedDeep,
          ),
        ),
        const SizedBox(height: 24),
      ],
      SectionLabel(tr('WHAT IT DECIDED'), trailing: 'OWN ENGINE'),
      const SizedBox(height: 4),
      SheetValue(
        label: tr('Axial capacity  P cap'),
        value: g.pCapKN.toStringAsFixed(1),
        unit: 'kN',
      ),
      SheetValue(
        label: tr('Axial utilisation  Pd / P cap'),
        value: g.axialUtil.toStringAsFixed(3),
        state: tr(g.axialUtil > 1.0 ? 'OVER 1.0' : 'UNDER 1.0'),
        stateColor: g.axialUtil > 1.0 ? Sheet.p.fail : Sheet.p.review,
        valueColor: g.axialUtil > 1.0 ? Sheet.p.fail : null,
      ),
      SheetValue(
        label: tr('Bending utilisation  max of the two axes'),
        value: g.bendingUtil.toStringAsFixed(3),
        state: tr(g.bendingUtil > 1.0 ? 'OVER 1.0' : 'UNDER 1.0'),
        stateColor: g.bendingUtil > 1.0 ? Sheet.p.fail : Sheet.p.review,
        valueColor: g.bendingUtil > 1.0 ? Sheet.p.fail : null,
      ),
      SheetValue(
        label: tr('Steel provided  As'),
        value: g.asProvidedMm2.toStringAsFixed(0),
        unit: 'mm²',
      ),
      SheetValue(
        label: tr('Steel minimum  As,min'),
        value: g.asMinMm2.toStringAsFixed(0),
        unit: 'mm²',
      ),
      SheetValue(
        label: tr('Steel ratio'),
        value: g.steelPct.toStringAsFixed(2),
        unit: '%',
      ),
      const SizedBox(height: 10),
      _fireBlock(g),
      if (g.sizeOscillated)
        Padding(
          padding: EdgeInsets.only(top: 2, bottom: 2),
          child: Text(
            tr(
              'Section did not settle: the sizing iteration oscillated between two sizes on this group, '
              'and the larger of the two was taken. That is a guard, not a converged answer, and it is '
              'said here rather than hidden.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 10,
              height: 1.4,
              color: Color(0xFFE0A44A),
            ),
          ),
        ),
      if (g.sizeFromRowAbove)
        Padding(
          padding: EdgeInsets.only(top: 2, bottom: 2),
          child: Text(
            tr(
              'Section raised to the group above: this group sized smaller on its own load and was lifted '
              'to the size of the group above it, because a column is not detailed smaller than the one '
              'over it.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 10,
              height: 1.4,
              color: Sheet.p.muted,
            ),
          ),
        ),
      Text(
        tr(
          'Axial is the magnified load Pd over the axial capacity, which is the ratio his sheet prints; '
          'Pd carries the slenderness amplification, so Pu over the capacity would read lower and wrong. '
          'Bending is the larger of Mx over Mcap x and My over Mcap y, not a biaxial interaction surface, '
          'and it is not presented as one.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          height: 1.4,
          color: Sheet.p.mutedDeep,
        ),
      ),
      const SizedBox(height: 10),
      SheetValue(
        label: tr('Stirrup spacing, middle'),
        value: g.stirrupMidMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: tr('Stirrup spacing, ends'),
        value: g.stirrupEndMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: tr('Confinement length'),
        value: g.confineLengthMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(label: tr('Stirrup count'), value: '${g.stirrupCount}'),
      SheetValue(
        label: tr('Tie cut length, one'),
        value: g.tie.cutLengthMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      const SizedBox(height: 24),
      _editBlock(g),
      SectionLabel(
        tr('THE DETAIL'),
        trailing: trf('{0} · group {1}', [g.code, g.group.toString()]),
      ),
      const SizedBox(height: 10),
      Container(
        height: 200,
        decoration: sheetCard(),
        padding: const EdgeInsets.all(6),
        child: ColumnSectionDrawing(
          bMm: g.bMm,
          hMm: g.hMm,
          bars: g.barCount,
          barDiaMm: g.barDiaMm,
          stirrupDiaMm: g.stirrupDiaMm,
          // The cover is the design's, not this drawing's default: the tie has
          // to sit where the engine put it or the picture is of another column.
          coverMm: design.config.coverMm,
        ),
      ),
      const SizedBox(height: 18),
      _tieBlock(g),
      const SizedBox(height: 16),
      SheetValue(
        label: tr('Axial  Pu'),
        value: g.puKN.toStringAsFixed(1),
        unit: 'kN',
      ),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 4),
        child: Text(
          tr(
            'Pu is the beam line\'s own support reaction at this column, the largest any load pattern '
            'puts there, times the beam\'s reaction correction factor. The joint moments below come from '
            'the plane frame, which is what says how the joint shares.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 9.5,
            height: 1.4,
            color: Sheet.p.mutedDeep,
          ),
        ),
      ),
      // The moment the frame gives each storey, so the group cannot read as one
      // number repeated down the building.
      if (g.mxByStoreyKNm.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            trf('Mx by storey, bottom first: {0} kN·m', [
              g.mxByStoreyKNm.map((m) => m.toStringAsFixed(1)).join('  /  '),
            ]),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10.5,
              height: 1.35,
              color: Sheet.p.ink,
            ),
          ),
        ),
      if (g.myByStoreyKNm.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            trf('My by storey, bottom first: {0} kN·m', [
              g.myByStoreyKNm.map((m) => m.toStringAsFixed(1)).join('  /  '),
            ]),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10.5,
              height: 1.35,
              color: Sheet.p.ink,
            ),
          ),
        ),
      SheetValue(
        label: tr('Joint moment  Mx'),
        value: g.mxKNm.toStringAsFixed(2),
        unit: 'kN·m',
      ),
      SheetValue(
        label: tr('Joint moment  My'),
        value: g.myKNm.toStringAsFixed(2),
        unit: 'kN·m',
      ),
      SheetValue(
        label: tr('Design moment  Md x'),
        value: g.mdXKNm.toStringAsFixed(2),
        unit: 'kN·m',
      ),
      SheetValue(
        label: tr('Design moment  Md y'),
        value: g.mdYKNm.toStringAsFixed(2),
        unit: 'kN·m',
      ),
      // Where the design moment comes from, said where it is read. It is the
      // app's own frame analysis, and his sheet has no such cell: his rule takes
      // the edge column as wL squared over 8 and gives an interior column none.
      // His number is beside it for comparison and decides nothing.
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(
          tr(
            'The design moment comes from the app\'s frame analysis: the joint moment the plane frame '
            'shares with the column, then the second-order term. His sheet has no such cell, so there '
            'is no clause to cite. It takes the edge column as wL squared over 8 and gives an interior '
            'column none.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 9.5,
            height: 1.4,
            color: Sheet.p.mutedDeep,
          ),
        ),
      ),
      if (_ref != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            trf('His sheet, comparison only: Mx {0}, My {1} kN·m', [
              _ref!.mx.toStringAsFixed(1),
              _ref!.my.toStringAsFixed(1),
            ]),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 9.5,
              height: 1.4,
              color: Sheet.p.muted,
            ),
          ),
        ),
      _biaxialCrossCheck(g),
      SheetValue(
        label: tr('Slenderness  lambda'),
        value: g.lambda.toStringAsFixed(2),
      ),
      const SizedBox(height: 10),
      SheetValue(
        label: tr('Main steel'),
        value: g.mainSteelKg.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: tr('Stirrup steel'),
        value: g.stirrupSteelKg.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: tr('Concrete'),
        value: g.concreteM3.toStringAsFixed(3),
        unit: 'm³',
      ),
    ];
  }

  /// The tie as a detail: its shape, its hook, its dimensions, and the schedule
  /// row that carries its length, its count and its weight.
  ///
  /// Every number here is read from [ColumnGroupResult.tie], the same object the
  /// engine quantified this group with, so the drawing, the table and the
  /// "Stirrup steel" line above cannot print three different answers.
  Widget _tieBlock(ColumnGroupResult g) {
    final t = g.tie;
    final note = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 9,
      height: 1.5,
      color: Sheet.p.mutedDeep,
    );
    return Column(
      key: const ValueKey('tie-block'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(tr('THE TIE'), trailing: 'OWN ENGINE'),
        const SizedBox(height: 8),
        Container(
          height: 230,
          decoration: sheetCard(),
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 2),
          child: TieDetailDrawing(tie: t, barCount: g.barCount),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 150, height: 190, child: TieSpacingDrawing(tie: t)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trf(
                      '{0} closed tie, {1} x {2} mm outside, {3} mm cover, hooked on the corner bar.',
                      [
                        tr(t.shape.label),
                        sym(mm(t.widthNetMm)),
                        sym(mm(t.depthNetMm)),
                        sym(mm(t.coverMm)),
                      ],
                    ),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 10.5,
                      height: 1.35,
                      color: Sheet.p.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    trf(
                      '{0} at {1} centres in the middle of the storey and {2} over the confinement length at '
                      'each end, which is the lap zone at the bottom of every storey. The hooks change corner '
                      'from one tie to the next, so the column is not tied on one face all the way up '
                      '(أصل تفصيل).',
                      [
                        sym('Ø${mm(t.diaMm)}'),
                        sym(mm(t.spacingMidMm)),
                        sym(mm(t.spacingEndMm)),
                        sym('${t.count}'),
                      ],
                    ),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 10,
                      height: 1.4,
                      color: Sheet.p.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    trf(
                      'The first tie sits half an end spacing off the face - {0} mm here - so it is not on '
                      'the beam soffit where the beam\'s own bars run. The 2025 print we hold gives no '
                      'explicit dimension for this, so it is a detailing principle (أصل تفصيل), not a cited '
                      'clause; it changes no quantity, because the zone takes the same number of ties.',
                      [sym(mm(t.spacingEndMm / 2))],
                    ),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 10,
                      height: 1.4,
                      color: Sheet.p.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _tieSchedule(g),
        if (t.hasZones) ...[
          const SizedBox(height: 6),
          Text(
            trf(
              'Per storey: {0} ties in each end zone at {1} mm, {2} in the middle at {3} mm, so {4} ties a '
              'storey; {5} storeys plus the closing tie is {6}, the count above.',
              [
                sym('${t.endZoneTies}'),
                sym(mm(t.spacingEndMm)),
                sym('${t.midZoneTies}'),
                sym(mm(t.spacingMidMm)),
                sym('${t.tiesPerStorey}'),
                sym('${t.storeys}'),
                sym('${t.count}'),
              ],
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 9.5,
              height: 1.45,
              color: Sheet.p.muted,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          tr(
            'The hook: a closed tie with a 135° bend and a 10Ø straight return, ECP 203-2025 '
            'fig. 4-24, page 4-54. His workbook keeps a 75 mm floor on the return as well; it does not '
            'bind at the Ø8 tie these columns use, and it is carried so the cut length is his cell\'s '
            'number.',
          ),
          style: note,
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            'The net width and depth are the section less two covers, measured on the outside face of '
            'the tie. That is a detailing convention (أصل تفصيل), not a code clause: measured on the '
            'bar centreline the cut would be 4Ø shorter. Measured outside, a cut length comes out long '
            'rather than short, which is the safe direction for a tie that has to close.',
          ),
          style: note,
        ),
      ],
    );
  }

  /// The schedule: one row per mark, then the total. The total is the sum of the
  /// rows above it, which is the only reason a total is worth printing.
  Widget _tieSchedule(ColumnGroupResult g) {
    final t = g.tie;
    final cell = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 9.5,
      color: Sheet.p.ink,
    );

    Widget line(List<String> v, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              v[0],
              style: cell.copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              v[1],
              style: cell.copyWith(color: Sheet.p.muted, fontSize: 9),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              v[2],
              style: cell.copyWith(color: Sheet.p.muted, fontSize: 9),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              v[3],
              style: cell.copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          SizedBox(
            width: 26,
            child: Text(v[4], style: cell, textAlign: TextAlign.right),
          ),
          SizedBox(
            width: 56,
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(v[5], style: cell, textAlign: TextAlign.right),
            ),
          ),
        ],
      ),
    );

    final rows = <Widget>[
      line([
        'S1',
        trf('closed tie, {0}, hook {1}°', [
          tr(t.shape.label),
          sym(mm(t.hook.angleDeg)),
        ]),
        sym('Ø${mm(t.diaMm)}'),
        sym('${t.cutLengthM.toStringAsFixed(2)} m'),
        sym('${t.count}'),
        sym('${t.outerKg.toStringAsFixed(1)} kg'),
      ]),
      if (t.innerTieCount > 0)
        line([
          'S2',
          trf('inner ties, {0} per set at 0.6 of the outer', [
            sym('${t.innerTieCount}'),
          ]),
          sym('Ø${mm(t.diaMm)}'),
          '\u2014',
          sym('${t.innerTieCount * t.count}'),
          sym('${t.innerKg.toStringAsFixed(1)} kg'),
        ]),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        line([
          tr('Mark'),
          tr('Shape'),
          tr('Bar'),
          tr('Cut'),
          tr('No.'),
          tr('Weight'),
        ]),
        Divider(height: 8, thickness: 0.5, color: Sheet.p.hairline),
        ...rows,
        Divider(height: 8, thickness: 0.5, color: Sheet.p.hairline),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr('Total'),
                  style: cell.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                sym('${t.totalKg.toStringAsFixed(1)} kg'),
                style: cell.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// His numbers for this row: the section and the load. They are the design's
  /// own when he leaves them blank, and his when he sets them, and either way
  /// they are written to the project.
  Widget _editBlock(ColumnGroupResult g) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        SectionLabel(
          tr('YOUR SECTION AND LOAD'),
          trailing: 'written to the project',
        ),
        const SizedBox(height: 6),
        _EditRow(
          label: tr('Width  b'),
          value: AppState.instance.number('columns', '${g.code}:b', g.bMm),
          suffix: 'mm',
          onChanged: (v) => _set(g.code, 'b', v),
        ),
        _EditRow(
          label: tr('Depth  h'),
          value: AppState.instance.number('columns', '${g.code}:h', g.hMm),
          suffix: 'mm',
          onChanged: (v) => _set(g.code, 'h', v),
        ),
        _EditRow(
          label: tr('Axial  Pu'),
          value: AppState.instance.number('columns', '${g.code}:pu', g.puKN),
          suffix: 'kN',
          onChanged: (v) => _set(g.code, 'pu', v),
        ),
        Padding(
          padding: EdgeInsets.only(top: 2, bottom: 4),
          child: Text(
            'Leave a field as it is and the engine\'s own value stands. Type one and it replaces the '
            'engine\'s for this row: the capacities, the steel and the utilisation are recomputed on yours.',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 9.5,
              height: 1.4,
              color: Sheet.p.mutedDeep,
            ),
          ),
        ),
      ],
    );
  }

  /// His strain-compatibility cross-check, reproduced and labelled the way his
  /// sheet labels it. It is a second opinion on the section, not the verdict:
  /// the governing check above is the one the design path decides on, and this
  /// block says so in its own heading.
  Widget _biaxialCrossCheck(ColumnGroupResult g) {
    final c = design.config;
    final r = strainCompatCheck(
      bMm: g.bMm,
      hMm: g.hMm,
      dPrimeMm: c.coverMm + g.stirrupDiaMm + g.barDiaMm / 2,
      barsFaceB: g.barsPerFaceB,
      barsFaceH: g.barsPerFaceH,
      barDiaMm: g.barDiaMm,
      fcu: c.fcu,
      fy: c.fy,
      puKN: g.puKN,
      mEqXKNm: g.mEqXKNm,
      mEqYKNm: g.mEqYKNm,
    );
    final utilSc = math.max(
      r.mCapXKNm > 0 ? g.mEqXKNm / r.mCapXKNm : 0.0,
      r.mCapYKNm > 0 ? g.mEqYKNm / r.mCapYKNm : 0.0,
    );
    final dx = g.mCapXKNm > 0 ? 100 * (r.mCapXKNm / g.mCapXKNm - 1) : 0.0;
    final dy = g.mCapYKNm > 0 ? 100 * (r.mCapYKNm / g.mCapYKNm - 1) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          'STRAIN-COMPATIBILITY CROSS-CHECK  NOT VERIFIED',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 9,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w700,
            color: Sheet.p.muted,
          ),
        ),
        const SizedBox(height: 2),
        SheetValue(
          label: 'M cap sc x',
          value: r.mCapXKNm.toStringAsFixed(1),
          unit: 'kN·m',
          state: r.valid
              ? '${dx >= 0 ? '+' : ''}${dx.toStringAsFixed(1)}% vs the design path'
              : 'OUT OF RANGE',
          stateColor: Sheet.p.review,
        ),
        SheetValue(
          label: 'M cap sc y',
          value: r.mCapYKNm.toStringAsFixed(1),
          unit: 'kN·m',
          state: r.valid
              ? '${dy >= 0 ? '+' : ''}${dy.toStringAsFixed(1)}% vs the design path'
              : 'OUT OF RANGE',
          stateColor: Sheet.p.review,
        ),
        SheetValue(
          label: 'Utilisation sc',
          value: utilSc.toStringAsFixed(3),
          state: 'CROSS-CHECK ONLY',
          stateColor: Sheet.p.review,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 4),
          child: Text(
            '${r.note}. The governing check above does not move on this number: his sheet labels '
            'the cross-check NOT VERIFIED, and so does this card.',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 9.5,
              height: 1.4,
              color: Sheet.p.mutedDeep,
            ),
          ),
        ),
      ],
    );
  }

  /// The fire check, from the same cover model the inputs screen edits: his
  /// column cover, the two-hour requirement, and the least dimension the
  /// aggregate asks for.
  Widget _fireBlock(ColumnGroupResult g) {
    final covers = const CoverInputs().withGeometry(
      columnLeastDimensionMm: g.minDimMm,
    );
    final f = covers.column;
    final dimOk = covers.columnDimensionOk;
    final short = f.belowFireMinimum || !dimOk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fire, ${covers.fireHours.toStringAsFixed(0)} h',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
            color: short ? Sheet.p.review : Sheet.p.muted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          covers.verdictLine(f),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10.5,
            height: 1.4,
            color: short ? Sheet.p.review : Sheet.p.inkSoft,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          dimOk
              ? 'Least dimension ${g.minDimMm.toStringAsFixed(0)} mm meets the '
                    '${covers.columnMinimumLeastDimensionMm.toStringAsFixed(0)} mm the table asks for with '
                    '${covers.aggregate.label} aggregate'
              : 'Least dimension ${g.minDimMm.toStringAsFixed(0)} mm is below the '
                    '${covers.columnMinimumLeastDimensionMm.toStringAsFixed(0)} mm the table asks for with '
                    '${covers.aggregate.label} aggregate',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10.5,
            height: 1.4,
            color: dimOk ? Sheet.p.inkSoft : Sheet.p.fail,
          ),
        ),
        const SizedBox(height: 2),
        // Durability is a second requirement, not a second opinion: the cover has
        // to meet the greater of the fire value and the durability value.
        Text(
          covers.durabilityLine(f),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10.5,
            height: 1.4,
            color: f.durabilitySet && !f.durabilityGoverns
                ? Sheet.p.inkSoft
                : Sheet.p.review,
          ),
        ),
        if (covers.meshRuleLine(f) != null) ...[
          const SizedBox(height: 2),
          Text(
            covers.meshRuleLine(f)!,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 10.5,
              height: 1.4,
              color: Sheet.p.review,
            ),
          ),
        ],
        const SizedBox(height: 2),
        Text(
          covers.coverMeasurementPoint,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 9.5,
            height: 1.4,
            color: Sheet.p.mutedDeep,
          ),
        ),
      ],
    );
  }

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(0);
}

/// The number that decides this column, at the size it deserves. A designer
/// reads a screen for one decision; on a column it is how much of the section
/// the load uses up, and it should not have to be found in a list.
class _Hero extends StatelessWidget {
  const _Hero({required this.g, required this.util});
  final ColumnGroupResult g;
  final double util;

  @override
  Widget build(BuildContext context) {
    final over = util > 1.0;
    final tone = over ? Sheet.p.fail : Sheet.p.review;
    final governing = g.bendingUtil >= g.axialUtil ? 'bending' : 'axial';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tone.withValues(alpha: 0.16), tone.withValues(alpha: 0.04)],
        ),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'GOVERNING CHECK',
                style: MTypeSheet.meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${g.code}  ·  group ${g.group}',
                style: MTypeSheet.meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                util.toStringAsFixed(3),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 40,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                  color: tone,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  over ? 'over 1.0' : 'under 1.0',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tone,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'governed by $governing  ·  axial ${g.axialUtil.toStringAsFixed(3)}  ·  bending ${g.bendingUtil.toStringAsFixed(3)}',
            style: MTypeSheet.item.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 11,
              color: Sheet.p.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// One editable number on a card: the value, its unit, and a field that writes
/// through to the project as it is typed.
class _EditRow extends StatefulWidget {
  const _EditRow({
    required this.label,
    required this.value,
    required this.suffix,
    required this.onChanged,
  });

  final String label;
  final double value;
  final String suffix;
  final ValueChanged<double> onChanged;

  @override
  State<_EditRow> createState() => _EditRowState();
}

class _EditRowState extends State<_EditRow> {
  late final TextEditingController _c = TextEditingController(
    text: widget.value.toStringAsFixed(
      widget.value == widget.value.roundToDouble() ? 0 : 1,
    ),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.label,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 11,
                color: Sheet.p.inkSoft,
              ),
            ),
          ),
          SizedBox(
            width: 96,
            child: Focus(
              // Leaving the field is a commit: a number he can see on the screen
              // has to be the number that counts, whether or not he pressed done.
              onFocusChange: (has) {
                if (!has) _commit();
              },
              child: TextField(
                controller: _c,
                textAlign: TextAlign.right,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 13,
                  color: Sheet.p.ink,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  suffixText: widget.suffix,
                  suffixStyle: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 9.5,
                    color: Sheet.p.muted,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(7),
                    borderSide: BorderSide(
                      color: Sheet.p.fill.withValues(alpha: 0.18),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(7),
                    borderSide: const BorderSide(color: MColors.blue500),
                  ),
                ),
                onSubmitted: (t) {
                  _commit();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A value that parses and is positive is a value. Anything else leaves the
  /// number as it was and puts the old one back in the field, so a half-typed
  /// entry is not read as zero.
  void _commit() {
    final v = double.tryParse(_c.text.trim());
    if (v == null || v <= 0) {
      _c.text = widget.value.toStringAsFixed(
        widget.value == widget.value.roundToDouble() ? 0 : 1,
      );
      return;
    }
    widget.onChanged(v);
  }
}
