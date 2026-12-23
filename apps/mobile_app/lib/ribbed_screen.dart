import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'loads_engine.dart';
import 'ribbed_slab.dart';

// ---- hollow block slab (الهوردي) ------------------------------------------
// Ribbed and waffle slabs, designed by the app's own module from the engineer's
// numbers: the dimensional limits of 6-2-2-1 and 6-2-2-5, the branch of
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

  bool get _flangeComplete =>
      (AppState.instance.project?.value<String>('ribbed', 'flange') ??
          'incomplete') ==
      'complete';

  /// The names of this screen's own inputs that the project has not set.
  List<String> get _unset => [
    if (_in('shortSpanM') == null) 'short span',
    if (_in('longSpanM') == null) 'long span',
    if (_in('liveKnm2') == null) 'live load',
    if (_in('ribSpacingMm') == null) 'rib spacing',
    if (_in('ribWidthMm') == null) 'rib width',
    if (_in('toppingMm') == null) 'topping thickness',
    if (_in('depthMm') == null) 'overall depth',
    if (_in('ccShortSpanM') == null) 'centre-to-centre span, short direction',
    if (_in('ccLongSpanM') == null) 'centre-to-centre span, long direction',
    if (_in('bearingMm') == null) 'bearing',
    if (_in('colAMm') == null) 'column width A',
    if (_in('colBMm') == null) 'column width B',
  ];

  /// The panel, or null when this screen's own inputs are not all set.
  RibbedPanelDesign? get _design {
    final materials = materialsFromAppState();
    final covers = coverReadinessFromAppState();
    if (_unset.isNotEmpty || !materials.complete) return null;
    final short = _in('shortSpanM')!;
    final long = _in('longSpanM')!;
    return ribbedPanelDesign(
      dimensions: RibbedDimensions(
        kind: RibbedKind.ribbed,
        ribSpacingMm: _in('ribSpacingMm')!,
        ribWidthMm: _in('ribWidthMm')!,
        toppingMm: _in('toppingMm')!,
        depthMm: _in('depthMm')!,
      ),
      shortSpanM: short,
      longSpanM: long,
      wuKnm2: computeLoads(referenceLoadsInputs()).ultimate,
      liveLoadKnm2: _in('liveKnm2')!,
      flangeComplete: _flangeComplete,
      toppingMm: _in('toppingMm')!,
      coverMm: covers.covers.slabMm,
      barMm: 12,
      fcu: materials.fcu!,
      fy: materials.fy!,
      ccSpanShortM: _in('ccShortSpanM'),
      ccSpanLongM: _in('ccLongSpanM'),
      bearingMm: _in('bearingMm'),
      // The widths only check that the clear span and the centre-to-centre
      // span agree; they never replace the centre-to-centre span.
      columnWidthsShortMm: [_in('colAMm')!, _in('colBMm')!],
      columnWidthsLongMm: [_in('colAMm')!, _in('colBMm')!],
      oneWay: long / short >= 2,
    );
  }

  /// Whether the caveats after the first are open.
  bool _caveatsOpen = false;

  void _set(String key, double v) {
    AppState.instance.touch('ribbed', key, v);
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
      ],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: _tab == 0 ? _designTab(d) : _inputsTab(),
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
        ),
        SheetValue(
          label: tr('alpha'),
          value: d.moments!.alpha.toStringAsFixed(3),
          // The code applies the coefficient as a share of w on its own
          // direction, so the note says what the app does with it, not what the
          // table's author meant by it.
          note: tr('the share of w the short direction is designed for'),
        ),
        SheetValue(
          label: tr('beta'),
          value: d.moments!.beta.toStringAsFixed(3),
          note: tr('the share of w the long direction is designed for'),
        ),
        SheetValue(
          label: tr('alpha + beta'),
          value: d.moments!.sum.toStringAsFixed(3),
          // The sum is what the table prints. What it costs the panel is
          // stated at the top of the tab, in arithmetic, before the numbers.
          note: d.moments!.sum < 1
              ? tr('below one on every printed row')
              : tr('exactly one: the whole load on the two directions'),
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
        unit: 'mm²',
        note: d.rib!.governedByMinimum
            ? tr('the minimum governs, not the moment')
            : tr('the moment governs'),
      ),
      SheetValue(
        label: tr('Moment on one rib'),
        value: d.rib!.momentPerRibKNm.toStringAsFixed(1),
        unit: 'kNm',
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
        label: tr('Distribution mesh'),
        value: d.topping!.distributionMeshMm2PerM.toStringAsFixed(0),
        unit: 'mm²/m',
        note: tr('3 phi 6 per metre, the clause floor'),
      ),
      const SizedBox(height: 10),
      SectionLabel(tr('TRANSVERSE RIBS'), trailing: '6-2-2-2 p.6-15'),
      const SizedBox(height: 4),
      SheetValue(
        label: tr('Count'),
        value: '${d.transverse!.count}',
        note: tr('at mid-span'),
      ),
      SheetValue(
        label: tr('Bottom steel'),
        value: d.transverse!.bottomSteelMm2.toStringAsFixed(0),
        unit: 'mm²',
        note: tr('never less than the main rib'),
      ),
      SheetValue(
        label: tr('Top steel'),
        value: d.transverse!.topSteelMm2.toStringAsFixed(0),
        unit: 'mm²',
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
          _num('Rib spacing mm', 'ribSpacingMm'),
          _num('Rib width mm', 'ribWidthMm'),
          _num('Topping mm', 'toppingMm'),
          _num('Depth mm', 'depthMm'),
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
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 9.5,
          height: 1.45,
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
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 11.5,
          height: 1.5,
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
    final sumSentence = !d.oneWay && d.moments!.sum < 1
        ? 'alpha + beta = ${d.moments!.sum.toStringAsFixed(3)}: the two '
              'directions are designed for '
              '${(d.moments!.sum * 100).toStringAsFixed(1)}% of w\u00b7L\u00b2/8. '
              'Clauses 6-2-2-1 to 6-2-2-4 were read in full: the code gives no '
              'note on where the remainder goes.'
        : null;
    final span = d.spanCheck?.caveat;
    return <String>[
      if (span != null) span,
      if (sumSentence != null) sumSentence,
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
                  fontSize: 10,
                  letterSpacing: 0.6,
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
        fontFamilyFallback: const ['NotoSansArabic'],
        fontSize: 10.5,
        height: 1.45,
        color: context.palette.ink,
      ),
    ),
  );
}
