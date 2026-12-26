import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'verification/element_checks.dart';
import 'verification/verification_tab.dart';
import 'ribbed_slab.dart';
import 'slab_self_weight.dart';

// ---- hollow block slab (الهوردي) ------------------------------------------
// Ribbed and waffle slabs, designed by the app's own module from the engineer's
// numbers: the dimensional limits of 6-2-2-1 and 6-2-3, the branch of
// 6-2-2-3 that picks the α/β table, the moments, the rib's steel, the topping
// with its 3 φ6 mesh, and the transverse ribs.
//
// Nothing here is read from a file. Every number on the page is either the
// engineer's input or the module's, and where the module has no printed source
// for a case the panel is refused with the clause that refused it.
class RibbedScreen extends StatefulWidget {
  const RibbedScreen({super.key});

  @override
  State<RibbedScreen> createState() => _RibbedScreenState();
}

class _RibbedScreenState extends State<RibbedScreen> {
  int _tab = 0;

  /// A number the project holds for this module, or null when it holds none.
  double? _in(String key) =>
      AppState.instance.project?.value<num>('ribbed', key)?.toDouble();

  /// The figures this panel is held against: the project's, or the engine's
  /// defaults when it has set none.
  ///
  /// They are the app's numbers, not the clause's - the bodies of 6-2-2-1 and
  /// 6-2-3 have not been read - so they are inputs a project can see and
  /// change, with the source printed under them, rather than constants buried
  /// in the engine. A default that a project has not touched leaves every
  /// design exactly where it was.
  RibbedLimits get _limits => RibbedLimits(
    spacingRibbedMm: _in('limitSpacingRibbedMm') ?? 700,
    spacingWaffleMm: _in('limitSpacingWaffleMm') ?? 1500,
    ribWidthFloorMm: _in('limitRibWidthMm') ?? 100,
    toppingFloorMm: _in('limitToppingMm') ?? 50,
    bearingMm: _in('limitBearingMm') ?? 200,
  );

  /// The support state the engineer entered, or null when the field is empty.
  /// Null is not a default: a panel whose support is not entered has no support
  /// moment, and the screen asks for the field.
  RibbedSupportState? get _support {
    final raw = AppState.instance.project?.value<String>('ribbed', 'support');
    if (raw == null || raw.isEmpty) return null;
    for (final st in RibbedSupportState.values) {
      if (st.name == raw) return st;
    }
    return null;
  }

  bool get _flangeComplete =>
      (AppState.instance.project?.value<String>('ribbed', 'flange') ??
          'incomplete') ==
      'complete';

  /// The spacings the project's own grid carries in one direction, in metres.
  ///
  /// Read from what the project stores, not from [AppState.model]: that getter
  /// falls back to a default grid, and a default grid is not the engineer's
  /// building. Empty when the project has no grid of its own in this direction.
  List<double> _storedSpans(String key) {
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
  double? _gridCc(String key) {
    final spans = _storedSpans(key);
    return spans.length == 1 ? spans.first : null;
  }

  /// Where the centre-to-centre span of a direction came from.
  String _ccSource(String gridKey, String typedKey) {
    if (_gridCc(gridKey) != null) return 'the project grid';
    if (_in(typedKey) != null) return 'entered on this screen';
    return 'not set';
  }

  /// The names of this screen's own inputs that the project has not set.
  /// The names of this screen's own inputs that the project has not set, and
  /// the loads it cannot design without: the ribbed panel used to be designed
  /// on the workbook's reference loads, so it was a panel for the sheet's
  /// building rather than this one.
  List<String> get _unset => [
    if (AppState.instance.loadsResult == null) 'the design load',
    if (_in('shortSpanM') == null) 'short span',
    if (_in('longSpanM') == null) 'long span',
    if (_in('liveKnm2') == null) 'live load',
    if (_in('ribSpacingMm') == null) 'rib spacing',
    if (_in('ribWidthMm') == null) 'rib width',
    if (_in('toppingMm') == null) 'topping thickness',
    if (_in('depthMm') == null) 'overall depth',
    if (_floorKind == SlabKind.hollowBlock && _in('blockKnm3') == null)
      'the block density',
    if (_gridCc('xSpans') == null && _in('ccShortSpanM') == null)
      'centre-to-centre span, short direction',
    if (_gridCc('ySpans') == null && _in('ccLongSpanM') == null)
      'centre-to-centre span, long direction',
    if (_in('bearingMm') == null) 'bearing',
    if (_in('colAMm') == null) 'column width A',
    if (_in('colBMm') == null) 'column width B',
    if (_support == null) 'support state',
  ];

  /// The two spacings disagreeing, in words, or null when they agree or only
  /// one of them is entered.
  ///
  /// e and S are the same dimension stated two ways: S = e + b. A screen that
  /// took one field for both let a project saved at e = 400 be read as centres
  /// after a change of meaning, and the panel was then designed on a strip of
  /// slab 120 mm narrower than the one it holds. Both are on the screen with
  /// their names on them, and when the two numbers a reader entered do not add
  /// up the sheet refuses and says by how much rather than picking one.
  String? get _spacingMismatch {
    final e = _in('ribSpacingMm');
    final s = _in('centreSpacingMm');
    final b = _in('ribWidthMm');
    if (e == null || s == null || b == null) return null;
    final sum = e + b;
    if ((s - sum).abs() <= 1) return null;
    return 'e + b = ${sum.toStringAsFixed(0)} mm and S = '
        '${s.toStringAsFixed(0)} mm, ${(s - sum).abs().toStringAsFixed(0)} mm '
        'apart';
  }

  /// The panel, or null when this screen's own inputs are not all set.
  RibbedPanelDesign? get _design {
    final materials = materialsFromAppState();
    final covers = coverReadinessFromAppState();
    if (_unset.isNotEmpty || !materials.complete) return null;
    if (_spacingMismatch != null) return null;
    final short = _in('shortSpanM')!;
    final long = _in('longSpanM')!;
    return ribbedPanelDesign(
      dimensions: RibbedDimensions(
        kind: RibbedKind.ribbed,
        ribSpacingMm: _in('ribSpacingMm')!,
        ribWidthMm: _in('ribWidthMm')!,
        toppingMm: _in('toppingMm')!,
        depthMm: _in('depthMm')!,
        limits: _limits,
      ),
      shortSpanM: short,
      longSpanM: long,
      wuKnm2: AppState.instance.loadsResult!.ultimate,
      liveLoadKnm2: _in('liveKnm2')!,
      flangeComplete: _flangeComplete,
      toppingMm: _in('toppingMm')!,
      coverMm: covers.covers.slabMm,
      barMm: 12,
      fcu: materials.fcu!,
      fy: materials.fy!,
      // The grid's own spacing wins over a number typed here: it is the
      // project's, and the panel is one of its bays. A typed value is used only
      // when the grid does not give one.
      ccSpanShortM: _gridCc('xSpans') ?? _in('ccShortSpanM'),
      ccSpanLongM: _gridCc('ySpans') ?? _in('ccLongSpanM'),
      bearingMm: _in('bearingMm'),
      // The widths only check that the clear span and the centre-to-centre
      // span agree; they never replace the centre-to-centre span.
      columnWidthsShortMm: [_in('colAMm')!, _in('colBMm')!],
      columnWidthsLongMm: [_in('colAMm')!, _in('colBMm')!],
      oneWay: long / short >= 2,
      support: _support,
    );
  }

  /// Whether the caveats after the first are open.
  bool _caveatsOpen = false;

  void _set(String key, double v) {
    AppState.instance.touch('ribbed', key, v);
    setState(() {});
  }

  /// The floor this building has. The loads read it: a solid slab weighs its
  /// thickness, a hollow-block one weighs its topping, its ribs and its blocks.
  SlabKind get _floorKind =>
      AppState.instance.text('ribbed', 'floorKind', 'solid') == 'hollowBlock'
      ? SlabKind.hollowBlock
      : SlabKind.solid;

  void _setFloorKind(SlabKind k) {
    AppState.instance.touch('ribbed', 'floorKind', k.name);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final d = _design;
    return SheetScaffold(
      unsetInputs: [
        ..._unset,
        ...materialsFromAppState().unset,
        ...coverReadinessFromAppState().unset,
        if (_spacingMismatch != null) 'e and S disagree: $_spacingMismatch',
      ],
      title: 'Hollow block',
      subtitle: 'RIBBED SLAB / 6-2-2',
      stateWord: d == null || d.refused
          ? 'REVIEW'
          : (d.limitFailures.isEmpty ? 'OPEN' : 'REVIEW'),
      stateColor: d == null || d.refused || d.limitFailures.isNotEmpty
          ? context.palette.review
          : context.palette.pass,
      tabs: [
        'DESIGN${d != null && !d.refused && !_caveatsOpen && _orderedCaveats(d).length > 1 ? ' \u2022${_orderedCaveats(d).length - 1}' : ''}',
        'INPUTS',
        'CHECKS AND TESTS',
      ],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: _tab == 0 || d == null
          ? _designTab(d)
          : (_tab == 1
                ? _inputsTab()
                : [VerificationTab(sheet: ribbedVerification(d))]),
    );
  }

  List<Widget> _designTab(RibbedPanelDesign? d) {
    if (d == null) {
      return [
        _block(
          tr(
            'No panel is designed yet. The project has not set the values '
            'listed above. Enter them on the INPUTS tab.',
          ),
        ),
      ];
    }
    if (d.refused) {
      // No number beside the word refused: a figure next to it reads as a
      // design, grey or not.
      return [_block(tr(d.refusalReason))];
    }
    // What the table's sum costs the panel, as arithmetic: the two directions
    // are designed for the sum's share of w·L²/8. Clauses 6-2-2-1 to 6-2-2-4
    // were read in full and print no note on where the rest goes, so the
    // sentence says the code is silent, not that the app has not read it.
    // Computed from the moments, never typed in.
    final caveats = _orderedCaveats(d);
    return [
      // The caveats come first, whole. A caveat under a table is one the reader
      // has already used the table without.
      if (caveats.isNotEmpty) ...[
        _caveatStrip(caveats),
        const SizedBox(height: 8),
      ],
      SectionLabel(
        tr(d.oneWay ? 'ONE WAY' : 'TWO WAY'),
        trailing: d.oneWay ? tr('no alpha, no beta') : tr(d.branch!.clause),
      ),
      const SizedBox(height: 4),
      if (!d.oneWay) ...[
        // The table's short name in the value slot: the whole citation does
        // not fit the row on a phone, and a clipped citation is worse than a
        // short one with its clause beside it.
        SheetValue(
          label: tr('Table'),
          value: d.moments!.basis.contains('6-2-a') ? '6-2-a' : '6-2-b',
          source: d.moments!.basis,
          note: d.branch!.caseInWords,
        ),
        SheetValue(
          label: tr('Centre to centre'),
          value: d.spanCheck == null
              ? tr('not set')
              : '${(d.spanCheck!.ccSpanM * 1000).toStringAsFixed(0)} mm',
          note:
              '${_ccSource('xSpans', 'ccShortSpanM')} / '
              '${_ccSource('ySpans', 'ccLongSpanM')}',
        ),
        SheetValue(
          label: tr('alpha'),
          value: d.moments!.alpha.toStringAsFixed(3),
          // Eq [6-7a]: M1 = alpha * w * a^2 / 8. The coefficient is a moment
          // coefficient for its own direction, not a share of the load, and
          // the two coefficients do not add up to one by design.
          note: tr('moment coefficient, short direction'),
        ),
        SheetValue(
          label: tr('beta'),
          value: d.moments!.beta.toStringAsFixed(3),
          note: tr('moment coefficient, long direction'),
        ),
        SheetValue(
          label: tr('M short'),
          value: d.moments!.mShortKNmPerM.toStringAsFixed(1),
          unit: 'kNm/m',
        ),
        SheetValue(
          label: tr('M long'),
          value: d.moments!.mLongKNmPerM.toStringAsFixed(1),
          unit: 'kNm/m',
        ),
      ],
      const SizedBox(height: 10),
      SectionLabel(tr('THE RIB'), trailing: '6-2-2-1'),
      const SizedBox(height: 4),
      SheetValue(
        label: tr('Steel in the rib'),
        value: d.rib!.asRequiredMm2.toStringAsFixed(0),
        unit: unitOf('mm²'),
        note: d.rib!.governedByMinimum
            ? tr('the minimum governs, not the moment')
            : tr('the moment governs'),
      ),
      SheetValue(
        label: tr('Support state'),
        value: d.support == null ? tr('not set') : tr(d.support!.label),
        note: d.support == null
            ? tr('no support moment is designed without it')
            : tr(d.support!.clause),
      ),
      SheetValue(
        label: tr('Top steel at the support'),
        value: d.topSteel == null
            ? tr('none')
            : d.topSteel!.asRequiredMm2.toStringAsFixed(0),
        unit: d.topSteel == null ? '' : unitOf('mm²'),
        note: d.topSteel == null
            ? tr('a simply supported panel has no support moment')
            : 'M ${d.hoggingKNmPerM!.toStringAsFixed(1)} kNm/m',
      ),
      SheetValue(
        label: tr('Bottom bars'),
        value: d.curtailment == null
            ? tr('not set')
            : '${d.curtailment!.barsRequired} \u00d7 12',
        note: d.curtailment == null
            ? ''
            : d.curtailment!.cutOffFromFaceMm == null
            ? tr('every bar runs the whole span')
            : 'stop at ${d.curtailment!.cutOffFromFaceMm!.toStringAsFixed(0)} '
                  'mm from the face',
      ),
      SheetValue(
        label: tr('Moment on one rib'),
        value: d.rib!.momentPerRibKNm.toStringAsFixed(1),
        unit: unitOf('kNm'),
        note: tr('the moment per metre over the rib spacing'),
      ),
      const SizedBox(height: 10),
      SectionLabel(tr('THE TOPPING'), trailing: '6-2-2-2'),
      const SizedBox(height: 4),
      SheetValue(
        label: tr('Steel in the topping'),
        value:
            (d.topping!.asFlexureMm2PerM > d.topping!.asMinMm2PerM
                    ? d.topping!.asFlexureMm2PerM
                    : d.topping!.asMinMm2PerM)
                .toStringAsFixed(0),
        unit: 'mm²/m',
        note: d.topping!.governedByMinimum
            ? tr('the minimum governs')
            : tr('the moment governs'),
      ),
      SheetValue(
        label: tr('Block sub-slab'),
        value: d.subSlab == null
            ? tr('not set')
            : '${d.subSlab!.clearSpanMm.toStringAsFixed(0)} mm',
        unit: '',
        note: d.subSlab == null
            ? ''
            : 'w l²/8 = ${d.subSlab!.momentKNmPerM.toStringAsFixed(1)} kNm/m'
                  ' \u00b7 ${d.subSlab!.steelMm2PerM.toStringAsFixed(0)} mm²/m',
      ),
      SheetValue(
        label: tr('Distribution mesh'),
        value: d.topping!.distributionMeshMm2PerM.toStringAsFixed(0),
        unit: 'mm²/m',
        note: tr('3 phi 6 per metre, the clause floor'),
      ),
      const SizedBox(height: 10),
      SectionLabel(tr('TRANSVERSE RIBS'), trailing: '6-2-2-2 pp.6-14, 6-15'),
      const SizedBox(height: 4),
      SheetValue(
        label: tr('Count'),
        value: '${d.transverse!.count}',
        // The span the count was taken on, in words and in metres: the clause
        // counts on the span of the main ribs, and in a one-way panel that is
        // the short span. A count with no span beside it is a count the reader
        // has to guess the basis of.
        note:
            '${tr('at mid-span, counted on')} '
            '${d.transverse!.spanM.toStringAsFixed(2)} ${tr('m')} - '
            '${tr(d.transverse!.spanLabel)}',
      ),
      SheetValue(
        label: tr('Bottom steel'),
        value: d.transverse!.bottomSteelMm2.toStringAsFixed(0),
        unit: unitOf('mm²'),
        note: tr('never less than the main rib'),
      ),
      SheetValue(
        label: tr('Top steel'),
        value: d.transverse!.topSteelMm2.toStringAsFixed(0),
        unit: unitOf('mm²'),
        note: tr('half the bottom, not less'),
      ),
      if (d.limitFailures.isNotEmpty) ...[
        const SizedBox(height: 10),
        SectionLabel(tr('LIMITS NOT MET'), trailing: '6-2-2-1'),
        const SizedBox(height: 4),
        for (final f in d.limitFailures)
          _caveat(
            '${f.clause}: ${f.what} is ${f.given.toStringAsFixed(0)} '
            '${f.unit}, the code requires ${f.required}',
          ),
      ],
    ];
  }

  List<Widget> _inputsTab() {
    return [
      SectionLabel(tr('THE FLOOR'), trailing: tr('YOURS TO SET')),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final k in SlabKind.values)
            ChoiceChip(
              label: Text(tr(k.label)),
              selected: _floorKind == k,
              onSelected: (_) => _setFloorKind(k),
            ),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        tr(
          'Which floor this building has. The loads are weighed by it: a solid '
          'slab weighs its thickness, and a hollow-block floor weighs the '
          'topping, the ribs and the blocks between them, which is lighter for '
          'the same depth. Every beam, column and footing reads that weight.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.4),
          color: context.palette.muted,
        ),
      ),
      const SizedBox(height: 14),
      SectionLabel(tr('THE PANEL'), trailing: tr('YOURS TO SET')),
      const SizedBox(height: 8),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _num('Clear short m', 'shortSpanM'),
          _num('Clear long m', 'longSpanM'),
          _num('C/c short m', 'ccShortSpanM'),
          _num('C/c long m', 'ccLongSpanM'),
          _num('Bearing mm', 'bearingMm'),
          _num('Column A mm', 'colAMm'),
          _num('Column B mm', 'colBMm'),
          _num('Live kN/m²', 'liveKnm2'),
          // Two fields, two names, because they are two different dimensions:
          // e is the clear space the clause's limits are on, and S is the strip
          // of slab one rib carries. S = e + b.
          _num('e clear space mm', 'ribSpacingMm'),
          _num('S centres mm', 'centreSpacingMm'),
          _num('Rib width b mm', 'ribWidthMm'),
          _num('Topping mm', 'toppingMm'),
          _num('Depth mm', 'depthMm'),
          // His input, and only his: the workbook has no cell for the block.
          _num('Block kN/m³', 'blockKnm3'),
        ],
      ),
      const SizedBox(height: 8),
      SheetValue(
        label: tr('e and S'),
        value: _in('ribSpacingMm') == null || _in('ribWidthMm') == null
            ? '—'
            : '${_in('ribSpacingMm')!.toStringAsFixed(0)} / '
                  '${(_in('ribSpacingMm')! + _in('ribWidthMm')!).toStringAsFixed(0)}',
        unit: 'mm',
        note: tr('clear space e, and centres S = e + b'),
      ),
      const SizedBox(height: 12),
      SectionLabel(tr('LIMITS THE APP SETS'), trailing: tr('YOURS TO CHANGE')),
      const SizedBox(height: 6),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _num('Ribbed spacing max mm', 'limitSpacingRibbedMm'),
          _num('Waffle spacing max mm', 'limitSpacingWaffleMm'),
          _num('Rib width floor mm', 'limitRibWidthMm'),
          _num('Topping floor mm', 'limitToppingMm'),
          _num('Bearing min mm', 'limitBearingMm'),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        _limits.source('', arabic: isArabic),
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: context.palette.mutedDeep),
      ),
      const SizedBox(height: 12),
      SectionLabel(tr('SUPPORT'), trailing: '6-2-2 p.6-5'),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        children: [
          for (final state in RibbedSupportState.values)
            ChoiceChip(
              label: Text(tr(state.label)),
              selected: _support == state,
              onSelected: (_) {
                AppState.instance.project?.setValue(
                  'ribbed',
                  'support',
                  state.name,
                );
                setState(() {});
              },
            ),
        ],
      ),
      const SizedBox(height: 12),
      SectionLabel(tr('COMPRESSION FLANGE'), trailing: '6-2-2-3'),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        children: [
          for (final complete in [true, false])
            ChoiceChip(
              label: Text(tr(complete ? 'complete' : 'incomplete')),
              selected: _flangeComplete == complete,
              onSelected: (_) {
                AppState.instance.project?.setValue(
                  'ribbed',
                  'flange',
                  complete ? 'complete' : 'incomplete',
                );
                setState(() {});
              },
            ),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        tr(
          'A complete flange with a live load above 5 kN/m² has no printed '
          'alpha and beta: the code sends it to table (6-3), which is the flat '
          'slab thickness table. That panel is refused rather than distributed '
          'with (6-2-a).',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.45),
          color: context.palette.muted,
        ),
      ),
    ];
  }

  Widget _num(String label, String key) {
    final v = _in(key);
    return SizedBox(
      width: 108,
      child: TextFormField(
        initialValue: v == null
            ? ''
            : (v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v'),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: tr(label)),
        onChanged: (t) {
          final p = double.tryParse(t.trim());
          if (p == null || p <= 0) return;
          _set(key, p);
        },
      ),
    );
  }

  Widget _block(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.review.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.palette.review.withValues(alpha: 0.55),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 11.5,
          height: lineHeight(1.5),
          color: context.palette.ink,
        ),
      ),
    );
  }

  /// The caveats in the order of their effect on the design: one that moves a
  /// number comes before one that says where a number came from. A warning
  /// under a list of warnings is a warning nobody reads, so the first is
  /// printed and the rest open on a tap.
  List<String> _orderedCaveats(RibbedPanelDesign d) {
    // There is no shortfall to report when alpha + beta is under one: table
    // (6-1) p.6-8 prints 0.69 to 0.93, and the two directions are designed for
    // M1 = alpha w a^2/8 and M2 = beta w b^2/8 on two different spans, not for
    // two shares of one w L^2/8. A warning that added them and called the rest
    // missing sent a reader looking for a load the code never claimed.
    final span = d.spanCheck?.caveat;
    return <String>[
      if (span != null) span,
      if (d.curtailment != null) d.curtailment!.caveat,
      if (d.subSlab != null) d.subSlab!.caveat,
      for (final c in d.caveats)
        if (c != span) c,
    ];
  }

  Widget _caveatStrip(List<String> list) {
    if (list.isEmpty) return const SizedBox.shrink();
    final hidden = list.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: hidden == 0
              ? null
              : () => setState(() => _caveatsOpen = !_caveatsOpen),
          child: Row(
            children: [
              Text(
                '${list.length} caveat${list.length == 1 ? '' : 's'}',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10,
                  letterSpacing: track(0.6),
                  color: context.palette.muted,
                ),
              ),
              if (hidden > 0) ...[
                const SizedBox(width: 4),
                Icon(
                  _caveatsOpen ? Icons.expand_less : Icons.expand_more,
                  size: 14,
                  color: context.palette.muted,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        _caveat(list.first),
        if (_caveatsOpen)
          for (final c in list.skip(1)) ...[
            const SizedBox(height: 8),
            _caveat(c),
          ],
      ],
    );
  }

  Widget _caveat(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: context.palette.review.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: context.palette.review.withValues(alpha: 0.5)),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontSize: 10.5,
        height: lineHeight(1.45),
        color: context.palette.ink,
      ),
    ),
  );
}
