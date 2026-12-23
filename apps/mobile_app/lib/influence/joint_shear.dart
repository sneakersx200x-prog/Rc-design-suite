/// فحص وصلة الكمرة بالعمود المونوليث (الكود المصري، الباب ٦، بند ٦-٦).
///
/// حالة الشغل: الأرقام هنا منقولة من بحث المراجع، وكل حاجة معلّمة **REVIEW**
/// لحد ما تتطابق مع نص الكود عند المستخدم. وكل رقم معلّم بيطلع على الشاشة
/// بالعلامة دي، مش كبند متحقق.
///
/// الاستشهاد على اللوحة **برقم الـPDF** (مؤكد) مش برقم الصفحة المطبوعة (لسه):
///   - Joint design — clause 6-6-2، PDF p. 256
///   - Table 6-15 (kj) — PDF p. 258
///   - Eq 6-58 (Q_ujmax) — PDF p. 257
///   - Eq 6-63a/b (A_st) — PDF p. 282
///   - Eq 6-64 (l_dh) — PDF p. 283
///   - s5 (كانات المنطقة الحرجة) — PDF p. 282
///   - Table 4-9 (Ld) — PDF p. 133
library;

import 'dart:math' as math;

/// موضع العمود في المبنى: مستمر (أدوار متوسطة) أو منتهي (سطح).
enum JointColumnPosition { continuous, terminating }

/// حصر الكمرات للوصلة: أربع أوجه، ثلاثة، أو غير ذلك.
enum JointConfinement { fourFaces, threeFaces, other }

/// نوع الوصلة (١) أو (٢): نوع ٢ مع الزلازل ومتطلبات إضافية (٦-٨-٢-٣-٣).
enum JointType { type1, type2 }

/// λ من البند: 1.00 لنوع (١) و1.25 لنوع (٢). REVIEW
double jointLambda(JointType t) => switch (t) {
  JointType.type1 => 1.00,
  JointType.type2 => 1.25,
};

/// kj من Table 6-15، PDF p. 258. القيمة الأولى لنوع (١) والتانية لنوع (٢).
///
/// الكمرة تُعتبر حاصرة للوصلة لو غطّت ٣/٤ وجه الوصلة على الأقل، فالحصر
/// ثلاثي/رباعي هنا محسوب على الوجوه لا على عدد الكمرات.
({double type1, double type2, String source}) jointKj({
  required JointColumnPosition position,
  required JointConfinement confinement,
}) {
  const source = 'Table 6-15، PDF p. 258';
  switch (position) {
    case JointColumnPosition.continuous:
      return switch (confinement) {
        JointConfinement.fourFaces => (type1: 2.0, type2: 1.6, source: source),
        JointConfinement.threeFaces => (type1: 1.6, type2: 1.2, source: source),
        JointConfinement.other => (type1: 1.2, type2: 0.9, source: source),
      };
    case JointColumnPosition.terminating:
      return switch (confinement) {
        JointConfinement.fourFaces => (type1: 1.6, type2: 1.2, source: source),
        JointConfinement.threeFaces => (type1: 1.2, type2: 0.9, source: source),
        JointConfinement.other => (type1: 0.9, type2: 0.6, source: source),
      };
  }
}

/// مساحة الوصلة الفعالة Aj — `A_j = b_j · c₂` (تعريف b_j من ص ٦-٦٦).
///
/// `b_j` = الأصغر من `(b + c₂)` أو `(b + 2x)`، و`x` = **البعد العمودي على
/// الكمرة** من جنبها لحافة العمود = `(c₁ − b)/2` لكمرة في نص العمود.
///
/// ملاحظة محفوظة في تست: `b + 2x` بيساوي `c₁` بالظبط لما الكمرة في نص
/// العمود، فـb_j بيعمل سقف عند عرض العمود **من المعادلة نفسها** — مش افتراض.
({
  double widthMm,
  double depthMm,
  double ajMm2,
  String governing,
  String source,
})
jointEffectiveArea({
  required double beamWidthMm,
  required double columnWidthMm,
  required double columnDepthMm,
  required double beamAxisToColumnFaceMm,
}) {
  final byDepth = beamWidthMm + columnDepthMm;
  final byDistance = beamWidthMm + 2 * beamAxisToColumnFaceMm;
  final width = byDepth < byDistance ? byDepth : byDistance;
  return (
    widthMm: width,
    depthMm: columnDepthMm,
    ajMm2: width * columnDepthMm,
    governing: byDepth < byDistance ? 'b + c₂' : 'b + 2x',
    source: 'تعريف b_j و A_j، ص ٦-٦٦ (PDF ٢٥٧)',
  );
}

/// فحص قص الوصلة: Q_ujmax ≤ k_j · A_j · √(f_cu/γ_c)
///
/// **Eq 6-58 — PDF p. 257.** **فيها جذر تربيع:** بدون الجذر السعة تطلع أكبر
/// ٤٫٥ مرة عند fcu = 30 (√20 = 4.47 مقابل 20)، والوصلة تبان آمنة وهي مش آمنة.
({double capacityKN, double utilisation, bool pass, String source})
jointShearCheck({
  required double qjuKN,
  required double kj,
  required double ajMm2,
  required double fcuMPa,
  double gammaC = 1.5,
}) {
  final capacityN = kj * ajMm2 * math.sqrt(fcuMPa / gammaC);
  final capacityKN = capacityN / 1000;
  return (
    capacityKN: capacityKN,
    utilisation: capacityKN <= 0 ? double.infinity : qjuKN / capacityKN,
    pass: qjuKN <= capacityKN,
    source: 'Eq 6-58، PDF p. 257',
  );
}

/// شرط الحصر: الكمرة تُعتبر محصورة لو مساحتها ما تقلش عن ٠٫٧٥ من مساحة وجه
/// الوصلة المقابل (clause 6-6-2، PDF p. 256). لو الشرط مش متحقق، الكمرة مش حاصرة،
/// وkj بيرجع لصف «غير ذلك» — الرقم بيقل مش يزيد.
({bool ok, double ratio, double required, String note}) jointConfinementCheck({
  required double beamAreaMm2,
  required double jointFaceAreaMm2,
}) {
  const required = 0.75;
  final ratio = jointFaceAreaMm2 <= 0 ? 0.0 : beamAreaMm2 / jointFaceAreaMm2;
  final ok = ratio >= required;
  final pct = (ratio * 100).toStringAsFixed(0);
  return (
    ok: ok,
    ratio: ratio,
    required: required,
    note: ok
        ? 'مساحة الكمرة ${beamAreaMm2.round()} مم² = $pct٪ من وجه الوصلة '
              '${jointFaceAreaMm2.round()} مم² ≥ ٧٥٪ — الكمرة حاصرة'
        : 'مساحة الكمرة ${beamAreaMm2.round()} مم² = $pct٪ من وجه الوصلة '
              '${jointFaceAreaMm2.round()} مم²، أقل من ٧٥٪ — الكمرة مش حاصرة، '
              'وكج بياخد صف «غير ذلك»',
  );
}

/// Q_ujh — القص الأفقي اللي بيتحمله حديد الوصلة (معادلات ٦-٥٧-أ و٦-٥٧-ب).
///
/// وصلة داخلية: أكبر من
///   Q_ujh = A_sUR·λ·f_y/γ_s + A_sLL·λ·f_y/γ_s − Q_uCol   [6-57a]
///   Q_ujh = A_sUL·λ·f_y/γ_s + A_sLR·λ·f_y/γ_s − Q_uCol   [6-57b]
/// وصلة خارجية (كمرة واحدة): Q_ujh = A_sR·λ·f_y/γ_s − Q_uCol، علوي وسفلي
/// والأكبر.
///
/// لو مساحة حديد الكمرة عند الوش مش معروفة، بترجع **سبب رفض** — مش بتفترضها.
({double? qUjhKN, String? blocked, String source, String formula})
jointHorizontalShear({
  required bool internalJoint,
  required double? asUpperMm2,
  required double? asLowerMm2,
  required double? asOppositeMm2,
  required double lambda,
  required double fyMPa,
  required double qucolKN,
  double gammaS = 1.15,
}) {
  const source = 'Q_ujh — clause 6-6-2، PDF p. 256';
  const formula = 'Q_ujh = A_s·λ·f_y/γ_s − Q_uCol';
  if (asUpperMm2 == null || asLowerMm2 == null) {
    return (
      qUjhKN: null,
      blocked:
          'Q_ujh محتاج مساحة حديد الكمرة عند الوش (A_s علوي وسفلي). '
          'الموديول مش بيصمّم حديد الكمرة، فالمساحة مش محسوبة — ومش هفترضها.',
      source: source,
      formula: formula,
    );
  }
  double side(double a, double b) =>
      (a + b) * lambda * fyMPa / gammaS / 1000 - qucolKN;
  if (internalJoint && asOppositeMm2 != null) {
    final a = side(asUpperMm2, asOppositeMm2);
    final b = side(asLowerMm2, asOppositeMm2);
    return (
      qUjhKN: math.max(a, b),
      blocked: null,
      source: source,
      formula: 'أكبر من [6-57a] و[6-57b]',
    );
  }
  final top = side(asUpperMm2, 0);
  final bottom = side(asLowerMm2, 0);
  return (
    qUjhKN: math.max(top, bottom),
    blocked: null,
    source: source,
    formula:
        'وصلة خارجية: Q_ujh = A_sR·λ·f_y/γ_s − Q_uCol (علوي وسفلي، الأكبر)',
  );
}

/// **قص الإطار المرن عند الوصلة — Q_beam.** مش Q_ujh بتاع الكود.
///
/// ده الرقم اللي بيطلع من عزوم التحليل المرن (M1، M2) مقسومة على الذراع
/// وناقص Qucol. مفيد، لكنه **مش فحص الكود:** الكود بيطلب Q_ujh المحسوب
/// بالسعة من مقاومة حديد الكمرة (A_s·λ·f_y/γ_s − Q_uCol)، والتصميم بالسعة
/// بيدي طلب أكبر من التحليل المرن — فالاستغلال على Q_beam متفائل.
({double? qBeamKN, String? blocked, String source}) elasticJointShear({
  required double m1KNm,
  required double m2KNm,
  required double? leverArmM,
  double qucolKN = 0,
  double lambda = 1.0,
}) {
  const source = 'clause 6-6-2، PDF p. 256 (نص صيغة Qju لسه مش عندي)';
  if (leverArmM == null || leverArmM <= 0) {
    return (
      qBeamKN: null,
      blocked:
          'الذراع المستخدم في صيغة Qju مش محدد: نص الصيغة مش عندي، '
          'والافتراض هنا هيكون تخمين',
      source: source,
    );
  }
  // m1 وm2 هما عزم الكمرتين عند الوشين المتقابلين للوصلة (٦-٦-٢-٤).
  // وصلة فيها كمرة واحدة (وصلة القاعة) معناها m2 = 0، مش تكرار عزم نفس الكمرة.
  // عزم العمود عند الوصلة يساوي عزم الكمرة باتزان العقدة، فمش بيتجمع معاها.
  // العزمان بإشارتين متعاكستين على الوشين، وQucol بيتطرح
  final sum = (m1KNm.abs() + m2KNm.abs()) / leverArmM;
  return (qBeamKN: lambda * sum - qucolKN, blocked: null, source: source);
}

/// كانات العمود في المنطقة الحرجة (PDF p. 282).
///
///   s5 = MIN( 8·φ_min_long ، 24·φ_tie ، b_min/2 ، 150 مم )
///
/// أول كانة على s5/2 من وش اتصال العمود بالكمرة، والباقي ≤ 2·s5 وبحد أقصى
/// ٢٠٠ مم. الحساب بيطلع على الشاشة بحدوده، مش رقم واحد بلا مصدر.
({
  double s5Mm,
  double firstMm,
  double restMm,
  double restCapMm,
  double phiLongMm,
  double phiTieMm,
  double bMinMm,
  String terms,
  String governing,
  String source,
})
criticalStirrupSpacing({
  required double phiLongMm,
  required double phiTieMm,
  required double bMinMm,
}) {
  final t1 = 8 * phiLongMm;
  final t2 = 24 * phiTieMm;
  final t3 = bMinMm / 2;
  const t4 = 150.0;
  final candidates = <(String, double)>[
    ('8·φ_long', t1),
    ('24·φ_tie', t2),
    ('b_min/2', t3),
    ('150 مم', t4),
  ];
  var best = candidates.first;
  for (final c in candidates) {
    if (c.$2 < best.$2) best = c;
  }
  final s5 = best.$2;
  const restCap = 200.0;
  final rest = math.min(2 * s5, restCap);
  String n(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
  return (
    s5Mm: s5,
    firstMm: s5 / 2,
    restMm: rest,
    restCapMm: restCap,
    phiLongMm: phiLongMm,
    phiTieMm: phiTieMm,
    bMinMm: bMinMm,
    terms:
        'MIN(8×${n(phiLongMm)} = ${n(t1)}، 24×${n(phiTieMm)} = ${n(t2)}، '
        '${n(bMinMm)}/2 = ${n(t3)}، 150) = ${n(s5)} مم',
    governing: best.$1,
    source: 's5، PDF p. 282',
  );
}

/// A_st — مساحة كانات الوصلة (معادلات ٦-٦٣-أ و٦-٦٣-ب، ص ٦-٦٥، PDF ٢٥٦).
///
///   A_st = 0.313 · [ s·y₁·(f_cu/γ_c) / (f_yst/γ_s) ] · [ (A_g/A_k) − 1 ]   (Eq 6-63a، PDF p. 282)
///   A_str = 0.1 · [ s·y₁·(f_cu/γ_c) / (f_yst/γ_s) ]                        (Eq 6-63b، PDF p. 282)
///
/// والأكبر هو المطلوب. A_st = **كل** الأفرع (شاملة الـcross ties) خلال s
/// وعمودية على y₁ — مش فرع واحد.
({
  double requiredMm2,
  double eqAMm2,
  double eqBMm2,
  double base,
  double sMm,
  double y1Mm,
  double agMm2,
  double akMm2,
  double fcuMPa,
  double fystMPa,
  String governing,
  String terms,
  String source,
})
jointStirrupArea({
  required double sMm,
  required double y1Mm,
  required double agMm2,
  required double akMm2,
  required double fcuMPa,
  required double fystMPa,
  double gammaC = 1.5,
  double gammaS = 1.15,
}) {
  final base = sMm * y1Mm * (fcuMPa / gammaC) / (fystMPa / gammaS);
  final a = 0.313 * base * ((akMm2 <= 0 ? 0.0 : agMm2 / akMm2) - 1);
  final b = 0.1 * base;
  String n(double v) => v.toStringAsFixed(1);
  return (
    requiredMm2: math.max(a, b),
    eqAMm2: a,
    eqBMm2: b,
    base: base,
    sMm: sMm,
    y1Mm: y1Mm,
    agMm2: agMm2,
    akMm2: akMm2,
    fcuMPa: fcuMPa,
    fystMPa: fystMPa,
    governing: a >= b ? 'A_st' : 'A_str',
    terms:
        '[${n(sMm)}×${n(y1Mm)}×${n(fcuMPa / gammaC)}/${n(fystMPa / gammaS)}] = ${n(base)} · '
        'A_st = ${n(a)} · A_str = ${n(b)}',
    source: 'Eq 6-63a/b، PDF p. 282',
  );
}

/// طول خطاف الكمرة النهائية (Eq 6-64، PDF p. 283).
///
///   l_dh = 0.20 · (f_y/γ_s)/√(f_cu/γ_c) · φ   ≥ 8φ أو ١٥٠ مم
///
/// والبند بيشترط امتداد رأسي لا يقل عن ١٢φ.
({
  double ldhMm,
  double rawMm,
  double verticalMm,
  double fyMPa,
  double fcuMPa,
  double phiMm,
  String terms,
  String source,
})
hookDevelopmentLength({
  required double fyMPa,
  required double fcuMPa,
  required double phiMm,
  double gammaC = 1.5,
  double gammaS = 1.15,
}) {
  final raw = 0.20 * (fyMPa / gammaS) / math.sqrt(fcuMPa / gammaC) * phiMm;
  final min8 = 8 * phiMm;
  const min150 = 150.0;
  final ldh = math.max(raw, math.max(min8, min150));
  return (
    ldhMm: ldh,
    rawMm: raw,
    verticalMm: 12 * phiMm,
    fyMPa: fyMPa,
    fcuMPa: fcuMPa,
    phiMm: phiMm,
    terms:
        '0.20×(${fyMPa.round()}/$gammaS)/√(${fcuMPa.round()}/$gammaC)×${phiMm.round()} '
        '= ${raw.toStringAsFixed(1)} مم، والحد ${math.max(min8, min150).round()} مم',
    source: 'Eq 6-64، PDF p. 283',
  );
}

/// اقتراح كانات الوصلة: أقل عدد أفرع وقطر يغطي A_st المطلوب.
///
/// بيدوّر على الأقطار المتاحة والأفرع من [minLegs] لـ[maxLegs]، وبيرجّع
/// المرشحين اللي بيغطوا المطلوب مرتبين بالمساحة، مع أقل مساحة كافية
/// وأبسط تفصيلة (أقل عدد أفرع) — رقم مقترح، مش شكوى.
({
  List<({double phiMm, int legs, double areaMm2})> options,
  ({double phiMm, int legs, double areaMm2})? smallest,
  ({double phiMm, int legs, double areaMm2})? simplest,
  String? blocked,
})
stirrupProposal({
  required double requiredMm2,
  List<double> phis = const [10, 12, 16, 19, 22],
  int minLegs = 4,
  int maxLegs = 8,
}) {
  final opts = <({double phiMm, int legs, double areaMm2})>[];
  for (final phi in phis) {
    final one = math.pi * phi * phi / 4;
    for (var legs = minLegs; legs <= maxLegs; legs++) {
      final area = legs * one;
      if (area + 1e-9 >= requiredMm2) {
        opts.add((phiMm: phi, legs: legs, areaMm2: area));
      }
    }
  }
  if (opts.isEmpty) {
    return (
      options: const [],
      smallest: null,
      simplest: null,
      blocked:
          'مفيش تركيبة كانات لحد $maxLegs أفرع بتغطي ${requiredMm2.toStringAsFixed(1)} مم²',
    );
  }
  opts.sort((a, b) => a.areaMm2.compareTo(b.areaMm2));
  final smallest = opts.first;
  var simplest = opts.first;
  for (final o in opts) {
    if (o.legs < simplest.legs ||
        (o.legs == simplest.legs && o.areaMm2 < simplest.areaMm2)) {
      simplest = o;
    }
  }
  return (options: opts, smallest: smallest, simplest: simplest, blocked: null);
}
