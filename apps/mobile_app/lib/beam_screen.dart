import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'eval/beam_sheet.dart';
import 'eval/evaluator.dart';
import 'eval/value.dart';
import 'eval/workbook_service.dart';
import 'painters.dart';
import 'theme.dart';

// ---- beam screen ----------------------------------------------------------
// Every number on this screen comes from the workbook's own Beams row: the
// inputs are written into the row's input cells and the outputs are read from
// the cells the row's formulas produce. The status sentence is the sheet's own.
class BeamScreen extends StatefulWidget {
  const BeamScreen({super.key});
  @override
  State<BeamScreen> createState() => _BeamScreenState();
}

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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final wb = await WorkbookService.load();
      if (!mounted) return;
      setState(() => _sheet = BeamSheet(Evaluator(wb, beamSheetName)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadError = '$e');
    }
  }

  @override
  void dispose() {
    for (final c in [_b, _t, _mp, _mnl, _mnr, _q, _ln]) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: cNav,
        title: const Text('كمرة | Beam', style: TextStyle(fontSize: 16, color: cGold))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFF2A1A00),
            border: Border.all(color: cReview), borderRadius: BorderRadius.circular(6)),
          child: const Text('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN',
            style: TextStyle(color: cReview, fontSize: 12))),
        const SizedBox(height: 12),
        Container(height: 130, padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: cPanel, borderRadius: BorderRadius.circular(6)),
          child: CustomPaint(painter: const BeamSectionPainter(), child: const SizedBox.expand())),
        const SizedBox(height: 12),
        _f('عرض الكمرة b [mm]', _b, 'b'), _f('عمق الكمرة t [mm]', _t, 't'),
        _f('M+ [kN·m]', _mp, 'mp'), _f('M- يسار [kN·m]', _mnl, 'mnl'), _f('M- يمين [kN·m]', _mnr, 'mnr'),
        _f('Q عند الركيزة [kN]', _q, 'q'),
        _f('البحر الصافي L [m]', _ln, 'ln'),
        const SizedBox(height: 8),
        ..._results(),
      ]),
    );
  }

  List<Widget> _results() {
    final sheet = _sheet;
    if (_loadError != null) {
      return [_row('حالة الملف | workbook', 'REVIEW: الشيت غير محمّل',
          _loadError!, cReview)];
    }
    if (sheet == null) {
      return [const Padding(padding: EdgeInsets.all(12),
        child: Text('جارٍ تحميل الشيت | loading the workbook',
          style: TextStyle(color: Color(0xFF9FB3C8), fontSize: 12)))];
    }
    BeamSheetResult r;
    try {
      r = sheet.design(BeamRow(
        row: 10,
        width: _v(_b), depth: _v(_t), spanM: _v(_ln),
        muPos: _v(_mp), muNegLeft: _v(_mnl), muNegRight: _v(_mnr),
        quLeft: _v(_q), quRight: _v(_q),
      ));
    } on EvalErr catch (err) {
      return [_row('حالة الحساب | calculation', 'REVIEW', err.message, cReview)];
    }
    String n(String col, int d) {
      final v = r.number(col);
      return v == null ? '—' : v.toStringAsFixed(d);
    }

    final q = r.number('BM');
    final qMax = r.number('BL');
    return [
      _row('d سفلي | d bottom', '${n('AN', 0)} mm', 'AN8 = t - cov - stirrup - db/2', cGold),
      _row('d علوي | d top', '${n('AO', 1)} mm', 'AO8', cGold),
      _row('As,min', '${n('AS', 1)} mm²', 'AS8 = MAX(k1√fcu/fy, k2/fy)·b·d', cGold),
      _row('As+', '${n('AT', 0)} mm²', 'AT8 flexure in the span', cGold),
      _row('As- يسار', '${n('BA', 0)} mm²', 'BA8 flexure at d top', cGold),
      _row('As- يمين', '${n('BF', 0)} mm²', 'BF8 flexure at d top', cGold),
      _row('Mu,lim علوي', '${n('AZ', 2)} kN·m', 'AZ8', cGold),
      _row('Q / qu', '${qMax == null ? '—' : qMax.toStringAsFixed(1)} kN · '
          '${q == null ? '—' : q.toStringAsFixed(3)} N/mm²', 'BL8 / BM8', cGold),
      _row('التباعد عند الركيزة | spacing', '${n('BP', 0)} mm', 'BP8', cGold),
      _row('عدد الكانات | stirrup count', n('BU', 0), 'BU8', cGold),
      _row('طول الكانة والوزن | length and weight',
          '${n('BV', 2)} m · ${n('CF', 2)} kg', 'BV8 / CF8', cGold),
      if (r.status != null && r.status!.trim().isNotEmpty)
        _row('الحالة + اللي | full status', r.status!, 'EG10, the sheet\'s own sentence',
            r.status!.contains('FAIL') ? cFail : (r.status!.contains('REVIEW') ? cReview : cPass)),
    ];
  }

  Widget _f(String label, TextEditingController c, String key) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(labelText: label, isDense: true,
        labelStyle: const TextStyle(color: Color(0xFF9FB3C8), fontSize: 12),
        filled: true, fillColor: cPanel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4))),
      onChanged: (v) {
        AppState.instance.touch('beam', key, double.tryParse(v.trim()));
        setState(() {});
      }),
  );

  Widget _row(String k, String v, String note, Color c) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: cPanel, borderRadius: BorderRadius.circular(6),
      border: Border(left: BorderSide(color: c, width: 3))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(k, style: const TextStyle(color: Colors.white, fontSize: 12)),
      Text(v, style: TextStyle(color: c, fontSize: 16, fontWeight: FontWeight.bold)),
      Text(note, textDirection: TextDirection.ltr,
        style: const TextStyle(color: Color(0xFF6E8399), fontSize: 10)),
    ]),
  );
}
