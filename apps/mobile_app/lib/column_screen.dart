import 'package:material_ui/material_ui.dart';

import 'column_engine.dart';
import 'painters.dart';
import 'theme.dart';

// ---------------------------------------------------------------------------
// Columns. One row per active column and storey group, every number with the
// basis it was computed on, because the workbook itself says this module is
// not code-verified and a number without its basis would make the app look
// more certain than the file it came from.
// ---------------------------------------------------------------------------

class ColumnScreen extends StatefulWidget {
  const ColumnScreen({super.key});

  @override
  State<ColumnScreen> createState() => _ColumnScreenState();
}

class _ColumnScreenState extends State<ColumnScreen> {
  final ColumnsDesign design = workbookDesign();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cNav,
        title: const Text('الأعمدة | Columns',
            style: TextStyle(fontSize: 16, color: cGold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _banner(),
          const SizedBox(height: 12),
          if (!design.fireCoverPass) _fireStrip(),
          const SizedBox(height: 12),
          _summary(),
          const SizedBox(height: 14),
          _drawing(),
          const SizedBox(height: 14),
          _table(),
          const SizedBox(height: 16),
          _basisNote(),
        ],
      ),
    );
  }

  Widget _banner() {
    const reasons = [
      'التصميم بحمل محوري مكافئ (6e/b + 6e/h)، لا بإجراء الكود | sized on an equivalent axial load, not a code procedure',
      'الحديد عند الحد الأدنى في كل الصفوف النشطة (0.6 / 0.8%) | steel at the minimum on every active row',
      'فحص العزم ثنائي خطي بين نقطة الاتزان وحدود أخرى، لا منحنى تفاعل | bilinear moment check, not an interaction curve',
      'عزم الوصلة الداخلية غير محسوب من تحليل الكمرات | interior joint moment not computed from the beam analysis',
      'فرع النحافة من الرتبة الثانية لم يُشغَّل (λ ≤ 9.2 مقابل حد 10) | second-order branch never exercised',
      'لا بند تمت مراجعته على الكود المطبوع | no clause read against the printed code',
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1A00),
        border: Border.all(color: cReview),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN',
              style: TextStyle(
                  color: cReview, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          for (final r in reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text('• $r',
                  style: const TextStyle(
                      color: cReview, fontSize: 10.5, height: 1.45)),
            ),
        ],
      ),
    );
  }

  Widget _fireStrip() {
    final c = design.config;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF3A1414),
        border: Border.all(color: cFail),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'FAIL | مقاومة الحريق: الغطاء ${c.coverMm.round()} مم أقل من '
        '${c.fireCoverRequired.round()} مم المطلوبة لمقاومة حريق ${c.fireHours} ساعة '
        '(جدول 2-28، ص 2-41)\n'
        'fire cover ${c.coverMm.round()} mm against ${c.fireCoverRequired.round()} mm '
        'required for ${c.fireHours} h, on every row',
        style: const TextStyle(color: cFail, fontSize: 11, height: 1.5),
      ),
    );
  }

  Widget _summary() {
    final d = design;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cPanel,
        border: Border.all(color: const Color(0xFF25405A)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Wrap(
        spacing: 18,
        runSpacing: 6,
        children: [
          _kv('أعمدة نشطة | columns', '${d.activeColumns}'),
          _kv('صفوف | rows', '${d.groups.length}'),
          _kv('خرسانة | concrete', '${d.concreteM3.toStringAsFixed(2)} m³'),
          _kv('حديد | steel', '${d.steelT.toStringAsFixed(2)} t'),
          _kv('أكبر قطاع | max', '${d.maxDimMm.round()} mm'),
          _kv('أقل قطاع مستخدم | min used', '${d.minDimUsedMm.round()} mm'),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k,
              style: const TextStyle(color: Color(0xFF6E8399), fontSize: 9.5)),
          Text(v,
              style: const TextStyle(
                  color: cGold, fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      );

  Widget _drawing() {
    final g = design.groups.first;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cPanel,
        border: Border.all(color: const Color(0xFF25405A)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${g.code}   ${g.barCount}Φ${g.barDiaMm.round()}   '
              'Φ${g.stirrupDiaMm.round()}@${g.stirrupMidMm.round()}',
              style: const TextStyle(color: cGold, fontSize: 12)),
          const SizedBox(height: 6),
          SizedBox(
            height: 150,
            child: CustomPaint(
                painter: ColumnRebarPainter(g), size: Size.infinite),
          ),
          const SizedBox(height: 4),
          Text(
            '${g.barsPerFaceB} سيخ/وجه b + ${g.barsPerFaceH} سيخ/وجه h، '
            'غطاء ${design.config.coverMm.round()} مم',
            style: const TextStyle(color: Color(0xFF8FA3B6), fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _table() {
    final rows = design.groups;
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(2.0),
        1: FlexColumnWidth(2.4),
        2: FlexColumnWidth(2.4),
        3: FlexColumnWidth(1.6),
        4: FlexColumnWidth(1.5),
        5: FlexColumnWidth(1.5),
        6: FlexColumnWidth(1.5),
        7: FlexColumnWidth(1.2),
        8: FlexColumnWidth(1.3),
        9: FlexColumnWidth(2.2),
      },
      border: TableBorder.all(color: const Color(0xFF25405A), width: 0.6),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: const BoxDecoration(color: cNav),
          children: [
            _head('العمود', 'كود الشيت'),
            _head('القطاع / الأسياخ', 'من الحمل المكافئ'),
            _head('الكانات', 'min(15φ, 200, b)'),
            _head('Pu kN', 'رد فعل + أعلى + وزن ذاتي'),
            _head('محوري %', '0.35fcu·Ac + 0.67fy·As'),
            _head('انحناء %', 'ثنائي خطي + β'),
            _head('انفعالات %', 'من الشيت، غير محسوب هنا'),
            _head('الفرق %', 'انفعالات − ثنائي خطي'),
            _head('حديد kg', 'طول × وزن/م'),
            _head('الحالة', 'من الشيت'),
          ],
        ),
        for (var i = 0; i < rows.length; i++) _row(rows[i], i),
      ],
    );
  }

  TableRow _row(ColumnGroupResult g, int i) {
    final bg = i.isEven ? cPanel : const Color(0xFF0F2233);
    return TableRow(
      decoration: BoxDecoration(color: bg),
      children: [
        _cell(g.code, bold: true, color: cGold),
        _cell('${g.bMm.round()}×${g.hMm.round()}\n'
            '${g.barCount}Φ${g.barDiaMm.round()}'),
        _cell('Φ${g.stirrupDiaMm.round()}@${g.stirrupMidMm.round()}\n'
            '@${g.stirrupEndMm.round()}'),
        _cell(g.puKN.toStringAsFixed(0)),
        _cell(_pct(g.axialUtil), color: _utilColor(g.axialUtil)),
        _cell(_pct(g.bendingUtil), color: _utilColor(g.bendingUtil)),
        _cell(_pct(g.bendingUtil / (1 + g.scDeltaPct / 100)),
            color: const Color(0xFF8FA3B6)),
        _cell('${g.scDeltaPct.toStringAsFixed(0)}%',
            color: const Color(0xFF8FA3B6)),
        _cell(g.steelKg.toStringAsFixed(0)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('REVIEW',
                  style: TextStyle(color: cReview, fontSize: 9.5)),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(design.fireCoverPass ? 'PASS' : 'FIRE FAIL',
                  style: TextStyle(
                      color: design.fireCoverPass ? cPass : cFail,
                      fontSize: 9.5)),
            ),
          ],
        ),
      ],
    );
  }

  String _pct(double v) => '${(v * 100).toStringAsFixed(0)}%';

  Color _utilColor(double v) {
    if (v > 1.0) return cFail;
    if (v > 0.9) return cReview;
    return const Color(0xFFD7E2EC);
  }

  Widget _head(String label, String basis) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
        child: Column(
          children: [
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: cGold, fontSize: 10, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(basis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF6E8399), fontSize: 7.5, height: 1.25)),
          ],
        ),
      );

  Widget _cell(String text,
          {bool bold = false, Color color = const Color(0xFFD7E2EC)}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: color,
                fontSize: 10,
                height: 1.3,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
      );

  Widget _basisNote() => const Text(
        'كل رقم بجانبه أساسه. الاستغلال المحوري على معادلة الكود المسلطة على حمل مكافئ، '
        'والاستغلال في الانحناء على فحص ثنائي خطي بين نقطة الاتزان وحدود أخرى مع معامل β '
        'للانحناء ثنائي المحور. عمود الانفعالات من الشيت نفسه (تحقق مستقل)، ويظهر الفرق '
        'بينه وبين الفحص الثنائي الخطي في العمود المجاور.\n'
        'Pu مصعّد ويشمل وزن الأعمدة أعلى المجموعة. القطاع من MAX بين التكرار الثاني والثالث '
        'ثم لا يقل عن المجموعة أعلاه.',
        style: TextStyle(color: Color(0xFF6E8399), fontSize: 9.5, height: 1.55),
      );
}
