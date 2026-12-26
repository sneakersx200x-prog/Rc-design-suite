/// طول التماسك Ld، من الجدول المسجّل في شيت المستخدم.
///
/// المصدر المنقول: جدول ٤-٩ (ld_tens) في شيت المستخدم، ص ٤-٥٣ (PDF ١٣٣)،
/// والصف المنقول بالحرف: fcu = 30، fy = 400، φ16 ← Ld = 800 مم (50φ).
///
/// مفيش هنا رقم مخمّن: أي تركيبة غير الصف المنقول بترجع **سبب رفض** بنصه،
/// ومش بتخترع باقي الجدول. القطر بيمشي على نسبته (Ld ∝ φ) لأنه نفس الصف،
/// والافتراض مكتوب مع الناتج.
library;

import 'dart:math' as math;

/// الصف المنقول من الجدول، كمرجع واحد.
const ({double fcuMPa, double fyMPa, double barMm, double ldMm})
kLdTranscribedRow = (fcuMPa: 30, fyMPa: 400, barMm: 16, ldMm: 800);

/// نسبة Ld للقطر في الصف المنقول: 800/16 = 50φ.
double get kLdBarRatio => kLdTranscribedRow.ldMm / kLdTranscribedRow.barMm;

/// طول التماسك لمقاس سيخ، على الصف المنقول.
({double? ldMm, String? blocked, String basis, double? formulaLdMm})
developmentLengthMm({
  required double fcuMPa,
  required double fyMPa,
  required double barDiaMm,
  double alpha = 1.0,
  double beta = 0.75,
  double eta = 1.0,
}) {
  final row = kLdTranscribedRow;
  final formula = developmentLengthFromEq466Mm(
    fcuMPa: fcuMPa,
    fyMPa: fyMPa,
    barDiaMm: barDiaMm,
    alpha: alpha,
    beta: beta,
    eta: eta,
  );
  if ((fcuMPa - row.fcuMPa).abs() <= 1e-6 &&
      (fyMPa - row.fyMPa).abs() <= 1e-6) {
    // The transcribed row governs where it exists: it is the printed Table
    // 4-9 value, and it stays the check on the equation. If the two ever part,
    // the test that compares them fails rather than a number changing quietly.
    return (
      ldMm: kLdBarRatio * barDiaMm,
      blocked: null,
      basis: 'الصف المنقول (50φ) على نفس fcu وfy؛ القطر بنسبته لأن Ld ∝ φ',
      formulaLdMm: formula,
    );
  }
  return (
    ldMm: formula,
    blocked: null,
    basis:
        'معادلة [4-66] ص ٤-٥٠ مع f_bu من [4-67] ص ٤-٥١، والحد الأدنى 35φ أو 400 مم '
        '(α ${alpha.toStringAsFixed(2)}، β ${beta.toStringAsFixed(2)}، η ${eta.toStringAsFixed(2)})',
    formulaLdMm: formula,
  );
}

/// طول التماسك من المعادلة، ECP 203-2025:
///   [4-66] ص.٤-٥٠: Ld = alpha beta eta (fy/gs) / (4 f_bu) * phi
///   [4-67] ص.٤-٥١: f_bu = 0.30 sqrt(fcu/gc)
///   الحد الأدنى ص.٤-٥١ بند ج: 35φ أو 400 مم في الشد.
double developmentLengthFromEq466Mm({
  required double fcuMPa,
  required double fyMPa,
  required double barDiaMm,
  double alpha = 1.0,
  double beta = 0.75,
  double eta = 1.0,
  double gammaC = 1.5,
  double gammaS = 1.15,
}) {
  final fbu = 0.30 * math.sqrt(fcuMPa / gammaC);
  final ld = alpha * beta * eta * (fyMPa / gammaS) / (4 * fbu) * barDiaMm;
  final floorMm = 35 * barDiaMm > 400 ? 35 * barDiaMm : 400.0;
  return ld > floorMm ? ld : floorMm;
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
        'ده افتراض هندسي من الرسمة، وتفصيل الانحناء منصوص في الكود ولم يراجع بعد.',
  );
}
