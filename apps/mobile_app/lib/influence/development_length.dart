/// طول التماسك Ld، من الجدول المسجّل في شيت المستخدم.
///
/// المصدر المنقول: جدول ٤-٩ (ld_tens) في شيت المستخدم، ص ٤-٥٣ (PDF ١٣٣)،
/// والصف المنقول بالحرف: fcu = 30، fy = 400، φ16 ← Ld = 800 مم (50φ).
///
/// مفيش هنا رقم مخمّن: أي تركيبة غير الصف المنقول بترجع **سبب رفض** بنصه،
/// ومش بتخترع باقي الجدول. القطر بيمشي على نسبته (Ld ∝ φ) لأنه نفس الصف،
/// والافتراض مكتوب مع الناتج.
library;

/// الصف المنقول من الجدول، كمرجع واحد.
const ({double fcuMPa, double fyMPa, double barMm, double ldMm})
kLdTranscribedRow = (fcuMPa: 30, fyMPa: 400, barMm: 16, ldMm: 800);

/// نسبة Ld للقطر في الصف المنقول: 800/16 = 50φ.
double get kLdBarRatio => kLdTranscribedRow.ldMm / kLdTranscribedRow.barMm;

/// طول التماسك لمقاس سيخ، على الصف المنقول.
({double? ldMm, String? blocked, String basis}) developmentLengthMm({
  required double fcuMPa,
  required double fyMPa,
  required double barDiaMm,
}) {
  final row = kLdTranscribedRow;
  if ((fcuMPa - row.fcuMPa).abs() > 1e-6 || (fyMPa - row.fyMPa).abs() > 1e-6) {
    return (
      ldMm: null,
      blocked:
          'الجدول المنقول فيه صف واحد بس: fcu = ${row.fcuMPa.round()} و'
          'fy = ${row.fyMPa.round()}. طلب fcu = ${fcuMPa.round()} وfy = ${fyMPa.round()} '
          'مش في المنقول، وباقي جدول ٤-٩ مش منقول — مش هخمّنه.',
      basis: 'جدول ٤-٩ (ld_tens)، ص ٤-٥٣',
    );
  }
  return (
    ldMm: kLdBarRatio * barDiaMm,
    blocked: null,
    basis: 'الصف المنقول (50φ) على نفس fcu وfy؛ القطر بنسبته لأن Ld ∝ φ',
  );
}

/// هل السيخ يقدر يعدي محور العمود بطول تماسك كامل على استقامة؟
///
/// المسافة المتاحة على استقامة بعد المحور = نصف عمق العمود. لو Ld أكبر منها،
/// السيخ محتاج انحناء أو خطاف — وده **افتراض هندسي** مكتوب، مش بند كود.
({bool straightOk, String note}) continuityCheck({
  required double ldMm,
  required double columnDepthMm,
}) {
  final available = columnDepthMm / 2;
  if (ldMm <= available) {
    return (
      straightOk: true,
      note:
          'السيخ يعدي المحور \u2066${ldMm.round()}\u2069 مم على استقامة، '
          'والمتاح بعد المحور \u2066${available.round()}\u2069 مم (نصف عمق العمود)',
    );
  }
  return (
    straightOk: false,
    note:
        'طول التماسك \u2066${ldMm.round()}\u2069 مم أكبر من المتاح على استقامة '
        '\u2066${available.round()}\u2069 مم (نصف عمق العمود) — السيخ محتاج انحناء أو خطاف. '
        'ده افتراض هندسي من الرسمة، وتفصيل الانحناء منصوص في الكود ولم يُراجع بعد.',
  );
}
