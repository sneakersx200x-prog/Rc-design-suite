import 'eq/eq_node.dart';

// GENERATED from walls-guide.json — do not hand-edit.
// Source: ECP 203/2025, pages read from the scanned code (445 pp).

enum WallStepStatus { missing, sheetOnly, inApp, assumption }

class WallClause {
  final String ref;
  final String page;
  const WallClause(this.ref, this.page);
}

class WallGuideStep {
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<WallClause> clauses;
  final WallStepStatus status;
  final bool assumption;
  final EqRef? eq;
  const WallGuideStep({
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.assumption = false,
    this.eq,
  });
}

const List<String> wallGuideIntro = [
  'الطول الفعال للحائط H_e = k·H، مش الارتفاع الصافي لوحده — وk بيتحدد من عدد الدعامات الأفقية على الحائط (ص.٦-٥٩).',
  '«الحائط القصير» في الكتاب كميتين مختلفتين: نسبة نحافة أقل من ١٥ في جدول ٦-١٣-أ (ص.٦-٥٩)، وhw/lw أقل من ٢ في ٦-٨-١-١ (ص.٦-٧٨). اتأكد من مين المقصود قبل ما تستعمل الرقم.',
  'المعادلتان مش من نفس الشكل: ٦-٥٤ بتقسم على (١ + (H/Lf2)²) و٦-٥٥ بتقسم على جذر (١ + ٠٫٥(H/Lf1)²). وكل فرع بيساوي اللي بعده عند حدوده — ٠٫٥ و١٫٠ لحالة Lf2، و١٫٠ و٢٫٠ لحالة Lf1 — والوصل المستمر ده هو اللي بيأكد إن الأرقام متنقولة صح.',
];
const List<WallGuideStep> wallGuideSteps = [
  WallGuideStep(
    key: 't',
    n: '١',
    title: 'سمك الحائط',
    check: 't ≥ ١٢٠ مم',
    cell: 't (الشيت: A10:C10)',
    note: 'الشيت مابيتحققش من الحد ده.',
    clauses: [WallClause('٦-٥-١-١', '٦-٥٨')],
    status: WallStepStatus.missing,
  ),
  WallGuideStep(
    key: 'type',
    n: '٢',
    title: 'نوع الحائط (زلازل)',
    check: 'hw/lw ≥ ٢ ذو مطاولة، أقل من ٢ حائط قصير، والمرتبط لما كمرات الفتحات تنقل ≥ ٢٥٪ من مجموع عزوم الحوائط',
    note: 'النوع المرتبط محتاج بيانات فتحات وكمرات رابطة مش في إدخال الحائط، فالمحرك بيحدد النوع من hw/lw بس ويقول كده. و«قصير» هنا نسبة hw/lw مش «حائط قصير» بتاع الشيت (R10 = λ < ١٥) — نفس الكلمة، كميتين مختلفتين.',
    clauses: [WallClause('٦-٨-١-١', '٦-٧٨')],
    status: WallStepStatus.missing,
  ),
  WallGuideStep(
    key: 'slender',
    n: '٣',
    title: 'النحافة λ',
    check: 'قصير: λt أقل من ١٥ مقيد / ١٠ غير مقيد — نحيف: λt يساوي أو أكبر، وحتى ٤٠ (ρ > ١٪) أو ٤٥ (ρ ≤ ١٪) مقيد / ٣٠ غير مقيد',
    cell: 'λt = (k·H) / t (الشيت: O10/P10)',
    note: 'النحافة على الارتفاع الفعال k·H مش على H لوحدها — الشيت بيعمل كده صح. التصنيف بنص ٦-٥-٢-١-١-ج: «يساوي أو أكبر» يعني الحائط عند ١٥ بالظبط نحيف مش قصير. وترتيب جدول ٦-١٣-ب: ٤٠ لنسبة التسليح الأكبر من ١٪ و٤٥ للأصغر أو المساوية — كانوا معكوسين في الشيت والتطبيق.',
    clauses: [
      WallClause('٦-٥-٢-١-١-ج (تصنيف الحائط نحيف)', '٦-٥٨'),
      WallClause('جدول ٦-١٣-أ (حوائط قصيرة)', '٦-٥٩'),
      WallClause('جدول ٦-١٣-ب (حوائط نحيفة)', '٦-٥٩'),
    ],
    status: WallStepStatus.sheetOnly,
  ),
  WallGuideStep(
    key: 'k',
    n: '٤',
    title: 'معامل k',
    check: 'k من المعادلات ٦-٥٤-أ/ب/ج (أكثر من دعامة، Lf2) أو ٦-٥٥-أ/ب/ج (دعامة واحدة، Lf1) — مش قيمة ثابتة',
    cell: 'N10 / O10 / P10',
    note: 'افتراض الشيت: الحالة بتتاخد من خانة واحدة، مش من ربط بحالة الاستناد الفعلية.',
    clauses: [
      WallClause('معادلة ٦-٥٤', '٦-٥٩ و ٦-٦٠'),
      WallClause('معادلة ٦-٥٥', '٦-٦٠'),
    ],
    eq: EqRef(
      node: EqSeq([
        EqText('Lf2:   '),
        EqSym('k'),
        EqText(' = 1.0   |   '),
        EqFrac(EqSym('H'), EqSym('L', sub: 'f2')),
        EqText(' < 0.5      ;      '),
        EqSym('k'),
        EqText(' = 1.5 − '),
        EqFrac(EqSym('H'), EqSym('L', sub: 'f2')),
        EqText('   |   0.5 ≤ '),
        EqFrac(EqSym('H'), EqSym('L', sub: 'f2')),
        EqText(' ≤ 1.0      ;      '),
        EqSym('k'),
        EqText(' = '),
        EqFrac(
          EqText('1'),
          EqSeq([
            EqText('1 + ('),
            EqFrac(EqSym('H'), EqSym('L', sub: 'f2')),
            EqText(')'),
            EqSym('', sup: '2'),
          ]),
        ),
        EqText('   |   '),
        EqFrac(EqSym('H'), EqSym('L', sub: 'f2')),
        EqText(' > 1.0        .        '),
        EqText('Lf1:   '),
        EqSym('k'),
        EqText(' = 1.0   |   '),
        EqFrac(EqSym('H'), EqSym('L', sub: 'f1')),
        EqText(' < 1.0      ;      '),
        EqSym('k'),
        EqText(' = 1.0 − 0.423 ('),
        EqFrac(EqSym('H'), EqSym('L', sub: 'f1')),
        EqText(' − 1)   |   1.0 ≤ '),
        EqFrac(EqSym('H'), EqSym('L', sub: 'f1')),
        EqText(' ≤ 2.0      ;      '),
        EqSym('k'),
        EqText(' = '),
        EqFrac(
          EqText('1'),
          EqSqrt(
            EqSeq([
              EqText('1 + 0.5('),
              EqFrac(EqSym('H'), EqSym('L', sub: 'f1')),
              EqText(')'),
              EqSym('', sup: '2'),
            ]),
          ),
        ),
        EqText('   |   '),
        EqFrac(EqSym('H'), EqSym('L', sub: 'f1')),
        EqText(' > 2.0'),
      ]),
      ref: '٦-٥٤-أ/ب/ج و٦-٥٥-أ/ب/ج',
      page: '٦-٥٩ و ٦-٦٠',
    ),
    status: WallStepStatus.sheetOnly,
  ),
  WallGuideStep(
    key: 'method',
    n: '٥',
    title: 'طريقة التصميم',
    check: 'الشروط الثلاثة: أ) محصلة الأحمال داخل قلب القطاع، ب) التسليح لا يقل عن حد البند ٦-٥-٢-٢، ج) t ≥ ٠٫٠٤ × أصغر من الارتفاع الفعال وطول الحائط، وt ≥ ١٢٠ مم في كل الأحوال',
    note: 'مفيش بوابة في الشيت؛ بيمشي على المبسطة من غير تحقق. شرط أ هو الحاكم: لو المحصلة برّه القلب، ٦-٥-٢-١-٢ بيمنع الطريقة المبسطة، والمحرك بيوقف ٧ و٨ عند كده بدل ما يعرضوا أرقام من طريقة الكود رافضها.',
    clauses: [
      WallClause('٦-٥-١-٢', '٦-٥٨'),
      WallClause('٦-٥-٢-١-١ (المسار العام)', '٦-٥٨'),
      WallClause('٦-٥-٢-١-٢ (المبسطة)', '٦-٦٠'),
    ],
    status: WallStepStatus.missing,
  ),
  WallGuideStep(
    key: 'emin',
    n: '٦',
    title: 'اللامركزية الصغرى',
    check: 'e_min',
    cell: 'X10 = أكبر من ٥٪ من بُعد القطاع أو ٢٠ مم',
    note: 'باب الحوائط ساكت؛ الرقم من بند الأعمدة ٦-٤-٣ (ص. ٦-٤٢): أكبر من ٠٫٠٥ × بُعد القطاع و٢٠ مم — نفس رقم الشيت. الرقم اللي كان مكتوب هنا قبل كده (٦-٢-١-٢-٣) كان غلط: صفحته ٦-٧ طلعت السمك الأدنى للبلاطات.',
    clauses: [
      WallClause(
        '٦-٤-٣ (الحد الأدنى للامركزية: أكبر من ٠٫٠٥ × بُعد القطاع و٢٠ مم)',
        '٦-٤٢',
      ),
      WallClause('معادلة ٦-٣٨ (العزم التصميمي بياخد P·e_min)', '٦-٤٦'),
    ],
    status: WallStepStatus.sheetOnly,
  ),
  WallGuideStep(
    key: 'md',
    n: '٧',
    title: 'عزم التصميم',
    check: 'Md = أكبر من M2 وM1+Madd وM1+Madd/٢ وP·e_min للحائط النحيف — ولغير النحيف أكبر من M2 وP·e_min بس',
    cell: 'Y10 = N·e + M',
    note: 'e_min مش معرّف في ص.٦-٤٥ و٦-٤٦ — الكود بيستعمله في الحالة الرابعة من ٦-٣٨ بس. قيمته من بند الأعمدة ٦-٤-٣ (ص. ٦-٤٢) اللي في خطوة ٦، ونفس رقم خانة الشيت X10. الطريقة المبسطة لما تُرفض، الكود بيروح للمسار العام ٦-٥-٢-١-١: تصميم الحائط كقطاع عمود بالبنود ٦-٤-٤ إلى ٦-٤-٦. يعني العزم بيتحسب، اللي بيتوقف هو سعة ٦-٥٦ مش العزم. و٦-٤-٥-٢ مكتوب للأعضاء النحيفة، فالحائط القصير بياخد M2 وP·e_min بس.',
    clauses: [
      WallClause('٦-٥-٢-١-١-أ (التصميم كقطاع عمود)', '٦-٥٨'),
      WallClause('معادلة ٦-٣٨ (أربع حالات)', '٦-٤٦'),
      WallClause('معادلة ٦-٣٩ (M1)', '٦-٤٦'),
      WallClause('٦-٤-٥-٢ (عزوم الأعضاء النحيفة)', '٦-٤٥'),
    ],
    status: WallStepStatus.inApp,
  ),
  WallGuideStep(
    key: 'second_order',
    n: '٨',
    title: 'العزم الثاني',
    check: 'δ = λt²·t / ٢٠٠٠ و Madd = P·δ — للحائط النحيف في مبنى مقيد جانبياً',
    cell: 'U10 = λ²·t / ٢٠٠٠ ؛ V10',
    note: 'الشيت بيطبّق δ على كل الحوائط. الكود: ٦-٤-٥-٢ مكتوب للأعضاء النحيفة، والحائط نحيف إذا كانت λt تساوي أو أكبر حد جدول ٦-١٣-أ (٦-٥-٢-١-١-ج). فالحائط القصير Madd = ٠، والشيت بيديله عزم ثاني مش في الكود.',
    clauses: [
      WallClause(
        '٦-٤-٥-٢ (الأعمدة النحيفة في المباني المقيدة جانبياً)',
        '٦-٤٥',
      ),
      WallClause('معادلة ٦-٣٦ (Madd = P·δ)', '٦-٤٥'),
      WallClause('معادلة ٦-٣٧-أ (δ = λt²·t / ٢٠٠٠)', '٦-٤٦'),
    ],
    eq: EqRef(
      node: EqSeq([
        EqSym('δ'),
        EqText(' = '),
        EqFrac(
          EqSeq([EqSym('λ', sub: 't', sup: '2'), EqText(' · t')]),
          EqText('2000'),
        ),
        EqText('    و    Madd = P · δ'),
      ]),
      ref: '٦-٣٧-أ',
      page: '٦-٤٦',
    ),
    status: WallStepStatus.inApp,
  ),
  WallGuideStep(
    key: 'vertical_steel',
    n: '٩',
    title: 'التسليح الرأسي',
    check: 'الأدنى ٠٫٥٪ والأقصى ٤٪ من مقطع الحائط — ونسبة الحالة: ٠٫٢٥٪ صلب عادي / ٠٫١٥–٠٫١٨٪ عالي، والقطاع كله شد ٠٫٨٠/٠٫٤٥٪، وضغط ٠٫٤٠٪ — قطر ≥ ١٠ مم، تباعد ≤ ٢٥٠ مم',
    cell: 'Z10 = t·L ؛ AA10 الأدنى ؛ AB10 = ٠٫٠٠٥·Z ؛ AC10 = ٠٫٠٤·Z',
    note: 'حد ٠٫٥٪ الكلي هو اللي بيحكم دايمًا إلا لو القطاع كله في شد، لأن نسبة الحالة (٠٫٢٥ / ٠٫١٥ / ٠٫١٨٪) أصغر منه.',
    clauses: [WallClause('٦-٥-٢-٦-٢', '٦-٦١'), WallClause('جدول ٦-١٤', '٦-٦٢')],
    status: WallStepStatus.sheetOnly,
  ),
  WallGuideStep(
    key: 'horizontal_steel',
    n: '١٠',
    title: 'التسليح الأفقي',
    check: '٠٫٣٠٪ من مقطع الحائط (fy ٢٤٠) أو ٠٫٢٥٪ (fy ≥ ٣٥٠) — قطر ≥ ٨ مم و≥ ٠٫٢٥ قطر الرأسي، تباعد ≤ ٢٠٠ مم',
    note: 'مفيش خانة في الشيت. الرقم بقى من الكود: نسبة من مقطع الحائط، مش من سعة الخطوة اللي بعدها.',
    clauses: [WallClause('٦-٥-٢-٢', '٦-٦٢')],
    status: WallStepStatus.missing,
  ),
  WallGuideStep(
    key: 'axial',
    n: '١١',
    title: 'سعة الحمل المحوري',
    check: 'N ≤ Pu — Pu = ٠٫٨ [٠٫٣٥ fcu Ac (١ − (kH/32t)²)]، و Ac مقطع الحائط بين الأسقف و k من خطوة ٤',
    cell: 'AL10 / AM10 للسعة، و AD10 لسعة العزم',
    note: 'الشيت بياخد السعة من AL10 / AM10؛ الكود بياخد سعة الحائط من ٦-٥٦ على مقطع الحائط كله — الرقم هنا من الكود مش من الشيت. وk في ٦-٥٦ مش k بتاع خطوة ٤: ص.٦-٦١ بتعرّفه لوحده كمعامل بيتحدد من تقييد طرفي الحائط (تلات قيم مطبوعة في الصفحة)، فماتخلطش الاتنين.',
    clauses: [WallClause('معادلة ٦-٥٦', '٦-٦١')],
    eq: EqRef(
      node: EqSeq([
        EqSym('P', sub: 'u'),
        EqText(' = 0.8 [ 0.35 '),
        EqSym('f', sub: 'cu'),
        EqText(' '),
        EqSym('A', sub: 'c'),
        EqText(' ( 1 − ('),
        EqFrac(EqSeq([EqSym('k'), EqText('·H')]), EqText('32 t')),
        EqText(')'),
        EqSym('', sup: '2'),
        EqText(' ) ]'),
      ]),
      ref: '٦-٥٦',
      page: '٦-٦١',
    ),
    status: WallStepStatus.inApp,
  ),
  WallGuideStep(
    key: 'shear',
    n: '١٢',
    title: 'القص',
    check: 'q_u ≤ q_max — q_max = (٠٫٩ αc √(fcu/γc) + μst fy/γs) ≤ ٠٫٥٥ √(fcu/γc)، وαc = ٠٫١٨ عند hw/lw ≤ ١٫٥ و٠٫١٣٣ عند ≥ ٢ وخطي بينهم؛ وللحوائط ذات المطاولة القص التصميمي ١٫٢٥ × والخرسانة بتُهمل في المنطقة الحرجة بشرط: أقصى ضغط محوري من أحمال الزلازل أقل من ٠٫٠٥ fcu·Ac — مش على طول. والقوى التصميمية للقص في الحوائط ذات المطاولة ١٫٢٥ × المحسوبة من الزلزال، وμst نسبة التسليح الجذعي من المعادلة ٤-٣٤',
    note: 'مفيش خانة قص للحوائط في الشيت — أعمدة الشيت Pu و M1 و M2 بس. الرقم من بند الحوائط ٦-٨-٣-٥ مش من معادلات القص العامة في الباب الرابع. والبند بيدي q_max بس ومش بيحدد عمق فعال، فالمساحة مقطع الحائط الكامل t × Lw مش ٠٫٨ × Lw زي الكمرات.',
    clauses: [
      WallClause('٦-٨-٣-٥ (مقاومة القص لحوائط القص)', '٦-٩٢ و ٦-٩٣'),
      WallClause('٦-٨-٣-٤ (مقاومة الانحناء لحوائط القص)', '٦-٩٢'),
      WallClause('معادلة ٦-٦٥', '٦-٩٢'),
    ],
    eq: EqRef(
      node: EqSeq([
        EqSym('q', sub: 'max'),
        EqText(' = ( 0.9 '),
        EqSym('α', sub: 'c'),
        EqText(' '),
        EqSqrt(EqFrac(EqSym('f', sub: 'cu'), EqSym('γ', sub: 'c'))),
        EqText(' + '),
        EqSym('μ', sub: 'st'),
        EqText(' '),
        EqFrac(EqSym('f', sub: 'y'), EqSym('γ', sub: 's')),
        EqText(' )   ≤   0.55 '),
        EqSqrt(EqFrac(EqSym('f', sub: 'cu'), EqSym('γ', sub: 'c'))),
        EqText('        .        '),
        EqText('αc: '),
        EqText('0.18'),
        EqText('   |   '),
        EqFrac(EqSym('h', sub: 'w'), EqSym('L', sub: 'w')),
        EqText(' ≤ 1.5      ;      '),
        EqText('0.18 → 0.133'),
        EqText('   |   1.5 ≤ '),
        EqFrac(EqSym('h', sub: 'w'), EqSym('L', sub: 'w')),
        EqText(' ≤ 2.0      ;      '),
        EqText('0.133'),
        EqText('   |   '),
        EqFrac(EqSym('h', sub: 'w'), EqSym('L', sub: 'w')),
        EqText(' ≥ 2.0'),
      ]),
      ref: '٦-٦٥',
      page: '٦-٩٢ و ٦-٩٣',
    ),
    status: WallStepStatus.missing,
  ),
  WallGuideStep(
    key: 'cover',
    n: '١٣',
    title: 'الغطاء والمتانة',
    check: 'الغطاء الأدنى للحوائط والبلاطات المصمتة حسب فئة التعرض: fcu ≤ ٢٥ ← ٢٠ / ٢٥ / ٣٠ / ٤٠ مم، وfcu > ٢٥ ← ٢٠ / ٢٠ / ٢٥ / ٣٥ مم — و Wmax = ٠٫٣٠ / ٠٫٢٠ / ٠٫١٥ / ٠٫١٠ مم',
    cell: 'AH10 = cov_w + d_cs + d_c/٢ = ٤١ مم ثابت',
    note: 'افتراض الشيت: ٢٥ مم ثابت (cov_w) لكل الحالات، مش مربوط بفئة التعرض ولا بفحص جدول ٤-١٣. والـ٤١ في AH10 هو البعد لمركز التسليح مش الغطاء الصافي. النتيجة: ٢٥ مم بيعدي فئة ١ و٢ بس — فئة ٣ عايزة ٣٠ وفئة ٤ عايزة ٤٠، فغطاء الحائط في الشيت غلط في فئتين من الأربعة. وفئة التعرض نفسها من جدول ٤-١١ (بيئة العنصر) مش رقم يتختار بحرية. وعرض الشرخ Wmax (جدول ٤-١٢) وعوامله (ص.٤-٧٠) مش محسوبين في الشيت ولا في المحرك.',
    clauses: [
      WallClause('جدول ٤-١١ (فئة التعرض حسب بيئة العنصر)', '٤-٦٨'),
      WallClause('جدول ٤-١٢ (Wmax حسب الفئة)', '٤-٦٩'),
      WallClause('جدول ٤-١٣ (الغطاء الأدنى)', '٤-٧٢'),
    ],
    status: WallStepStatus.sheetOnly,
  ),
  WallGuideStep(
    key: 'fire',
    n: '١٤',
    title: 'الحريق',
    check: 'سمك الحائط والغطاء من جدول ٢-٢٩ حسب المدة (٣٠ دقيقة إلى ٤ ساعات) ونسبة التسليح μ — والغطاء الأكبر بين الحريق وجدول ٤-١٣',
    note: 'الشيت مابيفحصش الحريق للحوائط خالص؛ الفحص في المصنف للأعمدة بس (جدول ٢-٢٨ ص.٢-٤١).',
    clauses: [
      WallClause('٢-٤-٤-٣-٢-٥', '٢-٤٠'),
      WallClause('جدول ٢-٢٩', '٢-٤١'),
    ],
    status: WallStepStatus.missing,
  ),
  WallGuideStep(
    key: 'seismic',
    n: '١٥',
    title: 'الزلازل',
    check: 'للحوائط ذات المطاولة: المنطقة الحرجة لا تقل عن الأكبر من سدس الارتفاع الكلي وطول الحائط، وبسقف ضعف طول القطاع — ورتبة الخرسانة ≥ ٢٥ N/mm² في كل الأحوال. وللحوائط القصيرة: التصنيف والتسليح العام بس',
    note: 'قراءة ما بعد ص.٦-٨٠: الكود يصنّف الحائط القصير (hw/lw < ٢، ص.٦-٧٨) ويقول بيقاوم الزلزال بمقاومة القص، وبعدها مفيش بند تفصيلي خاص بيه. تسليح ٦-٨-٣-٣ (ص.٦-٩١) مكتوب للحوائط عموماً، والمنطقة الحرجة و١٫٢٥× للقص للحوائط ذات المطاولة بس. الباب بينتهي بـ ٦-٩ خرسانة سابقة الصب ص.٦-٩٤.',
    clauses: [
      WallClause('٦-٨-١-٣-١', '٦-٨٠'),
      WallClause('٦-٨-٣-٣', '٦-٩١'),
      WallClause('٦-٨-٣-٥', '٦-٩٢ و ٦-٩٣'),
    ],
    status: WallStepStatus.missing,
  ),
];
