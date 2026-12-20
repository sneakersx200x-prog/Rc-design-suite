import 'package:material_ui/material_ui.dart';

import 'beam_engine.dart';
import 'painters.dart';
import 'app_state.dart';
import 'port_notice.dart';
import 'theme.dart';

// ---- beam screen ----------------------------------------------------------
class BeamScreen extends StatefulWidget {
  const BeamScreen({super.key});
  @override
  State<BeamScreen> createState() => _BeamScreenState();
}

class _BeamScreenState extends State<BeamScreen> {
  final _b = TextEditingController(text: AppState.instance.text('beam', 'b', 250));
  final _t = TextEditingController(text: AppState.instance.text('beam', 't', 500));
  final _mp = TextEditingController(text: AppState.instance.text('beam', 'mp', 67.29));
  final _mnl = TextEditingController(text: AppState.instance.text('beam', 'mnl', 62.51));
  final _mnr = TextEditingController(text: AppState.instance.text('beam', 'mnr', 84.18));
  final _q = TextEditingController(text: AppState.instance.text('beam', 'q', 95.61));
  final _ln = TextEditingController(text: AppState.instance.text('beam', 'ln', 5.0));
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
    final r = designBeam(
      width: _v(_b), depth: _v(_t), fcu: 30, fy: 400, cover: 25,
      bottomBar: 16, topBar: 16, stirrup: 8,
      muPos: _v(_mp), muNegLeft: _v(_mnl), muNegRight: _v(_mnr),
      qSupport: _v(_q), flangeWidth: 650, clearSpanM: _v(_ln),
    );
    return Scaffold(
      appBar: AppBar(backgroundColor: cNav,
        title: const Text('كمرة | Beam', style: TextStyle(fontSize: 16, color: cGold))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const PortNotice(),
        const SizedBox(height: 8),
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
        _row('d سفلي | d bottom', '${r.dBottom.toStringAsFixed(0)} mm', 'AN8 = t - cov - stirrup - db/2', cGold),
        _row('d علوي | d top', '${r.dTop.toStringAsFixed(1)} mm', 'AO8', cGold),
        _row('As,min', '${r.asMin.toStringAsFixed(1)} mm²', 'AS8 = MAX(k1√fcu/fy, k2/fy)·b·d', cGold),
        _row('As+', '${r.asPos.toStringAsFixed(0)} mm²', 'fcd·b·x/fyd ≥ As,min', cGold),
        _row('As- يسار', '${r.asNegLeft.toStringAsFixed(0)} mm²', 'BA8 flexure at d top', cGold),
        _row('As- يمين', '${r.asNegRight.toStringAsFixed(0)} mm²', 'BF8 flexure at d top', cGold),
        _row('Mu,lim علوي', '${r.muLimTop.toStringAsFixed(2)} kN·m', 'AZ8', cGold),
        _row('qu / q_cu', '${r.q.toStringAsFixed(3)} / ${r.qcu.toStringAsFixed(3)}', r.qBoundary,
            r.shearOk ? cPass : cFail),
        _row('الكانات: قطر وعدد الأرجل | stirrups', 'Ø8 · 2 legs',
            'Inputs!C43 = 8 mm, Inputs!C47 = 2 legs (the workbook stirrup library)',
            cGold),
        _row('Asv المطلوب / المتاح | Asv required / provided',
            '${r.asvReq.toStringAsFixed(1)} / ${r.asv.toStringAsFixed(1)} mm²',
            'required at the spacing shown vs provided by the chosen bar and legs',
            cGold),
        _row('عدد الكانات | stirrup count', r.count.toStringAsFixed(0),
            'BU8 = 2·ROUNDUP(BT/BP) + ROUNDUP((L-2BT)/BS) + 1', cGold),
        _row('طول الكانة والوزن | length and weight',
            '${r.devLen.toStringAsFixed(2)} m · ${r.stirrupKg.toStringAsFixed(2)} kg',
            'BV8 = (2((b-2c)+(t-2c)) + 2·MAX(10db,75))/1000; CF8 = n·L·db²/162.2',
            cGold),
        _row('التباعد | spacing', '${r.sSupport.toStringAsFixed(0)} mm',
            r.sCalc > r.sMax
                ? 'الحد الأقصى للكود يحكم: الحساب طلب ${r.sCalc.toStringAsFixed(0)} مم '
                    '| code maximum governs, calculation wanted ${r.sCalc.toStringAsFixed(0)} mm'
                : 'الحساب يحكم | the calculation governs',
            r.asBoundary.startsWith('REVIEW') ? cReview : cGold),
      ]),
    );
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