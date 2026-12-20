import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/beam_diagram_drawing.dart';
import 'design/beam_drawings.dart';
import 'design/iso_frame.dart';
import 'design/tokens.dart';
import 'eval/beam_sheet.dart';
import 'eval/evaluator.dart';
import 'eval/value.dart';
import 'eval/graph.dart';
import 'eval/workbook_service.dart';

// ---- beam screen ----------------------------------------------------------
// Every number on this screen comes from the workbook's own Beams row: the
// inputs are written into the row's input cells and the outputs are read from
// the cells the row's formulas produce. The status sentence is the sheet's own,
// shown as it is, and the colour of every verdict follows that sentence.
class BeamScreen extends StatefulWidget {
  const BeamScreen({super.key});
  @override
  State<BeamScreen> createState() => _BeamScreenState();
}

enum _Tab { geometry, loads, design, results, diagrams }

class _BeamScreenState extends State<BeamScreen> {
  final _b = TextEditingController(text: AppState.instance.text('beam', 'b', 250));
  final _t = TextEditingController(text: AppState.instance.text('beam', 't', 500));
  final _mp = TextEditingController(text: AppState.instance.text('beam', 'mp', 67.29));
  final _mnl = TextEditingController(text: AppState.instance.text('beam', 'mnl', 84.18));
  final _mnr = TextEditingController(text: AppState.instance.text('beam', 'mnr', 62.51));
  final _q = TextEditingController(text: AppState.instance.text('beam', 'q', 95.61));
  final _ln = TextEditingController(text: AppState.instance.text('beam', 'ln', 5.0));

  BeamSheet? _sheet;
  String? _loadError;

  /// What the app's own arithmetic makes of the same row, when the row was read
  /// from his file. Shown beside the file's stored sentence, never instead of
  /// it, and never as the cell's value.
  String? _computedStatus;
  _Tab _tab = _Tab.geometry;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final wb = await WorkbookService.load(only: {beamSheetName});
      if (!mounted) return;
      // An empty screen has to say why it is empty. These are three different
      // things and they get three different sentences.
      if (!wb.sheets.containsKey(beamSheetName)) {
        setState(() {
          _loadError = wb.storedOnly
              ? 'The file you opened has no sheet called "$beamSheetName", so there is nothing here to show. '
                  'Open a file that has the Beams sheet, or check which file you picked.'
              : 'The compiled workbook in this build has no Beams sheet.';
        });
        return;
      }
      if (wb.storedOnly && wb.sheet(beamSheetName).isEmpty) {
        setState(() => _loadError =
            'The Beams sheet in the file you opened has no cells in it, so there is nothing here to show.');
        return;
      }
      setState(() {
        _sheet = BeamSheet(Evaluator(wb, beamSheetName));
        // A workbook opened from the user's file is read, never recalculated,
        // so the fields show the row's own stored inputs instead of whatever
        // the app last had.
        if (wb.storedOnly) {
          _seedFromFile(wb);
          _computedStatus = _computeStatus(wb);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadError = '$e');
    }
  }

  /// The same cell worked out by the app's own arithmetic. This is the only
  /// place the file's formulas are evaluated, and the answer is used only to
  /// warn that the file's stored values and its formulas disagree.
  String? _computeStatus(Workbook stored) {
    try {
      final shadow = Workbook(stored.sheets, stored.names);
      final v = Evaluator(shadow, beamSheetName).cell(beamSheetName, 'EG10');
      return v.k == VK.str ? v.s : null;
    } catch (_) {
      return null;
    }
  }

  /// Put the row's own stored inputs in the fields. Only cells the file stored
  /// are filled; a cell with nothing stored is left as it is and says so.
  void _seedFromFile(Workbook wb) {
    final row = wb.sheet(beamSheetName);
    void put(TextEditingController c, String ref) {
      final v = row[ref]?.cached;
      if (v == null) return;
      if (v.k == VK.num) c.text = v.n! == v.n!.roundToDouble() ? v.n!.toStringAsFixed(0) : v.n!.toStringAsFixed(2);
    }

    put(_b, 'T10');
    put(_t, 'AA10');
    put(_ln, 'M10');
    put(_mp, 'AH10');
    put(_mnl, 'AF10');
    put(_mnr, 'AG10');
    put(_q, 'AI10');
  }

  @override
  void dispose() {
    for (final c in [_b, _t, _mp, _mnl, _mnr, _q, _ln]) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  void _redraw() => setState(() {});

  BeamSheetResult? get _result {
    final sheet = _sheet;
    if (sheet == null) return null;
    try {
      return sheet.design(BeamRow(
        row: 10,
        width: _v(_b), depth: _v(_t), spanM: _v(_ln),
        muPos: _v(_mp), muNegLeft: _v(_mnl), muNegRight: _v(_mnr),
        quLeft: _v(_q), quRight: _v(_q),
      ));
    } on EvalErr {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final status = r?.status?.trim();
    final hasStatus = status != null && status.isNotEmpty;
    final tone = verdictTone(status);

    return Scaffold(
      backgroundColor: MColors.navy950,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF07172A), Color(0xFF0A1E33), Color(0xFF06121F)],
          ),
        ),
        child: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: SheetGrid())),
          SafeArea(
            child: Column(children: [
              _TopBar(tone: tone, word: hasStatus ? _word(status) : 'REVIEW'),
              _Tabs(
                tab: _tab,
                onTap: (t) => setState(() => _tab = t),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                  children: [
                    ..._body(r, status),
                    // The bar qualifies a result. With no result it would be
                    // the loudest thing on a screen that has nothing to qualify.
                    if (r != null || status != null) ...[
                      const SizedBox(height: 18),
                      const _Notice(),
                    ],
                  ],
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  /// The sheet's own verdict is the word it leads with; a FAIL clause later in
  /// the sentence does not overrule the word the sentence starts with.
  static String verdictWord(String status) {
    final head = status.trimLeft().split(RegExp(r'[\s|:]')).first.toUpperCase();
    if (head.startsWith('FAIL')) return 'FAIL';
    if (head.startsWith('PASS') || head.startsWith('OK') || head.startsWith('SAFE')) return 'PASS';
    return 'REVIEW';
  }

  static Color verdictTone(String? status) {
    if (status == null || status.trim().isEmpty) return MColors.review;
    switch (verdictWord(status)) {
      case 'FAIL':
        return MColors.fail;
      case 'PASS':
        return MColors.pass;
      default:
        return MColors.review;
    }
  }

  String _word(String status) => verdictWord(status);

  List<Widget> _body(BeamSheetResult? r, String? status) {
    if (_loadError != null) {
      return [
        _Sheet('THE WORKBOOK DID NOT LOAD', tone: MColors.review),
        const SizedBox(height: 12),
        _StatusCard(text: _loadError!, tone: MColors.review, cell: 'no cell read'),
      ];
    }
    if (_sheet == null) {
      return [const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: Text('Reading the workbook...',
            style: TextStyle(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 12, color: Color(0xFF9FB3C8)))),
      )];
    }
    switch (_tab) {
      case _Tab.geometry:
        return _geometry();
      case _Tab.loads:
        return _loads();
      case _Tab.design:
        return _design(r);
      case _Tab.results:
        return _results(r, status);
      case _Tab.diagrams:
        return _diagrams();
    }
  }

  /// Shear and moment, as the sheet stores them.
  ///
  /// The row holds one shear at the support and three moments. There is no load
  /// run in the sheet, so there is no distribution to draw: each value is drawn
  /// at its own section, and the screen says so rather than implying a curve.
  List<Widget> _diagrams() => [
        _Sheet('MOMENT  M', trailing: 'AH10, AF10, AG10'),
        const SizedBox(height: 10),
        Container(
          height: 250,
          decoration: _card,
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
          child: BeamDiagramDrawing(
            spanM: _v(_ln),
            mPos: _v(_mp),
            mNegLeft: _v(_mnl),
            mNegRight: _v(_mnr),
            qSupport: _v(_q),
          ),
        ),
        const SizedBox(height: 18),
        _Sheet('WHAT THIS PLOT IS', trailing: 'no load run in the row'),
        const SizedBox(height: 10),
        Container(
          decoration: _card,
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          child: const Text(
            'This plots the values stored in the sheet, each at the section it belongs to. '
            'The row holds one moment at midspan and one at each support, and one shear at the support, '
            'with no load run along the span. Nothing here is a computed distribution, and nothing is '
            'interpolated between the stored values.',
            style: TextStyle(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 11.5, height: 1.6, color: Color(0xFFC7D4E4)),
          ),
        ),
        const SizedBox(height: 18),
        _Sheet('VALUES PLOTTED', trailing: 'as stored'),
        const SizedBox(height: 10),
        _Value('M+  span', _v(_mp), 'kN·m', 'AH10'),
        _Value('M-  left support', _v(_mnl), 'kN·m', 'AF10'),
        _Value('M-  right support', _v(_mnr), 'kN·m', 'AG10'),
        _Value('Q  at support', _v(_q), 'kN', 'AI10 / AJ10'),
        _Value('Clear span  L', _v(_ln), 'm', 'M10'),
      ];

  List<Widget> _geometry() => [
        _Sheet('SECTION', trailing: 'row 10'),
        const SizedBox(height: 10),
        Container(
          height: 208,
          decoration: _card,
          padding: const EdgeInsets.all(6),
          child: BeamSectionDrawing(
            widthMm: _v(_b),
            depthMm: _v(_t),
            asBottomMm2: _result?.number('AT'),
            asTopMm2: _maxTop(),
          ),
        ),
        const SizedBox(height: 18),
        _Sheet('INPUTS', trailing: 'written to the row'),
        const SizedBox(height: 10),
        _Field(label: 'Width  b', unit: 'mm', controller: _b, keyName: 'b', cell: 'T10', onChanged: _redraw),
        _Field(label: 'Depth  t', unit: 'mm', controller: _t, keyName: 't', cell: 'AA10', onChanged: _redraw),
        _Field(label: 'Clear span  L', unit: 'm', controller: _ln, keyName: 'ln', cell: 'M10', onChanged: _redraw),
      ];

  double? _maxTop() {
    final r = _result;
    final a = r?.number('BA'), b = r?.number('BF');
    if (a == null && b == null) return null;
    return [a ?? 0, b ?? 0].reduce((x, y) => x > y ? x : y);
  }

  List<Widget> _loads() => [
        _Sheet('MOMENTS', trailing: 'row 10'),
        const SizedBox(height: 10),
        Container(
          height: 170,
          decoration: _card,
          padding: const EdgeInsets.all(6),
          child: MomentDiagram(
            spanM: _v(_ln),
            muPos: _v(_mp),
            muNegLeft: _v(_mnl),
            muNegRight: _v(_mnr),
          ),
        ),
        const SizedBox(height: 18),
        _Sheet('INPUTS', trailing: 'written to the row'),
        const SizedBox(height: 10),
        _Field(label: 'M+  span', unit: 'kN·m', controller: _mp, keyName: 'mp', cell: 'AH10', onChanged: _redraw),
        _Field(label: 'M-  left', unit: 'kN·m', controller: _mnl, keyName: 'mnl', cell: 'AF10', onChanged: _redraw),
        _Field(label: 'M-  right', unit: 'kN·m', controller: _mnr, keyName: 'mnr', cell: 'AG10', onChanged: _redraw),
        _Field(label: 'Q  at support', unit: 'kN', controller: _q, keyName: 'q', cell: 'AI10 / AJ10', onChanged: _redraw),
      ];

  List<Widget> _design(BeamSheetResult? r) => [
        _Sheet('DESIGN', trailing: 'ECP 203 / 2025'),
        const SizedBox(height: 10),
        _Value('Effective depth  d', r?.number('AN'), 'mm', 'AN10'),
        _Value('Effective depth  d\'', r?.number('AO'), 'mm', 'AO10'),
        _Value('Minimum steel  As,min', r?.number('AS'), 'mm²', 'AS10'),
        _Value('Steel  As+', r?.number('AT'), 'mm²', 'AT10'),
        _Value('Steel  As- left', r?.number('BA'), 'mm²', 'BA10'),
        _Value('Steel  As- right', r?.number('BF'), 'mm²', 'BF10'),
        _Value('Limiting moment  Mu,lim', r?.number('AZ'), 'kN·m', 'AZ10'),
        _Value('Shear  Q', r?.number('BL'), 'kN', 'BL10'),
        _Value('Shear stress  qu', r?.number('BM'), 'N/mm²', 'BM10'),
        _Value('Stirrup spacing', r?.number('BP'), 'mm', 'BP10'),
        _Value('Stirrups', r?.number('BU'), 'no.', 'BU10'),
        _Value('Stirrup length', r?.number('BV'), 'm', 'BV10'),
        _Value('Stirrup weight', r?.number('CF'), 'kg', 'CF10'),
      ];

  List<Widget> _results(BeamSheetResult? r, String? status) {
    final hasStatus = status != null && status.isNotEmpty;
    final tone = verdictTone(status);
    return [
      _Sheet('VERDICT', trailing: 'cell EG10, as the sheet writes it'),
      const SizedBox(height: 10),
      _StatusCard(
        text: hasStatus ? status : 'The sheet returned no status sentence for this row.',
        tone: tone,
        cell: 'EG10',
      ),
      if (_computedStatus != null && _computedStatus != status) ...[
        const SizedBox(height: 12),
        _ComputedNote(computed: _computedStatus!),
      ],
      const SizedBox(height: 18),
      _Sheet('VALUES', trailing: 'each one from its own cell'),
      const SizedBox(height: 10),
      _Value('Steel  As+', r?.number('AT'), 'mm²', 'AT10'),
      _Value('Steel  As- left', r?.number('BA'), 'mm²', 'BA10'),
      _Value('Steel  As- right', r?.number('BF'), 'mm²', 'BF10'),
      _Value('Stirrup spacing', r?.number('BP'), 'mm', 'BP10'),
      _Value('Stirrups', r?.number('BU'), 'no.', 'BU10'),
      _Value('Stirrup weight', r?.number('CF'), 'kg', 'CF10'),
    ];
  }

  BoxDecoration get _card => BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x14FFFFFF), Color(0x04FFFFFF)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.tone, required this.word});
  final Color tone;
  final String word;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 16, 10),
      child: Row(children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new, size: 16, color: Color(0xFF9FB3C8)),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        ),
        const SizedBox(width: 4),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
          Text('Beam',
              style: TextStyle(
                  fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
          SizedBox(height: 2),
          Text('BEAMS / ROW 10',
              style: TextStyle(
                  fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 8.5,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7E93AA))),
        ]),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: tone.withValues(alpha: 0.5)),
            color: tone.withValues(alpha: 0.10),
          ),
          child: Text(word,
              style: TextStyle(
                  fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9.5,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w800,
                  color: tone)),
        ),
      ]),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.tab, required this.onTap});
  final _Tab tab;
  final ValueChanged<_Tab> onTap;

  @override
  Widget build(BuildContext context) {
    const names = {_Tab.geometry: 'GEOMETRY', _Tab.loads: 'LOADS', _Tab.design: 'DESIGN', _Tab.results: 'RESULTS', _Tab.diagrams: 'SFD / BMD'};
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.09))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(children: [
        for (final t in _Tab.values)
          Expanded(
            child: InkWell(
              onTap: () => onTap(t),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: tab == t ? MColors.blue500 : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(names[t]!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
                        fontSize: 9.5,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w700,
                        color: tab == t ? Colors.white : const Color(0xFF7E93AA))),
              ),
            ),
          ),
      ]),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet(this.text, {this.trailing, this.tone});
  final String text;
  final String? trailing;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Text(text, style: MTypeSheet.section.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], color: tone)),
      const SizedBox(width: 10),
      Expanded(child: Container(height: 1, color: Colors.white.withValues(alpha: 0.10))),
      if (trailing != null) ...[
        const SizedBox(width: 10),
        Text(trailing!,
            style: const TextStyle(
                fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 8.5,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w600,
                color: Color(0xFF5F7590))),
      ],
    ]);
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.unit,
    required this.controller,
    required this.keyName,
    required this.cell,
    required this.onChanged,
  });
  final String label, unit, keyName, cell;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 9, 12, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white.withValues(alpha: 0.035),
          border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: const TextStyle(
                      fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFC7D4E4))),
              const SizedBox(height: 2),
              Text(cell,
                  style: const TextStyle(
                      fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 8.5,
                      letterSpacing: 1.0,
                      color: Color(0xFF5F7590))),
            ]),
          ),
          SizedBox(
            width: 92,
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.right,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                suffixText: unit,
                suffixStyle: const TextStyle(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 9.5, color: Color(0xFF7E93AA)),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: MColors.blue500, width: 1.4)),
              ),
              onChanged: (v) {
                AppState.instance.touch('beam', keyName, double.tryParse(v.trim()));
                onChanged();
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.label, this.value, this.unit, this.cell);
  final String label, unit, cell;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final text = value == null
        ? (WorkbookService.source == null ? 'not read' : 'not stored')
        : (value! == value!.roundToDouble()
        ? value!.toStringAsFixed(0)
        : value!.toStringAsFixed(2));
    // Same row as every other sheet screen: name, then the value in tabular
    // figures, then a quieter unit, with the cell it came from under the name.
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 13),
        child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: MTypeSheet.item.copyWith(
                      fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
                      color: value == null ? const Color(0xFF7E93AA) : const Color(0xFFC7D4E4))),
              const SizedBox(height: 3),
              Text(cell, style: MTypeSheet.meta.copyWith(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], letterSpacing: 1.0)),
            ]),
          ),
          const SizedBox(width: 12),
          Text(text,
              style: MTypeSheet.value.copyWith(
                  fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
                  color: value == null ? const Color(0xFF7E93AA) : Colors.white)),
          SizedBox(
            width: 44,
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Text(unit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MTypeSheet.unit.copyWith(fontFamily: 'Manrope')),
            ),
          ),
        ]),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.text, required this.tone, required this.cell});
  final String text;
  final Color tone;
  final String cell;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: tone.withValues(alpha: 0.07),
        border: Border(left: BorderSide(color: tone, width: 2.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ..._sentenceClauses(text, tone),
        const SizedBox(height: 8),
        Text(cell,
            style: const TextStyle(
                fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 8.5, letterSpacing: 1.0, color: Color(0xFF5F7590))),
      ]),
    );
  }
}

/// The sheet's sentence, unchanged, with its FAIL clauses in the fail colour so
/// a fire requirement is not read past.
/// The sheet's sentence, unchanged and in order, one clause to a line so the
/// verdict it leads with and the FAIL it reports further down are both read.
/// Only the line breaks and the colours are ours; not a character of the
/// sentence is added, dropped or reordered.
List<Widget> _sentenceClauses(String text, Color tone) {
  final parts = text
      .split(RegExp(r'\s*\|\s*'))
      .where((p) => p.trim().isNotEmpty)
      .toList();
  final clauses = parts.isEmpty ? [text] : parts;
  return [
    for (var i = 0; i < clauses.length; i++)
      Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : 7),
        child: Text.rich(
          // The separators the sheet wrote are kept, dimmed, at the end of
          // every clause but the last: the sentence loses no character.
          TextSpan(children: [
            TextSpan(text: clauses[i]),
            if (i < clauses.length - 1)
              TextSpan(
                text: '  |',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.30)),
              ),
          ]),
          style: TextStyle(
            fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
            fontSize: clauses[i].contains('FAIL') ? 13.5 : 12.5,
            height: 1.45,
            fontWeight: clauses[i].contains('FAIL') ? FontWeight.w800 : FontWeight.w600,
            letterSpacing: clauses[i].contains('FAIL') ? 0.2 : 0,
            color: clauses[i].contains('FAIL') ? MColors.fail : tone,
          ),
        ),
      ),
  ];
}

class _Notice extends StatelessWidget {
  const _Notice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
      ),
      child: const Row(children: [
        Icon(Icons.info_outline, size: 15, color: Color(0xFFC77700)),
        SizedBox(width: 10),
        Expanded(
          child: Text('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN',
              style: TextStyle(
                  fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 10,
                  letterSpacing: 0.8,
                  height: 1.4,
                  color: Color(0xFFC7D4E4))),
        ),
      ]),
    );
  }
}

/// The file stores one sentence and the calculation of the same row produces
/// another. Both are shown, neither is called wrong: a stored value can be older
/// than the formula beside it, and that is for a person to see, not for the app
/// to decide.
class _ComputedNote extends StatelessWidget {
  const _ComputedNote({required this.computed});
  final String computed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('THE SAME CELL, CALCULATED',
            style: TextStyle(
                fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 9,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF8CA0B8))),
        const SizedBox(height: 6),
        Text(computed,
            style: const TextStyle(
                fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 12, height: 1.5, color: Colors.white)),
        const SizedBox(height: 6),
        const Text(
            'The file stores the sentence above; the calculation of the same row produces this one. The file\'s saved values may be older than its formulas.',
            style: TextStyle(fontFamily: 'Manrope', fontFamilyFallback: ['NotoSansArabic'], fontSize: 10, height: 1.45, color: Color(0xFF8CA0B8))),
      ]),
    );
  }
}
