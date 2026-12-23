// Walls design engine — ECP 203/2025, the wall chapter (6-5) with the column
// clauses the wall chapter borrows from.
//
// The engine runs the 15 guide steps in code order and returns one value per
// step. A step that cannot be computed yet says so; it never returns a number
// it did not derive. `basis` says where the number came from:
//   code        - the clause itself, cited with its page
//   assumption  - the sheet's choice, which the code does not state
//   arithmetic  - a combination of code values (no separate clause)
//
// Pure Dart: no Flutter import, so it runs and is tested on its own.
import 'dart:math' as math;

enum StepBasis { code, assumption, arithmetic }

class StepValue {
  final String key;
  final bool computed;
  final String? value;
  final StepBasis? basis;
  final String? reason;
  const StepValue.computed(this.key, this.value, this.basis)
      : computed = true,
        reason = null;
  const StepValue.notComputed(this.key, this.reason)
      : computed = false,
        value = null,
        basis = null;
}

class WallInput {
  final double t; // thickness, mm
  final double hw; // clear height, mm
  final double lw; // wall length, mm
  final bool braced; // laterally braced at the top
  final Support support;
  final double n; // axial, kN
  final double m; // moment, kN.m
  final double fcu; // N/mm2
  final double fy; // N/mm2
  const WallInput({
    required this.t,
    required this.hw,
    required this.lw,
    required this.braced,
    required this.support,
    required this.n,
    required this.m,
    required this.fcu,
    required this.fy,
  });
}

enum Support { bothEnds, topOnly, cantilever }

String ar(String s) => s.replaceAllMapped(
    RegExp(r'[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

String fmt(double v, [int d = 1]) =>
    ar(v.toStringAsFixed(d)).replaceAll('.', '٫');

class WallsEngine {
  static const minThickness = 120.0; // 6-5-1-1, p.6-58
  static const shortBraced = 15.0; // Table 6-13-a, p.6-59
  static const shortUnbraced = 10.0; // Table 6-13-a, p.6-59

  static List<StepValue> run(WallInput i) {
    final out = <StepValue>[];
    final lambda = i.hw / i.t;

    // ١ — thickness, 6-5-1-1 p.6-58
    out.add(StepValue.computed(
        't',
        't = ${fmt(i.t, 0)} مم — ${i.t >= minThickness ? "أكبر من أو يساوي" : "أقل من"} الحد الأدنى ${fmt(minThickness, 0)} مم',
        StepBasis.code));

    // ٢ — seismic wall type: the classification rules in 6-8-1-1 need a
    // second reading at the numbers, so no number is produced.
    out.add(const StepValue.notComputed(
        'type', 'تصنيف نوع الحائط الزلزالي (٦-٨-١-١ ص.٦-٧٨) محتاج قراءة تانية بقواعد بالأرقام'));

    // ٣ — slenderness, Tables 6-13-a/b p.6-59
    final limit = i.braced ? shortBraced : shortUnbraced;
    out.add(StepValue.computed(
        'slender',
        'λ = H / t = ${fmt(lambda)} — الحد للحوائط القصيرة ${fmt(limit, 0)} (${i.braced ? "مستند" : "غير مستند"}) ${lambda <= limit ? "← قصير" : "← أطول من الحد، يروح للجدول ٦-١٣-ب"}',
        StepBasis.code));

    // ٤ — k, eq 6-54 p.6-59 / شكل ٦-٢٧
    final k = switch (i.support) {
      Support.bothEnds => 0.8,
      Support.topOnly => 1.0,
      Support.cantilever => 2.0,
    };
    out.add(StepValue.computed(
        'k',
        'k = ${fmt(k)} — ${switch (i.support) {
          Support.bothEnds => "مستند من الطرفين",
          Support.topOnly => "مستند من طرف واحد",
          Support.cantilever => "كابولي",
        }}',
        StepBasis.code));

    // ٥ — simplified method gate, 6-5-1-2 p.6-58
    final gateLambda = lambda <= limit;
    final gateT = i.t >= minThickness;
    out.add(StepValue.computed(
        'method',
        'λ ${gateLambda ? "داخل" : "برّه"} الحد و t ${gateT ? "مطابق" : "أقل من"} ١٢٠ مم — الشرط الثالث (تسليح ≥ ٠٫٤٪) لسه مش محسوب، فالطريقة المبسطة ${gateLambda && gateT ? "مفتوحة لحد التسليح" : "مرفوضة"}',
        StepBasis.code));

    // ٦ — minimum eccentricity, 6-4-3 p.6-42
    final emin = math.max(0.05 * i.t, 20.0);
    out.add(StepValue.computed(
        'emin',
        'e_min = ${fmt(emin)} مم — أكبر من ٥٪ × ${fmt(i.t, 0)} و٢٠ مم',
        StepBasis.code));

    // ٧ — design moment, eq 6-38 p.6-46
    final md = i.m + i.n * emin / 1000.0;
    out.add(StepValue.computed(
        'md',
        'عزم التصميم Md = ${fmt(md, 1)} ك.ن.م — من عزم ${fmt(i.m, 1)} + N·e_min ${fmt(i.n * emin / 1000.0, 1)} ك.ن.م',
        StepBasis.arithmetic));

    // ٨ — second-order moment: the formula is the code's (eq 6-37a p.6-46)
    // but it is written for columns; applying it to a wall is the sheet's
    // assumption.
    final delta = lambda * lambda * i.t / 2000.0;
    final madd = i.n * delta / 1000.0;
    out.add(StepValue.computed(
        'second_order',
        'δ = ${fmt(delta)} مم و Madd = ${fmt(madd, 1)} ك.ن.م — δ من معادلة ٦-٣٧-أ (مكتوبة للأعمدة)، وتطبيقها على الحائط افتراض الشيت',
        StepBasis.assumption));

    // ٩ — vertical steel: needs the capacity step to size it, so it stays open.
    out.add(const StepValue.notComputed(
        'vertical_steel', 'التسليح الرأسي محتاج خطوة السعة (١٠) الأول — مش محسوب'));

    // ١٠ — horizontal steel, 6-5-2-2-2 p.6-62: 0.30 / 0.25 % of the section,
    // and the section it applies to comes from the capacity step, which is not
    // written yet.
    out.add(const StepValue.notComputed(
        'horizontal_steel', 'التسليح الأفقي (٠٫٣٠ / ٠٫٢٥٪ من المقطع، ٦-٥-٢-٢-٢ ص.٦-٦٢) محتاج خطوة السعة الأول — مش محسوب'));

    // ١١ — axial capacity, ١٢ — shear, ١٣ — cover, ١٤ — fire, ١٥ — seismic.
    out.add(const StepValue.notComputed(
        'axial', 'سعة الحمل المحوري وسعة العزم محتاجين حل المقطع بالإجهادات — المحرك لسه مش بيحسبهم'));
    out.add(const StepValue.notComputed(
        'shear', 'القص (٢-٥-٢ ص.٢-٤٢) لسه مش في المحرك'));
    out.add(const StepValue.notComputed(
        'cover', 'الغطاء: الشيت بياخد ٤١ مم ثابت لكل الحالات، والكود بيربطه بفئة التعرض (جدول ٤-١٣ ص.٤-٧٢) — مش محسوب هنا'));
    out.add(const StepValue.notComputed(
        'fire', 'الغطاء للحريق (جدول ٢-٢٩ ص.٢-٤١) لسه مش في المحرك'));
    out.add(const StepValue.notComputed(
        'seismic', 'المنطقة الحرجة والتسليح الزلزالي (٦-٨-١-٣-١ ص.٦-٨٠) لسه مش في المحرك'));

    return out;
  }
}
