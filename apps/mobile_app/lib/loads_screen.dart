import 'package:material_ui/material_ui.dart';

import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'eval/value.dart';
import 'eval/workbook_service.dart';
import 'loads_engine.dart';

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

const List<_FieldSpec> _fields = [
  _FieldSpec('gConc', 'Concrete unit weight', 'kN/m³', 'C30', 'Inputs'),
  _FieldSpec('tSlab', 'Slab thickness', 'mm', 'I11', 'Slabs'),
  _FieldSpec('finishes', 'Floor finishes', 'kN/m²', 'C23', 'Loads'),
  _FieldSpec('plaster', 'Soffit plaster', 'kN/m²', 'C24', 'Loads'),
  _FieldSpec('partitions', 'Partitions', 'kN/m²', 'C76', 'Inputs'),
  _FieldSpec('extra', 'Extra dead', 'kN/m²', 'C77', 'Inputs'),
  _FieldSpec('roofFinishes', 'Roof finishes', 'kN/m²', 'C78', 'Inputs'),
  _FieldSpec('live', 'Live load, floor', 'kN/m²', 'C135', 'Inputs'),
  _FieldSpec('roofLive', 'Live load, roof', 'kN/m²', 'C79', 'Inputs'),
  _FieldSpec('gammaD', 'Dead load factor', '-', 'C9', 'Tables'),
  _FieldSpec('gammaL', 'Live load factor', '-', 'C10', 'Tables'),
];

class _LoadsScreenState extends State<LoadsScreen> {
  static const String _inputsSheet = 'المدخلات Inputs';
  static const String _loadsSheet = 'الأحمال Loads';
  static const String _slabsSheet = 'البلاطات Slabs';
  static const String _tablesSheet = 'جداول Tables';

  final Map<String, TextEditingController> _edits = {};
  LoadsInputs? _stored;
  LoadsResult? _storedResult;
  Map<String, double> _storedCells = const {};
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final wb = await WorkbookService.load(only: {_inputsSheet, _loadsSheet, _slabsSheet, _tablesSheet});
      final inputs = workbookLoads(wb);
      final sheet = wb.sheet(_loadsSheet);
      final stored = <String, double>{};
      for (final e in LoadsResult.cells.entries) {
        final v = sheet[e.value]?.cached;
        if (v != null && v.k == VK.num) stored[e.key] = v.n!;
      }
      if (!mounted) return;
      setState(() {
        _stored = inputs;
        _storedCells = stored;
        _storedResult = inputs == null ? null : computeLoads(inputs);
        if (inputs != null) {
          _set(_edits, 'gConc', inputs.gConc);
          _set(_edits, 'tSlab', inputs.tSlab);
          _set(_edits, 'finishes', inputs.finishes);
          _set(_edits, 'plaster', inputs.plaster);
          _set(_edits, 'partitions', inputs.partitions);
          _set(_edits, 'extra', inputs.extra);
          _set(_edits, 'roofFinishes', inputs.roofFinishes);
          _set(_edits, 'live', inputs.live);
          _set(_edits, 'roofLive', inputs.roofLive);
          _set(_edits, 'gammaD', inputs.gammaD);
          _set(_edits, 'gammaL', inputs.gammaL);
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _set(Map<String, TextEditingController> m, String key, double v) {
    final text = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
    (m[key] ??= TextEditingController()).text = text;
  }

  double? _value(String key) => double.tryParse(_edits[key]?.text.trim() ?? '');

  bool _changed(String key) {
    final stored = _stored;
    if (stored == null) return false;
    final now = _value(key);
    if (now == null) return true;
    final was = {
      'gConc': stored.gConc, 'tSlab': stored.tSlab, 'finishes': stored.finishes,
      'plaster': stored.plaster, 'partitions': stored.partitions, 'extra': stored.extra,
      'roofFinishes': stored.roofFinishes, 'live': stored.live, 'roofLive': stored.roofLive,
      'gammaD': stored.gammaD, 'gammaL': stored.gammaL,
    }[key]!;
    return (was - now).abs() > 1e-9;
  }

  bool get _anyChanged => _fields.any((f) => _changed(f.key));

  LoadsResult? get _computed {
    final v = {for (final f in _fields) f.key: _value(f.key)};
    if (v.values.any((x) => x == null)) return null;
    return computeLoads(LoadsInputs(
      gConc: v['gConc']!, tSlab: v['tSlab']!, finishes: v['finishes']!,
      plaster: v['plaster']!, partitions: v['partitions']!, extra: v['extra']!,
      roofFinishes: v['roofFinishes']!, live: v['live']!, roofLive: v['roofLive']!,
      gammaD: v['gammaD']!, gammaL: v['gammaL']!,
    ));
  }

  void _reset() {
    final s = _stored;
    if (s == null) return;
    setState(() {
      _set(_edits, 'gConc', s.gConc);
      _set(_edits, 'tSlab', s.tSlab);
      _set(_edits, 'finishes', s.finishes);
      _set(_edits, 'plaster', s.plaster);
      _set(_edits, 'partitions', s.partitions);
      _set(_edits, 'extra', s.extra);
      _set(_edits, 'roofFinishes', s.roofFinishes);
      _set(_edits, 'live', s.live);
      _set(_edits, 'roofLive', s.roofLive);
      _set(_edits, 'gammaD', s.gammaD);
      _set(_edits, 'gammaL', s.gammaL);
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
    final his = _storedResult;
    final changed = _anyChanged;
    return SheetScaffold(
      title: 'Loads',
      subtitle: 'AREAL LOADS / ECP 203',
      stateWord: _loading ? 'READING' : (changed ? 'EDITED' : 'AS SAVED'),
      stateColor: changed ? MColors.blue500 : MColors.review,
      tabs: const ['LOADS'],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        if (_error != null) ...[
          _Banner(text: _error!, tone: MColors.fail),
          const SizedBox(height: 18),
        ],
        if (_stored == null && _error == null && !_loading) ...[
          _Banner(
            text: 'The load inputs are not all stored in the file you opened, so the chain cannot be built. '
                'Missing: the cells that hold the concrete weight, the slab thickness, the finishes, the '
                'partitions, the live loads or the load factors.',
            tone: MColors.review,
          ),
          const SizedBox(height: 18),
        ],
        if (mine != null) ...[
          _Hero(ultimate: mine.ultimate, his: his?.ultimate, changed: changed),
          const SizedBox(height: 24),
          SectionLabel('WHAT DROVE IT', trailing: changed ? 'your edits' : 'his cells, untouched'),
          const SizedBox(height: 4),
          for (final f in _fields) _Field(
            spec: f,
            controller: _edits[f.key]!,
            changed: _changed(f.key),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: changed ? _reset : null,
              child: const Text('Reset to the values in his file'),
            ),
          ),
          const SizedBox(height: 14),
          SectionLabel('WHAT IT DECIDED', trailing: 'OWN ENGINE'),
          const SizedBox(height: 4),
          for (final e in LoadsResult.cells.entries)
            _Outcome(
              label: _outcomeLabel(e.key),
              cell: e.value,
              mine: mine.byName[e.key]!,
              his: _storedCells[e.key],
            ),
          const SizedBox(height: 20),
          const NoticeStrip(),
        ] else if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text('Reading the loads from your file...',
                  style: TextStyle(fontFamily: 'Manrope', fontSize: 12, color: Color(0xFF9FB3C8))),
            ),
          ),
      ],
    );
  }

  static String _outcomeLabel(String key) => {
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
      }[key] ?? key;
}

class _Hero extends StatelessWidget {
  const _Hero({required this.ultimate, required this.his, required this.changed});
  final double ultimate;
  final double? his;
  final bool changed;

  @override
  Widget build(BuildContext context) {
    final differs = his != null && (his! - ultimate).abs() > 1e-9;
    final tone = changed ? MColors.blue500 : MColors.review;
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(changed ? 'DESIGN LOAD, WITH YOUR EDITS' : 'DESIGN LOAD, AS HIS FILE HAS IT',
            style: MTypeSheet.meta.copyWith(
                fontFamily: 'Manrope', letterSpacing: 1.6, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(ultimate.toStringAsFixed(3),
              style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 40,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                  color: tone,
                  fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('kN/m²',
                style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope', fontSize: 12)),
          ),
        ]),
        if (differs) ...[
          const SizedBox(height: 8),
          Text('His file stores ${his!.toStringAsFixed(3)} for the same quantity.',
              style: MTypeSheet.item.copyWith(fontFamily: 'Manrope', fontSize: 11, color: const Color(0xFF9FB3C8))),
        ],
      ]),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.spec, required this.controller, required this.changed, required this.onChanged});
  final _FieldSpec spec;
  final TextEditingController controller;
  final bool changed;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final tone = changed ? MColors.blue500 : Colors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 9),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(spec.label, style: MTypeSheet.item.copyWith(fontFamily: 'Manrope')),
              const SizedBox(height: 3),
              Text('${spec.sheet} ${spec.cell}${changed ? '  ·  changed by you' : ''}',
                  style: MTypeSheet.meta.copyWith(
                      fontFamily: 'Manrope',
                      letterSpacing: 0.8,
                      color: changed ? MColors.blue500 : const Color(0xFF5F7590))),
            ]),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 96,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textAlign: TextAlign.right,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontSize: 15, color: tone),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                      color: changed ? MColors.blue500.withValues(alpha: 0.7) : Colors.white.withValues(alpha: 0.12)),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 46,
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Text(spec.unit, style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope')),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome({required this.label, required this.cell, required this.mine, required this.his});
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Expanded(child: Text(label, style: MTypeSheet.item.copyWith(fontFamily: 'Manrope'))),
            const SizedBox(width: 12),
            Text(mine.toStringAsFixed(3),
                style: MTypeSheet.value.copyWith(fontFamily: 'Manrope', fontSize: 16)),
            SizedBox(
              width: 44,
              child: Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text('kN/m²', style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope')),
              ),
            ),
          ]),
          const SizedBox(height: 4),
          Text(differs ? 'his file $cell stores ${his!.toStringAsFixed(3)}' : 'his file $cell stores the same',
              style: MTypeSheet.meta.copyWith(
                  fontFamily: 'Manrope', color: differs ? MColors.review : const Color(0xFF5F7590))),
        ]),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.tone});
  final String text;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: tone.withValues(alpha: 0.10),
        border: Border.all(color: tone.withValues(alpha: 0.4)),
      ),
      child: Text(text,
          style: TextStyle(fontFamily: 'Manrope', fontSize: 11.5, height: 1.45, color: tone)),
    );
  }
}
