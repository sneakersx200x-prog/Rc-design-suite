import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'design/usage_guide.dart';
import 'loads_engine.dart';
import 'loads_guide.dart';
import 'number_input.dart';
import 'l10n.dart';

// ---- loads ----------------------------------------------------------------
// The areal load chain, and the first screen he can change rather than read.
//
// His file's value stays on the screen next to the app's, every field carries
// the cell it came from, a field he has touched says so, and nothing is written
// back to his workbook: his file is the reference, not a draft of ours.
class LoadsScreen extends StatefulWidget {
  const LoadsScreen({super.key});

  @override
  State<LoadsScreen> createState() => _LoadsScreenState();
}

class _FieldSpec {
  const _FieldSpec(this.key, this.label, this.unit, this.cell, this.sheet);
  final String key, label, unit, cell, sheet;
}

final List<_FieldSpec> _fields = [
  _FieldSpec('gConc', 'Concrete unit weight', unitOf('kN/m³'), 'C30', 'Inputs'),
  _FieldSpec('finishes', 'Floor finishes', unitOf('kN/m²'), 'C23', 'Loads'),
  _FieldSpec('plaster', 'Soffit plaster', unitOf('kN/m²'), 'C24', 'Loads'),
  _FieldSpec('partitions', 'Partitions', unitOf('kN/m²'), 'C76', 'Inputs'),
  _FieldSpec('extra', 'Extra dead', unitOf('kN/m²'), 'C77', 'Inputs'),
  _FieldSpec('roofFinishes', 'Roof finishes', unitOf('kN/m²'), 'C78', 'Inputs'),
  _FieldSpec('live', 'Live load, floor', unitOf('kN/m²'), 'C135', 'Inputs'),
  _FieldSpec('roofLive', 'Live load, roof', unitOf('kN/m²'), 'C79', 'Inputs'),
];

/// The two numbers the loads screen prints but does not let him edit: the
/// slab's thickness, which the model owns, and the code's load factors.
const List<_FieldSpec> _printed = [
  _FieldSpec('tSlab', 'Slab thickness', 'mm', 'I11', 'Slabs'),
  _FieldSpec('gammaD', 'Dead load factor', '-', 'C9', 'Tables'),
  _FieldSpec('gammaL', 'Live load factor', '-', 'C10', 'Tables'),
];

class _LoadsScreenState extends State<LoadsScreen> {
  // No workbook is read here. The screen owns its inputs, they start from his
  // file's values, and every number on it is computed by the app.
  final Map<String, TextEditingController> _edits = {};

  @override
  void initState() {
    super.initState();
    // His project's own loads, not the workbook's every time: an edit made on
    // this screen survives leaving it and reopening the app.
    final start = AppState.instance.loadsInputs;
    _set(_edits, 'gConc', start.gConc);
    // An input he has not entered opens empty. A box showing the app's own
    // number while the engine says "not computed" is the screen contradicting
    // itself, and it invites a design load built on a value nobody gave.
    for (final f in _fields) {
      if (f.key == 'gConc') continue;
      _setOrEmpty(_edits, f.key, switch (f.key) {
        'finishes' => start.finishes,
        'plaster' => start.plaster,
        'partitions' => start.partitions,
        'extra' => start.extra,
        'roofFinishes' => start.roofFinishes,
        'live' => start.live,
        _ => start.roofLive,
      });
    }
  }

  void _set(Map<String, TextEditingController> m, String key, double v) {
    final text = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
    (m[key] ??= TextEditingController()).text = text;
  }

  void _setOrEmpty(
    Map<String, TextEditingController> m,
    String key,
    double? v,
  ) {
    if (v == null) {
      (m[key] ??= TextEditingController()).text = '';
      return;
    }
    _set(m, key, v);
  }

  double? _value(String key) => parseNumber(_edits[key]?.text);

  bool _changed(String key) {
    final now = _value(key);
    if (now == null) return true;
    final was = referenceInputs[key]!;
    return (was - now).abs() > 1e-9;
  }

  bool get _anyChanged => _fields.any((f) => _changed(f.key));

  /// What the engine makes of the boxes as they stand, or null while one of
  /// them is empty. The slab's thickness comes from the model and the factors
  /// from the code: neither is a box on this screen.
  LoadsResult? get _computed => computeLoads(_inputs());

  LoadsInputs _inputs() => LoadsInputs(
    gConc: _value('gConc') ?? 0,
    tSlab: AppState.instance.slabThicknessMm,
    finishes: _value('finishes'),
    plaster: _value('plaster'),
    partitions: _value('partitions'),
    extra: _value('extra'),
    roofFinishes: _value('roofFinishes'),
    live: _value('live'),
    roofLive: _value('roofLive'),
  );

  /// The boxes he has left empty, in the screen's own words.
  List<String> get _missing => [
    for (final f in _fields)
      if (_value(f.key) == null) f.label,
  ];

  void _reset() {
    final s = referenceLoadsInputs();
    for (final f in _fields) {
      AppState.instance.setLoad(f.key, switch (f.key) {
        'gConc' => s.gConc,
        'finishes' => s.finishes!,
        'plaster' => s.plaster!,
        'partitions' => s.partitions!,
        'extra' => s.extra!,
        'roofFinishes' => s.roofFinishes!,
        'live' => s.live!,
        _ => s.roofLive!,
      });
    }
    setState(() {
      _set(_edits, 'gConc', s.gConc);
      for (final f in _fields) {
        if (f.key == 'gConc') continue;
        _setOrEmpty(_edits, f.key, switch (f.key) {
          'finishes' => s.finishes,
          'plaster' => s.plaster,
          'partitions' => s.partitions,
          'extra' => s.extra,
          'roofFinishes' => s.roofFinishes,
          'live' => s.live,
          _ => s.roofLive,
        });
      }
    });
  }

  @override
  void dispose() {
    for (final c in _edits.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mine = _computed;
    final changed = _anyChanged;
    return SheetScaffold(
      title: 'Loads',
      subtitle: 'AREAL LOADS / ECP 203',
      stateWord: changed ? 'EDITED' : 'AS HIS FILE',
      stateColor: changed ? MColors.blue500 : context.palette.review,
      tabs: const ['LOADS'],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        UsageGuideRow(guide: loadsGuide),
        const SizedBox(height: 8),
        // The boxes are always on the screen, empty or not: a screen that hides
        // its inputs until they are complete is a screen he cannot fill.
        if (mine != null)
          _Hero(
            ultimate: mine.ultimate,
            his: referenceLoads['ultimate'],
            changed: changed,
          )
        else
          _Missing(missing: _missing),
        const SizedBox(height: 24),
        SectionLabel('WHAT DROVE IT', trailing: 'YOUR INPUTS'),
        const SizedBox(height: 4),
        for (final f in _fields)
          _Field(
            spec: f,
            controller: _edits[f.key]!,
            changed: _changed(f.key),
            onChanged: (raw) {
              if (raw.trim().isEmpty) {
                AppState.instance.clearInput('loads', f.key);
              } else {
                final v = _value(f.key);
                if (v != null) AppState.instance.setLoad(f.key, v);
              }
              setState(() {});
            },
          ),
        const SizedBox(height: 6),
        // Two numbers that are not his to type: the model's slab thickness and
        // the code's factors. They are printed with the cell they come from.
        for (final f in _printed)
          _Printed(
            spec: f,
            value: switch (f.key) {
              'tSlab' => AppState.instance.slabThicknessMm.toStringAsFixed(0),
              'gammaD' => kGammaDead.toStringAsFixed(2),
              _ => kGammaLive.toStringAsFixed(2),
            },
            source: switch (f.key) {
              'tSlab' => 'the model\'s slab thickness, not a second input',
              'gammaD' => 'the code\'s dead factor, his Tables C9',
              _ => 'the code\'s live factor, his Tables C10',
            },
          ),
        const SizedBox(height: 16),
        const _WallSection(),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: changed ? _reset : null,
            child: Text(tr('Reset to the values his file used')),
          ),
        ),
        if (mine != null) ...[
          const SizedBox(height: 14),
          SectionLabel('WHAT IT DECIDED', trailing: 'OWN ENGINE'),
          const SizedBox(height: 4),
          for (final e in LoadsResult.cells.entries)
            _Outcome(
              label: _outcomeLabel(e.key),
              cell: e.value,
              mine: mine.byName[e.key]!,
              his: referenceLoads[e.key],
            ),
          const SizedBox(height: 20),
          const NoticeStrip(),
        ],
      ],
    );
  }

  static String _outcomeLabel(String key) =>
      {
        'selfWeight': 'Slab self weight',
        'superDead': 'Superimposed dead',
        'deadFloor': 'Total dead, floor',
        'deadRoof': 'Total dead, roof',
        'liveFloor': 'Live, floor',
        'liveRoof': 'Live, roof',
        'ultimateFloor': 'Design load, floor',
        'ultimateRoof': 'Design load, roof',
        'ultimate': 'Design load, the larger',
        'service': 'Service load',
      }[key] ??
      key;
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.ultimate,
    required this.his,
    required this.changed,
  });
  final double ultimate;
  final double? his;
  final bool changed;

  @override
  Widget build(BuildContext context) {
    final differs = his != null && (his! - ultimate).abs() > 1e-9;
    final tone = changed ? MColors.blue500 : context.palette.review;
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
          Text(
            changed
                ? tr('DESIGN LOAD, WITH YOUR EDITS')
                : tr('DESIGN LOAD, AS HIS FILE HAS IT'),
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              letterSpacing: track(1.6),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                ultimate.toStringAsFixed(3),
                style: TextStyle(
                  fontSize: 40,
                  height: lineHeight(1.0),
                  fontWeight: FontWeight.w800,
                  letterSpacing: track(-1.2),
                  color: tone,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  tr(unitOf('kN/m²')),
                  style: MTypeSheet.of(context).unit.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (differs) ...[
            const SizedBox(height: 8),
            Text(
              'His file stores ${his!.toStringAsFixed(3)} for the same quantity.',
              style: MTypeSheet.of(context).item.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 11,
                color: context.palette.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// What the screen says while a box is empty: which ones, and what it means.
///
/// A missing load is not a zero. Until the seven are in, there is no design
/// load, so nothing downstream is computed and the screen says so in words
/// instead of showing a smaller building.
class _Missing extends StatelessWidget {
  const _Missing({required this.missing});
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: context.palette.review.withValues(alpha: 0.10),
        border: Border.all(
          color: context.palette.review.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 16, color: context.palette.review),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No design load yet',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: context.palette.review,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  missing.isEmpty
                      ? 'every box is filled'
                      : 'not entered: ${missing.join(", ")}',
                  style: TextStyle(fontSize: 9.5, color: context.palette.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A number the loads screen prints and does not let him edit: the model's slab
/// thickness, and the code's two load factors. Each says where it comes from,
/// because a number with no home on this screen looks like one the app made up.
class _Printed extends StatelessWidget {
  const _Printed({
    required this.spec,
    required this.value,
    required this.source,
  });
  final _FieldSpec spec;
  final String value;
  final String source;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 9, 12, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: context.palette.fill.withValues(alpha: 0.02),
          border: Border.all(
            color: context.palette.fill.withValues(alpha: 0.07),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spec.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.palette.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    source,
                    style: TextStyle(
                      fontSize: 9.5,
                      color: context.palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              spec.unit,
              style: TextStyle(fontSize: 9.5, color: context.palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.spec,
    required this.controller,
    required this.changed,
    required this.onChanged,
  });
  final _FieldSpec spec;
  final TextEditingController controller;
  final bool changed;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final tone = changed ? MColors.blue500 : context.palette.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(spec.label),
                    style: MTypeSheet.of(context).item.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    '${spec.sheet} ${spec.cell}${changed ? '  ·  ${tr('changed by you')}' : ''}',
                    style: MTypeSheet.of(context).meta.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      letterSpacing: track(0.8),
                      color: changed
                          ? MColors.blue500
                          : context.palette.mutedDeep,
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
                  color: tone,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  filled: true,
                  fillColor: context.palette.fill.withValues(alpha: 0.05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: context.palette.fill.withValues(alpha: 0.12),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: changed
                          ? MColors.blue500.withValues(alpha: 0.7)
                          : context.palette.fill.withValues(alpha: 0.12),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 46,
              child: Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text(
                  spec.unit,
                  style: MTypeSheet.of(context).unit.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome({
    required this.label,
    required this.cell,
    required this.mine,
    required this.his,
  });
  final String label, cell;
  final double mine;
  final double? his;

  @override
  Widget build(BuildContext context) {
    final differs = his != null && (his! - mine).abs() > 1e-9;
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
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
                const SizedBox(width: 12),
                Text(
                  mine.toStringAsFixed(3),
                  style: MTypeSheet.of(context).value.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 16,
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Text(
                      tr(unitOf('kN/m²')),
                      style: MTypeSheet.of(context).unit.copyWith(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              differs
                  ? 'his file $cell stores ${his!.toStringAsFixed(3)}'
                  : 'his file $cell stores the same',
              style: MTypeSheet.of(context).meta.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                color: differs
                    ? context.palette.review
                    : context.palette.mutedDeep,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The wall on the exterior beam lines: one input, one product.
///
/// A wall is a weight per square metre and a height, and every module reads the
/// product in kN/m. The app used to carry his C43 as a typed line load in one
/// place and a typed areal figure in another, so the same wall weighed 11.024
/// kN/m in the beams and 37 kN/m in the load chain. The number is the product
/// here, printed beside the two inputs, so a unit slip shows in the same frame
/// it is typed instead of after the footings have doubled.
class _WallSection extends StatefulWidget {
  const _WallSection();

  @override
  State<_WallSection> createState() => _WallSectionState();
}

class _WallSectionState extends State<_WallSection> {
  late final TextEditingController _perM2 = TextEditingController(
    text: _trim(AppState.instance.loads.wallKnm2),
  );
  late final TextEditingController _height = TextEditingController(
    text: _trim(AppState.instance.loads.wallHeightM),
  );

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(3);

  @override
  void dispose() {
    _perM2.dispose();
    _height.dispose();
    super.dispose();
  }

  void _write(String key, String raw, double fallback) {
    final v = parseNumber(raw);
    AppState.instance.setLoad(key, v ?? fallback);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final loads = AppState.instance.loads;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel(
          'THE WALL ON THE EXTERIOR LINES',
          trailing: 'ONE INPUT',
        ),
        const SizedBox(height: 4),
        _WallField(
          label: tr('Wall weight'),
          unit: unitOf('kN/m²'),
          controller: _perM2,
          onChanged: (v) => _write('wallKnm2', v, loads.wallKnm2),
        ),
        _WallField(
          label: tr('Clear height of the wall'),
          unit: 'm',
          controller: _height,
          onChanged: (v) => _write('wallHeight', v, loads.wallHeightM),
        ),
        const SizedBox(height: 6),
        Text(
          trf(
            'That is {0} kN/m on every exterior beam line, and the beams, the '
            'frame and the load chain all read this one number.',
            [loads.wallKnm.toStringAsFixed(2)],
          ),
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            color: context.palette.inkSoft,
          ),
        ),
      ],
    );
  }
}

class _WallField extends StatelessWidget {
  const _WallField({
    required this.label,
    required this.unit,
    required this.controller,
    required this.onChanged,
  });
  final String label, unit;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
    child: Row(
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
        SizedBox(
          width: 96,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: MTypeSheet.of(context).value.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
            ),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
            ),
          ),
        ),
        SizedBox(
          width: 46,
          child: Text(
            unit,
            textAlign: TextAlign.end,
            style: MTypeSheet.of(context).unit.copyWith(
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
  );
}
