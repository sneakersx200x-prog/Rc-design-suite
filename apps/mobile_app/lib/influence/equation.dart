/// معادلة أي رقم على الشاشة أو على الورقة.
///
/// الرقم لوحده ممنوع: كل رقم بيتطبع لازم يبقى معاه الرمز، المعادلة بالرموز،
/// التعويض بالأرقام، الناتج، الوحدة، والمصدر. ورقة فيها `10.00 @ 4.00 m` بس
/// بتتاخد على الثقة؛ ورقة فيها `P·(L−x)/L = 10.00×(8.00−4.00)/8.00 = 5.00 kN`
/// بتتاخد على التحقق.
library;

import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

/// هل السلسلة فيها أي حرف أو ترقيم عربي؟ (U+0600–U+06FF) + علامات الترقيم العربية.
///
/// سطر المعادلة لازم يبقى لاتيني بالكامل: رمز، أرقام، `+ − × ÷ = ( ) / . ,` ووحدات.
/// أي عربي جواه بيقلب ترتيب السطر (bidi)، ورقم مقلوب أسوأ من رقم غايب.
bool hasArabic(String s) {
  for (final r in s.runes) {
    if (r >= 0x0600 && r <= 0x06FF) return true;
    if (r == 0x060C || r == 0x061B) return true;
    if (r == 0x00AB || r == 0x00BB) return true;
    if (r >= 0xFB50 && r <= 0xFDFF) return true;
    if (r >= 0xFE70 && r <= 0xFEFF) return true;
  }
  return false;
}

/// نسخة const عشان تتنادى جوه assert الباني.
bool hasArabicConst(String s) => hasArabic(s);

/// بترمي لو السطر فيه عربي — التست بيستخدمها على كل سطر معادلة.
void assertLatinEquation(String line) {
  if (hasArabic(line)) {
    throw ArgumentError('سطر معادلة فيه حرف عربي وبيقلب ترتيبه: "$line"');
  }
}

/// رقم واحد مع طريقة حسابه كاملة.
class Eq {
  /// الرمز زي `Q_ujh` أو `N_M6` — لاتيني، وبيتحط أول السطر.
  final String symbol;

  /// المعادلة بالرموز زي `A_s·λ·f_y/γ_s − Q_uCol`.
  final String formula;

  /// نفس المعادلة بعد التعويض بالأرقام زي `3926.99×1.25×420/1.15 − 1544.96`.
  final String subst;

  /// الناتج بعد التقريب زي `1707.39`.
  final String result;

  /// الوحدة زي `kN` أو `mm²`، وفاضية لو الرقم بلا وحدة.
  final String unit;

  /// من فين الرقم: بند كود، صفحة PDF، أو طريقة تحقق زي `اتزان كل عقدة`.
  final String source;

  const Eq({
    required this.symbol,
    required this.formula,
    required this.subst,
    required this.result,
    this.unit = '',
    required this.source,
  });

  /// رقم من جدول مش من حساب: التعويض بيبقى شروط الجدول.
  factory Eq.lookup({
    required String symbol,
    required String table,
    required String conditions,
    required String result,
    String unit = '',
    required String source,
  }) => Eq(
    symbol: symbol,
    formula: table,
    subst: '',
    result: result,
    unit: unit,
    source: conditions.isEmpty ? source : '$conditions — $source',
  );

  /// `P·η(x*) = 10.00×1.0000 = 10.00 kN`
  String get working {
    final mid = subst.isEmpty ? '' : ' = $subst';
    final tail = unit.isEmpty ? result : '$result $unit';
    return '$formula$mid = $tail';
  }

  /// `N_M6: P·η(x*) = 10.00×1.0000 = 10.00 kN`
  String get full => '$symbol: $working';

  @override
  String toString() => full;
}

/// مقاييس الورقة القياسية (١ : n).
const List<int> standardScaleDenominators = [
  10,
  20,
  25,
  50,
  100,
  200,
  250,
  500,
  1000,
  2000,
];

/// مقياس الرسم على ورق A4: نسبة مطبوعة قياسية + شريط بالأمتار.
///
/// الشاشة بتشتغل بالبكسل، والورقة بتشتغل بالمليمتر — فالبكسل مبيتنقلش على ورق.
/// الدالة بترجع أقرب نسبة قياسية أكبر من أو تساوي المطلوب، و[exact] بيقول
/// إذا النسبة دي مطابقة للمقاس الحقيقي في حدود ٢٪ (ساعتها الشكل «بالمقياس»)،
/// وإلا الشكل «not to scale» والشريط هو المرجع.
({String label, double mmPerM, bool exact, int denominator}) sheetScale({
  required double realWidthM,
  required double paperWidthMm,
}) {
  if (realWidthM <= 0 || paperWidthMm <= 0) {
    return (label: 'not to scale', mmPerM: 0, exact: false, denominator: 0);
  }
  final needed = realWidthM * 1000 / paperWidthMm;
  final den = standardScaleDenominators.firstWhere(
    (d) => d >= needed,
    orElse: () => standardScaleDenominators.last,
  );
  final mmPerM = 1000 / den;
  final exact = (den - needed).abs() / needed <= 0.02;
  return (
    label: exact ? '1:$den' : 'not to scale',
    mmPerM: mmPerM,
    exact: exact,
    denominator: den,
  );
}

/// سطر معادلة على الشاشة: الرياضيات لاتينية من الشمال لليمين، والمصدر عربي
/// من اليمين للشمال تحتها.
class EqText extends StatelessWidget {
  const EqText(
    this.eq, {
    super.key,
    required this.textColor,
    required this.subtleColor,
    this.fontSize = 10,
    this.showSource = true,
  });

  final Eq eq;
  final Color textColor;
  final Color subtleColor;
  final double fontSize;
  final bool showSource;

  @override
  Widget build(BuildContext context) {
    // أي عربي في سطر المعادلة بيقلب ترتيبه — بيمسك في وضع التطوير والاختبارات
    assert(!hasArabic(eq.working), 'سطر معادلة فيه عربي: ${eq.working}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eq.working,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: textColor,
            fontSize: fontSize,
            height: lineHeight(1.45),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (showSource)
          Text(
            '${eq.symbol} · ${eq.source}',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: subtleColor,
              fontSize: fontSize - 0.5,
              height: lineHeight(1.35),
            ),
          ),
      ],
    );
  }
}
