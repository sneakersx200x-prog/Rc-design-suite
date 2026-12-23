// Walls design engine — ECP 203/2025, the wall chapter (6-5) with the column
// clauses the wall chapter borrows from.
//
// Runs the 15 guide steps in code order and returns one value per step. A step
// that cannot be computed yet says so; it never returns a number it did not
// derive. `basis` says where the number came from:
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

/// How the wall is held horizontally: by more than one horizontal support
/// (eq 6-54, distance Lf2) or by a single support wall (eq 6-55, distance Lf1).
enum Support { multiple, single }

class WallInput {
  final double t; // thickness, mm
  final double hw; // clear height, mm
  final double lw; // wall length, mm
  final double lf; // clear distance between horizontal supports, mm
  final bool braced; // laterally braced at the sides
  final Support support;
  final double n; // axial, kN
  final double m; // moment, kN.m
  final double rho; // vertical steel ratio, %
  final double fcu; // N/mm2
  final double fy; // N/mm2
  const WallInput({
    required this.t,
    required this.hw,
    required this.lw,
    required this.lf,
    required this.braced,
    required this.support,
    required this.n,
    required this.m,
    required this.rho,
    required this.fcu,
    required this.fy,
  });
}

String ar(String s) =>
    s.replaceAllMapped(RegExp(r'[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

String fmt(double v, [int d = 1]) =>
    ar(v.toStringAsFixed(d)).replaceAll('.', '٫');

class WallsEngine {
  static const minThickness = 120.0; // 6-5-1-1, p.6-58
  static const shortBraced = 15.0; // Table 6-13-a, p.6-59
  static const shortUnbraced = 10.0; // Table 6-13-a, p.6-59
  static const slenderBracedLow = 40.0; // Table 6-13-b, p.6-59
  static const slenderBracedHigh = 45.0; // Table 6-13-b, p.6-59
  static const slenderUnbraced = 30.0; // Table 6-13-b, p.6-59

  /// k from eq 6-54-a/b/c (more than one horizontal support) or 6-55-a/b/c
  /// (a single support wall), pages 6-59 and 6-60.
  static double kFactor(WallInput i) {
    final r = i.hw / i.lf;
    if (i.support == Support.multiple) {
      if (r < 0.5) return 1.0;
      if (r <= 1.0) return 1.5 - r;
      return 1.0 / (1.0 + r * r);
    }
    if (r < 1.0) return 1.0;
    if (r <= 2.0) return 1.0 - 0.423 * (r - 1.0);
    return 1.0 / (1.0 + 0.5 * r * r);
  }

  static List<StepValue> run(WallInput i) {
    final out = <StepValue>[];
    final k = kFactor(i);
    final he = k * i.hw; // effective height
    final lambda = he / i.t; // slenderness on the effective height

    // ١ — thickness, 6-5-1-1 p.6-58
    out.add(
      StepValue.computed(
        't',
        't = ${fmt(i.t, 0)} مم — ${i.t >= minThickness ? "أكبر من أو يساوي" : "أقل من"} الحد الأدنى ${fmt(minThickness, 0)} مم',
        StepBasis.code,
      ),
    );

    // ٢ — seismic wall type: the classification rules in 6-8-1-1 need a
    // second reading at the numbers, so no number is produced.
    out.add(
      const StepValue.notComputed(
        'type',
        'تصنيف نوع الحائط الزلزالي (٦-٨-١-١ ص.٦-٧٨) محتاج قراءة تانية بقواعد بالأرقام',
      ),
    );

    // ٣ — slenderness on the effective height, Tables 6-13-a/b p.6-59
    final limitShort = i.braced ? shortBraced : shortUnbraced;
    final limitSlender = i.braced
        ? (i.rho >= 1.0 ? slenderBracedHigh : slenderBracedLow)
        : slenderUnbraced;
    final isShort = lambda <= limitShort;
    out.add(
      StepValue.computed(
        'slender',
        'λt = (k·H) / t = ${fmt(lambda)} — ${isShort ? "حائط قصير، الحد ${fmt(limitShort, 0)}" : "أطول من حد الحوائط القصيرة ${fmt(limitShort, 0)}، فبيتحاكم على حد الحوائط النحيفة ${fmt(limitSlender, 0)}"}',
        StepBasis.code,
      ),
    );

    // ٤ — k, eq 6-54 / 6-55, p.6-59 و6-60
    out.add(
      StepValue.computed(
        'k',
        'k = ${fmt(k, 2)} — من ${i.support == Support.multiple ? "٦-٥٤ (أكثر من دعامة)" : "٦-٥٥ (دعامة واحدة)"}، H / Lf = ${fmt(i.hw / i.lf, 2)}',
        StepBasis.code,
      ),
    );

    // ٥ — simplified method gate, 6-5-2-1-2 p.6-60
    final e = i.n > 0 ? i.m / i.n * 1000.0 : double.infinity; // mm
    final inCore = e <= i.t / 6.0;
    final tNeeded = 0.04 * math.min(he, i.lw);
    final thickOk = i.t >= math.max(minThickness, tNeeded);
    out.add(
      StepValue.computed(
        'method',
        'أ) المحصلة ${inCore ? "داخل" : "برّه"} قلب القطاع (e = ${fmt(e)} مم، قلب القطاع ${fmt(i.t / 6.0)} مم) · ج) t ${thickOk ? "مطابق" : "أقل من"} المطلوب ${fmt(math.max(minThickness, tNeeded), 0)} مم · ب) حد التسليح من ٦-٥-٢-٢ لسه مش محسوب',
        StepBasis.code,
      ),
    );

    // ٦ — minimum eccentricity, 6-4-3 p.6-42
    final emin = math.max(0.05 * i.t, 20.0);
    out.add(
      StepValue.computed(
        'emin',
        'e_min = ${fmt(emin)} مم — أكبر من ٥٪ × ${fmt(i.t, 0)} و٢٠ مم',
        StepBasis.code,
      ),
    );

    // ٨ values first: eq 6-37a p.6-46, written for columns; applying it to a
    // wall is the sheet's assumption.
    final delta = lambda * lambda * i.t / 2000.0;
    final madd = i.n * delta / 1000.0;

    // ٧ — design moment: eq 6-38 p.6-46 takes the greatest of four cases.
    // With one moment given, M1 = M2 = M.
    final m2 = i.m;
    final m1 = i.m;
    final md = [
      m2,
      m1 + madd,
      m2 + madd / 2,
      i.n * emin / 1000.0,
    ].reduce((a, b) => a > b ? a : b);
    out.add(
      StepValue.computed(
        'md',
        'عزم التصميم Md = ${fmt(md, 1)} ك.ن.م — أكبر الأربع حالات في ٦-٣٨ (M2، M1+Madd، M2+Madd/٢، N·e_min)',
        StepBasis.arithmetic,
      ),
    );

    // ٨ — second-order moment: the formula is the code's (eq 6-37a p.6-46)
    // but it is written for columns; applying it to a wall is the sheet's
    // assumption.
    out.add(
      StepValue.computed(
        'second_order',
        'δ = ${fmt(delta)} مم و Madd = ${fmt(madd, 1)} ك.ن.م — δ من معادلة ٦-٣٧-أ (مكتوبة للأعمدة)، وتطبيقها على الحائط افتراض الشيت',
        StepBasis.assumption,
      ),
    );

    // ٩ — vertical steel: needs the capacity step to size it.
    out.add(
      const StepValue.notComputed(
        'vertical_steel',
        'التسليح الرأسي محتاج خطوة السعة (١٠) الأول — مش محسوب',
      ),
    );

    // ١٠ — horizontal steel, 6-5-2-2-2 p.6-62, also sized off the capacity.
    out.add(
      const StepValue.notComputed(
        'horizontal_steel',
        'التسليح الأفقي (٠٫٣٠ / ٠٫٢٥٪ من المقطع، ٦-٥-٢-٢-٢ ص.٦-٦٢) محتاج خطوة السعة الأول — مش محسوب',
      ),
    );

    // ١١ — axial and moment capacity, ١٢ shear, ١٣ cover, ١٤ fire, ١٥ seismic.
    out.add(
      const StepValue.notComputed(
        'axial',
        'سعة الحمل المحوري وسعة العزم محتاجين حل المقطع بالإجهادات — المحرك لسه مش بيحسبهم',
      ),
    );
    out.add(
      const StepValue.notComputed(
        'shear',
        'القص (٢-٥-٢ ص.٢-٤٢) لسه مش في المحرك',
      ),
    );
    out.add(
      const StepValue.notComputed(
        'cover',
        'الغطاء: الشيت بياخد ٤١ مم ثابت لكل الحالات، والكود بيربطه بفئة التعرض (جدول ٤-١٣ ص.٤-٧٢) — مش محسوب هنا',
      ),
    );
    out.add(
      const StepValue.notComputed(
        'fire',
        'الغطاء للحريق (جدول ٢-٢٩ ص.٢-٤١) لسه مش في المحرك',
      ),
    );
    out.add(
      const StepValue.notComputed(
        'seismic',
        'المنطقة الحرجة والتسليح الزلزالي (٦-٨-١-٣-١ ص.٦-٨٠) لسه مش في المحرك',
      ),
    );

    return out;
  }
}
