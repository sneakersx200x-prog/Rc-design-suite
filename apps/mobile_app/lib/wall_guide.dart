// GENERATED from walls-guide.json — do not hand-edit.
// Source: ECP 203/2025, pages read from the scanned code (445 pp).

enum WallStepStatus { missing, sheetOnly, inApp }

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
  });
}

const List<WallGuideStep> wallGuideSteps = [
  WallGuideStep(
    key: 't',
    n: '١',
    title: 'سُمك الحائط',
    check: 't ≥ ١٢٠ مم',
    cell: 't (الشيت: A10:C10)',
    note: 'الشيت مابيتحققش من الحد ده.',
    clauses: [WallClause('٦-٥-١-١', '٦-٥٨')],
    status: WallStepStatus.missing,
    assumption: false,
  ),
  WallGuideStep(
    key: 'type',
    n: '٢',
    title: 'نوع الحائط (زلازل)',
    check: 'ذو مطاولة / قصير / مرتبط — النوع بيحدد خطوات ٣ و١٥',
    cell: null,
    note: null,
    clauses: [WallClause('٦-٨-١-١', '٦-٧٨')],
    status: WallStepStatus.missing,
    assumption: false,
  ),
  WallGuideStep(
    key: 'slender',
    n: '٣',
    title: 'النحافة λ',
    check: 'قصير: ١٥ مقيد جانبياً / ١٠ غير مقيد — نحيف: ٤٠ أو ٤٥ مقيد / ٣٠ غير مقيد',
    cell: 'λt = (k·H) / t (الشيت: O10/P10)',
    note: 'النحافة في الكود على الارتفاع الفعال k·H مش على H لوحدها — الشيت بيعمل كده صح.',
    clauses: [
      WallClause('جدول ٦-١٣-أ (حوائط قصيرة)', '٦-٥٩'),
      WallClause('جدول ٦-١٣-ب (حوائط نحيفة)', '٦-٥٩'),
    ],
    status: WallStepStatus.sheetOnly,
    assumption: false,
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
    status: WallStepStatus.sheetOnly,
    assumption: false,
  ),
  WallGuideStep(
    key: 'method',
    n: '٥',
    title: 'طريقة التصميم',
    check: 'الشروط الثلاثة: أ) محصلة الأحمال داخل قلب القطاع، ب) التسليح لا يقل عن حد البند ٦-٥-٢-٢، ج) t ≥ ٠٫٠٤ × أصغر من الارتفاع الفعال وطول الحائط، وt ≥ ١٢٠ مم في كل الأحوال',
    cell: null,
    note: 'مفيش بوابة في الشيت؛ بيمشي على المبسطة من غير تحقق.',
    clauses: [WallClause('٦-٥-١-٢', '٦-٥٨'), WallClause('٦-٥-٢-١-٢', '٦-٦٠')],
    status: WallStepStatus.missing,
    assumption: false,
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
    assumption: false,
  ),
  WallGuideStep(
    key: 'md',
    n: '٧',
    title: 'عزم التصميم',
    check: 'Md — والفروع أ/ب/ج بتحدد مصدره',
    cell: 'Y10 = N·e + M',
    note: null,
    clauses: [WallClause('٦-٥-١-٢-١', '٦-٥٨')],
    status: WallStepStatus.sheetOnly,
    assumption: false,
  ),
  WallGuideStep(
    key: 'second_order',
    n: '٨',
    title: 'العزم الثاني',
    check: 'δ = λ²·t / ٢٠٠٠ و Madd = N·δ — الصيغة من الكود، بس للأعمدة',
    cell: 'U10 = λ²·t / ٢٠٠٠ ؛ V10',
    note: 'افتراض الشيت: الصيغة نفسها موجودة في الكود (٦-٣٧-أ ص.٦-٤٦) لكنها مكتوبة للأعمدة؛ تطبيقها على الحائط هو الافتراض. الرقم ماتغيرش.',
    clauses: [
      WallClause('معادلة ٦-٣٧-أ (δ = λ²·t / ٢٠٠٠ — مكتوبة للأعمدة)', '٦-٤٦'),
      WallClause('معادلة ٦-٥٤', '٦-٥٩'),
      WallClause('معادلة ٦-٥٥', '٦-٦٠'),
    ],
    status: WallStepStatus.sheetOnly,
    assumption: true,
  ),
  WallGuideStep(
    key: 'vertical_steel',
    n: '٩',
    title: 'التسليح الرأسي',
    check: '٠٫٥٪ : ٤٪، قطر ≥ ١٠ مم، تباعد ≤ ٢٥٠ مم — والحدود ٠٫٨٠/٠٫٤٥/٠٫٤٠/٠٫٢٥/٠٫١٨/٠٫١٥٪',
    cell: 'Z10 = t·L ؛ AA10 الأدنى ؛ AB10 = ٠٫٠٠٥·Z ؛ AC10 = ٠٫٠٤·Z',
    note: null,
    clauses: [WallClause('٦-٥-٢-٢-٢', '٦-٦١'), WallClause('جدول ٦-١٤', '٦-٦٢')],
    status: WallStepStatus.sheetOnly,
    assumption: false,
  ),
  WallGuideStep(
    key: 'horizontal_steel',
    n: '١٠',
    title: 'التسليح الأفقي',
    check: '٠٫٣٠٪ أو ٠٫٢٥٪، قطر ≥ ٨ مم، تباعد ≤ ٢٠٠ مم',
    cell: null,
    note: 'مفيش خانة في الشيت. مش محسوب.',
    clauses: [WallClause('٦-٥-٢-٢-٢', '٦-٦٢')],
    status: WallStepStatus.missing,
    assumption: false,
  ),
  WallGuideStep(
    key: 'axial',
    n: '١١',
    title: 'سعة الحمل المحوري',
    check: 'N ≤ Pu — Pu = ٠٫٨ [٠٫٣٥ fcu Ac (١ − (kH/32t)²)]',
    cell: 'AL10 / AM10 للسعة، و AD10 لسعة العزم',
    note: null,
    clauses: [WallClause('معادلة ٦-٥٦', '٦-٦١')],
    status: WallStepStatus.sheetOnly,
    assumption: false,
  ),
  WallGuideStep(
    key: 'shear',
    n: '١٢',
    title: 'القص',
    check: 'qu ≤ qumax — qcu = ٠٫١٦ غير مشقوق، ٠٫١٢ مشقوق — وتسليح أفقي عند الاستناد ٢٫٥٪',
    cell: null,
    note: 'مفيش خانة قص للحوائط في الشيت.',
    clauses: [
      WallClause('معادلة ٤-٢٧ + جدول ٤-٣', '٤-١٩'),
      WallClause('معادلة ٤-٢٩', '٤-٢٠'),
      WallClause('معادلة ٤-٣٠', '٤-٢١'),
      WallClause('معادلتا ٤-٣١ و ٤-٣٢', '٤-٢١'),
      WallClause('٦-٥-٢-٤', '٦-٦٢'),
    ],
    status: WallStepStatus.missing,
    assumption: false,
  ),
  WallGuideStep(
    key: 'cover',
    n: '١٣',
    title: 'الغطاء والمتانة',
    check: 'الحوائط والبلاطات المصمتة: ٢٠ / ٢٠ / ٢٥ / ٣٥ مم حسب فئة التعرض — و Wmax ٠٫٣٠ / ٠٫٢٠ / ٠٫١٥ / ٠٫١٠',
    cell: 'AH10 = ٤١ مم ثابت',
    note: 'افتراض الشيت: رقم واحد لكل الحالات، مش مربوط بفئة التعرض.',
    clauses: [
      WallClause('جدول ٤-١٣', '٤-٧٢'),
      WallClause('جدول ٤-١١', '٤-٦٨'),
      WallClause('جدول ٤-١٢', '٤-٦٩'),
      WallClause('معادلة ٤-٨٦', '٤-٧٠'),
    ],
    status: WallStepStatus.sheetOnly,
    assumption: true,
  ),
  WallGuideStep(
    key: 'fire',
    n: '١٤',
    title: 'الحريق',
    check:
        't ≥ سمك الجدول حسب المدة و μ — والغطاء = الأكبر بين الحريق وجدول ٤-١٣',
    cell: null,
    note: 'الأعمدة بس عندها الفحص (جدول ٢-٢٨ ص. ٢-٤١). الحوائط لأ.',
    clauses: [
      WallClause('٢-٤-٤-٣-٢-٥', '٢-٤٠'),
      WallClause('جدول ٢-٢٩', '٢-٤١'),
    ],
    status: WallStepStatus.missing,
    assumption: false,
  ),
  WallGuideStep(
    key: 'seismic',
    n: '١٥',
    title: 'الزلازل',
    check: 'المنطقة الحرجة لا تقل عن الأكبر من hw/٦ و lw — ورتبة الخرسانة ≥ ٢٥ N/mm²',
    cell: null,
    note: 'مفتاح المطاولة موجود في الشيت (d10) لكن بلوك الحوائط مافيهوش خانة.',
    clauses: [WallClause('٦-٨-١-٣-١', '٦-٨٠'), WallClause('٦-٨-١-٢', '٦-٧٩')],
    status: WallStepStatus.missing,
    assumption: false,
  ),
];
