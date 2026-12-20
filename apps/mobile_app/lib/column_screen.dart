import 'package:material_ui/material_ui.dart';

import 'column_engine.dart';
import 'painters.dart';
import 'port_notice.dart';
import 'theme.dart';

// ---------------------------------------------------------------------------
// Columns. One row per active column and storey group. Every number has a
// basis, and the basis is written out under the table in the words an engineer
// uses, because the workbook says this module is not code-verified and a bare
// number would make the app look more certain than the file it came from.
// ---------------------------------------------------------------------------

class ColumnScreen extends StatefulWidget {
  const ColumnScreen({super.key});

  @override
  State<ColumnScreen> createState() => _ColumnScreenState();
}

class _ColumnScreenState extends State<ColumnScreen> {
  final ColumnsDesign design = workbookDesign();

  /// The row whose detail is shown. Starts on the governing row: the one with
  /// the highest utilisation of either kind, which is the column an engineer
  /// would look at first. Everything below is derived from this one result.
  late int _selected = _governingRow();

  int _governingRow() {
    var best = 0;
    var worst = -1.0;
    final groups = design.groups;
    for (var i = 0; i < groups.length; i++) {
      final u = groups[i].axialUtil > groups[i].bendingUtil
          ? groups[i].axialUtil
          : groups[i].bendingUtil;
      if (u > worst) {
        worst = u;
        best = i;
      }
    }
    return best;
  }

  ColumnGroupResult get _row => design.groups[_selected];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cNav,
        title: const Text('الأعمدة',
            style: TextStyle(fontSize: 16, color: cGold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const PortNotice(),
          const SizedBox(height: 8),
          _banner(),
          const SizedBox(height: 10),
          if (!design.fireCoverPass) _fireStrip(),
          const SizedBox(height: 10),
          _summary(),
          const SizedBox(height: 12),
          _drawing(),
          const SizedBox(height: 12),
          _table(),
          const SizedBox(height: 12),
          _basis(),
          const SizedBox(height: 12),
          _detail(),
        ],
      ),
    );
  }

  Widget _banner() {
    const reasons = [
      'القطاع محدد بحمل محوري مكافئ، وليس بإجراء تصميم من الكود.',
      'التسليح عند الحد الأدنى في كل الصفوف النشطة (من 0.6 إلى 0.8٪).',
      'فحص العزم ثنائي الخطي، وليس منحنى تفاعل.',
      'عزم وصلة العمود الداخلي غير محسوب من تحليل الكمرات.',
      'فرع النحافة من الرتبة الثانية لم يعمل في أي صف.',
      'لم تتم مراجعة أي بند على الكود المطبوع.',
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
          const Text('غير مُتحقَّق منه — لا يُستخدم لتصميم نهائي',
              style: TextStyle(
                  color: cReview, fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          const Text('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN',
              style: TextStyle(color: cReview, fontSize: 10)),
          const SizedBox(height: 8),
          for (final r in reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• $r',
                  style: const TextStyle(
                      color: cReview, fontSize: 12, height: 1.5)),
            ),
        ],
      ),
    );
  }

  Widget _fireStrip() {
    final c = design.config;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF3A1414),
        border: Border.all(color: cFail),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('فشل: مقاومة الحريق',
              style: TextStyle(
                  color: cFail, fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            'الغطاء الخرساني ${c.coverMm.round()} مم، والمطلوب '
            '${c.fireCoverRequired.round()} مم لمقاومة حريق ${c.fireHours} ساعة '
            '(جدول 2-28، صفحة 2-41). ينطبق على كل الأعمدة.',
            style: const TextStyle(color: cFail, fontSize: 12, height: 1.55),
          ),
        ],
      ),
    );
  }

  Widget _summary() {
    final d = design;
    final items = <(String, String)>[
      ('عدد الأعمدة', '${d.activeColumns}'),
      ('عدد الصفوف', '${d.groups.length}'),
      ('الخرسانة', '${d.concreteM3.toStringAsFixed(2)} م³'),
      ('الحديد', '${d.steelT.toStringAsFixed(2)} طن'),
      ('أكبر مقطع', '${d.maxDimMm.round()} مم'),
      ('أصغر مقطع منفذ', '${d.minDimUsedMm.round()} مم'),
    ];
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: cPanel,
        border: Border.all(color: const Color(0xFF25405A)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          for (final it in items)
            SizedBox(
              width: 98,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(it.$1,
                      style: const TextStyle(
                          color: Color(0xFF8FA3B6), fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(it.$2,
                      style: const TextStyle(
                          color: cGold,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _drawing() {
    final g = _row;
    return Container(
      padding: const EdgeInsets.all(11),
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
              style: const TextStyle(color: cGold, fontSize: 13)),
          const SizedBox(height: 4),
          SizedBox(
            height: 150,
            child:
                CustomPaint(painter: ColumnRebarPainter(g), size: Size.infinite),
          ),
          const SizedBox(height: 2),
          Text(
            'التوزيع: ${g.barsPerFaceB} أسياخ على كل وجه أفقي و'
            '${g.barsPerFaceH} أسياخ على كل وجه رأسي. الغطاء '
            '${design.config.coverMm.round()} مم.',
            style: const TextStyle(color: Color(0xFF8FA3B6), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _table() {
    final rows = design.groups;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: cNav,
          child: Row(
            children: const [
              Expanded(flex: 17, child: _Head('الحالة')),
              Expanded(flex: 16, child: _Head('استخدام الانحناء')),
              Expanded(flex: 16, child: _Head('الاستخدام المحوري')),
              Expanded(flex: 21, child: _Head('العمود / المقطع')),
            ],
          ),
        ),
        for (var i = 0; i < rows.length; i++) _tableRow(rows[i], i),
        const SizedBox(height: 6),
        const Text('اضغط على أي صف لعرض تفصيله وقطاعه.',
            style: TextStyle(color: Color(0xFF8FA3B6), fontSize: 11)),
      ],
    );
  }

  /// One row of the table. The whole row is the touch target, and tapping it
  /// selects the column: the drawing and the detail card both read the same
  /// result, so they cannot disagree with what the row shows.
  Widget _tableRow(ColumnGroupResult g, int i) {
    final selected = i == _selected;
    return InkWell(
      onTap: () => setState(() => _selected = i),
      child: Container(
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF1C3A52)
              : (i.isEven ? cPanel : const Color(0xFF0F2233)),
          border: Border(
            right: BorderSide(
                color: selected ? cGold : const Color(0xFF25405A),
                width: selected ? 3 : 0.6),
            bottom: const BorderSide(color: Color(0xFF25405A), width: 0.6),
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(flex: 17, child: _statusCell()),
            Expanded(
                flex: 16,
                child: _cell('${(g.bendingUtil * 100).toStringAsFixed(0)}٪',
                    color: _utilColor(g.bendingUtil))),
            Expanded(
                flex: 16,
                child: _cell('${(g.axialUtil * 100).toStringAsFixed(0)}٪',
                    color: _utilColor(g.axialUtil))),
            Expanded(
              flex: 21,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.code,
                        style: TextStyle(
                            color: selected ? cGold : cGold,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                    Text('${g.bMm.round()}×${g.hMm.round()}   '
                        '${g.barCount}Φ${g.barDiaMm.round()}',
                        style: const TextStyle(
                            color: Color(0xFFD7E2EC),
                            fontSize: 12,
                            height: 1.35)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCell() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('مراجعة',
                style: TextStyle(color: cReview, fontSize: 11.5)),
            Text(design.fireCoverPass ? 'حريق: سليم' : 'حريق: فشل',
                style: TextStyle(
                    color: design.fireCoverPass ? cPass : cFail,
                    fontSize: 11.5,
                    height: 1.35)),
          ],
        ),
      );

  Color _utilColor(double v) {
    if (v > 1.0) return cFail;
    if (v > 0.9) return cReview;
    return const Color(0xFFD7E2EC);
  }

  Widget _cell(String text, {Color color = const Color(0xFFD7E2EC)}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 3),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: color, fontSize: 12.5)),
      );

  Widget _basis() {
    const lines = <(String, String)>[
      ('العمود والمقطع',
          'كود الشيت: C1-G1 يعني العمود الأول والمجموعة الأولى. المقطع يحدده الحمل '
              'المحوري المكافئ: Pu مضروبًا في معامل العزم، مضافًا إليه لا مركزية العزوم '
              'ومقطع النحافة، ثم لا يقل المقطع عن المجموعة التي فوقه.'),
      ('محوري',
          'نسبة الحمل المحوري المكافئ إلى مقاومة القطاع بمعادلة الكود: '
              '0.35 fcu Ac + 0.67 fy As.'),
      ('الانحناء',
          'نسبة العزم المكافئ إلى مقاومة العزم من الفحص ثنائي الخطي، مع معامل β '
              'للانحناء ثنائي المحور (جدول 6-12-أ).'),
      ('الحالة',
          'مراجعة كما في الشيت. مقاومة الحريق فاشلة لأن الغطاء أقل من المطلوب.'),
    ];
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF0F2233),
        border: Border.all(color: const Color(0xFF25405A)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('أساس كل عمود في الجدول',
              style: TextStyle(color: cGold, fontSize: 12.5)),
          const SizedBox(height: 6),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.$1,
                      style: const TextStyle(
                          color: Color(0xFFD7E2EC),
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 1),
                  Text(l.$2,
                      style: const TextStyle(
                          color: Color(0xFF8FA3B6),
                          fontSize: 11.5,
                          height: 1.5)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _detail() {
    final g = _row;
    final rows = <(String, String, String)>[
      ('الحمل عند قاعدة المجموعة',
          '${g.puKN.toStringAsFixed(0)} kN',
          'رد فعل الدور، زائد وزن الأعمدة أعلاه، زائد وزن القطاع المنفذ'),
      ('التسليح المطلوب للحد الأدنى',
          '${g.asMinMm2.toStringAsFixed(0)} مم²',
          'الحد الأدنى الفعلي 0.6٪ من مقطع الخرسانة، أو 0.8٪ في حالة النحافة'),
      ('التسليح المستخدم',
          '${g.barCount}Φ${g.barDiaMm.round()} = ${g.asProvidedMm2.toStringAsFixed(0)} مم²',
          'الحد الأدنى هو الحاكم، ولا يوجد تسليح مطلوب من العزم'),
      ('مقاومة الحمل المحوري',
          '${g.pCapKN.toStringAsFixed(0)} kN',
          'بمعادلة الكود على المساحة المنفذة: 0.35 fcu Ac + 0.67 fy As'),
      ('مقاومة العزم ثنائي الخطي',
          '${g.mCapXKNm.toStringAsFixed(0)} kN·m',
          'نقطة الاتزان ثم خطوط مستقيمة، مع معامل β'),
      ('التحقق بالانفعالات',
          '${g.scCapXKNm.toStringAsFixed(0)} kN·m',
          'محسوب في الشيت ومقتبس هنا، وليس محسوبًا في التطبيق؛ '
              'الفرق ${g.scDeltaPct.toStringAsFixed(0)}٪'),
      ('الكانات',
          'Φ${g.stirrupDiaMm.round()}@${g.stirrupMidMm.round()} وسط، '
              '@${g.stirrupEndMm.round()} عند الأطراف',
          'الطول المكثف ${g.confineLengthMm.round()} مم، والعدد ${g.stirrupCount}'),
      ('الكميات',
          '${g.steelKg.toStringAsFixed(0)} كجم حديد، '
              '${g.concreteM3.toStringAsFixed(2)} م³ خرسانة',
          'طول السيخ مضروبًا في وزن المتر، وكانات بعددها وطولها'),
    ];
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: cPanel,
        border: Border.all(color: const Color(0xFF25405A)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('تفصيل ${g.code}',
              style: const TextStyle(color: cGold, fontSize: 13)),
          const SizedBox(height: 8),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(r.$1,
                            style: const TextStyle(
                                color: Color(0xFFD7E2EC), fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(r.$2,
                            textAlign: TextAlign.end,
                            softWrap: true,
                            style: const TextStyle(
                                color: cGold,
                                fontSize: 12.5,
                                height: 1.35,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(r.$3,
                      style: const TextStyle(
                          color: Color(0xFF8FA3B6),
                          fontSize: 10.5,
                          height: 1.4)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A table header cell: a whole phrase, allowed two lines, never clipped.
class _Head extends StatelessWidget {
  const _Head(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
      child: Text(label,
          textAlign: TextAlign.center,
          softWrap: true,
          maxLines: 2,
          style: const TextStyle(
              color: cGold,
              fontSize: 11.5,
              height: 1.35,
              fontWeight: FontWeight.bold)),
    );
  }
}
