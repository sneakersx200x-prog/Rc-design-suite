// The seismic page: the zone, the spectrum, the period, the base shear, the
// storey distribution and the two global checks, each step carrying the clause
// and the page it came from in ECP 201 (2012) chapter 8.
//
// The calculation is lib/seismic_engine.dart and nothing here recomputes a
// number: this file asks the engine's questions, prints its chain, and stops
// where the engine stops. Every input starts empty - a_g is the table's or the
// map's, never a default - and a question the engine needs that nobody answered
// is named where the number would have been.
//
// Three states by name: «لسه مدخلتش» an input the engine asked for is missing,
// «الكود بيرفض» the chapter forbids the building or the method, «مش منفّذ» the
// app does not carry that part of the chapter. A refusal keeps its clause and
// its page; it is never drawn as an unfinished form.

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'number_input.dart';
import 'seismic_card.dart';
import 'seismic_detailing.dart';
import 'seismic_engine.dart';
import 'seismic_project.dart';
import 'climate_project.dart';
import 'climate_tables.dart';
import 'seismic_zones.dart';

/// A section header's top to the top of its first field, in pixels. The
/// reference the UI pass set: a section reads as a section, and the gap under
/// its name is the same on every one.
const double kSeismicHeaderToField = 28.0;

/// The palette's red: the colour a caveat's mark wears. The olive is not this
/// colour and must not become it - the reader has set the olive to mean "this
/// is what I have selected", so a warning painted olive would say the opposite
/// of what it means. The box stays grey and quiet; the mark is the red.
const Color kCaveatMark = Color(0xFFE25348);

/// The blank between one section's last row and the next section's header.
/// Tuned against the measured row height so that a section holding one field
/// measures 142 px from its own header to the next header, the second number
/// the UI pass set. test/seismic_screen_measure_test.dart prints both.
const double kSeismicSectionGap = 53.0;

/// The word the chip wears in each state.
String _stateWord(bool blocked, bool refused, bool failed) {
  if (blocked) return refused ? tr('the code refuses') : tr('not entered yet');
  return failed ? tr('the code refuses') : tr('computed');
}

class SeismicScreen extends StatefulWidget {
  const SeismicScreen({super.key, this.initial});

  /// The inputs the page opens on, for a test or a render. Null is the screen
  /// the engineer meets: every field empty.
  final SeismicInput? initial;

  @override
  State<SeismicScreen> createState() => _SeismicScreenState();
}

class _SeismicScreenState extends State<SeismicScreen> {
  String? _place;
  final _ag = TextEditingController();
  SpectralType? _type;
  bool _coast = false;
  bool _southOfSafaga = false;
  SoilClass? _soil;
  ImportanceGroup? _importance;
  BuildingUse? _use;
  StructuralSystem? _system;
  DuctilityLevel? _ductility;
  bool _flatSlab = false;
  bool? _regularInPlan;
  bool? _regularInElevation;
  PeriodSource? _periodSource;
  final _analysisPeriod = TextEditingController();
  final _massRatio = TextEditingController();
  final _planLength = TextEditingController();
  final _planWidth = TextEditingController();
  bool _baseIsolated = false;
  bool _driftFixed = false;
  final _friction = TextEditingController();
  final _requiredOverturning = TextEditingController();
  final _requiredSliding = TextEditingController();

  final List<_StoreyEdit> _storeys = [_StoreyEdit()];

  @override
  void initState() {
    super.initState();
    // The project's own input first: the page opens on what he left it with.
    // A test hands its input in instead, so a render can be a stated building.
    final i =
        widget.initial ??
        decodeSeismicInput(
          AppState.instance.project?.modules[kSeismicModule]?[kSeismicInputKey]
              as String?,
        );
    if (i == null) {
      // The place page answers the place when the engineer picks a governorate.
      // Taken only where table (8-2-b) prints one row for it: a governorate the
      // table prints several rows for is a choice inside it, and the page does
      // not make that choice for him.
      final climate = decodeClimateInput(
        AppState.instance.project?.modules[kClimateModule]?[kClimateInputKey]
            as String?,
      );
      final g = governorateOf(climate?.governorate);
      if (g != null && g.seismicIsOneRow) {
        _place = g.seismicRows.first.city ?? g.seismicRows.first.governorate;
      }
      return;
    }
    _place = i.place;
    _ag.text = i.agG == null ? '' : _plain(i.agG!);
    _type = i.spectralType;
    _coast = i.nearMediterraneanCoast;
    _southOfSafaga = i.southOfSafagaWithin40Km;
    _soil = i.soil;
    _importance = i.importance;
    _use = i.use;
    _system = i.system;
    _ductility = i.ductility;
    _flatSlab = i.flatSlabInSystem;
    _regularInPlan = i.regularInPlan;
    _regularInElevation = i.regularInElevation;
    _periodSource = i.periodSource;
    _analysisPeriod.text = i.analysisPeriodS == null
        ? ''
        : _plain(i.analysisPeriodS!);
    _massRatio.text = i.participatingMassRatio == null
        ? ''
        : _plain(i.participatingMassRatio!);
    _planLength.text = i.planLengthM == null ? '' : _plain(i.planLengthM!);
    _planWidth.text = i.planWidthM == null ? '' : _plain(i.planWidthM!);
    _baseIsolated = i.baseIsolated;
    _driftFixed = i.driftLimitFixedElements;
    _friction.text = i.frictionCoefficient == null
        ? ''
        : _plain(i.frictionCoefficient!);
    _requiredOverturning.text = i.requiredOverturningFactor == null
        ? ''
        : _plain(i.requiredOverturningFactor!);
    _requiredSliding.text = i.requiredSlidingFactor == null
        ? ''
        : _plain(i.requiredSlidingFactor!);
    if (i.storeys.isNotEmpty) {
      _storeys.clear();
      for (final s in i.storeys) {
        final e = _StoreyEdit();
        e.height.text = _plain(s.heightM);
        e.dead.text = _plain(s.deadKN);
        e.live.text = _plain(s.liveKN);
        e.drift.text = s.elasticDriftM == null ? '' : _plain(s.elasticDriftM!);
        _storeys.add(e);
      }
    }
  }

  @override
  void dispose() {
    for (final c in [
      _ag,
      _analysisPeriod,
      _massRatio,
      _planLength,
      _planWidth,
      _friction,
      _requiredOverturning,
      _requiredSliding,
    ]) {
      c.dispose();
    }
    for (final s in _storeys) {
      s.dispose();
    }
    super.dispose();
  }

  static String _plain(double v) {
    // A seeded value is written the way an engineer writes it, not with the
    // four decimals of a printed number: 0.0018, not 0.00180000.
    final s = v.toStringAsFixed(6);
    return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  double? _num(TextEditingController c) => parseNumber(c.text);

  /// A change the engineer made: redraw, and put the whole input in the
  /// project so the page reopens on it and the report set can print it.
  void _set(VoidCallback change) {
    setState(change);
    final p = AppState.instance.project;
    if (p == null) return;
    AppState.instance.touch(
      kSeismicModule,
      kSeismicInputKey,
      encodeSeismicInput(_input()),
    );
  }

  SeismicInput _input() => SeismicInput(
    place: _place,
    agG: _num(_ag),
    spectralType: _type,
    nearMediterraneanCoast: _coast,
    southOfSafagaWithin40Km: _southOfSafaga,
    soil: _soil,
    importance: _importance,
    use: _use,
    system: _system,
    ductility: _ductility,
    flatSlabInSystem: _flatSlab,
    storeys: [
      for (final s in _storeys)
        if (s.complete) s.toStorey(),
    ],
    planLengthM: _num(_planLength),
    planWidthM: _num(_planWidth),
    regularInPlan: _regularInPlan,
    regularInElevation: _regularInElevation,
    periodSource: _periodSource ?? PeriodSource.codeFormula,
    analysisPeriodS: _num(_analysisPeriod),
    participatingMassRatio: _num(_massRatio),
    baseIsolated: _baseIsolated,
    frictionCoefficient: _num(_friction),
    requiredOverturningFactor: _num(_requiredOverturning),
    requiredSlidingFactor: _num(_requiredSliding),
    driftLimitFixedElements: _driftFixed,
  );

  /// The questions the engine cannot ask because its own fields default: the
  /// period's source, and a storey row the engineer started and left. A default
  /// here is a number he did not choose, so the page asks instead.
  List<SeismicGate> _screenGates() {
    final gates = <SeismicGate>[];
    if (_periodSource == null) {
      gates.add(
        SeismicGate(
          clause: '8-b-2',
          page: 'p.156',
          printed: tr('Where the period comes from'),
          message: tr(
            'The period is either the code formula (B-1) or one from an '
            'analysis, and the two give different T₁: 5.0 and 7.0 on R are '
            'not the only place a wrong T₁ hides. Nothing is computed until '
            'the source is chosen.',
          ),
          codeRefusal: false,
        ),
      );
    }
    for (var k = 0; k < _storeys.length; k++) {
      final s = _storeys[k];
      if (!s.partial) continue;
      final missing = [
        if (s.heightM == null) tr('the height'),
        if (s.deadKN == null) tr('the dead load'),
        if (s.liveKN == null) tr('the live load'),
      ].join(tr(' and '));
      gates.add(
        SeismicGate(
          clause: '8-7-1',
          page: 'p.134',
          printed: tr('The storeys and their loads'),
          message: trf('Storey {0} is started and its {1} is not entered.', [
            '${k + 1}',
            missing,
          ]),
          codeRefusal: false,
        ),
      );
    }
    return gates;
  }

  Future<void> _pickPlace() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.card,
      builder: (_) => _PlaceSheet(selected: _place),
    );
    if (chosen == null) return;
    _set(() => _place = chosen.isEmpty ? null : chosen);
  }

  void _addStorey() => _set(() => _storeys.add(_StoreyEdit()));

  void _removeStorey(int index) => _set(() {
    _storeys.removeAt(index).dispose();
    if (_storeys.isEmpty) _storeys.add(_StoreyEdit());
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final input = _input();
    final report = SeismicActions.run(input);
    final gates = <SeismicGate>[...report.gates, ..._screenGates()];
    final blocked = gates.isNotEmpty;
    final refused = gates.any((g) => g.codeRefusal);
    final failed = report.status == SeismicStatus.failed;
    final values = blocked ? null : report.values;
    final word = _stateWord(blocked, refused, failed);
    // Only a refusal is red. A page waiting for an input is not a verdict, so it
    // does not wear the review's amber either: the word says «not entered yet»
    // and the colour says «nothing to see here yet».
    final colour = blocked
        ? (refused ? p.fail : p.muted)
        : (failed ? p.fail : p.pass);

    return SheetScaffold(
      title: tr('Seismic'),
      subtitle: tr('ECP 201 · chapter 8'),
      stateWord: word,
      stateColor: colour,
      stateHint: blocked
          ? (refused
                ? tr('The chapter does not permit this building or this method')
                : tr('A question above is still open, so nothing under it ran'))
          : (failed
                ? tr('A check the chapter requires does not pass')
                : tr('Every number below names its clause and its page')),
      // One tab is not a tab: the sheet's own title already says SEISMIC, and a
      // strip with one tab prints the word twice under an indicator that is not
      // in the palette. The strip is for choosing between tabs; there is
      // nothing to choose here.
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      // The caveat is not the sheet's footer. The strongest warning on the
      // page must not be the least reachable thing on it: on a nine-gate empty
      // state this line is what tells the engineer not to use what is under
      // it, and at the foot of the scroll he has to pass the nine gates to
      // find it. It sits above the answer now, one row, one tap from its
      // sentence.
      notice: false,
      children: [
        _CaveatRow(),
        const SizedBox(height: 10),
        _AnswerStrip(values: values, colour: colour, word: word),
        if (values != null) _VerticalRow(values: values, input: input),
        const _FoundationGapRow(),
        const SizedBox(height: 6),
        _Line(
          text: blocked
              ? (refused
                    ? trf('Stopped here: {0} — {1}', [
                        gates.first.printed,
                        sym(gates.first.source),
                      ])
                    : trf('Next: {0} — {1}', [
                        gates.first.printed,
                        sym(gates.first.source),
                      ]))
              : (failed
                    ? tr(
                        'The chain is complete and a check below does not pass',
                      )
                    : tr(
                        'The chain is complete: zone, spectrum, period, shear',
                      )),
          colour: blocked || failed ? colour : p.muted,
        ),
        if (blocked) ...[
          SizedBox(height: kSeismicSectionGap),
          _Section(
            id: 'missing',
            name: refused
                ? tr('WHAT THE CODE REFUSES')
                : tr('WHAT IS STILL MISSING'),
            trailing: '${gates.length}',
            children: [for (final g in gates) _GateRow(gate: g)],
          ),
        ] else ...[
          SizedBox(height: kSeismicSectionGap),
          _Section(
            id: 'chain',
            name: tr('THE CHAIN, STEP BY STEP'),
            trailing: 'ECP 201 · 8',
            children: [
              for (final row in seismicChainRows(report)) _Row(row: row),
            ],
          ),
          SizedBox(height: kSeismicSectionGap),
          _Section(
            id: 'detailing',
            name: tr('THE DETAILING THE GRADE ASKS FOR'),
            trailing: _ductility == DuctilityLevel.adequate
                ? '6-8-2-3-1 · 6-8-2-3-2'
                : '6-8-2-2 · 6-8-2-2-3',
            children: [
              if (_system != null && _ductility != null)
                _RWarning(system: _system!, level: _ductility!),
              if (_ductility != null) _OpenItemsLine(level: _ductility!),
              for (final r in seismicDetailingRows(_ductility)) _Row(row: r),
            ],
          ),
          SizedBox(height: kSeismicSectionGap),
          _Section(
            id: 'storeys',
            name: tr('THE STOREYS'),
            trailing: '8-18',
            children: [
              _StoreyTable(values: report.values!),
              const SizedBox(height: 8),
              for (final row in seismicStoreyRows(report)) _Row(row: row),
            ],
          ),
          if (report.checks.isNotEmpty) ...[
            SizedBox(height: kSeismicSectionGap),
            _Section(
              id: 'checks',
              name: tr('THE CHECKS'),
              trailing: '${report.checks.length}',
              children: [
                for (final c in report.checks)
                  _Row(
                    row: SeismicRow(
                      label: seismicCheckLabel(c.key),
                      value: seismicCheckValue(c),
                      source: '${c.clause} · ${c.page}',
                      note: c.text,
                      kind: c.pass
                          ? SeismicRowKind.value
                          : SeismicRowKind.refused,
                    ),
                  ),
              ],
            ),
          ],
          if (report.notes.isNotEmpty) ...[
            SizedBox(height: kSeismicSectionGap),
            _Section(
              id: 'notes',
              name: tr('ASSUMPTIONS ON THE RECORD'),
              trailing: '${report.notes.length}',
              children: [
                // The engine writes English and the dictionary beside it
                // carries the Arabic: a note the dictionary knows is printed in
                // the screen's language, and a note already in Arabic comes
                // back unchanged.
                for (final n in report.notes) _Note(text: tr(n)),
              ],
            ),
          ],
        ],
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'site',
          name: tr('THE SITE AND THE GROUND'),
          trailing: sym('8-2 · 8-3'),
          children: [
            _PlaceField(
              key: const ValueKey('field-site'),
              label: tr('The place, table (8-2-b)'),
              place: _place,
              onTap: _pickPlace,
              onClear: () => _set(() => _place = null),
            ),
            _Num(
              key: const ValueKey('field-ag'),
              label: tr('a_g from the map, figure 8-1'),
              unit: 'g',
              controller: _ag,
              onChanged: (_) => _set(() {}),
            ),
            _Pick<SpectralType>(
              label: tr('The spectrum type'),
              options: SpectralType.values,
              labelOf: (v) => v == SpectralType.type1
                  ? tr('Type 1, the whole country')
                  : tr('Type 2, the coast'),
              selected: _type,
              onPick: (v) => _set(() => _type = v),
            ),
            _Pick<SoilClass>(
              label: tr('The soil class, table (8-3)'),
              options: SoilClass.values,
              // The letter alone: the field's own label already says what it
              // is, and a chip that mixes Arabic with a Latin letter is a chip
              // the bidi algorithm prints the wrong way round.
              labelOf: (v) => v.name.toUpperCase(),
              selected: _soil,
              onPick: (v) => _set(() => _soil = v),
            ),
            _Flag(
              label: tr('Within 40 km of the Mediterranean'),
              on: _coast,
              onTap: () => _set(() => _coast = !_coast),
            ),
            _Flag(
              label: tr('South of Safaga, within 40 km'),
              on: _southOfSafaga,
              onTap: () => _set(() => _southOfSafaga = !_southOfSafaga),
            ),
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'building',
          name: tr('THE BUILDING'),
          trailing: sym('8-8 · 6-8'),
          children: [
            _Pick<ImportanceGroup>(
              label: tr('Importance group, table (8-9)'),
              options: ImportanceGroup.values,
              labelOf: _roman,
              selected: _importance,
              onPick: (v) => _set(() => _importance = v),
            ),
            _Pick<BuildingUse>(
              label: tr('The use, table (8-7)'),
              options: BuildingUse.values,
              labelOf: (v) => switch (v) {
                BuildingUse.residential => tr('Residential'),
                BuildingUse.general => tr('General'),
                BuildingUse.longTerm => tr('Long-term loads'),
              },
              selected: _use,
              onPick: (v) => _set(() => _use = v),
            ),
            _Pick<StructuralSystem>(
              label: tr('The system, table (8-8)'),
              options: StructuralSystem.values,
              labelOf: (v) => v.label,
              selected: _system,
              onPick: (v) => _set(() {
                _system = v;
                if (!v.hasDuctilityLevels) _ductility = null;
              }),
            ),
            if (_system != null && _system!.hasDuctilityLevels)
              _Pick<DuctilityLevel>(
                label: tr('Ductility, 6-8-2-1'),
                options: DuctilityLevel.values,
                labelOf: (v) => switch (v) {
                  DuctilityLevel.adequate => tr('Adequate'),
                  DuctilityLevel.limited => tr('Limited'),
                  DuctilityLevel.belowLimited => tr('Below the limited rules'),
                },
                selected: _ductility,
                onPick: (v) => _set(() => _ductility = v),
              ),
            _Flag(
              label: tr('A flat slab inside the system'),
              on: _flatSlab,
              onTap: () => _set(() => _flatSlab = !_flatSlab),
            ),
            _Regular(
              label: tr('Regular in plan, 8-6-3-2'),
              value: _regularInPlan,
              onPick: (v) => _set(() => _regularInPlan = v),
            ),
            _Regular(
              label: tr('Regular in elevation, 8-6-3-3'),
              value: _regularInElevation,
              onPick: (v) => _set(() => _regularInElevation = v),
            ),
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'storeyInputs',
          name: tr('THE STOREYS AND THE PLAN'),
          trailing: '8-7-1 · p.134',
          children: [
            for (var k = 0; k < _storeys.length; k++)
              _StoreyFields(
                key: ValueKey('storey-$k'),
                index: k,
                edit: _storeys[k],
                onChanged: () => _set(() {}),
                onRemove: _storeys.length == 1 ? null : () => _removeStorey(k),
              ),
            _AddStorey(onTap: _addStorey),
            _Num(
              label: tr('Plan length, L, along the force'),
              unit: 'm',
              controller: _planLength,
              onChanged: (_) => _set(() {}),
            ),
            _Num(
              label: tr('Plan width, B, the resisting lever'),
              unit: 'm',
              controller: _planWidth,
              onChanged: (_) => _set(() {}),
            ),
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'period',
          name: tr('THE PERIOD'),
          trailing: '8-b',
          children: [
            _Pick<PeriodSource>(
              label: tr('Where the period comes from'),
              options: PeriodSource.values,
              labelOf: (v) => v == PeriodSource.codeFormula
                  ? tr('The code formula (B-1)')
                  : tr('An analysis'),
              selected: _periodSource,
              onPick: (v) => _set(() => _periodSource = v),
            ),
            if (_periodSource == PeriodSource.analysis) ...[
              _Num(
                label: tr('The period from the analysis'),
                unit: 's',
                controller: _analysisPeriod,
                onChanged: (_) => _set(() {}),
              ),
              _Num(
                label: tr('The participating mass ratio'),
                unit: '-',
                controller: _massRatio,
                onChanged: (_) => _set(() {}),
              ),
            ],
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'factors',
          name: tr('THE CHECKS AND THE FACTORS'),
          trailing: '8-8',
          children: [
            _Flag(
              label: tr('Base isolated or damped'),
              on: _baseIsolated,
              onTap: () => _set(() => _baseIsolated = !_baseIsolated),
            ),
            _Flag(
              label: tr('Elements fixed so they cannot move'),
              on: _driftFixed,
              onTap: () => _set(() => _driftFixed = !_driftFixed),
            ),
            _Num(
              label: tr('Friction coefficient, mu'),
              unit: '-',
              controller: _friction,
              onChanged: (_) => _set(() {}),
            ),
            _Num(
              label: tr('Required overturning factor'),
              unit: '-',
              controller: _requiredOverturning,
              onChanged: (_) => _set(() {}),
            ),
            _Num(
              label: tr('Required sliding factor'),
              unit: '-',
              controller: _requiredSliding,
              onChanged: (_) => _set(() {}),
            ),
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'limits',
          name: tr('WHAT THE PAGE DOES NOT DO'),
          trailing: 'EVERY TIME',
          children: [for (final r in seismicLimitRows()) _Row(row: r)],
        ),
      ],
    );
  }

  static String _roman(ImportanceGroup g) => switch (g) {
    ImportanceGroup.i => 'I',
    ImportanceGroup.ii => 'II',
    ImportanceGroup.iii => 'III',
    ImportanceGroup.iv => 'IV',
  };
}

/// The values the page exists to produce, at the top, before any panel: the
/// base shear, the spectrum, the period, the stability coefficient, the design
/// shear and the foundation's R. A value that is not computed is a dash, and
/// the word above says why.
class _AnswerStrip extends StatelessWidget {
  const _AnswerStrip({
    required this.values,
    required this.colour,
    required this.word,
  });

  final SeismicValues? values;
  final Color colour;
  final String word;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final v = values;
    String cell(double? value, int places) =>
        value == null ? '—' : value.toStringAsFixed(places);

    // R is the most overloaded symbol in the chapter: the response factor the
    // engineer chose (table 8-8) and the foundation's share of it (8-8-2-6)
    // are two different numbers, and a tile labelled only 'R' shows the one
    // nobody expects. Each gets its own name and its own symbol.
    // A number without its unit is not a number: F_b in kN, S_d as a fraction
    // of g, T in seconds, and θ, R and R_f are ratios with no unit at all - an
    // empty unit prints nothing rather than a dash that could be read as one.
    final cells = <(String, String, String, String)>[
      (tr('Base shear'), 'F_b', cell(v?.baseShearKN, 1), unitOf('kN')),
      (tr('Spectrum'), 'S_d', cell(v?.sdG, 4), 'g'),
      (tr('Period'), 'T₁', cell(v?.periodS, 3), 's'),
      (tr('Stability'), 'θ', cell(v?.thetaMax, 3), ''),
      (tr('Response factor'), 'R', cell(v?.r, 2), ''),
      (tr('Foundation factor'), 'R_f', cell(v?.foundationR, 2), ''),
    ];

    return Container(
      key: const ValueKey('answer-strip'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: p.fill.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.fill.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('THE ANSWER'),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    letterSpacing: track(1.6),
                    color: p.muted,
                  ),
                ),
              ),
              Text(
                word,
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  letterSpacing: track(1.2),
                  fontWeight: FontWeight.w800,
                  color: colour,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var row = 0; row < 2; row++)
            Padding(
              padding: EdgeInsets.only(top: row == 0 ? 0 : 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < 3; col++)
                    Expanded(
                      child: _Cell(
                        label: cells[row * 3 + col].$1,
                        symbol: cells[row * 3 + col].$2,
                        value: cells[row * 3 + col].$3,
                        unit: cells[row * 3 + col].$4,
                        colour: v == null ? p.mutedDeep : p.ink,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.label,
    required this.symbol,
    required this.value,
    required this.unit,
    required this.colour,
  });

  final String label, symbol, value, unit;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            letterSpacing: track(0.4),
            color: p.muted,
          ),
        ),
        SizedBox(height: 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 17,
                  height: lineHeight(1.1),
                  fontWeight: FontWeight.w700,
                  color: colour,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 3),
              Text(
                unit,
                style: MTypeSheet.of(context).unit.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: colour.withValues(alpha: 0.75),
                ),
              ),
            ],
            const SizedBox(width: 7),
            Text(
              sym(symbol),
              style: MTypeSheet.of(context).unit.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 8.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One line under the strip: the next question while the page is waiting, the
/// state of the chain once it is not.
class _Line extends StatelessWidget {
  const _Line({required this.text, required this.colour});

  final String text;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    // No bar at the head of the line. It was a 3 px rule, and in a right-to-left
    // sentence it sits where a letter would: a reader takes it for a glyph cut
    // off the end of the sentence. The colour already says what the line is.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            text,
            // Two lines, not one with an ellipsis: a sentence cut in the middle
            // of an Arabic clause reads as a defect, not as an abbreviation.
            maxLines: 2,
            style: MTypeSheet.of(context).item.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 10.5,
              height: 1.4,
              color: colour,
            ),
          ),
        ),
      ],
    );
  }
}

/// A section: its name, the same 28 px under it before the first field, and
/// whatever it holds.
class _Section extends StatelessWidget {
  const _Section({
    required this.id,
    required this.name,
    this.trailing,
    required this.children,
  });

  final String id, name;
  final String? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(name, trailing: trailing, key: ValueKey('sec-$id')),
        const SizedBox(height: kSeismicHeaderToField - 13),
        ...children,
      ],
    );
  }
}

/// The caveat, above the answer: one row, its sentence one tap behind it.
///
/// The sentence is the app's own - «غير مُتحقَّق منه، لا يُستخدم في تصميم
/// نهائي» - and it belongs where the answer starts. At the foot of this sheet
/// it was nine gates and five sections away from the reader: the strongest
/// warning on the page was the least reachable thing on it. The row is the
/// flag; the tap is the instruction.
class _CaveatRow extends StatefulWidget {
  _CaveatRow();

  @override
  State<_CaveatRow> createState() => _CaveatRowState();
}

class _CaveatRowState extends State<_CaveatRow> {
  bool _open = false;

  TextStyle _style(SheetPalette p, {bool strong = false}) => TextStyle(
    fontSize: strong ? 11 : 10,
    fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
    height: lineHeight(1.5),
    color: strong ? p.inkSoft : p.mutedDeep,
  );

  /// The tag the mark carries. Red words on a red wash, small: it says what
  /// the triangle means without shouting the sentence twice.
  Widget _tag() => Container(
    key: const ValueKey('caveat-tag'),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: kCaveatMark.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      tr('NOT VERIFIED'),
      style: TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w800,
        letterSpacing: track(0.4),
        color: kCaveatMark,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      key: const ValueKey('caveat'),
      onTap: () => setState(() => _open = !_open),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: p.fill.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.fill.withValues(alpha: 0.09)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 15,
                  color: kCaveatMark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(alignment: Alignment.centerRight, child: _tag()),
                ),
                Icon(
                  _open ? Icons.expand_less : Icons.expand_more,
                  size: 16,
                  color: p.mutedDeep,
                ),
              ],
            ),
            if (_open) ...[
              const SizedBox(height: 4),
              Text(
                tr('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN'),
                key: const ValueKey('caveat-sentence'),
                style: _style(p),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One row of the page: what it is, the number, the clause and page it came
/// from, and the sentence that makes it checkable. A row with no number carries
/// the reason instead, in the state's own word.
class _Row extends StatelessWidget {
  const _Row({required this.row});

  final SeismicRow row;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = switch (row.kind) {
      SeismicRowKind.value => p.ink,
      SeismicRowKind.unset => p.muted,
      SeismicRowKind.refused => p.fail,
      SeismicRowKind.notBuilt => p.mutedDeep,
      SeismicRowKind.partial => p.review,
    };
    final word = switch (row.kind) {
      SeismicRowKind.value => row.value,
      SeismicRowKind.unset => tr('not entered yet'),
      SeismicRowKind.refused => tr('the code refuses'),
      SeismicRowKind.notBuilt => tr('not implemented'),
      SeismicRowKind.partial => tr('partly implemented'),
    };
    final style = MTypeSheet.of(context);
    // A sentence in the value slot takes its own line under the label. Pushed
    // into the narrow right-hand column it becomes a column of three words
    // beside a label it has stopped belonging to, and the number it qualifies
    // is the one that gets lost.
    final long = word.length > 22;
    final label = Text(
      tr(row.label),
      style: style.item.copyWith(
        fontFamily: 'Manrope',
        fontFamilyFallback: const [
          'IBMPlexSansArabic',
          'NotoSansMath',
          'NotoSansArabic',
        ],
        // The label is never the state. It used to take the row's tone, and a
        // partial row then turned four lines of prose amber: the mark grew until
        // it was the content, and the page was yellow instead of marked.
        color: p.inkSoft,
      ),
    );
    final value = Text(
      word,
      textAlign: long ? TextAlign.start : TextAlign.right,
      style: style.value.copyWith(
        fontFamily: 'Manrope',
        fontFamilyFallback: const [
          'IBMPlexSansArabic',
          'NotoSansMath',
          'NotoSansArabic',
        ],
        fontSize: row.kind == SeismicRowKind.value && !long ? 15 : 12,
        color: tone,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (long) ...[
            label,
            const SizedBox(height: 2),
            value,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: label),
                const SizedBox(width: 10),
                Flexible(child: value),
              ],
            ),
          if (row.source.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                row.source,
                style: style.meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  color: p.mutedDeep,
                ),
              ),
            ),
          if (row.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                tr(row.note),
                style: style.meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 9,
                  height: 1.45,
                  letterSpacing: 0,
                  color: p.mutedDeep,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One gate: the clause that stopped the run, what it prints, and what the
/// screen says with this run's numbers.
class _GateRow extends StatelessWidget {
  const _GateRow({required this.gate});

  final SeismicGate gate;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // A gate is an open question, not a review: it is grey. Only a clause that
    // forbids the building is red.
    final tone = gate.codeRefusal ? p.fail : p.muted;
    final style = MTypeSheet.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(gate.printed),
                  style: style.item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: p.inkSoft,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                gate.codeRefusal
                    ? tr('the code refuses')
                    : tr('not entered yet'),
                style: style.meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontWeight: FontWeight.w800,
                  color: tone,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            gate.source,
            style: style.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              color: p.mutedDeep,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            ltrRefs(gate.message),
            style: style.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 9,
              height: 1.5,
              letterSpacing: 0,
              color: p.mutedDeep,
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: Text(
        text,
        style: MTypeSheet.of(context).meta.copyWith(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          fontSize: 9,
          height: 1.5,
          letterSpacing: 0,
          color: context.palette.mutedDeep,
        ),
      ),
    );
  }
}

/// The storey forces as the table the chapter prints: the level, its height,
/// its weight, its own force, the shear below it and its stability
/// coefficient.
class _StoreyTable extends StatelessWidget {
  const _StoreyTable({required this.values});

  final SeismicValues values;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = MTypeSheet.of(context);
    final head = style.meta.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
      fontSize: 8.5,
      color: p.muted,
    );
    final cell = style.meta.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
      fontSize: 9.5,
      letterSpacing: 0,
      color: p.inkSoft,
    );
    final rows = values.forces;
    return Container(
      key: const ValueKey('storey-table'),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: p.fill.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.fill.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _cell(tr('Level'), head, 34),
              _cell('z', head, 40),
              _cell('W_i', head, 58),
              _cell('F_i', head, 58),
              _cell('V_i', head, 58),
              _cell('θ', head, 40),
            ],
          ),
          const SizedBox(height: 4),
          for (final f in rows.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                children: [
                  _cell('${f.level}', cell, 34),
                  _cell(f.zM.toStringAsFixed(1), cell, 40),
                  _cell(f.weightKN.toStringAsFixed(0), cell, 58),
                  _cell(f.forceKN.toStringAsFixed(2), cell, 58),
                  _cell(f.shearKN.toStringAsFixed(2), cell, 58),
                  _cell(
                    f.theta == null ? '—' : f.theta!.toStringAsFixed(3),
                    cell,
                    40,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(String text, TextStyle style, double width) => SizedBox(
    width: width,
    child: Text(text, style: style, maxLines: 1),
  );
}

/// The place: a tap opens table (8-2-b), and what comes back is the city the
/// table names or the governorate it names alone.
class _PlaceField extends StatelessWidget {
  const _PlaceField({
    super.key,
    required this.label,
    required this.place,
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final String? place;
  final VoidCallback onTap, onClear;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = MTypeSheet.of(context);
    final row = place == null ? null : seismicZoneOf(place!);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: style.item.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            place == null
                ? tr('not chosen')
                : (row == null
                      ? '$place · ${tr('not in the table')}'
                      : '${row.governorate} · ${tr('zone')} ${sym(row.zone)}'),
            style: style.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 9,
              letterSpacing: 0,
              color: p.mutedDeep,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _chip(
                context,
                label: place == null ? tr('Pick a place') : tr('Change'),
                onTap: onTap,
              ),
              if (place != null) ...[
                const SizedBox(width: 6),
                _chip(context, label: tr('Clear'), onTap: onClear),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
  }) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: p.fill.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.fill.withValues(alpha: 0.14)),
        ),
        child: Text(
          label,
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            color: p.inkSoft,
          ),
        ),
      ),
    );
  }
}

/// Table (8-2-b) as a list that can be searched, because 38 rows of Arabic
/// governorates is not a wrap of chips on a phone.
class _PlaceSheet extends StatefulWidget {
  const _PlaceSheet({required this.selected});

  final String? selected;

  @override
  State<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<_PlaceSheet> {
  final _filter = TextEditingController();

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final q = _filter.text.trim();
    final rows = kSeismicZones
        .where(
          (r) =>
              q.isEmpty ||
              r.governorate.contains(q) ||
              (r.city ?? '').contains(q) ||
              r.zone == q,
        )
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 14,
          bottom: MediaQuery.of(context).viewInsets.bottom + 14,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Table (8-2-b) p.119: the zone of each place'),
              style: MTypeSheet.of(context).item.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                color: p.ink,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _filter,
              onChanged: (_) => setState(() {}),
              style: TextStyle(fontSize: 13, color: p.ink),
              decoration: InputDecoration(
                isDense: true,
                hintText: tr('Search a governorate or a city'),
                hintStyle: TextStyle(fontSize: 12, color: p.muted),
                filled: true,
                fillColor: p.fill.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: p.fill.withValues(alpha: 0.12)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: p.fill.withValues(alpha: 0.12)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: rows.length,
                itemBuilder: (_, k) {
                  final r = rows[k];
                  final value = r.city ?? r.governorate;
                  final chosen = value == widget.selected;
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(value),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: p.fill.withValues(alpha: 0.07),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  value,
                                  style: MTypeSheet.of(context).item.copyWith(
                                    fontFamily: 'Manrope',
                                    fontFamilyFallback: const [
                                      'IBMPlexSansArabic',
                                      'NotoSansMath',
                                      'NotoSansArabic',
                                    ],
                                    color: chosen ? p.brand : p.ink,
                                  ),
                                ),
                                if (r.city != null)
                                  Text(
                                    r.governorate,
                                    style: MTypeSheet.of(context).meta.copyWith(
                                      fontFamily: 'Manrope',
                                      fontFamilyFallback: const [
                                        'IBMPlexSansArabic',
                                        'NotoSansMath',
                                        'NotoSansArabic',
                                      ],
                                      color: p.mutedDeep,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            '${tr('zone')} ${r.zone}',
                            style: MTypeSheet.of(context).meta.copyWith(
                              fontFamily: 'Manrope',
                              fontFamilyFallback: const [
                                'IBMPlexSansArabic',
                                'NotoSansMath',
                                'NotoSansArabic',
                              ],
                              color: p.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One number the engineer types. Empty means not entered, and the row says so
/// rather than showing a zero.
class _Num extends StatelessWidget {
  const _Num({
    super.key,
    required this.label,
    required this.unit,
    required this.controller,
    required this.onChanged,
  });

  final String label, unit;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final empty = controller.text.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  empty ? tr('not entered') : sym(unit),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: p.mutedDeep,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 96,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textAlign: TextAlign.right,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: MTypeSheet.of(context).value.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 15,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
                filled: true,
                fillColor: p.fill.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: p.fill.withValues(alpha: 0.12)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: empty
                        ? p.muted.withValues(alpha: 0.35)
                        : p.fill.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One choice out of a printed list. Nothing is selected until it is tapped.
class _Pick<T> extends StatelessWidget {
  const _Pick({
    required this.label,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onPick,
  });

  final String label;
  final List<T> options;
  final String Function(T) labelOf;
  final T? selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                  ),
                ),
              ),
              if (selected == null)
                Text(
                  tr('not chosen'),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: p.mutedDeep,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final o in options)
                GestureDetector(
                  onTap: () => onPick(o),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: o == selected
                          ? p.brand.withValues(alpha: 0.18)
                          : p.fill.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: o == selected
                            ? p.brand
                            : p.fill.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Text(
                      tr(labelOf(o)),
                      style: MTypeSheet.of(context).meta.copyWith(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        color: o == selected ? p.brand : p.inkSoft,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Regular or irregular: a question with no answer until the engineer answers
/// it, because unknown is not regular.
class _Regular extends StatelessWidget {
  const _Regular({
    required this.label,
    required this.value,
    required this.onPick,
  });

  final String label;
  final bool? value;
  final ValueChanged<bool> onPick;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                  ),
                ),
              ),
              if (value == null)
                Text(
                  tr('not chosen'),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: p.mutedDeep,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final v in [true, false])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => onPick(v),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: value == v
                            ? p.brand.withValues(alpha: 0.18)
                            : p.fill.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: value == v
                              ? p.brand
                              : p.fill.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Text(
                        v ? tr('Regular') : tr('Irregular'),
                        style: MTypeSheet.of(context).meta.copyWith(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const [
                            'IBMPlexSansArabic',
                            'NotoSansMath',
                            'NotoSansArabic',
                          ],
                          color: value == v ? p.brand : p.inkSoft,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A yes or no the engineer sets, off until they set it.
class _Flag extends StatelessWidget {
  const _Flag({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
        child: Row(
          children: [
            Icon(
              on ? Icons.check_box_outlined : Icons.check_box_outline_blank,
              size: 18,
              color: on ? p.brand : p.mutedDeep,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: MTypeSheet.of(context).item.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One storey: its height, its dead and live load and the elastic drift the
/// analysis gave it. The drift is the one the engine cannot compute, so it is
/// printed as a question rather than a zero.
class _StoreyFields extends StatelessWidget {
  const _StoreyFields({
    super.key,
    required this.index,
    required this.edit,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final _StoreyEdit edit;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      decoration: BoxDecoration(
        color: p.fill.withValues(alpha: 0.025),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.fill.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${tr('Storey')} ${index + 1}',
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontWeight: FontWeight.w800,
                  color: p.inkSoft,
                ),
              ),
              const Spacer(),
              if (onRemove != null)
                GestureDetector(
                  onTap: onRemove,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.close, size: 14, color: p.mutedDeep),
                  ),
                ),
            ],
          ),
          _Num(
            label: tr('Height of the storey'),
            unit: 'm',
            controller: edit.height,
            onChanged: (_) => onChanged(),
          ),
          _Num(
            label: tr('Dead load of the storey'),
            unit: unitOf('kN'),
            controller: edit.dead,
            onChanged: (_) => onChanged(),
          ),
          _Num(
            label: tr('Live load of the storey'),
            unit: unitOf('kN'),
            controller: edit.live,
            onChanged: (_) => onChanged(),
          ),
          _Num(
            label: tr('Elastic drift from the analysis'),
            unit: 'm',
            controller: edit.drift,
            onChanged: (_) => onChanged(),
          ),
        ],
      ),
    );
  }
}

class _AddStorey extends StatelessWidget {
  const _AddStorey({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 2, bottom: 6),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.fill.withValues(alpha: 0.16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, size: 15, color: p.brand),
            const SizedBox(width: 6),
            Text(
              tr('Another storey'),
              style: MTypeSheet.of(context).meta.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                color: p.brand,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One storey's four fields, kept as controllers so a rebuild never loses what
/// was typed.
class _StoreyEdit {
  final height = TextEditingController();
  final dead = TextEditingController();
  final live = TextEditingController();
  final drift = TextEditingController();

  void dispose() {
    height.dispose();
    dead.dispose();
    live.dispose();
    drift.dispose();
  }

  double? get heightM => parseNumber(height.text);
  double? get deadKN => parseNumber(dead.text);
  double? get liveKN => parseNumber(live.text);
  double? get driftM => parseNumber(drift.text);

  bool get empty =>
      height.text.trim().isEmpty &&
      dead.text.trim().isEmpty &&
      live.text.trim().isEmpty &&
      drift.text.trim().isEmpty;

  bool get complete => heightM != null && deadKN != null && liveKN != null;

  bool get partial => !empty && !complete;

  SeismicStorey toStorey() => SeismicStorey(
    heightM: heightM!,
    deadKN: deadKN!,
    liveKN: liveKN!,
    elasticDriftM: driftM,
  );
}

/// The one line the detailing block exists for: the R on the page, and why it
/// is that number rather than the grade's own.
///
/// 6-8-2-1 (printed p.6-81) ties R to compliance with the requirements, and the
/// footnote of table (8-8) on 201 p.155 makes the adequate values conditional
/// on a detailing that lets plastic hinges form at the joints. So a grade whose
/// detailing is not in the build does not get the grade's R: it gets 85 % of
/// the limited value. Printing 7.0 beside a warning would be a page that says
/// two things and lets the reader walk away with the larger one.
class _RWarning extends StatelessWidget {
  const _RWarning({required this.system, required this.level});

  final StructuralSystem system;
  final DuctilityLevel level;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = MTypeSheet.of(context);
    final r = SeismicActions.responseFactor(system, level);
    final reason = SeismicActions.responseFactorReason(system, level);
    final held = reason.isEmpty;
    // Amber, not red: a substituted R is a statement about the source - the
    // number the grade asked for is not available from the code and this is
    // what the build uses instead - not a verdict against the element. Red is
    // for a check that fails, and a check that fails on this R still goes red
    // on its own row.
    final tone = held ? p.mutedDeep : p.review;
    final gradeWord = switch (level) {
      DuctilityLevel.adequate => tr('Adequate'),
      DuctilityLevel.limited => tr('Limited'),
      DuctilityLevel.belowLimited => tr('Below the limited rules'),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
      decoration: BoxDecoration(
        border: Border.all(color: tone.withValues(alpha: 0.45), width: 1),
        color: tone.withValues(alpha: 0.06),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                sym('R = ${(r ?? 0).toStringAsFixed(2)}'),
                style: style.value.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 20,
                  color: tone,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  held
                      ? tr('the grade and its detailing agree')
                      : tr('{0}: {1} of {2} requirements met')
                            .replaceAll('{0}', gradeWord)
                            .replaceAll(
                              '{1}',
                              sym('${detailingCount(level).applied}'),
                            )
                            .replaceAll(
                              '{2}',
                              sym('${detailingCount(level).all}'),
                            ),
                  style: style.meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 10,
                    color: tone,
                  ),
                ),
              ),
            ],
          ),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              ltrRefs(reason),
              style: style.meta.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 10,
                height: 1.6,
                color: p.ink,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The line that keeps the number above it honest. The base shear on this page
/// is a real number, and the footings, the caps and the combined footings are
/// designed without it: a reader who carries F_b to the footing screen and
/// finds no seismic case there has been told two different things by one app.
/// This row sits in the same view as the number, in the warning colour, and
/// points at the list below that says the same thing in full.
class _FoundationGapRow extends StatelessWidget {
  const _FoundationGapRow();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('foundation-gap'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: BoxDecoration(
        color: context.palette.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.palette.fill.withValues(alpha: 0.14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, size: 14, color: kCaveatMark),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              tr(
                'Foundations, footings and piles are not designed for this: no '
                'seismic case reaches them, so their design carries gravity '
                'alone. The detail is in the list below.',
              ),
              style: TextStyle(
                fontSize: 9.5,
                height: lineHeight(1.45),
                color: context.palette.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How many of the grade's requirements this build carries, and how many it
/// does not. `detailingOpen` was written with the detailing block and read by
/// nothing: the page showed every item one by one and never answered the
/// question the list is asked - how much is left. One line, no new number: the
/// count of the rows under it.
class _OpenItemsLine extends StatelessWidget {
  const _OpenItemsLine({required this.level});

  final DuctilityLevel level;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final open = detailingOpen(level).length;
    final all = detailingCount(level).all;
    return Padding(
      key: ValueKey('detailing-open'),
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        open == 0
            ? tr('Every item of this grade is applied in this build.')
            : trf('{0} of {1} items are still open.', [
                sym('$open'),
                sym('$all'),
              ]),
        style: TextStyle(
          fontSize: 10,
          height: lineHeight(1.45),
          fontWeight: FontWeight.w700,
          color: open == 0 ? p.pass : p.muted,
        ),
      ),
    );
  }
}

/// 8-7-3-5-2 p.145: whether the vertical component of the earthquake is
/// applied to this building at all, and what it is worth when it is.
///
/// The clause's gate is not the size of the vertical acceleration, it is
/// whether the acceleration enters the analysis. `a_vg` is read from table
/// (8-5) p.124 as 0.45 or 0.90 of `a_g`, and the spectrum from Eqs (8-6) to
/// (8-9) on the same page; the weight is the seismic weight the horizontal
/// base shear already uses.
///
/// The other five cases of item 1 are properties of an element - spans of
/// 20.0 m or more, a cantilever over 50.0 m as printed, prestressed beams,
/// beams carrying columns, base isolation - and this page states only the last
/// of them. A case the page cannot state is not a «no»: the row says the gate
/// is open and shows the number that would apply.
class _VerticalRow extends StatelessWidget {
  const _VerticalRow({required this.values, required this.input});

  final SeismicValues values;
  final SeismicInput input;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ratio = SeismicActions.verticalAgRatio(values.type);
    final avg = ratio * values.agG;
    final gate = SeismicActions.verticalGate(
      avgOverG: avg,
      baseIsolated: input.baseIsolated,
    );
    final etaV = StructuralMaterial.reinforcedConcrete.etaV;
    final vv = SeismicActions.verticalBaseShearKN(
      t: values.periodS,
      avg: avg,
      gammaI: values.gammaI,
      etaV: etaV,
      weightKN: values.weightKN,
    );
    final applied = gate.applies == true;

    // One language per line. An Arabic sentence with several Latin tokens in it
    // is reordered by bidi and reads as something nobody wrote - a_vg jumping
    // to the end of the line, 1.00 landing after the 0.30s. So the sentence is
    // Arabic only and every equation sits on its own line, left to right.
    final sentence = switch (gate.caseName) {
      VerticalCase.acceleration =>
        'المركبة الرأسية: مطبقة. البند (1) بيطلبها لكل المنشآت لأن العجلة '
            'الرأسية أكبر من الحد.',
      VerticalCase.baseIsolated =>
        'المركبة الرأسية: مطبقة. البند (1) بيطلبها للمنشآت المعزولة زلزاليا.',
      VerticalCase.prestressed =>
        'المركبة الرأسية: مطبقة. البند (1) بيطلبها للكمرات سابقة الإجهاد.',
      VerticalCase.beamCarryingColumn =>
        'المركبة الرأسية: مطبقة. البند (1) بيطلبها للكمرات الحاملة للأعمدة.',
      VerticalCase.longSpan =>
        'المركبة الرأسية: مطبقة. البند (1) بيطلبها للعناصر ذات البحور الطويلة.',
      VerticalCase.cantilever =>
        'المركبة الرأسية: مطبقة. البند (1) بيطلبها للكوابيل الطويلة، والرقم '
            'المطبوع للحد محتاج مراجعة.',
      null =>
        gate.applies == null
            ? 'المركبة الرأسية: لسه مش محسومة. الحالات اللي الصفحة دي مابتقراهاش '
                  'مش مدخلة، والحالة اللي مش مدخلة مش «لأ».'
            : 'المركبة الرأسية: مش مطبقة. مفيش حالة من الستة اتحققت.',
    };

    // Every number on this block names where it came from, one caption per
    // group, in the same one-language-per-line shape as the equations.
    final equations = <(String, String)>[
      (
        'a_vg = ${avg.toStringAsFixed(3)}g = ${ratio.toStringAsFixed(2)} × a_g',
        'جدول (8-5) ص.124',
      ),
      if (gate.caseName == VerticalCase.acceleration)
        ('a_vg > 0.25g', 'البند (1) ص.145'),
      if (vv != null)
        (
          'V_v = ${vv.toStringAsFixed(1)} kN  ·  T₁ = '
              '${values.periodS.toStringAsFixed(3)} s',
          'المعادلات (8-6) إلى (8-9) ص.124',
        ),
      (
        'E(Fx) = ${values.baseShearKN.toStringAsFixed(1)} kN',
        '8-7-3-2-2 ص.137',
      ),
      (
        'E(Fy) = ${values.baseShearKN.toStringAsFixed(1)} kN',
        'الاتجاه التاني مأخوذ مساويا للأول لأن المنشأ منتظم في المسقط، '
            'وده افتراض الصفحة مش رقم من البند',
      ),
    ];
    const combinations = [
      ('أ', '1.00 E(Fx) + 0.30 E(Fy) + 0.30 E(Fz)'),
      ('ب', '0.30 E(Fx) + 1.00 E(Fy) + 0.30 E(Fz)'),
      ('ج', '0.30 E(Fx) + 0.30 E(Fy) + 1.00 E(Fz)'),
    ];

    final tone = applied ? p.ink : (gate.applies == null ? p.review : p.muted);
    final style = TextStyle(
      fontSize: 10.5,
      height: lineHeight(1.5),
      color: tone,
    );
    final mono = style.copyWith(fontSize: 10, height: 1.45);

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(sentence, style: style),
          for (final e in equations) ...[
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 8),
              child: Text(sym(e.$1), style: mono),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 1, right: 16),
              child: Text(e.$2, style: mono.copyWith(fontSize: 9)),
            ),
          ],
          const SizedBox(height: 3),
          Text('التوليفات الثلاثة، البند (2):', style: style),
          for (final c in combinations)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 8),
              child: Text('${c.$1} · ${sym(c.$2)}', style: mono),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'البند ${sym('8-7-3-5-2')} ص.${sym('145')}.',
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}
