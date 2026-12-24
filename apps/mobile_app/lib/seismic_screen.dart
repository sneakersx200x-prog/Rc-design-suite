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

import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'number_input.dart';
import 'seismic_engine.dart';
import 'seismic_zones.dart';

/// A section header's top to the top of its first field, in pixels. The
/// reference the UI pass set: a section reads as a section, and the gap under
/// its name is the same on every one.
const double kSeismicHeaderToField = 28.0;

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

enum _Kind {
  /// A number from the engine.
  value,

  /// A question the engine asked and nobody answered.
  unset,

  /// The chapter forbids it.
  refused,

  /// The app does not carry it.
  notBuilt,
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
    final i = widget.initial;
    if (i == null) return;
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
    setState(() => _place = chosen.isEmpty ? null : chosen);
  }

  void _addStorey() => setState(() => _storeys.add(_StoreyEdit()));

  void _removeStorey(int index) => setState(() {
    _storeys.removeAt(index).dispose();
    if (_storeys.isEmpty) _storeys.add(_StoreyEdit());
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final report = SeismicActions.run(_input());
    final gates = <SeismicGate>[...report.gates, ..._screenGates()];
    final blocked = gates.isNotEmpty;
    final refused = gates.any((g) => g.codeRefusal);
    final failed = report.status == SeismicStatus.failed;
    final values = blocked ? null : report.values;
    final word = _stateWord(blocked, refused, failed);
    final colour = blocked
        ? (refused ? p.fail : p.review)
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
      tabs: [tr('SEISMIC')],
      tabIndex: 0,
      onTab: (_) {},
      footer: 'غير مُتحقَّق منه — لا يُستخدم في تصميم نهائي',
      children: [
        _AnswerStrip(values: values, colour: colour, word: word),
        const SizedBox(height: 12),
        _Line(
          text: blocked
              ? (refused
                    ? trf('Stopped here: {0} — {1} {2}', [
                        gates.first.printed,
                        sym(gates.first.clause),
                        sym(gates.first.page),
                      ])
                    : trf('Next: {0} — {1} {2}', [
                        gates.first.printed,
                        sym(gates.first.clause),
                        sym(gates.first.page),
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
            name: refused ? 'WHAT THE CODE REFUSES' : 'WHAT IS STILL MISSING',
            trailing: '${gates.length}',
            children: [for (final g in gates) _GateRow(gate: g)],
          ),
        ] else ...[
          SizedBox(height: kSeismicSectionGap),
          _Section(
            id: 'chain',
            name: 'THE CHAIN, STEP BY STEP',
            trailing: 'ECP 201 · 8',
            children: [for (final row in _chainRows(report)) _Row(row: row)],
          ),
          SizedBox(height: kSeismicSectionGap),
          _Section(
            id: 'storeys',
            name: 'THE STOREYS',
            trailing: '8-18',
            children: [
              _StoreyTable(values: report.values!),
              const SizedBox(height: 8),
              for (final row in _storeyRows(report)) _Row(row: row),
            ],
          ),
          if (report.checks.isNotEmpty) ...[
            SizedBox(height: kSeismicSectionGap),
            _Section(
              id: 'checks',
              name: 'THE CHECKS',
              trailing: '${report.checks.length}',
              children: [
                for (final c in report.checks)
                  _Row(
                    row: _RowData(
                      label: _checkLabel(c.key),
                      value: _checkValue(c),
                      source: '${c.clause} · ${c.page}',
                      note: c.text,
                      kind: c.pass ? _Kind.value : _Kind.refused,
                    ),
                  ),
              ],
            ),
          ],
          if (report.notes.isNotEmpty) ...[
            SizedBox(height: kSeismicSectionGap),
            _Section(
              id: 'notes',
              name: 'ASSUMPTIONS ON THE RECORD',
              trailing: '${report.notes.length}',
              children: [for (final n in report.notes) _Note(text: n)],
            ),
          ],
        ],
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'site',
          name: 'THE SITE AND THE GROUND',
          trailing: sym('8-2 · 8-3'),
          children: [
            _PlaceField(
              key: const ValueKey('field-site'),
              label: tr('The place, table (8-2-b)'),
              place: _place,
              onTap: _pickPlace,
              onClear: () => setState(() => _place = null),
            ),
            _Num(
              key: const ValueKey('field-ag'),
              label: tr('a_g from the map, figure 8-1'),
              unit: 'g',
              controller: _ag,
              onChanged: (_) => setState(() {}),
            ),
            _Pick<SpectralType>(
              label: tr('The spectrum type'),
              options: SpectralType.values,
              labelOf: (v) => v == SpectralType.type1
                  ? tr('Type (1), the whole country')
                  : tr('Type (2), the coast'),
              selected: _type,
              onPick: (v) => setState(() => _type = v),
            ),
            _Pick<SoilClass>(
              label: tr('The soil class, table (8-3)'),
              options: SoilClass.values,
              labelOf: (v) => '${tr('Class')} ${v.name.toUpperCase()}',
              selected: _soil,
              onPick: (v) => setState(() => _soil = v),
            ),
            _Flag(
              label: tr('Within 40 km of the Mediterranean'),
              on: _coast,
              onTap: () => setState(() => _coast = !_coast),
            ),
            _Flag(
              label: tr('South of Safaga, within 40 km'),
              on: _southOfSafaga,
              onTap: () => setState(() => _southOfSafaga = !_southOfSafaga),
            ),
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'building',
          name: 'THE BUILDING',
          trailing: sym('8-8 · 6-8'),
          children: [
            _Pick<ImportanceGroup>(
              label: tr('Importance group, table (8-9)'),
              options: ImportanceGroup.values,
              labelOf: (v) => '${tr('Group')} ${_roman(v)}',
              selected: _importance,
              onPick: (v) => setState(() => _importance = v),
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
              onPick: (v) => setState(() => _use = v),
            ),
            _Pick<StructuralSystem>(
              label: tr('The system, table (8-8)'),
              options: StructuralSystem.values,
              labelOf: (v) => v.label,
              selected: _system,
              onPick: (v) => setState(() {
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
                onPick: (v) => setState(() => _ductility = v),
              ),
            _Flag(
              label: tr('A flat slab inside the system'),
              on: _flatSlab,
              onTap: () => setState(() => _flatSlab = !_flatSlab),
            ),
            _Regular(
              label: tr('Regular in plan, 8-6-3-2'),
              value: _regularInPlan,
              onPick: (v) => setState(() => _regularInPlan = v),
            ),
            _Regular(
              label: tr('Regular in elevation, 8-6-3-3'),
              value: _regularInElevation,
              onPick: (v) => setState(() => _regularInElevation = v),
            ),
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'storeyInputs',
          name: 'THE STOREYS AND THE PLAN',
          trailing: '8-7-1',
          children: [
            for (var k = 0; k < _storeys.length; k++)
              _StoreyFields(
                key: ValueKey('storey-$k'),
                index: k,
                edit: _storeys[k],
                onChanged: () => setState(() {}),
                onRemove: _storeys.length == 1 ? null : () => _removeStorey(k),
              ),
            _AddStorey(onTap: _addStorey),
            _Num(
              label: tr('Plan length, L, along the force'),
              unit: 'm',
              controller: _planLength,
              onChanged: (_) => setState(() {}),
            ),
            _Num(
              label: tr('Plan width, B, the resisting lever'),
              unit: 'm',
              controller: _planWidth,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'period',
          name: 'THE PERIOD',
          trailing: '8-b',
          children: [
            _Pick<PeriodSource>(
              label: tr('Where the period comes from'),
              options: PeriodSource.values,
              labelOf: (v) => v == PeriodSource.codeFormula
                  ? tr('The code formula (B-1)')
                  : tr('An analysis'),
              selected: _periodSource,
              onPick: (v) => setState(() => _periodSource = v),
            ),
            if (_periodSource == PeriodSource.analysis) ...[
              _Num(
                label: tr('The period from the analysis'),
                unit: 's',
                controller: _analysisPeriod,
                onChanged: (_) => setState(() {}),
              ),
              _Num(
                label: tr('The participating mass ratio'),
                unit: '-',
                controller: _massRatio,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        _Section(
          id: 'factors',
          name: 'THE CHECKS AND THE FACTORS',
          trailing: '8-8',
          children: [
            _Flag(
              label: tr('Base isolated or damped'),
              on: _baseIsolated,
              onTap: () => setState(() => _baseIsolated = !_baseIsolated),
            ),
            _Flag(
              label: tr('Elements fixed so they cannot move'),
              on: _driftFixed,
              onTap: () => setState(() => _driftFixed = !_driftFixed),
            ),
            _Num(
              label: tr('Friction coefficient, mu'),
              unit: '-',
              controller: _friction,
              onChanged: (_) => setState(() {}),
            ),
            _Num(
              label: tr('Required overturning factor'),
              unit: '-',
              controller: _requiredOverturning,
              onChanged: (_) => setState(() {}),
            ),
            _Num(
              label: tr('Required sliding factor'),
              unit: '-',
              controller: _requiredSliding,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        SizedBox(height: kSeismicSectionGap),
        const _Section(
          id: 'limits',
          name: 'WHAT THE PAGE DOES NOT DO',
          trailing: 'EVERY TIME',
          children: [
            _Row(
              row: _RowData(
                label: 'Seismic actions on the foundations',
                value: '',
                source: '8-8-2-6 · p.152',
                note:
                    'No seismic force reaches a footing, a combined footing or '
                    'a pile cap: the loads engine carries no seismic case, so '
                    'those elements are designed on gravity alone. The '
                    'combination exists in the engine and nothing feeds it.',
                kind: _Kind.notBuilt,
              ),
            ),
            _Row(
              row: _RowData(
                label: 'The vertical spectrum',
                value: '',
                source: '8-5 · p.124',
                note:
                    'The vertical spectrum has its own table, T_C 0.15 s and '
                    'a factor of 3.0 against the horizontal 0.25-0.6 and 2.5. '
                    'It is not computed on this page.',
                kind: _Kind.notBuilt,
              ),
            ),
            _Row(
              row: _RowData(
                label: 'The multimodal method',
                value: '',
                source: '8-7-3-3 · p.139',
                note:
                    'An irregular building is refused above, and the method '
                    'the chapter sends it to is not implemented, so it gets no '
                    'base shear here.',
                kind: _Kind.notBuilt,
              ),
            ),
            _Row(
              row: _RowData(
                label: 'The P-Delta analysis',
                value: '',
                source: '8-8-2-2 · p.151',
                note:
                    'When 0.20 < theta <= 0.30 the chapter asks for a '
                    'second-order analysis. The module has P_tot and V_tot per '
                    'storey; the second-order displacement is what is missing.',
                kind: _Kind.notBuilt,
              ),
            ),
            _Row(
              row: _RowData(
                label: 'The elastic drift',
                value: '',
                source: '8-7-4 · p.146',
                note:
                    'The module runs no analysis: d_e per storey is the '
                    "engineer's number from his own model, and without it "
                    'there is no theta and no drift check.',
                kind: _Kind.notBuilt,
              ),
            ),
            _Row(
              row: _RowData(
                label: 'The map of figure 8-1',
                value: '',
                source: '8-4-1 · p.118',
                note:
                    'The contours are not digitised. A place table (8-2-b) '
                    'does not name needs a_g typed from the map.',
                kind: _Kind.notBuilt,
              ),
            ),
            _Row(
              row: _RowData(
                label: 'The element actions',
                value: '',
                source: '6-8-2-3 · p.6-86',
                note:
                    'The column moments, the joint capacity and the two '
                    'directions are in the engine and on no screen yet.',
                kind: _Kind.notBuilt,
              ),
            ),
          ],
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

  String _checkLabel(String key) => switch (key) {
    'drift' => tr('The storey drift'),
    'overturning' => tr('Overturning'),
    'sliding' => tr('Sliding'),
    _ => key,
  };

  String _checkValue(SeismicCheck c) {
    // A drift is two lengths in millimetres, and the unit is written once so
    // the pair stays on one line at 360.
    final value = c.atLeast
        ? c.value.toStringAsFixed(2)
        : (c.value * 1000).toStringAsFixed(2);
    final limit = c.atLeast
        ? c.limit.toStringAsFixed(2)
        : '${(c.limit * 1000).toStringAsFixed(2)} mm';
    // One isolated run and one relation sign: "3.15 mm <= 22.50 mm" reads the
    // same in both directions, and a pair separated by a slash does not.
    return sym('$value ${c.atLeast ? '≥' : '≤'} $limit');
  }

  /// The chain, in the order it happens rather than the order the engine
  /// appends its steps: the zone, the spectrum, the period, S_d, lambda, W, the
  /// base shear, the distribution, theta and the foundation's R. Each row takes
  /// its clause and page from the engine's own step, so a citation is written
  /// once.
  List<_RowData> _chainRows(SeismicReport report) {
    final v = report.values!;
    String cite(String key) {
      for (final s in report.steps) {
        if (s.key == key) return '${s.clause ?? ''} · ${s.page ?? ''}';
      }
      return '';
    }

    final rows = <_RowData>[
      _RowData(
        label: tr('The zone'),
        value: sym(v.zone),
        source: cite('zone'),
        note: tr('Table (8-2-b) p.119'),
      ),
      _RowData(
        label: tr('a_g'),
        value: sym('${v.agG.toStringAsFixed(3)} g'),
        source: '8-4-1-1 · p.116',
        note: v.agFloored
            ? trf('{0}: the floor of clause 8-4-2-1-4, a_g is not below it', [
                sym('0.15 g'),
              ])
            : tr('Table (8-2-a) p.116'),
      ),
      _RowData(
        label: tr('The spectrum factors'),
        value: sym(
          'S ${v.factors.s.toStringAsFixed(2)} · '
          'T_C ${v.factors.tc.toStringAsFixed(2)} s',
        ),
        source: cite('spectrum'),
        // One left-to-right run: five symbols separated by dots are a table,
        // and a table reversed by the Arabic line around it reads as another
        // table.
        note: sym(
          'T_B ${v.factors.tb.toStringAsFixed(2)} s · '
          'T_D ${v.factors.td.toStringAsFixed(2)} s · '
          'γ_I ${v.gammaI.toStringAsFixed(2)} · '
          'ν ${v.nu.toStringAsFixed(2)} · '
          'R ${v.r.toStringAsFixed(2)}',
        ),
      ),
      _RowData(
        label: tr('The period T₁'),
        value: sym('${v.periodS.toStringAsFixed(4)} s'),
        source: cite('t1'),
        note: v.periodIsCodeFormula
            ? tr('From (B-1): C_t × H^0.75, H from the top of the foundation')
            : tr('From the analysis, under the 1.2 × (B-1) cap'),
      ),
      _RowData(
        label: tr('The design spectrum S_d(T₁)'),
        value: sym('${v.sdG.toStringAsFixed(4)} g'),
        source: cite('sd'),
        note: v.floorApplied
            ? trf('Equation {0}, and the {1} floor governs it', [
                sym('(${v.spectrumBranch})'),
                sym('0.20 a_g γ_I'),
              ])
            : trf('Equation {0}', [sym('(${v.spectrumBranch})')]),
      ),
      _RowData(
        label: tr('λ, the effective mass factor'),
        value: v.lambda.toStringAsFixed(2),
        source: cite('lambda'),
        note: '',
      ),
      _RowData(
        label: tr('The seismic weight W'),
        value: sym('${v.weightKN.toStringAsFixed(1)} kN'),
        source: cite('weight'),
        note: tr(
          'Table (8-7) p.134: D in full plus ψ_EI of L, storey by storey',
        ),
      ),
      _RowData(
        label: tr('The base shear F_b'),
        value: sym('${v.baseShearKN.toStringAsFixed(2)} kN'),
        source: cite('fb'),
        note: trf(
          'Equation {0}: S_d λ W, with S_d in g and no second division by g',
          [sym('(8-16)')],
        ),
      ),
      _RowData(
        label: tr('The storey forces'),
        value: sym(
          'ΣF_i ${v.forces.fold<double>(0, (s, f) => s + f.forceKN).toStringAsFixed(2)} kN',
        ),
        source: cite('distribution'),
        note: trf('Equation {0}: the distribution adds up to the base shear', [
          sym('(8-18)'),
        ]),
      ),
      _RowData(
        label: tr('The stability coefficient θ'),
        value: sym(v.thetaMax.toStringAsFixed(3)),
        source: cite('theta'),
        note: trf('{0} {1} · {2}{3}', [
          tr('Storey'),
          sym('${v.thetaLevel}'),
          _bandText(v.thetaBand),
          v.amplification == null
              ? ''
              : ' · ${sym('1/(1-θ) = ${v.amplification!.toStringAsFixed(3)}')}',
        ]),
      ),
    ];
    if (v.amplification != null) {
      rows.add(
        _RowData(
          label: tr('The design base shear'),
          value: sym('${v.designBaseShearKN.toStringAsFixed(2)} kN'),
          source: '8-8-2-2 · p.151',
          note: tr('Every seismic force multiplied by 1/(1-θ)'),
        ),
      );
    }
    rows.add(
      _RowData(
        label: tr('R for the foundation'),
        value: sym(v.foundationR.toStringAsFixed(2)),
        source: cite('foundation_r'),
        note: trf('A pile takes {0}', [sym(v.pileR.toStringAsFixed(1))]),
      ),
    );
    if (v.altTypeSdG != null) {
      rows.add(
        _RowData(
          label: tr('The other type at T₁'),
          value: sym('${v.altTypeSdG!.toStringAsFixed(4)} g'),
          source: '8-4-2-1-3 · p.120',
          note: tr(
            'A coastal site is run on both types and the worse one governs',
          ),
        ),
      );
    }
    return rows;
  }

  List<_RowData> _storeyRows(SeismicReport report) {
    final v = report.values!;
    final rows = <_RowData>[];
    final top = v.forces.last;
    if (top.eccentricityM > 0) {
      rows.add(
        _RowData(
          label: tr('The accidental eccentricity'),
          value: sym('${top.eccentricityM.toStringAsFixed(2)} m'),
          source: '8-15 · p.135',
          // One left-to-right run of symbols: a note that alternates Arabic
          // words with two Latin runs is a note the bidi algorithm can put
          // back to front, and this one is read by its symbols.
          note: sym(
            'e_ai = 0.05 L = ${top.eccentricityM.toStringAsFixed(2)} m · '
            'M_ti = ${top.torsionKNm.toStringAsFixed(2)} kN·m',
          ),
        ),
      );
    } else {
      rows.add(
        const _RowData(
          label: 'The accidental eccentricity',
          value: '',
          source: '8-15 · p.135',
          note:
              'Plan length L is not entered, so e_ai and the torsional '
              'moment of every storey are not computed.',
          kind: _Kind.unset,
        ),
      );
    }
    final drift = v.topDesignDriftM;
    rows.add(
      _RowData(
        label: tr('The design drift d_r'),
        value: drift == null
            ? ''
            : sym('${(drift * 1000).toStringAsFixed(2)} mm'),
        source: '8-25 · p.146',
        note: drift == null
            ? tr('The elastic drift is not entered')
            : sym(
                'd_r = 0.7 R d_e = ${(drift * 1000).toStringAsFixed(2)} mm · '
                'limit = ${((v.driftLimitM ?? 0) * 1000).toStringAsFixed(2)} mm',
              ),
        kind: drift == null ? _Kind.unset : _Kind.value,
      ),
    );
    return rows;
  }

  static String _bandText(ThetaBand band) => switch (band) {
    ThetaBand.neglected => tr(
      'θ ≤ 0.10: the second-order effects are neglected',
    ),
    ThetaBand.amplify => tr(
      '0.10 ≤ θ ≤ 0.20: the forces are multiplied by 1/(1-θ)',
    ),
    ThetaBand.pDeltaAnalysis => tr(
      '0.20 < θ ≤ 0.30: a P-Delta analysis is required',
    ),
    ThetaBand.notPermitted => tr('θ > 0.30: not permitted'),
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

    final cells = <(String, String, String)>[
      (tr('Base shear'), 'F_b', cell(v?.baseShearKN, 1)),
      (tr('Spectrum'), 'S_d', cell(v?.sdG, 4)),
      (tr('Period'), 'T₁', cell(v?.periodS, 3)),
      (tr('Stability'), 'θ', cell(v?.thetaMax, 3)),
      (tr('Design shear'), 'F_b,d', cell(v?.designBaseShearKN, 1)),
      (tr('Foundation'), 'R', cell(v?.foundationR, 2)),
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
                    fontFamilyFallback: const ['NotoSansArabic'],
                    letterSpacing: 1.6,
                    color: p.muted,
                  ),
                ),
              ),
              Text(
                word,
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  letterSpacing: 1.2,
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
    required this.colour,
  });

  final String label, symbol, value;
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
            fontFamilyFallback: const ['NotoSansArabic'],
            letterSpacing: 0.4,
            color: p.muted,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 17,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: colour,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 3),
            Text(
              sym(symbol),
              style: MTypeSheet.of(context).unit.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 3,
          height: 13,
          margin: const EdgeInsets.only(top: 2, right: 8),
          color: colour.withValues(alpha: 0.7),
        ),
        Expanded(
          child: Text(
            text,
            style: MTypeSheet.of(context).item.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10.5,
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

class _RowData {
  const _RowData({
    required this.label,
    required this.value,
    this.source = '',
    this.note = '',
    this.kind = _Kind.value,
  });

  final String label, value, source, note;
  final _Kind kind;
}

/// One row of the page: what it is, the number, the clause and page it came
/// from, and the sentence that makes it checkable. A row with no number carries
/// the reason instead, in the state's own word.
class _Row extends StatelessWidget {
  const _Row({required this.row});

  final _RowData row;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = switch (row.kind) {
      _Kind.value => p.ink,
      _Kind.unset => p.review,
      _Kind.refused => p.fail,
      _Kind.notBuilt => p.mutedDeep,
    };
    final word = switch (row.kind) {
      _Kind.value => row.value,
      _Kind.unset => tr('not entered yet'),
      _Kind.refused => tr('the code refuses'),
      _Kind.notBuilt => tr('not implemented'),
    };
    final style = MTypeSheet.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  tr(row.label),
                  style: style.item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    color: row.kind == _Kind.value ? p.inkSoft : tone,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  word,
                  textAlign: TextAlign.right,
                  style: style.value.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: row.kind == _Kind.value ? 15 : 10.5,
                    color: tone,
                  ),
                ),
              ),
            ],
          ),
          if (row.source.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                row.source,
                style: style.meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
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
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 9,
                  height: 1.45,
                  letterSpacing: 0,
                  color: row.kind == _Kind.value ? p.mutedDeep : tone,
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
    final tone = gate.codeRefusal ? p.fail : p.review;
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
                    fontFamilyFallback: const ['NotoSansArabic'],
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
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontWeight: FontWeight.w800,
                  color: tone,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${gate.clause} · ${gate.page}',
            style: style.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              color: p.mutedDeep,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            gate.message,
            style: style.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 9,
              height: 1.5,
              letterSpacing: 0,
              color: tone,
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
          fontFamilyFallback: const ['NotoSansArabic'],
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
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 8.5,
      color: p.muted,
    );
    final cell = style.meta.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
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
              fontFamilyFallback: const ['NotoSansArabic'],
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
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 9,
              letterSpacing: 0,
              color: place == null ? p.review : p.mutedDeep,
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
            fontFamilyFallback: const ['NotoSansArabic'],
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
                fontFamilyFallback: const ['NotoSansArabic'],
                color: p.ink,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _filter,
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 13,
                color: p.ink,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: tr('Search a governorate or a city'),
                hintStyle: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 12,
                  color: p.muted,
                ),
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
                              fontFamilyFallback: const ['NotoSansArabic'],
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
                    fontFamilyFallback: const ['NotoSansArabic'],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  empty ? tr('not entered') : sym(unit),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    color: empty ? p.review : p.mutedDeep,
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
                fontFamilyFallback: const ['NotoSansArabic'],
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
                        ? p.review.withValues(alpha: 0.45)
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
                    fontFamilyFallback: const ['NotoSansArabic'],
                  ),
                ),
              ),
              if (selected == null)
                Text(
                  tr('not chosen'),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    color: p.review,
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
                        fontFamilyFallback: const ['NotoSansArabic'],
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
                    fontFamilyFallback: const ['NotoSansArabic'],
                  ),
                ),
              ),
              if (value == null)
                Text(
                  tr('not chosen'),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    color: p.review,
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
                          fontFamilyFallback: const ['NotoSansArabic'],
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
                  fontFamilyFallback: const ['NotoSansArabic'],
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
                  fontFamilyFallback: const ['NotoSansArabic'],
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
            unit: 'kN',
            controller: edit.dead,
            onChanged: (_) => onChanged(),
          ),
          _Num(
            label: tr('Live load of the storey'),
            unit: 'kN',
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
                fontFamilyFallback: const ['NotoSansArabic'],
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
