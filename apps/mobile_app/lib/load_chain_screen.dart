import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'footing_engine.dart';
import 'footings_project.dart';
import 'building_chain.dart';
import 'load_chain.dart';
import 'l10n.dart';

// The load chain screen: one graph, read from two ends.
//
// A column is opened and it says what stands on it: which panels reach it,
// through which beam, how many square metres and how many kilonewtons. A panel
// is opened and it says where its load goes. Every row is an edge of the chain,
// so the two lists are the same list read in opposite directions, and neither
// can show a number the other does not.
//
// The verdict at the top is the module's whole point: what the slabs put in
// against what the soil takes. A difference is named in kN and the columns that
// have no footing are listed, because a total that silently drops them is the
// kind of number that gets built.
class LoadChainScreen extends StatefulWidget {
  const LoadChainScreen({super.key});

  @override
  State<LoadChainScreen> createState() => _LoadChainScreenState();
}

class _LoadChainScreenState extends State<LoadChainScreen> {
  int _tab = 0;

  /// The storey this screen is showing. The building is a stack of chains, and
  /// one number for all of them is the number this screen was built to stop
  /// being the only one.
  int _level = 0;

  String? _column;
  String? _panel;
  String? _element;

  @override
  Widget build(BuildContext context) {
    final building = AppState.instance.buildingChain;
    final level = _level.clamp(0, building.storeys.length - 1);
    final chain = building.storeys[level].chain;
    // A chain with no elements has nothing to draw, and this screen indexes the
    // first column and the first panel. The chain starts at the loads, so until
    // they are entered there is no edge to show: the screen names the missing
    // input instead of throwing on an empty list.
    if (chain.elements.isEmpty) {
      return SheetScaffold(
        title: tr('Load chain'),
        subtitle: 'Slab to beam to column to soil',
        // Nothing is computed on this branch, so it claims no state: a chip
        // here would be a word about a number that does not exist.
        tabs: const [],
        tabIndex: 0,
        onTab: (_) {},
        children: [
          Text(
            'The chain is not drawn: '
            '${AppState.instance.model.designLoadMissing ?? "the model has no elements"}. '
            'Enter the loads on the Loads screen and the chain builds itself '
            'from them.',
            style: TextStyle(color: context.palette.review, height: 1.5),
          ),
        ],
      );
    }
    final diff = chain.differenceKN;
    final conserved = chain.conserved;
    final unfounded = chain.noPathKN > LoadChain.toleranceKN;
    // A chain that could not be finished is neither balanced nor leaking: the
    // screen says it cannot say yet, and points at the stage that is missing.
    final tone = conserved == false
        ? context.palette.fail
        : conserved == null || unfounded
        ? context.palette.review
        : context.palette.pass;

    // The elements that take a load and hand none on: the cuts.
    final cuts = [
      for (final e in chain.elements)
        // The soil is where the chain ends, not a cut: it is the last edge and
        // it has nowhere further to go by design.
        if (e.kind != ChainKind.soil &&
            chain.leavingFrom(e.id).isEmpty &&
            chain.arrivingAt(e.id).isNotEmpty)
          e,
    ];
    final columns = [
      for (final e in chain.elements)
        if (e.kind == ChainKind.column) e,
    ];
    final panels = [
      for (final e in chain.elements)
        if (e.kind == ChainKind.panel) e,
    ];

    final selectedColumn = _column ?? columns.first.id;
    final selectedPanel = _panel ?? panels.first.id;

    return SheetScaffold(
      title: 'Load chain',
      subtitle: 'Slab to beam to column to soil',
      stateWord: conserved == false
          ? 'LEAK'
          : conserved == null
          ? 'INCOMPLETE'
          : unfounded
          ? 'NO FOOTING'
          : 'BALANCED',
      stateColor: tone,
      tabs: const ['Columns', 'Panels', 'Element', 'Tree', 'Totals'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: [
        // The storeys, side by side, with each one's own slab: the building is
        // a stack, and one aggregate number hides that the first floor's slab
        // and the second's are two different slabs.
        SectionLabel(tr('The storeys'), trailing: tr('PER STOREY')),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: building.storeys.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final s = building.storeys[i];
              final on = i == level;
              final load = s.slabKN;
              return InkWell(
                onTap: () => setState(() {
                  _level = i;
                  _column = null;
                  _panel = null;
                }),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: on
                        ? context.palette.ink.withValues(alpha: 0.10)
                        : Colors.transparent,
                    border: Border.all(
                      color: on
                          ? context.palette.ink.withValues(alpha: 0.5)
                          : context.palette.ink.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        tr('Floor {0}').replaceFirst('{0}', '${i + 1}'),
                        style: TextStyle(
                          color: context.palette.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${s.panelAreaM2.toStringAsFixed(2)} m2'
                        '${load == null ? '' : ' · ${load.toStringAsFixed(0)} kN'}',
                        style: TextStyle(
                          color: context.palette.muted,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_tab == 0) ...[
          const SectionLabel('What a column carries', trailing: 'OWN ENGINE'),
          _Picker(
            ids: [for (final e in columns) e.id],
            selected: selectedColumn,
            onPick: (id) => setState(() => _column = id),
          ),
          ..._columnRows(chain, selectedColumn, building: building),
        ],
        if (_tab == 1) ...[
          const SectionLabel('Where a panel goes', trailing: 'OWN ENGINE'),
          _Picker(
            ids: [for (final e in panels) e.id],
            selected: selectedPanel,
            onPick: (id) => setState(() => _panel = id),
          ),
          ..._panelRows(chain, selectedPanel),
        ],
        if (_tab == 2) ...[
          const SectionLabel(
            'One element, both ways',
            trailing: 'CARRIES FROM / HANDS TO',
          ),
          _Picker(
            ids: [for (final e in chain.elements) e.id],
            selected: _element ?? chain.elements.first.id,
            onPick: (id) => setState(() => _element = id),
          ),
          ..._elementRows(chain, _element ?? chain.elements.first.id),
        ],
        if (_tab == 3) ...[
          const SectionLabel(
            'The tree, level by level',
            trailing: 'EVERY NUMBER SOURCED',
          ),
          // A stage with no number prints "not computed" and why. Printing a
          // zero would say the load is nothing, which is a different claim.
          for (final st in chain.stages)
            SheetValue(
              label: st.name,
              value: st.computed ? st.totalKN!.toStringAsFixed(2) : '\u2014',
              unit: st.computed ? 'kN' : '',
              valueColor: st.computed ? null : context.palette.muted,
              source: !st.computed
                  ? 'not computed: ${st.notComputed ?? 'an input is missing'}'
                  : (st.perFloorKN ?? 0) > 0
                  ? '${st.perFloorKN!.toStringAsFixed(2)} kN a floor x '
                        '${chain.floors} floors \u00b7 ${st.source}'
                  : st.source,
            ),
          const SizedBox(height: 6),
          SheetValue(
            label: 'Slab against soil',
            value: chain.firstToLastKN?.toStringAsFixed(2) ?? '\u2014',
            unit: 'kN',
            state: 'THE DIFFERENCE',
            stateColor: context.palette.inkSoft,
            source:
                'the soil takes the floors plus the columns\' own weight; '
                'the slabs are the floors alone, so the gap is the columns',
          ),
          SheetValue(
            label: 'Columns with no footing',
            value: chain.unfoundedBaseKN.toStringAsFixed(2),
            unit: 'kN',
            state: chain.unfoundedBaseKN > LoadChain.toleranceKN
                ? 'NOT IN THE SOIL'
                : 'NONE',
            stateColor: chain.unfoundedBaseKN > LoadChain.toleranceKN
                ? context.palette.review
                : context.palette.pass,
            source: 'the only line that leaves the last stage short',
          ),
        ],
        if (_tab == 4) ...[
          const SectionLabel('The whole chain', trailing: 'OWN ENGINE'),
          SheetValue(
            label: 'Slab area the chain carries',
            value: chain.panelAreaM2.toStringAsFixed(2),
            unit: 'm2',
            source: 'every panel, once',
          ),
          if (chain.loads != null) ...[
            SheetValue(
              label: 'Slab self weight',
              value: chain.loads!.slabSelfKnm2?.toStringAsFixed(3) ?? '-',
              unit: 'kN/m2',
              // One left-to-right run per pair: inside an Arabic sentence the
              // two numbers would otherwise be reversed against each other.
              source: trf('thickness {0}', [
                sizePair(
                  '${(chain.loads!.slabThicknessM * 1000).toStringAsFixed(0)} mm',
                  '${chain.loads!.concreteKnm3.toStringAsFixed(0)} kN/m3',
                ),
              ]),
            ),
            SheetValue(
              label: 'Finishes, partitions, plaster',
              value: chain.loads!.sdlKnm2 == null
                  ? 'not entered'
                  : chain.loads!.sdlKnm2!.toStringAsFixed(3),
              unit: 'kN/m2',
              source: 'an input, not computed here',
            ),
            SheetValue(
              label: 'Live load',
              value: chain.loads!.liveKnm2 == null
                  ? 'not entered'
                  : chain.loads!.liveKnm2!.toStringAsFixed(3),
              unit: 'kN/m2',
              source: 'an input, not computed here',
            ),
          ],
          SheetValue(
            label: 'Areal design load',
            value: chain.arealKNm2 == null
                ? 'not entered'
                : chain.arealKNm2!.toStringAsFixed(3),
            unit: 'kN/m2',
            source: chain.arealKNm2 == null
                ? 'the Loads screen has a box empty, so there is no design load'
                : trf('{0} dead + {1} live', [
                    sizePair(
                      '1.4',
                      chain.loads!.totalDeadKnm2!.toStringAsFixed(3),
                    ),
                    sizePair('1.6', chain.loads!.liveKnm2!.toStringAsFixed(3)),
                  ]),
          ),
          SheetValue(
            label: 'Area of holes in the floors',
            value: chain.openingAreaM2.toStringAsFixed(2),
            unit: 'm2',
            source: 'taken out of the panels, not carried',
          ),
          SheetValue(
            label: trf('Columns\' own weight, {0} columns', [
              '${columns.length}',
            ]),
            value: chain.selfWeightKN.toStringAsFixed(2),
            unit: 'kN',
            source:
                'every column, section x its own length x 25 kN/m3, counted '
                'once at the base',
          ),
          SheetValue(
            label: 'Into the slabs, one floor',
            value: chain.panelTotalKN == null
                ? 'not read'
                : chain.panelTotalKN!.toStringAsFixed(2),
            unit: 'kN',
            source: 'area x areal load',
          ),
          SheetValue(
            label: 'Out of the columns, one floor',
            value: chain.columnTotalPerFloorKN.toStringAsFixed(2),
            unit: 'kN',
            source: 'the sum of the edges, not a copy of the line above',
          ),
          SheetValue(
            label: 'Into the soil, all floors',
            value: chain.soilTotalKN.toStringAsFixed(2),
            unit: 'kN',
            source: trf('every footing, {0} floors', ['${chain.floors}']),
          ),
          SheetValue(
            label: 'Columns with no footing under them',
            value: chain.noPathKN.toStringAsFixed(2),
            unit: 'kN',
            source: 'named below, not dropped',
            valueColor: chain.noPathKN > LoadChain.toleranceKN
                ? context.palette.fail
                : null,
          ),
          SheetValue(
            label: 'Difference, in less out',
            value: diff == null ? 'not read' : diff.toStringAsFixed(6),
            unit: 'kN',
            state: conserved == null
                ? 'NOT CHECKED'
                : conserved
                ? 'BALANCED'
                : 'LEAK',
            stateColor: tone,
            source: trf(
              'slabs over {0} floors + columns\' weight, less what the soil and '
              'the columns with no footing take',
              ['${chain.floors}'],
            ),
          ),
          const SizedBox(height: 8),
          const SectionLabel(
            'Elements that do not balance',
            trailing: 'EVERY EDGE',
          ),
          for (final c in chain.checks.where((c) => !c.ok))
            SheetValue(
              label: c.elementId,
              value: c.differenceKN.toStringAsFixed(3),
              unit: 'kN',
              state: 'LEAK',
              stateColor: context.palette.fail,
              source: c.note,
            ),
          if (chain.checks.every((c) => c.ok))
            const SheetValue(
              label: 'Beams and columns',
              value: 'in equals out',
              unit: '',
              source:
                  'every beam and column in the middle: what arrives also '
                  'leaves, and each edge is counted once',
            ),
          const SizedBox(height: 8),
          const SectionLabel('Holes in the floors', trailing: 'AN INPUT'),
          _Openings(
            openings: AppState.instance.openings,
            onChange: (list) {
              AppState.instance.setOpenings(list);
              setState(() {});
            },
          ),
          const SizedBox(height: 10),
          const SectionLabel('Where the load stops', trailing: 'EVERY CUT'),
          if (cuts.isEmpty)
            // The section above already says what this is, so the row carries
            // the answer and nothing else: a long caption beside a big value
            // and a note on one line is three things fighting for one line, and
            // it read as a collision. The sentence that explains it goes under
            // the value, where it has the whole width.
            const SheetValue(
              label: '',
              value: 'no cut',
              unit: '',
              source:
                  'every element that takes a load hands it on, and each '
                  'edge has a next one',
            )
          else
            for (final e in cuts)
              SheetValue(
                label: e.label,
                value: chain
                    .arrivingAt(e.id)
                    .fold(0.0, (a, l) => a + l.loadKN)
                    .toStringAsFixed(2),
                unit: 'kN',
                state: 'STOPS',
                stateColor: context.palette.review,
                source: 'nothing carries it on: no footing under this column',
              ),
          const SizedBox(height: 8),
          const SectionLabel('Columns reaching no soil', trailing: 'NAMED'),
          if (unfounded)
            if (_columnsWithoutFooting(chain).isNotEmpty)
              _AddFootings(
                count: _columnsWithoutFooting(chain).length,
                onAdd: () => _addMissingFootings(chain),
              ),
          for (final e in columns)
            if (chain.leavingFrom(e.id).isEmpty)
              SheetValue(
                label: e.label,
                value:
                    (chain.arrivingAt(e.id).fold(0.0, (a, l) => a + l.loadKN) *
                            chain.floors)
                        .toStringAsFixed(2),
                unit: 'kN',
                source: 'no footing in the footings screen',
              ),
        ],
      ],
    );
  }

  /// The columns the footings screen has no row for.
  ///
  /// The chain lists only the footings it could design, so a row that exists
  /// but has no design - no grades, no soil - is missing from `chain.footings`
  /// while the screen already holds it. What is asked here is whether the
  /// screen has the column, not whether the chain could size it: planting a
  /// second row under a column that already has one is the duplication this
  /// set exists to prevent, and it doubled every column when the design
  /// refused.
  List<ChainElement> _columnsWithoutFooting(LoadChain chain) => [
    for (final e in chain.elements)
      if (e.kind == ChainKind.column &&
          !FootingsProject.shared.columns.any((f) => f.code == e.id))
        e,
  ];

  /// Adds a footing row for every column the chain has none under, carrying
  /// the load the chain computes for that column.
  ///
  /// The two moments are left at zero and the screen says so: a moment is not
  /// something the chain knows, and a footing designed on an invented one would
  /// be worse than a footing that says its moment has not been entered.
  void _addMissingFootings(LoadChain chain) {
    final model = AppState.instance.model;
    final byId = {for (final c in model.columns) c.id: c};
    var added = 0;
    final addedCodes = <String>[];
    for (final e in _columnsWithoutFooting(chain)) {
      final node = byId[e.id];
      // The floors' share once per floor, and the column's own weight once:
      // summing every edge and multiplying by the floors would count the
      // column five times.
      final perFloor = chain
          .arrivingAt(e.id)
          .where((l) => l.from != LoadChain.kSelfWeight)
          .fold(0.0, (a, l) => a + l.loadKN);
      final own = chain
          .arrivingAt(e.id)
          .where((l) => l.from == LoadChain.kSelfWeight)
          .fold(0.0, (a, l) => a + l.loadKN);
      final type = switch (node?.kind) {
        'corner' => FootingType.corner,
        'edge' => FootingType.edge,
        _ => FootingType.interior,
      };
      FootingsProject.shared.columns.add(
        FootingColumn(
          code: e.id,
          type: type,
          puKN: perFloor * chain.floors + own,
          columnBMm: model.columnSideM * 1000,
          columnHMm: model.columnSideM * 1000,
          mxKNm: 0,
          myKNm: 0,
        ),
      );
      added++;
      addedCodes.add(e.id);
    }
    // The row exists now, so the footings screen has a thickness, so the levels
    // have a column length, so the chain has the column's own weight. The
    // number the row was planted with was the chain's before it knew the
    // length - the row would have carried a base load missing the column, and
    // the footings screen would have designed on it while the chain showed the
    // difference. So the chain is read again and the added rows are written
    // what it says now, until it stops moving: a bigger footing is a shorter
    // column, and a shorter column is a smaller load.
    for (var pass = 0; pass < 4; pass++) {
      final now = AppState.instance.loadChain;
      var moved = 0.0;
      for (final code in addedCodes) {
        final links = now.arrivingAt(code);
        if (links.isEmpty) continue;
        // The floors' share once per floor and the column's own weight once:
        // summing the links alone is one floor plus the column, which is the
        // number the row is planted with and not the base load.
        final perFloor = links
            .where((l) => l.from != LoadChain.kSelfWeight)
            .fold(0.0, (a, l) => a + l.loadKN);
        final own = links
            .where((l) => l.from == LoadChain.kSelfWeight)
            .fold(0.0, (a, l) => a + l.loadKN);
        final base = perFloor * now.floors + own;
        for (final row in FootingsProject.shared.columns) {
          if (row.code != code) continue;
          if ((base - row.puKN).abs() > moved) moved = (base - row.puKN).abs();
          row.puKN = base;
        }
      }
      if (moved <= 0.05) break;
    }
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          '$added footing rows added: the chain\'s load, moments still zero.',
        ),
      ),
    );
  }

  /// One element, read both ways: what arrives on it and where each of those
  /// numbers came from, and what it hands on. An element with something
  /// arriving and nothing leaving is where the load stops, and the screen says
  /// that in words instead of printing an empty list.
  List<Widget> _elementRows(LoadChain chain, String id) {
    final arriving = chain.arrivingAt(id);
    final leaving = chain.leavingFrom(id);
    final out = <Widget>[
      SheetValue(
        label: 'Arrives here',
        value: arriving.fold(0.0, (a, l) => a + l.loadKN).toStringAsFixed(2),
        unit: 'kN',
        source: arriving.isEmpty
            ? 'nothing: this is where the load starts'
            : '${arriving.length} edge${arriving.length == 1 ? "" : "s"}',
      ),
      SheetValue(
        label: 'Hands on',
        value: leaving.fold(0.0, (a, l) => a + l.loadKN).toStringAsFixed(2),
        unit: 'kN',
        state: leaving.isEmpty && arriving.isNotEmpty ? 'STOPS HERE' : null,
        stateColor: leaving.isEmpty && arriving.isNotEmpty
            ? context.palette.review
            : null,
        source: leaving.isEmpty
            ? (arriving.isEmpty
                  ? 'nothing arrives, nothing leaves'
                  : 'nothing carries it: the load reaches no soil from here')
            : '${leaving.length} edge${leaving.length == 1 ? "" : "s"}',
      ),
      const SizedBox(height: 6),
      const SectionLabel('Carries from', trailing: 'SOURCES'),
    ];
    for (final l in arriving) {
      out.add(
        SheetValue(
          label: l.from,
          value: l.loadKN.toStringAsFixed(2),
          unit: 'kN',
          source: l.basis,
        ),
      );
    }
    out.add(const SizedBox(height: 6));
    out.add(const SectionLabel('Hands to', trailing: 'SOURCES'));
    for (final l in leaving) {
      out.add(
        SheetValue(
          label: l.to,
          value: l.loadKN.toStringAsFixed(2),
          unit: 'kN',
          source: l.basis,
        ),
      );
    }
    return out;
  }

  List<Widget> _columnRows(
    LoadChain chain,
    String columnId, {
    BuildingChain? building,
  }) {
    final paths = chain.pathsTo(columnId);
    // The chain hands this column one link per floor from the beam ends, and one
    // more: its own weight over its whole length, from the top of the footing to
    // the roof. That one is not a floor's load, and folding it into the row
    // labelled "Load, one floor" made the row 237.89 kN for a column whose beam
    // ends bring 132.21 - and then the base row multiplied it by five and counted
    // the column's weight five times.
    final arriving = chain.arrivingAt(columnId);
    final ownWeight = arriving
        .where((l) => l.from == LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    final perFloor = arriving
        .where((l) => l.from != LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    final area = paths.fold(0.0, (a, p) => a + p.areaM2);
    final designed = chain.designedPuFor(columnId);
    // What the column carries at its base: every storey's share that stands on
    // it plus the column itself, from the building's own chains. This storey's
    // chain alone is one floor's load, and printing that as the base of a
    // ground column under-reports the column by every storey above it.
    final base = building == null
        ? perFloor * chain.floors + ownWeight
        : building.baseLoadOf(columnId);
    final out = <Widget>[
      SheetValue(
        label: 'Area of slab it stands under',
        value: area.toStringAsFixed(3),
        unit: 'm2',
        source: trf('{0} routes, each counted once', ['${paths.length}']),
      ),
      SheetValue(
        label: 'Load, one floor',
        value: perFloor.toStringAsFixed(2),
        unit: 'kN',
        // What the number is, not a formula it does not satisfy. The area above
        // is the panel area the column stands under; the load is what the beam
        // ends arrive with, their shares added. The two are not one
        // multiplication - at C1 the panel area times the areal load is 96.40 kN
        // against an arriving 89.18 - so the line does not claim to be one.
        source: 'the beam ends arriving here, their shares added',
      ),
      SheetValue(
        label: "The column's own weight",
        value: ownWeight.toStringAsFixed(2),
        unit: 'kN',
        source: 'its section x its whole length, counted once',
      ),
      SheetValue(
        label: 'Load at the base',
        value: base.toStringAsFixed(2),
        unit: 'kN',
        source: building == null
            ? 'one floor x ${chain.floors} floors, plus its own weight once'
            : tr('every storey that stands on it, plus the column itself'),
      ),
    ];
    // The row prints whether or not the footings screen holds a number. It used
    // to be skipped when that number was zero, and a screen showing no load at
    // all then read as agreement: the two figures were 756 kN apart and the row
    // that said so was the one thing missing from the page. A missing number is
    // the loudest disagreement of the three, not the quietest.
    if (designed <= 0) {
      out.add(
        SheetValue(
          label: 'The footings screen holds',
          value: '\u2014',
          unit: 'kN',
          state: 'NO LOAD AT ALL',
          stateColor: context.palette.review,
          source: trf(
            'the chain gives {0} kN; the footings screen shows no load for this '
            'column, so the two cannot be compared',
            [base.toStringAsFixed(2)],
          ),
        ),
      );
    } else {
      final gap = base - designed;
      out.add(
        SheetValue(
          label: 'The footings screen holds',
          value: designed.toStringAsFixed(2),
          unit: 'kN',
          state: gap.abs() <= 0.5 ? 'MATCHES THE CHAIN' : 'ITS OWN VALUE',
          stateColor: gap.abs() <= 0.5
              ? context.palette.pass
              : context.palette.review,
          // Both numbers, always, and whose each one is. The footing's load is
          // a number the footings screen holds - the app's starting value until
          // he edits it - and it is not the chain's. Printing only the smaller
          // of the two would hide the difference that matters.
          source: trf(
            "the chain gives {0} kN; the footings screen's own figure differs "
            'by {1} kN',
            [base.toStringAsFixed(2), gap.toStringAsFixed(2)],
          ),
        ),
      );
    }
    out.add(const SizedBox(height: 6));
    out.add(const SectionLabel('Through which beam', trailing: 'ROUTES'));
    for (final p in paths) {
      out.add(
        SheetValue(
          label: trf('{0} via {1}', [p.panelId, p.beamId]),
          value: p.areaM2.toStringAsFixed(3),
          unit: 'm2',
          // The area is geometric; the load the column takes is the
          // continuous beam's reaction, which is a different number on
          // purpose and is printed above.
          source: trf('geometric share, {0} kN at the areal load', [
            p.loadKN.toStringAsFixed(2),
          ]),
        ),
      );
    }
    return out;
  }

  List<Widget> _panelRows(LoadChain chain, String panelId) {
    final leaving = chain.leavingFrom(panelId);
    final out = <Widget>[
      SheetValue(
        label: 'Area',
        value: leaving.fold(0.0, (a, l) => a + l.areaM2).toStringAsFixed(3),
        unit: 'm2',
        source: 'split between the beams around it',
      ),
      SheetValue(
        label: 'Load, one floor',
        value: leaving.fold(0.0, (a, l) => a + l.loadKN).toStringAsFixed(2),
        unit: 'kN',
        source: chain.arealKNm2 == null
            ? 'no design load'
            : trf('area x {0} kN/m2', [chain.arealKNm2!.toStringAsFixed(3)]),
      ),
      const SizedBox(height: 6),
      const SectionLabel('Which beams take it', trailing: 'EDGES'),
    ];
    for (final l in leaving) {
      out.add(
        SheetValue(
          label: l.to,
          value: l.areaM2.toStringAsFixed(3),
          unit: 'm2',
          source: l.basis,
        ),
      );
    }
    return out;
  }
}

/// A row of small chips, one per element, so a reader can move from one column
/// to the next without leaving the screen.
class _Picker extends StatelessWidget {
  const _Picker({
    required this.ids,
    required this.selected,
    required this.onPick,
  });

  final List<String> ids;
  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final id in ids)
          GestureDetector(
            onTap: () => onPick(id),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: id == selected
                    ? MColors.blue500.withValues(alpha: 0.18)
                    : context.palette.fill.withValues(alpha: 0.05),
                border: Border.all(
                  color: id == selected
                      ? MColors.blue500
                      : context.palette.hairline,
                ),
              ),
              child: Text(
                id,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: id == selected
                      ? MColors.blue500
                      : context.palette.inkSoft,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// The one action this screen takes: a footing row for every column that has
/// none, loaded with the chain's own number instead of leaving him to hunt for
/// the columns by hand.
class _AddFootings extends StatelessWidget {
  const _AddFootings({required this.count, required this.onAdd});

  final int count;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: GestureDetector(
      onTap: onAdd,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: MColors.blue500.withValues(alpha: 0.14),
          border: Border.all(color: MColors.blue500.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.add_circle_outline,
              size: 16,
              color: MColors.blue500,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Add $count footing row${count == 1 ? "" : "s"}, on the '
                'chain\'s load',
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: MColors.blue500,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The holes in the floors, as rectangles in plan.
///
/// A hole takes its area out of the panel it stands in, so the load that would
/// have stood on it never reaches a beam. The editor is here because the chain
/// is where the effect shows: add a hole and the slab stage, the beams, the
/// columns, the footings and the soil all come down by the same load.
class _Openings extends StatefulWidget {
  const _Openings({required this.openings, required this.onChange});

  final List<SlabOpening> openings;
  final ValueChanged<List<SlabOpening>> onChange;

  @override
  State<_Openings> createState() => _OpeningsState();
}

class _OpeningsState extends State<_Openings> {
  late List<SlabOpening> _list = [...widget.openings];

  void _set(int i, int field, String raw) {
    final v = double.tryParse(raw.trim());
    if (v == null) return;
    final o = _list[i];
    final next = SlabOpening(
      x0: field == 0 ? v : o.x0,
      y0: field == 1 ? v : o.y0,
      x1: field == 2 ? v : o.x1,
      y1: field == 3 ? v : o.y1,
    );
    _list = [..._list]..[i] = next;
    widget.onChange(_list);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < _list.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final (field, label) in const [
                      (0, 'x0'),
                      (1, 'y0'),
                      (2, 'x1'),
                      (3, 'y1'),
                    ])
                      SizedBox(
                        width: 66,
                        child: TextFormField(
                          initialValue: switch (field) {
                            0 => _list[i].x0.toStringAsFixed(2),
                            1 => _list[i].y0.toStringAsFixed(2),
                            2 => _list[i].x1.toStringAsFixed(2),
                            _ => _list[i].y1.toStringAsFixed(2),
                          },
                          style: const TextStyle(fontSize: 11),
                          decoration: InputDecoration(
                            labelText: label,
                            isDense: true,
                          ),
                          onChanged: (v) => _set(i, field, v),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                '${_list[i].areaM2.toStringAsFixed(2)} m2',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10.5,
                  color: context.palette.inkSoft,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 15),
                onPressed: () {
                  _list = [..._list]..removeAt(i);
                  widget.onChange(_list);
                  setState(() {});
                },
              ),
            ],
          ),
        ),
      TextButton.icon(
        onPressed: () {
          // A 2 x 2 m hole at the middle of the first bay: a starting point he
          // moves, not a hole the app decided the building has.
          final m = AppState.instance.model;
          final cx = (m.xSpans.isEmpty ? 5.0 : m.xSpans.first) / 2;
          final cy = (m.ySpans.isEmpty ? 6.0 : m.ySpans.first) / 2;
          _list = [
            ..._list,
            SlabOpening(x0: cx - 1, y0: cy - 1, x1: cx + 1, y1: cy + 1),
          ];
          widget.onChange(_list);
          setState(() {});
        },
        icon: const Icon(Icons.add, size: 15),
        label: const Text('Add a hole'),
      ),
    ],
  );
}
