import 'package:material_ui/material_ui.dart';

import 'footing_engine.dart';
import 'painters.dart';
import 'port_notice.dart';
import 'theme.dart';

// ---------------------------------------------------------------------------
// Isolated footings. One row per footing, tap to select, the plan and the
// detail card both read the selected footing's own result. On this model the
// thickness is set by column-bar anchorage and the steel is the minimum on most
// footings; both are stated on the screen rather than left to be discovered.
// ---------------------------------------------------------------------------

class FootingScreen extends StatefulWidget {
  const FootingScreen({super.key});

  @override
  State<FootingScreen> createState() => _FootingScreenState();
}

class _FootingScreenState extends State<FootingScreen> {
  final FootingsDesign design = workbookFootings();

  /// Opens on the footing that uses the most of the allowable soil pressure,
  /// which is the one an engineer would look at first.
  late int _selected = _governing();

  int _governing() {
    var best = 0;
    var worst = -1.0;
    for (var i = 0; i < design.results.length; i++) {
      if (design.results[i].utilisation > worst) {
        worst = design.results[i].utilisation;
        best = i;
      }
    }
    return best;
  }

  FootingResult get _footing => design.results[_selected];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cNav,
        title: const Text('القواعد المنفصلة',
            style: TextStyle(fontSize: 16, color: cGold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const PortNotice(),
          const SizedBox(height: 8),
          _banner(),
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
      'سمك القاعدة يحدده طول تماسك أسياخ العمود في كل القواعد، وليس الاختراق ولا القص ولا الانحناء.',
      'التسليح عند الحد الأدنى في عشر من اثنتي عشرة قاعدة، والاثنتان الأخريان أعلى منه بقليل.',
      'حمل الخدمة مقسوم على نسبة واحدة (1.445)، وليس مجموع أحمال خدمة.',
      'اللامركزية مأخوذة من قيم مصعّدة ومطبقة على إجهاد خدمة.',
      'أعمدة الداخل تصل بعزم صفر، لأن شاشة الأعمدة لا تعطيها عزماً.',
      'لا يوجد وجه شد في أي قاعدة: أكبر عزم عند القاعدة أقل من عزم فك الضغط. '
          'المطلوب تماسك الضغط أربعون ضعف القطر، أي 640 مم، والمتاح 750 مم في أصغر القواعد.',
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

  Widget _summary() {
    final d = design;
    final items = <(String, String)>[
      ('عدد القواعد', '${d.results.length}'),
      ('الخرسانة', '${d.totalConcreteM3.toStringAsFixed(2)} م³'),
      ('الحديد', '${(d.totalSteelKg / 1000).toStringAsFixed(2)} طن'),
      ('الحفر', '${d.totalExcavationM3.toStringAsFixed(1)} م³'),
      ('أقصى إجهاد', '${(d.worstUtilisation * 100).toStringAsFixed(0)}٪ من المسموح'),
      ('السمك', '${d.maxThicknessMm.round()} مم للجميع'),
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
                          fontSize: 13,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _drawing() {
    final f = _footing;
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
          Text('${f.code}   ${f.sizeText} م   '
              'Φ16@${f.spacingB.round()}/${f.spacingL.round()}',
              style: const TextStyle(color: cGold, fontSize: 13)),
          const SizedBox(height: 4),
          SizedBox(
            height: 170,
            child:
                CustomPaint(painter: FootingResultPainter(f), size: Size.infinite),
          ),
          const SizedBox(height: 2),
          Text(
            'المسافة من وجه العمود إلى حرف القاعدة '
            '${(f.cantileverBM * 1000).round()} مم، والغطاء 50 مم.',
            style: const TextStyle(color: Color(0xFF8FA3B6), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _table() {
    final rows = design.results;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: cNav,
          child: Row(
            children: const [
              Expanded(flex: 20, child: _Head('الحالة')),
              Expanded(flex: 16, child: _Head('الإجهاد')),
              Expanded(flex: 24, child: _Head('التسليح')),
              Expanded(flex: 24, child: _Head('المقاس')),
            ],
          ),
        ),
        for (var i = 0; i < rows.length; i++) _tableRow(rows[i], i),
        const SizedBox(height: 6),
        const Text('اضغط على أي قاعدة لعرض تفصيلها ومسقطها.',
            style: TextStyle(color: Color(0xFF8FA3B6), fontSize: 11)),
      ],
    );
  }

  Widget _tableRow(FootingResult f, int i) {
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
            Expanded(flex: 20, child: _statusCell(f)),
            Expanded(
                flex: 16,
                child: _cell('${(f.utilisation * 100).toStringAsFixed(0)}٪',
                    color: f.pressureWithinAllowable
                        ? (f.utilisation > 0.95 ? cReview : const Color(0xFFD7E2EC))
                        : cFail)),
            Expanded(
                flex: 24,
                child: _cell('Φ16@${f.spacingB.round()}\n'
                    '${f.barsB}×${f.barsL} سيخ')),
            Expanded(
              flex: 24,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.code,
                        style: const TextStyle(
                            color: cGold,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                    Text('${f.sizeBM.toStringAsFixed(2)}×'
                        '${f.sizeLM.toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Color(0xFFD7E2EC),
                            fontSize: 12,
                            height: 1.35)),
                    Text('سماكة ${(f.thicknessMm / 1000).toStringAsFixed(2)} م',
                        style: const TextStyle(
                            color: Color(0xFF8FA3B6),
                            fontSize: 10.5,
                            height: 1.3)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCell(FootingResult f) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.fullContact ? 'تماس كامل' : 'فقدان تماس',
                style: TextStyle(
                    color: f.fullContact ? cPass : cFail,
                    fontSize: 11.5)),
            Text(f.anchorageSatisfied ? 'التماسك: مقبول' : 'التماسك: مراجعة',
                style: TextStyle(
                    color: f.anchorageSatisfied ? cPass : cFail,
                    fontSize: 11.5,
                    height: 1.35)),
          ],
        ),
      );

  Widget _cell(String text, {Color color = const Color(0xFFD7E2EC)}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 3),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: color, fontSize: 12.5, height: 1.3)),
      );

  Widget _basis() {
    const lines = <(String, String)>[
      ('المقاس',
          'من قدرة تحمل التربة المسموحة بعد خصم وزن التربة ووزن القاعدة، '
              'ثم مضروبة في معامل لا مركزية، ومقرّبة لأعلى كل 50 مم.'),
      ('الإجهاد',
          'أقصى إجهاد تربة إجمالي على أساس خدمة، مقسوماً على المسموح 250.'),
      ('التسليح',
          'الأكبر بين تسليح الانحناء وحد التسليح الأدنى 0.15٪ من مسطح القطاع، '
              'بتباعد لا يزيد على 200 مم.'),
      ('الحالة',
          'تماس كامل عندما يكون أدنى إجهاد موجباً. التماسك: المتاح هو الكابولي '
              'ناقص الغطاء، ويقارن بوجه الشد وبوجه الضغط، بند 4-2-5-1.'),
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
          const SizedBox(height: 4),
          const Text(
              'لو زاد عزم القاعدة على عزم فك الضغط في مشروع آخر، يصبح للوجه وجه شد، '
              'ويحتاج ذلك الوجه خمسين ضعف القطر، أي 800 مم عند سيخ 16. لم يحدث ذلك هنا.',
              style: TextStyle(color: Color(0xFF8FA3B6), fontSize: 11, height: 1.5)),
          const SizedBox(height: 8),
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
    final f = _footing;
    final rows = <(String, String, String)>[
      ('الحمل المصعّد / حمل الخدمة',
          '${f.puKN.toStringAsFixed(0)} / ${f.serviceKN.toStringAsFixed(0)} kN',
          'حمل الخدمة = المصعّد مقسوماً على 1.445، وهي نسبة واحدة لكل القواعد'),
      ('المقاس',
          '${f.sizeBM.toStringAsFixed(2)}×${f.sizeLM.toStringAsFixed(2)} م',
          'صافي مسموح بعد خصم وزن التربة ووزن القاعدة، وقدره '
              '${f.netAllowable.toStringAsFixed(1)} كيلو نيوتن لكل متر مربع'),
      ('أقصى إجهاد صافٍ مصعّد',
          '${f.maxPressure.toStringAsFixed(0)} kN/m²',
          'الحمل المصعّد على المساحة، مع معامل لا مركزية للعزمين'),
      ('عزم الكابولي',
          '${f.momentB.toStringAsFixed(0)} kN·m/m',
          'الإجهاد الأقصى مضروباً في مربع الكابولي على 2، لكل متر عرض'),
      ('العمق المطلوب',
          'اختراق ${f.dPunching.round()} مم\n'
              'قص ${f.dShear.round()} مم\n'
              'انحناء ${f.dFlexure.round()} مم',
          'الاختراق من معادلة الاتزان الثلاثية التكرار، والقص من الإجهاد '
              'على الكابولي، والانحناء من حد المرونة'),
      ('السمك',
          '${f.thicknessMm.round()} مم',
          'يحكمه ${_governsAr(f.thicknessGoverns)}: طول تماسك سيخ العمود '
              'أربعون ضعف قطره، زائد الغطاء، وزائد واحد ونصف ضعف قطر سيخ القاعدة'),
      ('التسليح',
          'Φ16@${f.spacingB.round()} (${f.barsB} سيخ) × '
              'Φ16@${f.spacingL.round()} (${f.barsL} سيخ)',
          f.steelGovernsB || f.steelGovernsL
              ? 'الانحناء أعلى من الحد الأدنى في اتجاه واحد على الأقل'
              : 'الحد الأدنى هو الحاكم في الاتجاهين، وقدره '
                  '${f.asMin.toStringAsFixed(0)} ملليمتر مربع لكل متر'),
      ('التماسك',
          'المتاح ${f.availableEmbedmentMm.round()} مم\n'
              'المطلوب ${f.requiredEmbedmentMm.round()} مم\n'
              'الفارق ${(f.availableEmbedmentMm - f.requiredEmbedmentMm).round()} مم',
          'التماسك يُحسب لكل وجه عند قوة السيخ في المقطع، بند 4-2-5-1 أ صفحة 4-50. '
              'لا وجه شد هنا: أكبر لامركزية ${(f.eccentricityRatio * 100).toStringAsFixed(0)}٪ '
              'من نصف عرض القاعدة، فالمسار هو الضغط، أربعون ضعف القطر في جدول 4-9 '
              'صفحة 4-53، والحد الأدنى أربعون ضعف القطر أو ثلاثمائة ملليمتر.'),
      ('الكميات',
          '${f.kgTotal.toStringAsFixed(0)} كجم حديد · '
              '${f.concreteM3.toStringAsFixed(2)} م³ خرسانة · '
              '${f.leanM3.toStringAsFixed(2)} م³ عادية',
          'الحفر ${f.excavationM3.toStringAsFixed(1)} م³ والردم '
              '${f.backfillM3.toStringAsFixed(1)} م³ والشدة '
              '${f.formworkM2.toStringAsFixed(1)} م²'),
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
          Text('تفصيل ${f.code}',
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

  String _governsAr(String key) => switch (key) {
        'anchorage' => 'طول التماسك',
        'punching' => 'الاختراق',
        'shear' => 'القص',
        'flexure' => 'الانحناء',
        _ => 'أقل سمك',
      };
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
