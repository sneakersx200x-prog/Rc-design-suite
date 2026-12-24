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

/// The two thickness numbers a wall carries, and they are not one number.
///
/// **cl 6-5-2-1-2-ج (printed p.6-60)** is a gate on the simplified method: the
/// wall may use it only if its thickness is at least 0.04 of the lesser of the
/// effective height and the wall length, and never below 120 mm. That is a
/// condition on a method, not a floor on the dimension.
///
/// **cl 6-8-3-2 (printed p.6-90, PDF 283; figure 6-42 is on p.6-91)** is a floor on the
/// dimension: in the critical region the thickness may not be below one tenth
/// of the clear storey height. The workbook states the same rule and computes
/// it (Inputs!B496 hu/10, 280 mm for hu = 2800).
///
/// The two are nested, not side by side: cl 6-8-3-1(ب) says the provisions of 6-5
/// may be used only within the limits of 6-8, so a wall in the seismic system
/// has to satisfy both and the larger governs - while the gate keeps its own
/// meaning for a wall that is not seismic.
class WallThickness {
  const WallThickness({
    required this.gateMm,
    required this.floorMm,
    required this.seismic,
    required this.stated,
    required this.governing,
    required this.governingClause,
    required this.note,
  });

  /// 6-5-2-1-2-ج: the number the simplified method needs.
  final double gateMm;

  /// 6-8-3-2: the seismic floor on the critical-region thickness, or null when
  /// the wall was stated as not seismic and the floor does not apply.
  final double? floorMm;

  final bool seismic;

  /// False when nobody said whether the wall is part of the seismic system, so
  /// the floor was taken as a stand-in and the row has to say so.
  final bool stated;

  /// The thickness the wall has to reach, and which clause produced it.
  final double governing;
  final String governingClause;

  final String note;

  bool ok(double tMm) => tMm >= governing;
}

WallThickness wallThickness({
  required double tMm,
  required double? clearStoreyHeightMm,
  required double effectiveHeightMm,
  required double lengthMm,
  required bool? seismic,
  double minThicknessMm = WallsEngine.minThickness,
}) {
  final gate = math.max(
    minThicknessMm,
    0.04 * math.min(effectiveHeightMm, lengthMm),
  );
  final floor = clearStoreyHeightMm == null ? null : 0.1 * clearStoreyHeightMm;
  final applies = seismic != false;
  final floorApplies = applies && floor != null;
  final governing = floorApplies && floor > gate ? floor : gate;
  final governingClause = floorApplies && floor > gate
      ? '6-8-3-2 (hu/10)'
      : '6-5-2-1-2-ج';
  final stated = seismic != null;
  final String note;
  if (seismic == false) {
    note =
        'بند 6-8-3-2 مش واجب: الحائط متقال إنه مش جزء من النظام الإنشائي المقاوم '
        'للزلازل (6-8-3-1(ب))، فشرط السمك الوحيد هو بوابة الطريقة المبسطة '
        '6-5-2-1-2-ج: ${ar(gate.toStringAsFixed(0))} مم.';
  } else if (floor == null) {
    note =
        'بند 6-8-3-2 مش محسوب: محتاج الارتفاع الصافي للدور hu، والارتفاع اللي '
        'معه هو ارتفاع الحائط الكلي. الاتنين مش نفس الرقم — الورقة بتحفظ '
        'hw = ١٥٠٠٠ (كلي) وhu = ٢٨٠٠ (صافي) لنفس الحائط — ولو أخدت الحد على '
        'الكلي، حائط ١٥ متر يطلب سمك ١٫٥ متر. فالحد مش مطبوع لحد ما hu يتوفر، '
        'والبوابة ${ar(gate.toStringAsFixed(0))} مم هي شرط السمك الوحيد دلوقتي.';
  } else if (!stated) {
    note =
        'بند 6-8-3-2 مأخوذ كبديل: محدش قال إن الحائط جزء من النظام الزلزالي ولا '
        'لأ، فالحد الزلزالي ${ar(floor.toStringAsFixed(0))} مم (٠٫١ × الارتفاع '
        'الصافي ${ar(clearStoreyHeightMm!.toStringAsFixed(0))}) بيتطبّق بدل '
        'البوابة الأصغر. لو الحائط اتقال إنه مش زلزالي، بيرجع لبوابة 6-5-2-1-2-ج '
        '(${ar(gate.toStringAsFixed(0))} مم).';
  } else {
    note =
        'بند 6-8-3-2 واجب: الحائط جزء من النظام الزلزالي، فسمك المنطقة الحرجة '
        'ما يقلش عن ٠٫١ × الارتفاع الصافي للدور = ${ar(floor.toStringAsFixed(0))} '
        'مم، والطريقة المبسطة مسموحة من ${ar(gate.toStringAsFixed(0))} مم بس '
        '(6-5-2-1-2-ج).';
  }
  return WallThickness(
    gateMm: gate,
    floorMm: floorApplies ? floor : null,
    seismic: applies,
    stated: stated,
    governing: governing,
    governingClause: governingClause,
    note: note,
  );
}

/// The critical-region length of a ductile wall, with the cap the clause puts
/// on it.
///
/// Read from the critical-region definition in the seismic chapter, printed
/// p.6-78 with figure 6-5, in the OCR index at PDF page 271: the length is not
/// less than the greater of one sixth of the wall's total height and the wall's
/// length, **and may not exceed twice the wall's length**.
///
/// The engine applied the first half and not the cap, so a long wall got a
/// critical region longer than the clause allows: 30000 long and 1000 thick
/// gave 5000 where the cap is 2000. The direction is conservative - a longer
/// critical region is more confinement steel, not less - but a rule the engine
/// states in its own row and does not apply is a defect of the same class as a
/// wrong citation, and the cap is applied here.
class CriticalRegion {
  const CriticalRegion({
    required this.lengthMm,
    required this.governedBy,
    required this.capped,
  });

  final double lengthMm;

  /// Which of the three numbers produced [lengthMm], named for the row: a
  /// number that comes out the same in two cases for two different reasons is a
  /// number the reader cannot check.
  final String governedBy;

  /// True when the cap was the limit that governed.
  final bool capped;
}

CriticalRegion criticalRegionLength({
  required double totalHeightMm,
  required double wallLengthMm,
}) {
  final sixth = totalHeightMm / 6.0;
  final cap = 2.0 * wallLengthMm;
  final withoutCap = sixth > wallLengthMm ? sixth : wallLengthMm;
  if (withoutCap > cap) {
    return CriticalRegion(
      lengthMm: cap,
      governedBy: 'سقف ٢ × L_w',
      capped: true,
    );
  }
  return CriticalRegion(
    lengthMm: withoutCap,
    governedBy: sixth > wallLengthMm ? 'سُدس الارتفاع h_w/6' : 'طول الحائط L_w',
    capped: false,
  );
}

/// The two minimum eccentricities cl 6-4-3 asks for, one per direction.
///
/// 6-4-3 is **borrowed from the columns chapter**: the walls chapter's own
/// clause, 6-5-3-3 p.6-63, is scoped by the sentence above 6-5-3-1 to walls
/// considered unreinforced, so a reinforced shear wall does not fall under it,
/// and the walls chapter gives no eccentricity floor for a reinforced wall.
///
/// The floor is 0.05 of the section dimension **in that direction**, never less
/// than 20 mm - so the thickness direction and the span direction carry
/// different numbers, and the engine had only the first.
(double, double) wallMinEccentricity({
  required double thicknessMm,
  required double wallLengthMm,
}) {
  final thickness = math.max(0.05 * thicknessMm, 20.0);
  final span = math.max(0.05 * wallLengthMm, 20.0);
  return (thickness, span);
}

class WallInput {
  final double t; // thickness, mm
  /// The wall's OWN height, mm - the clear height of the wall, which for a
  /// wall that takes the whole storey is also the storey's clear height and
  /// for a wall that takes part of it is not. It is the length the slenderness
  /// and the critical region are measured on. The storey's clear height is
  /// [huMm], and only that one may feed cl 6-8-3-2: a 3.0 m wall in a 3.6 m
  /// storey is checked against 360 mm, not against 300.
  final double hw;
  final double lw; // wall length, mm
  final double lf; // clear distance between horizontal supports, mm
  final bool braced; // laterally braced at the sides
  final Support support;
  final double n; // axial, kN
  final double m; // moment, kN.m
  final double rho; // vertical steel ratio, %
  final double fcu; // N/mm2
  final double fy; // N/mm2

  // The three inputs the walls sheet never had. All optional: absent means the
  // step says what it needs, never a default.
  final double? qU; // design shear, kN — from the analysis, no sheet column

  /// The clear storey height hu, mm. Null when it was not held, and then the
  /// seismic thickness floor is not computed - the wall's total height is not a
  /// stand-in for it, because a 15 m wall would then demand a 1.5 m thickness.
  final double? huMm;

  /// cl 6-8-3-1(ب), printed p.6-99: whether this wall is part of the
  /// seismic-resisting system. The clause says the provisions of 6-5 may be
  /// used only within the limits of 6-8.
  /// Null is nobody having said, and it is not false: false is someone having
  /// said the wall is not seismic. The two must not be told apart by the
  /// arithmetic, so null takes the seismic floor and the row says it did.
  final bool? seismicWall;
  final int? exposureClass; // 1..4, Table 4-13 p.4-72
  final int? fireMin; // minutes, Table 2-29 p.2-41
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
    this.qU,
    this.exposureClass,
    this.fireMin,
    this.seismicWall,

    /// The clear storey height hu, mm - not the wall's total height. cl 6-8-3-2
    /// takes the thickness floor on the clear storey height in the critical
    /// region, while the critical-region *length* takes the wall's total height.
    /// They are two numbers and one field cannot carry both: the workbook keeps
    /// hw = 15000 (total) and hu = 2800 (clear) apart for the same wall.
    this.huMm,
  });
}

String ar(String s) =>
    s.replaceAllMapped(RegExp(r'[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

String fmt(double v, [int d = 1]) =>
    ar(v.toStringAsFixed(d)).replaceAll('.', '٫');

class WallsEngine {
  static const minThickness =
      120.0; // 6-5-1 general (a single clause, no sub-clauses, p.6-58), p.6-58
  static const shortBraced = 15.0; // Table 6-13-a, p.6-59
  static const shortUnbraced = 10.0; // Table 6-13-a, p.6-59
  static const slenderBracedHighSteel = 40.0; // Table 6-13-b, p.6-59, rho > 1%
  static const slenderBracedLowSteel = 45.0; // Table 6-13-b, p.6-59, rho <= 1%
  static const slenderUnbraced = 30.0; // Table 6-13-b, p.6-59

  static const gamC = 1.5; // γc — the sheet's gam_c
  static const gamS = 1.15; // γs
  // The sheet's clear cover for walls, cov_w: AH10 = 41 = cov_w + d_cs + d_c/2
  // with d_cs = 8 and d_c = 16, so cov_w = 25 mm.
  static const clearCover = 25.0;

  /// k from eq 6-54-a/b/c (more than one horizontal support) or 6-55-a/b/c
  /// (a single support wall), pages 6-59 and 6-60.
  /// The amplification a ductile wall's design shear takes.
  ///
  /// One and a quarter, printed: cl 6-8-3-5-b on **printed 6-93, PDF 286** says
  /// the design shear forces of a ductile shear wall are determined on the
  /// basis that the tensile stress in the reinforcement equals 1.25 times the
  /// yield stress. The workbook's note carries the same 1.25 (Inputs!I500), so
  /// the page and the sheet agree.
  ///
  /// **The multiple is on the demand, not an amplification of a capacity**, and
  /// the clause does not say "multiply the elastic shear by 1.25": it defines a
  /// capacity-based design shear computed from the section. The flat multiplier
  /// is an approximation of that, it is the one the sheet uses, and the
  /// capacity-based computation from 1.25 f_y in the steel is the exact method -
  /// a refinement this engine has not built.
  ///
  /// The 1.25 elsewhere in chapter 6-8 is three other operations and must not be
  /// imported here: lambda = 1.25 for beam-column joints of adequate ductility
  /// (6-8-2-3, printed 6-85/6-86), M_pr = 1.25 times the section's maximum
  /// moment (figure 6-40, printed 6-96), and f_su/f_y = 1.25 as a ductility
  /// ratio on printed 6-80, which has nothing to do with shear at all.
  static const ductileAmplification = 1.25;

  /// The printed factor, named beside the one the engine takes so the two are
  /// one line apart. They are equal today; the constant stays so a future
  /// change to the engine's number cannot quietly pass for the printed one.
  static const ductileAmplificationPrinted = 1.25;

  static String get amplificationConflict =>
      ' · معامل تضخيم القص للحائط المطيل = '
      '${ar(ductileAmplification.toStringAsFixed(2)).replaceAll('.', '٫')} — '
      'مطابق للمطبوع على ص.٦-١٠٢ (إجهاد الشد في التسليح = ١٫٢٥ × إجهاد '
      'الخضوع) وللورقة (شيت المدخلات I500). الكود مش بيقول «اضرب القص '
      'المرن في ١٫٢٥»: بيقول القص التصميمي بيتحدد على أساس إن شد التسليح '
      '١٫٢٥ f_y، وده قص قائم على السعة بيتحسب من المقطع. المعامل الثابت تقريب '
      'لده، وهو نفس اللي الورقة بتعمله؛ الحساب من ١٫٢٥ f_y في التسليح هو '
      'الطريقة التامة ولسه مش مبني.';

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

  /// Eq 6-65, printed p.6-92 (the heading reads ٦-٨-٤-٣ on paper): the shear
  /// a wall resists is the lesser of the concrete-plus-steel term and the cap
  /// 0.55 √(fcu/γc). The cap carries no αc - a wall with a large αc is limited
  /// by the cap, not by its own first term, and a version that multiplied the
  /// cap by αc would let every squat wall through at a resistance above the
  /// clause's ceiling, on the unsafe side.
  ///
  /// αc = 0.18 up to hw/lw = 1.5, 0.133 from 2.0, linear between (p.6-93).
  static ({
    double alphaC,
    double steelTerm,
    double firstTerm,
    double cap,
    double qMax,
    bool capped,
  })
  shear65(WallInput i, double aspect) {
    final alphaC = aspect <= 1.5
        ? 0.18
        : (aspect >= 2.0 ? 0.133 : 0.18 - 0.047 * (aspect - 1.5) / 0.5);
    final sq = math.sqrt(i.fcu / gamC);
    final steelTerm = i.rho / 100.0 * i.fy / gamS; // μst · fy/γs
    final firstTerm = 0.9 * alphaC * sq + steelTerm;
    final cap = 0.55 * sq; // the cap is the plain concrete number, no αc
    final capped = firstTerm > cap;
    return (
      alphaC: alphaC,
      steelTerm: steelTerm,
      firstTerm: firstTerm,
      cap: cap,
      qMax: capped ? cap : firstTerm,
      capped: capped,
    );
  }

  static List<StepValue> run(WallInput i) {
    final out = <StepValue>[];
    // 6-5-3 is the chapter's other wall class: a wall with no vertical steel,
    // designed as plain concrete. This engine runs the reinforced class only,
    // the routes 6-5-2-1-1 and 6-5-2-1-2, so a zero steel ratio gets the class named
    // instead of being fed
    // into a reinforced-wall formula that then prints a number the class does
    // not have. The clause's own limits and its own minimum steel are its own;
    // they are not repeated here, because this engine has not read them.
    if (i.rho <= 0) {
      return [
        StepValue.notComputed(
          'vertical_steel',
          'REVIEW: الحائط من غير تسليح رأسي، فهو من فئة الحوائط غير المسلحة (خرسانة عادية) ٦-٥-٣، '
              'والمحرك ده بيصمم الحائط المسلح بالبندين ٦-٥-٢-١-١ و6-5-2-1-2 بس. '
              'الحدود والتسليح الأدنى وتخفيض السعة بيرجعوا للبند ٦-٥-٣ نفسه، '
              'ومفيش رقم هنا محسوب بالمسار المسلح، فالمراجعة هندسية.',
        ),
      ];
    }
    // Which row of Table 6-14 applies is the stress state of the section, and
    // with no axial and no moment at all there is no state to read. Saying so
    // is the only honest answer; the three rows differ by more than a factor
    // of three, so a default here is a wrong answer, not a cautious one.
    if (i.t <= 0 || i.lw <= 0 || (i.n == 0 && i.m == 0)) {
      return [
        StepValue.notComputed(
          'vertical_steel',
          'REVIEW: حالة القطاع (شد كلي، ضغط كلي، أو انحناء على وش واحد) مش معروفة. '
              'محتاج N و M مش صفر عشان إجهاد الوشين يتحسب، واللي بيحدد صف جدول ٦-١٤. '
              'بـ N = ${fmt(i.n, 0)} ك.ن وM = ${fmt(i.m, 0)} ك.ن.م مفيش حالة تتقرأ، ومفيش نسبة تسليح تتحسب.',
        ),
      ];
    }
    final k = kFactor(i);
    final he = k * i.hw; // effective height
    final lambda = he / i.t; // slenderness on the effective height

    // ١ — thickness, 6-5-1 general (a single clause, no sub-clauses, p.6-58) p.6-58
    out.add(
      StepValue.computed(
        't',
        't = ${fmt(i.t, 0)} مم — ${i.t >= minThickness ? "أكبر من أو يساوي" : "أقل من"} الحد الأدنى ${fmt(minThickness, 0)} مم',
        StepBasis.code,
      ),
    );

    // ٢ — seismic wall type. 6-8-1-1 printed p.6-78 defines a shear wall by its
    // section, not by its height: the element whose length is five times its
    // thickness or more, and the ductile shear wall is the reinforced one. The
    // hw/lw >= 2 split below is this engine's own classification - no page was
    // found that prints it - and the row says so instead of putting a clause
    // number on it.
    final aspect = i.lw > 0 ? i.hw / i.lw : double.infinity;
    final ductile = aspect >= 2.0;
    out.add(
      StepValue.computed(
        'type',
        '${ductile ? "حائط ذو مطاولة" : "حائط قصير (low-rise)"} — hw/lw = ${fmt(aspect, 2)} ${ductile ? "≥ ٢" : "أقل من ٢"} (تصنيف المحرك: مفيش بند بيطبع النسبة دي؛ ٦-٨-١-١ ص.٦-٧٨ بيعرّف الحائط بنسبة lw/t ≥ ٥) · «قصير» هنا نسبة hw/lw، ومش «حائط قصير» بتاع الشيت (R10) اللي معناها λ أقل من ١٥ · المرتبط محتاج بيانات فتحات وكمرات رابطة',
        StepBasis.code,
      ),
    );

    // ٣ — slenderness on the effective height, Tables 6-13-a/b p.6-59
    final limitShort = i.braced ? shortBraced : shortUnbraced;
    // Table 6-13-b p.6-59: braced with rho > 1% takes 40, braced with
    // rho <= 1% takes 45, unbraced takes 30.
    final limitSlender = i.braced
        ? (i.rho > 1.0 ? slenderBracedHighSteel : slenderBracedLowSteel)
        : slenderUnbraced;
    final isShort = lambda < limitShort;
    out.add(
      StepValue.computed(
        'slender',
        'λt = (k·H) / t = ${fmt(lambda)} — ${isShort ? "حائط قصير، أقل من الحد ${fmt(limitShort, 0)}" : "حائط نحيف: λt ≥ حد الحوائط القصيرة ${fmt(limitShort, 0)}، وحد الحوائط النحيفة ${fmt(limitSlender, 0)}"}',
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

    // The wall's own steel rules, 6-5-2-6 p.6-61 p.6-61 and Table 6-14 p.6-62.
    // They are needed by the method gate (٥) as well as by steps ٩ and ١٠.
    final ac = i.t * i.lw; // gross wall section, mm2
    final highStrength = i.fy >= 350.0;
    // Table 6-14 has three cases, and which one applies is the state of the
    // section, not the sign of the moment. The stress at each face decides it:
    // a section in full tension, a section in full compression, or a section
    // bent on one face. Reading only the moment's sign put every wall on the
    // third row, and the first row asks for 0.80 per cent against its 0.25.
    final zGross = i.t * i.lw * i.lw / 6.0; // mm3
    final sigmaAxial = i.n * 1000.0 / ac; // N/mm2, positive compression
    final sigmaBend = i.m.abs() * 1e6 / zGross;
    final sigmaOne = sigmaAxial - sigmaBend;
    final sigmaTwo = sigmaAxial + sigmaBend;
    final bool fullTension = sigmaOne <= 0 && sigmaTwo <= 0;
    final bool fullCompression = sigmaOne > 0 && sigmaTwo > 0;
    final double caseRatio;
    if (fullTension) {
      // 0.80 per cent for mild steel, 0.45 for high strength, both ways.
      caseRatio = highStrength ? 0.45 : 0.80;
    } else if (fullCompression) {
      caseRatio = 0.40;
    } else if (!highStrength) {
      caseRatio = 0.25;
    } else if (i.fcu <= 30.0) {
      caseRatio = 0.15;
    } else if (i.fcu >= 40.0) {
      caseRatio = 0.18;
    } else {
      caseRatio = 0.15 + 0.03 * (i.fcu - 30.0) / 10.0;
    }
    final caseName = fullTension
        ? 'the whole section in tension'
        : fullCompression
        ? 'the whole section in compression'
        : 'the section bent on one face';
    // Two requirements, on two different areas, and they are kept apart so the
    // screen can say which one governs:
    //   the table row is a percentage of the gross wall section (Ac), and
    //   the 0.5 per cent floor is the minimum-steel clause's (6-5-2-2) and it
    //   is a percentage of A_creq, the concrete area the axial capacity needs,
    //   which is what the walls sheet's own As_min multiplies (0.005 * areq).
    // Putting the floor on Ac instead would ask for steel the sheet never
    // asked for, and hiding the two behind one ratio would print a percentage
    // that belongs to neither area.
    final slendernessRatio = k * i.hw / (32.0 * i.t);
    final axialFactor = 1.0 - slendernessRatio * slendernessRatio;
    final aCreq = i.n > 0
        ? i.n * 1000.0 / (0.8 * 0.35 * i.fcu * axialFactor)
        : 0.0; // mm2, eq 6-56 inverted for the area
    final asMinCase = caseRatio / 100.0 * ac;
    final asMinFloor = 0.5 / 100.0 * aCreq;
    final asMinTotalMm2 = math.max(asMinCase, asMinFloor);
    final floorGoverns = asMinFloor >= asMinCase;
    final asProvided = i.rho / 100.0 * ac;

    // ٥ — simplified method gate, 6-5-2-1-2 p.6-60. Its verdict is carried
    // into ٧ and ٨: the code forbids the method for this wall, so those steps
    // must not present numbers from it.
    final e = i.n > 0 ? i.m / i.n * 1000.0 : double.infinity; // mm
    final inCore = e <= i.t / 6.0;
    // The gate is cl 6-5-2-1-2-ج and it stays a gate: the simplified method is
    // allowed from this thickness. The seismic floor is its own row below,
    // because it is a floor on the dimension and not a condition on a method.
    final thickness = wallThickness(
      tMm: i.t,
      clearStoreyHeightMm: i.huMm,
      effectiveHeightMm: he,
      lengthMm: i.lw,
      seismic: i.seismicWall,
    );
    final tNeeded = thickness.gateMm;
    final thickOk = i.t >= thickness.gateMm;
    final steelOk = asProvided >= asMinTotalMm2;
    final simplifiedOk = inCore && thickOk && steelOk;
    out.add(
      StepValue.computed(
        'method',
        'أ) المحصلة ${inCore ? "داخل" : "برّه"} القلب (e = ${fmt(e)} مم، القلب ${fmt(i.t / 6.0)} مم) · ب) التسليح ${fmt(i.rho, 2)}٪ يعني ${fmt(asProvided, 0)} مم² مقابل As_min = ${fmt(asMinTotalMm2, 0)} مم² (${floorGoverns ? "الأرضية ٠٫٥٪ على A_creq" : "نسبة الحالة على المقطع"}) · ج) t = ${fmt(i.t, 0)} ≥ ${fmt(math.max(minThickness, tNeeded), 0)} مم — الحكم: ${simplifiedOk ? "الطريقة المبسطة مسموحة (6-5-2-1-2)، والسعة من ٦-٥٦" : "الطريقة المبسطة مش مسموحة: شرط ${!inCore
                  ? "أ (المحصلة برّه القلب)"
                  : !thickOk
                  ? "ج (السمك)"
                  : "ب (التسليح)"} فشل — فالحائط بيتصمم كقطاع عمود بالمسار العام ٦-٥-٢-١-١ (ص.٦-٥٨) طبقاً للبنود ٦-٤-٤ إلى ٦-٤-٦، وسعة ٦-٥٦ مش منطبقة"}',
        StepBasis.code,
      ),
    );

    // ٥ب — the seismic floor on the thickness, cl 6-8-3-2 printed p.6-90
    // (PDF 283) with figure 6-42 on p.6-91: in the critical region the thickness may not be below one
    // tenth of the clear storey height. It is a floor on the dimension, and the
    // gate above is a condition on the method, so they are two rows and each
    // names its clause. cl 6-8-1 nests them: the provisions of 6-5 may be used
    // only within the limits of 6-8.
    out.add(
      StepValue.computed(
        'thickness_6812',
        '${thickness.governingClause}: t = ${fmt(i.t, 0)} مم مقابل '
            '${fmt(thickness.governing, 0)} مم — '
            '${thickness.ok(i.t) ? "مقبول" : "مرفوض: أقل من الحد"}'
            '${thickness.floorMm == null ? "" : " · 6-8-3-2: ٠٫١ × الارتفاع الصافي ${fmt(i.hw, 0)} = ${fmt(thickness.floorMm!, 0)} مم"}'
            ' · 6-5-2-1-2-ج (بوابة الطريقة المبسطة): ${fmt(thickness.gateMm, 0)} مم'
            ' · ${thickness.note}',
        StepBasis.code,
      ),
    );

    // ٦ — minimum eccentricity. **6-4-3, borrowed from the columns chapter.**
    // The walls chapter's own clause, 6-5-3-3 p.6-63, is scoped by the sentence
    // above 6-5-3-1 to walls considered unreinforced ("تختص المتطلبات الواردة
    // في البند ٦-٥-٣ بالحوائط التي تُعتبر غير مسلحة"), so a reinforced shear
    // wall does not fall under it, and the walls chapter gives no eccentricity
    // floor for a reinforced wall. 6-4-3 puts the floor at 0.05 of the section
    // dimension **in that direction**, not less than 20 mm - so it is a floor
    // per direction, and the engine had only the thickness one.
    final (emin, eminSpan) = wallMinEccentricity(
      thicknessMm: i.t,
      wallLengthMm: i.lw,
    );
    out.add(
      StepValue.computed(
        'emin',
        'e_min في اتجاه السمك = ${fmt(emin)} مم (٥٪ × ${fmt(i.t, 0)}) · '
            'e_min في اتجاه البحر = ${fmt(eminSpan)} مم (٥٪ × ${fmt(i.lw, 0)}) — '
            'والاتنين بحد أدنى ٢٠ مم · البند ٦-٤-٣ مستعار من باب الأعمدة لأن بند '
            'الحوائط ٦-٥-٣-٣ مقيّد بالحوائط غير المسلحة، وباب الحوائط مابيدي حد '
            'للامركزية لحائط مسلح · الحد لكل اتجاه على حدة، واتجاه البحر كان ناقص '
            'من المحرك',
        StepBasis.code,
      ),
    );

    // ٨ values first: eq 6-37a p.6-46, written for columns; applying it to a
    // wall is the sheet's assumption.
    final delta = lambda * lambda * i.t / 2000.0;
    final madd = i.n * delta / 1000.0;

    // ٧ — design moment. The general route (6-5-2-1-1-أ p.6-58) designs the wall
    // as a column section by 6-4-4..6-4-6. Its moments are 6-38 and 6-39
    // (p.6-46), and 6-4-5-2 scopes them to slender members; a wall that is not
    // slender carries M2 and P·e_min alone. With one moment given M1 = M2.
    final slender = !isShort;
    final m2 = i.m;
    final m1 = i.m;
    // The in-plane moment takes the floor of its own direction: P · e_min,span.
    // The thickness floor belongs to the out-of-plane direction, which this
    // engine does not design.
    final mdCases = [
      m2,
      m1 + madd,
      m2 + madd / 2,
      i.n * eminSpan / 1000.0,
    ].reduce((a, b) => a > b ? a : b);
    final mdShort = math.max(m2, i.n * eminSpan / 1000.0);
    final md = slender ? mdCases : mdShort;
    out.add(
      StepValue.computed(
        'md',
        slender
            ? 'Md = ${fmt(md, 1)} ك.ن.م — أكبر أربع حالات في ٦-٣٨ (M2، M1+Madd، M2+Madd/٢، P·e_min في اتجاه البحر ${fmt(eminSpan)} مم) وM1 من ٦-٣٩ (ص.٦-٤٦) — الحائط نحيف'
            : 'Md = ${fmt(md, 1)} ك.ن.م — أكبر من M2 وP·e_min في اتجاه البحر (${fmt(eminSpan)} مم) بس: الحائط مش نحيف (λt = ${fmt(lambda)} أقل من ${fmt(limitShort, 0)}) فمفيش Madd، و٦-٤-٥-٢ مكتوب للأعمدة والحوائط النحيفة (ص.٦-٤٥)'
                  ' · المسار: ${simplifiedOk ? "الطريقة المبسطة 6-5-2-1-2" : "المسار العام ٦-٥-٢-١-١ كقطاع عمود (٦-٤-٤ إلى ٦-٤-٦)"}',
        StepBasis.code,
      ),
    );

    // ٨ — second-order moment: 6-4-5-2 p.6-45/46, slender members only.
    if (slender) {
      out.add(
        StepValue.computed(
          'second_order',
          'δ = ${fmt(delta)} مم من ٦-٣٧-أ وMadd = ${fmt(madd, 1)} ك.ن.م من ٦-٣٦ — الحائط نحيف في مبنى مقيد جانبياً (٦-٤-٥-٢ ص.٦-٤٥ و٦-٤٦)',
          StepBasis.code,
        ),
      );
    } else {
      out.add(
        StepValue.computed(
          'second_order',
          'مفيش عزم ثاني: الحائط مش نحيف — λt = ${fmt(lambda)} أقل من ${fmt(limitShort, 0)}، و٦-٤-٥-٢ مكتوب للأعمدة والحوائط النحيفة (ص.٦-٤٥) فـ Madd = صفر',
          StepBasis.code,
        ),
      );
    }

    // ٩ — vertical steel, 6-5-2-6 p.6-61 p.6-61 and Table 6-14 p.6-62.
    final asMinPerM = asMinTotalMm2 / i.lw * 1000.0;
    out.add(
      StepValue.computed(
        'vertical_steel',
        'As ≥ ${fmt(asMinTotalMm2, 0)} مم² (${fmt(asMinPerM, 0)} مم² لكل متر) — الحالة: $caseName (جدول ٦-١٤، ص.٦-٦٢) بنسبة ${fmt(caseRatio, 2)}٪ على المقطع ${fmt(ac, 0)} مم² = ${fmt(asMinCase, 0)} مم²'
            ' · والأرضية ٠٫٥٠٪ من بند التسليح الأدنى ٦-٥-٢-٢ على A_creq = ${fmt(aCreq, 0)} مم² = ${fmt(asMinFloor, 0)} مم²'
            ' · الحاكم: ${floorGoverns ? "الأرضية" : "نسبة الحالة"} — ${fmt(asMinTotalMm2, 0)} مم² (${fmt(i.rho, 2)}٪ من المقطع يعني ${fmt(asProvided, 0)} مم²)',
        StepBasis.code,
      ),
    );

    // ١٠ — horizontal steel, 6-5-2-2 p.6-62.
    final hRatio = highStrength ? 0.25 : 0.30;
    final asH = hRatio / 100.0 * ac;
    final asHPerM = hRatio / 100.0 * i.t * 1000.0;
    out.add(
      StepValue.computed(
        'horizontal_steel',
        'As أفقي ≥ ${fmt(hRatio, 2)}٪ من المقطع = ${fmt(asH, 0)} مم² (${fmt(asHPerM, 0)} مم²/م) · قطر ≥ ١٠ مم · تباعد ≤ ٢٠٠ مم (٦-٨-٣-٣-٢-ب ص.٦-٩١)',
        StepBasis.code,
      ),
    );

    // ١٠ب — central vertical steel, 6-8-3-3-3 printed p.6-91: at each end of
    // the wall, in the corners and where walls meet, bar not below 12 mm and the
    // steel not below 0.1 per cent of the gross section outside the critical
    // region and 0.2 per cent inside it. It was a sentence in this engine and
    // not a number; a sentence is not a design.
    final centralOutsideMm2 = 0.001 * ac;
    final centralInsideMm2 = 0.002 * ac;
    out.add(
      StepValue.computed(
        'central_steel',
        'الحديد الرأسي المركّز عند كل نهاية: قطر ≥ ١٢ مم · خارج المنطقة الحرجة '
            '≥ ٠٫١٪ من المقطع ${fmt(ac, 0)} مم² = ${fmt(centralOutsideMm2, 0)} مم² '
            'لكل نهاية · جوه المنطقة الحرجة ≥ ٠٫٢٪ = ${fmt(centralInsideMm2, 0)} مم² '
            'لكل نهاية · البند ٦-٨-٣-٣-٣ ص.٦-٩١ (أ/ب/ج)',
        StepBasis.code,
      ),
    );

    // ١٠ج — 6-8-3-3-2-ج printed p.6-91, and the clause asks for **ties, not
    // more horizontal steel**: when the vertical distributed steel is above 1
    // per cent of the section, a closed hoop of not less than 8 mm or a quarter
    // of the vertical bar, whichever is larger, ties the vertical and the
    // horizontal steel together across the wall, at four points per square
    // metre at least.
    final tiesRequired = asProvided > 0.01 * ac;
    out.add(
      tiesRequired
          ? StepValue.computed(
              'wall_ties',
              'كانات ربط مطلوبة: التسليح الرأسي الموزع ${fmt(asProvided, 0)} مم² '
                  'أكبر من ١٪ من المقطع (${fmt(0.01 * ac, 0)} مم²) · القطر ≥ الأكبر من '
                  '٨ مم وربع قطر السيخ الرأسي · أربع نقاط على الأقل في المتر المسطح '
                  'على جانبي الحائط · ٦-٨-٣-٣-٢-ج ص.٦-٩١ · '
                  '⚠ قطر السيخ الرأسي مش مدخل في المحرك، فالقطر الحاكم مش محسوب',
              StepBasis.code,
            )
          : StepValue.computed(
              'wall_ties',
              'كانات الربط مش مطلوبة: التسليح الرأسي الموزع ${fmt(asProvided, 0)} مم² '
                  'مش أكبر من ١٪ من المقطع (${fmt(0.01 * ac, 0)} مم²) — الشرط '
                  '٦-٨-٣-٣-٢-ج ص.٦-٩١',
              StepBasis.code,
            ),
    );

    // ١١ — axial capacity, eq 6-56 p.6-61.
    final pu = 0.8 * 0.35 * i.fcu * ac * axialFactor / 1000.0;
    out.add(
      StepValue.computed(
        'axial',
        'Pu = ${fmt(pu, 0)} ك.ن مقابل N = ${fmt(i.n, 0)} ك.ن — ${i.n <= pu ? "مقبول" : "مرفوض"} · من ٦-٥٦ بمعامل نحافة ${fmt(axialFactor, 2)}',
        StepBasis.code,
      ),
    );

    // ١٢ — shear of a shear wall, 6-8-3-5 pp.6-92/6-93. The number is the printed
    // heading read in its true order: this book prints a chapter-6 clause with its
    // groups reversed on the page, so ٦-٨-٤-٣ on paper is 6-8-3-5 in the clause
    // tree, and 6-8-4-1 is 6-8-3-4. The walls sheet has no
    // shear column at all, so the demand comes from the analysis (Q_u).
    final qU = i.qU;
    if (qU == null) {
      out.add(
        const StepValue.notComputed(
          'shear',
          'محتاج: Q_u — قوة القص التصميمية (ك.ن). مفيش خانة قص في الشيت، والقيمة من التحليل',
        ),
      );
    } else {
      final s65 = shear65(i, aspect);
      final alphaC = s65.alphaC;
      final steelTerm = s65.steelTerm;
      final qMax = s65.qMax;
      final capped = s65.capped;
      final area = i.t * i.lw; // gross wall section, mm2
      final qAct = qU * 1000.0 / area; // MPa
      // cl 6-8-3-5-b on printed 6-93 (PDF 286): a wall with the required
      // ductility takes «مرة وربع» - one and a quarter - on the shear computed
      // from the seismic loads, and ignores the concrete in its critical
      // region (ب و ج there). The multiple is on the demand; it is not an
      // amplification factor on a capacity. See [ductileAmplification].
      final demand = ductile ? ductileAmplification * qAct : qAct;
      // Dropping the concrete from the critical region's shear capacity is
      // permitted only while the axial load is below 0.05 f_cu A_c (cl 6-8-3-5,
      // printed p.6-93, PDF 286). The engine dropped it for every ductile wall
      // without checking, which is unconservative on a heavily loaded wall: the
      // wall with the most axial load was given the smallest capacity. The
      // concrete term now stays whenever the load is at or above the threshold.
      final concreteMayBeDropped = i.n * 1000.0 < 0.05 * i.fcu * area;
      final capacity = (ductile && concreteMayBeDropped) ? steelTerm : qMax;
      final ok = demand <= capacity;
      out.add(
        StepValue.computed(
          'shear',
          'q_u = ${fmt(demand, 3)} م.ب${ductile ? " (× ${fmt(qAct, 3)} بمعامل ${fmt(ductileAmplification, 1)})" : ""} مقابل q_max = ${fmt(capacity, 3)} م.ب — ${ok ? "مقبول" : "مرفوض"}'
              '$amplificationConflict'
              ' · αc = ${fmt(alphaC, 3)} عند hw/lw = ${fmt(aspect, 2)}، وq_max = ٠٫٩ αc √(fcu/γc) + μst fy/γs${capped ? " (مسقوف عند ٠٫٥٥ √(fcu/γc))" : ""}'
              ' · المساحة t × Lw = ${fmt(area, 0)} مم² — البند ٦-٨-٣-٥ بيدي q_max بس ومش بيحدد عمق فعال، فالمساحة مقطع الحائط الكامل'
              '${ductile ? " · ذو مطاولة: القص التصميمي مضروب في ${fmt(ductileAmplification, 1)}${concreteMayBeDropped ? " والخرسانة مش محسوبة في المنطقة الحرجة: N = ${fmt(i.n, 0)} ك.ن أقل من ٠٫٠٥ f_cu A_c = ${fmt(0.05 * i.fcu * area / 1000, 0)} ك.ن (٦-٨-٣-٥-ب، ص.٦-٩٣)" : " والخرسانة محسوبة: N = ${fmt(i.n, 0)} ك.ن ≥ ٠٫٠٥ f_cu A_c = ${fmt(0.05 * i.fcu * area / 1000, 0)} ك.ن، فالشرط اللي بيسمح بإهمالها مش متحقق (٦-٨-٣-٥-ب، ص.٦-٩٣)"}" : " · قصير: مفيش معامل تضخيم ومفيش إهمال للخرسانة — القاعدتين للحوائط ذات المطاولة"}',
          StepBasis.code,
        ),
      );
    }

    // ١٣ — durability cover, Table 4-13 p.4-72, the walls and solid slabs
    // column. The sheet's 25 mm is a constant, never checked against a class.
    final cls = i.exposureClass;
    if (cls == null) {
      out.add(
        const StepValue.notComputed(
          'cover',
          'محتاج: فئة التعرض (١، ٢، ٣، ٤) — جدول ٤-١١ ص.٤-٦٨ وجدول ٤-١٣ ص.٤-٧٢. الشيت بياخد ٢٥ مم ثابت، وده بيعدي فئة ١ و٢ بس — فئة ٣ عايزة ٣٠ وفئة ٤ عايزة ٤٠',
        ),
      );
    } else if (cls < 1 || cls > 4) {
      out.add(
        const StepValue.notComputed(
          'cover',
          'فئة التعرض لازم ١ أو ٢ أو ٣ أو ٤ — جدول ٤-١٣ ص.٤-٧٢',
        ),
      );
    } else {
      const lowGrade = [20.0, 25.0, 30.0, 40.0]; // fcu ≤ 25
      const highGrade = [20.0, 20.0, 25.0, 35.0]; // fcu > 25
      final req = (i.fcu <= 25.0 ? lowGrade : highGrade)[cls - 1];
      final ok = clearCover >= req;
      out.add(
        StepValue.computed(
          'cover',
          'الغطاء المطلوب لفئة ${ar(cls.toString())} = ${fmt(req, 0)} مم مقابل ${fmt(clearCover, 0)} مم — ${ok ? "مقبول" : "مرفوض"}'
              ' · جدول ٤-١٣ للحوائط والبلاطات المصمتة (fcu ${i.fcu <= 25.0 ? "≤" : ">"} ٢٥)'
              ' · والشيت cov_w = ٢٥ مم، من AH10 = ٤١ = cov_w + d_cs + d_c/٢'
              ' · و٢٥ مم دي بتعدي فئتين بس: ١ و٢ — فئة ٣ عايزة ٣٠ وفئة ٤ عايزة ٤٠',
          StepBasis.code,
        ),
      );
    }

    // ١٤ — fire, 2-4-4-3-2-5 p.2-40 and Table 2-29 p.2-41.
    final fm = i.fireMin;
    const durations = [30, 60, 90, 120, 180, 240];
    const durAr = {
      30: '٣٠ دقيقة',
      60: 'ساعة',
      90: 'ساعة ونصف',
      120: 'ساعتين',
      180: '٣ ساعات',
      240: '٤ ساعات',
    };
    if (fm == null) {
      out.add(
        const StepValue.notComputed(
          'fire',
          'محتاج: مدة مقاومة الحريق بالدقائق (٣٠، ٦٠، ٩٠، ١٢٠، ١٨٠، ٢٤٠) — جدول ٢-٢٩ ص.٢-٤١',
        ),
      );
    } else if (!durations.contains(fm)) {
      out.add(
        const StepValue.notComputed(
          'fire',
          'المدة لازم واحدة من أعمدة جدول ٢-٢٩: ٣٠، ٦٠، ٩٠، ١٢٠، ١٨٠، ٢٤٠ دقيقة',
        ),
      );
    } else {
      final idx = durations.indexOf(fm);
      final mu = i.rho; // %
      final List<double?> thick = mu < 0.4
          ? <double?>[150, 150, 200, null, null, null]
          : (mu < 1.0
                ? <double?>[150, 150, 150, 200, 250, 250]
                : <double?>[150, 150, 150, 150, 250, 250]);
      const covers = [20.0, 20.0, 25.0, 25.0, 30.0, 30.0];
      final tReq = thick[idx];
      final cReq = covers[idx];
      if (tReq == null) {
        out.add(
          StepValue.notComputed(
            'fire',
            'جدول ٢-٢٩ مش بيسمح بحائط نسبة تسليحه أقل من ٠٫٤٪ عند ${durAr[fm]} — مفيش سمك في الجدول',
          ),
        );
      } else {
        final tOk = i.t >= tReq;
        final cOk = clearCover >= cReq;
        out.add(
          StepValue.computed(
            'fire',
            'المدة ${durAr[fm]}: سمك الحائط ${fmt(tReq, 0)} مم مقابل ${fmt(i.t, 0)} ${tOk ? "✓" : "✗"}'
                ' · والغطاء ${fmt(cReq, 0)} مم مقابل ${fmt(clearCover, 0)} ${cOk ? "✓" : "✗"} — ${tOk && cOk ? "مقبول" : "مرفوض"}'
                ' · سطر μ = ${fmt(mu, 2)}٪ في جدول ٢-٢٩ (ص.٢-٤١)',
            StepBasis.code,
          ),
        );
      }
    }
    // ١٥ — seismic, 6-8-1 p.6-80 p.6-80. The critical-region length is written
    // for ductile walls; whether this wall is one comes from step ٢.
    // A grade comparison, NOT a check: no page has been read that imposes the
    // 25 MPa floor, so the engine must not refuse a design on it. It is printed
    // as information and named as such, rather than printed as a ✓/✗ that
    // never fails - a check nobody can fail is worse than no check.
    final gradeOk = i.fcu >= 25.0;
    final critical = criticalRegionLength(
      totalHeightMm: i.hw,
      wallLengthMm: i.lw,
    );
    final criticalLen = critical.lengthMm;
    out.add(
      StepValue.computed(
        'seismic',
        ductile
            ? 'المنطقة الحرجة = ${fmt(criticalLen, 0)} مم — أكبر من سدس الارتفاع الكلي (${fmt(i.hw / 6.0, 0)}) وطول الحائط (${fmt(i.lw, 0)})، والحاكم ${critical.governedBy}${critical.capped ? " (السقف طبّق: ٢ × ${fmt(i.lw, 0)} = ${fmt(2.0 * i.lw, 0)} مم، وبدون السقف كان ${fmt(i.hw / 6.0 > i.lw ? i.hw / 6.0 : i.lw, 0)} مم)" : ""} · رتبة الخرسانة ${fmt(i.fcu, 0)} ${gradeOk ? "≥" : "أقل من"} ٢٥ (معلومة: المحرك مابيمنعش التصميم على الرتبة، لأن البند اللي بيفرض الحد الأدنى لسه ما اتقرأش)'
            : 'حائط قصير (خطوة ٢): الكود بيصنّفه ص.٦-٧٨ ويقول بيقاوم الزلزال بمقاومة القص مش بتبديد الطاقة'
                  ' · تسليح ٦-٨-٣-٣ العام ينطبق (رأسي وأفقي ≥ ٠٫٢٥٪ وتباعد ≤ ٢٠٠، وتركيز عند النهايات ≥ ١٢ مم)'
                  ' · المنطقة الحرجة ومعامل تضخيم القص للحوائط ذات المطاولة بس (ص.٦-٨٠ وص.٦-٩٣)'
                  ' · مفيش بند تفصيلي للحوائط القصيرة بعد ص.٦-٨٠'
                  ' · رتبة الخرسانة ${fmt(i.fcu, 0)} ${gradeOk ? "≥" : "أقل من"} ٢٥',
        StepBasis.code,
      ),
    );

    return out;
  }
}
