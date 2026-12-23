import 'eq/eq_node.dart';

// GENERATED from slabs-guide.json - do not hand-edit.
// Source: ECP 203/2025 printed headings, read at 400-600 dpi.
// Regenerate with: python3 tools/gen_guides.py --slabs <file.json>

enum SlabStepStatus { missing, inApp }

class SlabClause {
  final String ref;
  final String page;
  const SlabClause(this.ref, this.page);
}

class SlabGuideStep {
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<SlabClause> clauses;
  final SlabStepStatus status;
  final bool assumption;
  final EqRef? eq;
  const SlabGuideStep({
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

class SlabGap {
  final String title, clause, app, why;
  const SlabGap(this.title, this.clause, this.app, this.why);
}

class SlabMove {
  final String ref, was, now;
  const SlabMove(this.ref, this.was, this.now);
}

const List<String> slabGuideIntro = [
  'البلاطة المصمتة بتتصمم على شريحة عرضها متر. الاتجاه الواحد لو البحر الأكبر على الأصغر ٢ أو أكتر، والاتجاهين لو أقل من ٢.',
  'السمك في الاتجاه الواحد مدخل بيكتبه المستخدم ومش بيتحقق من الحد الأدنى المطبوع، وفي الاتجاهين بيتحسب من المعادلة ٤-٨٢.',
  'أرقام الصفحات من الفوتر المطبوع لكل صفحة، والبنود من عنوانها المطبوع.',
];
const List<SlabGuideStep> slabGuideSteps = [
  SlabGuideStep(
    key: 'type',
    n: '١',
    title: 'نوع البلاطة',
    check: 'لو النسبة أقل من ٢ تبقى اتجاهين، والتطبيق بيقف عندها ومش بيصممها',
    cell: 'نسبة البحرين L / S',
    note: 'التعريف المطبوع بيقول إن المستطيلة المرتكدة على حوافها الأربع تسري عليها قواعد الاتجاه الواحد لو نسبة المستطيلية r زادت على ٢، وده نفس الحد اللي التطبيق بيستخدمه في الاتجاه التاني.',
    clauses: [SlabClause('٦-٢-١-٢', '٦-٤'), SlabClause('٦-٢-١-٣', '٦-٧')],
    status: SlabStepStatus.inApp,
  ),
  SlabGuideStep(
    key: 'tmin',
    n: '٢',
    title: 'السمك الأدنى للاتجاه الواحد',
    check: 't مش أقل من أكبر قيمة بين ١٠٠ مم وقيمة المعادلة ٤-٨٢',
    cell: 't',
    note: 'السمك في التطبيق مدخل بيكتبه المستخدم، ومفيش خطوة بتقارنه بالحد الأدنى المطبوع. والبند بيسمح بالاستغناء عن حساب الترخيم لو السمك مش أقل من قيم جدول ٤-١٠، والجدول ده أرقامه نسبة بحر إلى عمق كلي مش L/30 وL/35 و⁦L/40⁩.',
    clauses: [SlabClause('٦-٢-١-٢-١', '٦-٤'), SlabClause('جدول ٤-١٠', '٤-٦٥')],
    eq: EqRef(
      node: EqSeq([
        EqSym('t', sub: 'min'),
        EqText(' = '),
        EqFrac(EqSym('L'), EqText('30')),
        EqText('   |   '),
        EqSym('L'),
        EqText(' = البحر الفعال'),
      ]),
      ref: '٦-٢-١-٢-١',
      page: '٦-٤',
    ),
    status: SlabStepStatus.missing,
  ),
  SlabGuideStep(
    key: 't2w',
    n: '٣',
    title: 'السمك في الاتجاهين',
    check: 't مش أقل من أكبر من ١٠٠ مم ومن قيمة المعادلة ٤-٨٢',
    cell: 't',
    note: 'المعادلة بتشتغل بشرط بحور أقل من ٦ متر وحمل حي لا يزيد على ٥ كن/م² وعناصر غير إنشائية لا تتأثر بالترخيم. التطبيق بيستخدم المعادلة ويقرّب السمك لعشرة مم فوقها.',
    clauses: [SlabClause('٤-٣-١-٢-٤', '٤-٦٦'), SlabClause('[٤-٨٢]', '٤-٦٦')],
    eq: EqRef(
      node: EqSeq([
        EqSym('t'),
        EqText(' = '),
        EqFrac(
          EqSeq([
            EqSym('a'),
            EqText('(0.85 + '),
            EqFrac(EqSym('f', sub: 'y'), EqText('1600')),
            EqText(')'),
          ]),
          EqSeq([
            EqText('15 + '),
            EqFrac(EqText('25'), EqFrac(EqSym('b'), EqSym('a'))),
            EqText(' + 10 '),
            EqSym('β', sub: 'p'),
          ]),
        ),
      ]),
      ref: '٤-٨٢',
      page: '٤-٦٦',
    ),
    status: SlabStepStatus.inApp,
  ),
  SlabGuideStep(
    key: 'mom1',
    n: '٤',
    title: 'عزوم البلاطة المستمرة',
    check: 'المقام ٨ أو ١٠ أو ١٢ للموجب، و١٠ أو ١٢ للسالب، و٢٤ للطرف الحر',
    cell: 'موجب وسالب',
    note: 'البند بيقبل تحليل البلاطة ككمرة مستمرة على كراكيز جاسئة حرة الدوران، بشرط ضمان وضع تسليح العزوم السالبة في مكانه أثناء الصب. والشكل ٦-٢ بيرسم توزيع العزوم على البحور المتساوية.',
    clauses: [
      SlabClause('٦-٤-ب', '٦-٦'),
      SlabClause('٦-٤-ج', '٦-٦'),
      SlabClause('٦-٤-د', '٦-٦'),
      SlabClause('شكل ٦-٢', '٦-٦'),
    ],
    eq: EqRef(
      node: EqSeq([
        EqSym('M'),
        EqText(' = + '),
        EqFrac(EqSeq([EqSym('w'), EqSym('l', sup: '2')]), EqText('10')),
        EqBrk(),
        EqSym('M'),
        EqText(' = − '),
        EqFrac(EqSeq([EqSym('w'), EqSym('l', sup: '2')]), EqText('8')),
      ]),
      ref: '٦-٤-ب / ج',
      page: '٦-٦',
    ),
    status: SlabStepStatus.inApp,
  ),
  SlabGuideStep(
    key: 'mmin',
    n: '٥',
    title: 'عزم منتصف البحر عند حمل حي ثقيل',
    check: 'لو الحمل الحي أكبر من ضعف الميت يتحسب عزم سالب في منتصف البحر',
    cell: 'mMinTop',
    note: 'البند بيقول العزوم السالبة في منتصف البحور تتحسب عند الأحمال الحية الثقيلة، وفي الصب الميلبي يُسمح بتخفيضها للنصف لأن الكمرات بتساعد في مقاومة الانحناء.',
    clauses: [SlabClause('[٦-٥]', '٦-٦')],
    eq: EqRef(
      node: EqSeq([
        EqSym('M', sub: 'min'),
        EqText(' = '),
        EqFrac(
          EqSeq([EqText('(g − p/2) '), EqSym('l', sup: '2')]),
          EqText('24'),
        ),
      ]),
      ref: '٦-٥',
      page: '٦-٦',
    ),
    status: SlabStepStatus.inApp,
  ),
  SlabGuideStep(
    key: 'd',
    n: '٦',
    title: 'العمق الفعّال',
    check: 'd = t − الغطاء − نصف القطر، وd1 = d − القطر',
    cell: 'd و d1',
    note: 'd1 هو العمق اللي البند بيستخدمه في حد أدنى التسليح، وهو أرضية الشيت نفسه.',
    clauses: const [],
    eq: EqRef(
      node: EqSeq([
        EqSym('d'),
        EqText(' = '),
        EqSym('t'),
        EqText(' − cover − '),
        EqFrac(EqSym('d', sub: 'b'), EqText('2')),
        EqBrk(),
        EqSym('d', sub: '1'),
        EqText(' = '),
        EqSym('d'),
        EqText(' − '),
        EqSym('d', sub: 'b'),
      ]),
      ref: '—',
      page: '—',
    ),
    status: SlabStepStatus.inApp,
  ),
  SlabGuideStep(
    key: 'asmin',
    n: '٧',
    title: 'الحد الأدنى للتسليح',
    check: 'نسبة لا تقل عن 0.6/fy من مساحة القطاع الخرساني الفعلي ⁦Ac⁩، ولا عن ٠٫١٥٪ أو ٠٫١٨٪',
    cell: 'Asmin',
    note: 'البند بيسميها «مساحة القطاع الخرساني الفعلي Ac»، يعني في شريحة عرضها متر: ألف في السمك. والصلب الطري العادي حدوده ٠٫٢٥٪، والنتوءات عالية المقاومة ٠٫١٥٪ عند fcu من 30 وأقل، و٠٫١٨٪ عند fcu من 40 وأعلى.',
    clauses: [SlabClause('٦-٢-١-٢-٣', '٦-٦')],
    eq: EqRef(
      node: EqSeq([
        EqSym('A', sub: 's,min'),
        EqText(' ≥ '),
        EqFrac(EqText('0.6'), EqSym('f', sub: 'y')),
        EqSym('A', sub: 'c'),
        EqText('   |   '),
        EqSym('A', sub: 'c'),
        EqText(' = 1000 · t'),
      ]),
      ref: '٦-٢-١-٢-٣',
      page: '٦-٦',
    ),
    status: SlabStepStatus.inApp,
  ),
  SlabGuideStep(
    key: 'shear',
    n: '٨',
    title: 'القص',
    check: 'q = Q على ⁦b·d⁩، وq_cu = ٠٫١٦ في جذر نسبة fcu لـ⁦γc⁩، والحكم إن q ما يعديش ⁦q_cu⁩.',
    cell: 'q و q_cu',
    note: 'الباب السادس ما بيطبعش بند قص للبلاطات المصمتة: عيلة ٦-٢-١-٢ بتقف عند ٦-٢-١-٢-٣ التسليح. فالفحص جاي من بند القص العام في الباب الرابع: ٤-٢-٢-١-٤-أ ص.٤-٢١ بيقول إنه لو q_u عدّى q_cu غير المتشققة المحسوبة بالمعادلة ٤-٢٩، يبقى تسليح القص بقى ضروري. والبلاطة مالهاش تسليح قص، فمعنى البند إن الحكم كله هو q مش أكتر من q_cu والتصليح الوحيد زيادة السمك.\n\nالتطبيق بيعمل نفس الحكم: q مش أكتر من ٠٫١٦ في جذر نسبة fcu لـ⁦γc⁩، وهو اللي بيقوله البند.',
    clauses: [
      SlabClause(
        '٤-٢-٢-١-٤-أ (لو q_u عدّى q_cu غير المتشققة يبقى تسليح القص لازم)',
        '٤-٢١',
      ),
      SlabClause('معادلة ٤-٢٩ (مقاومة الخرسانة غير المتشققة)', '٤-٢٠'),
    ],
    status: SlabStepStatus.inApp,
  ),
  SlabGuideStep(
    key: 'defl',
    n: '٩',
    title: 'الترخيم',
    check: 'الترخيم بيتحكم فيه السمك، ومفيش حساب ترخيم تاني في التطبيق',
    cell: '—',
    note: 'السمك هو اللي بيحكم على الترخيم في الاتجاهين، والاتجاه الواحد بيمشي على حد السمك الأدنى. جدول ٤-١٠ بيقيس نسبة البحر إلى العمق الكلي، والاتجاه الواحد في التطبيق مش بيتحقق منه.',
    clauses: [SlabClause('جدول ٤-١٠', '٤-٦٥'), SlabClause('٤-٣-١-٢-٤', '٤-٦٦')],
    status: SlabStepStatus.inApp,
  ),
  SlabGuideStep(
    key: 'ab',
    n: '١٠',
    title: 'نصيب كل اتجاه في الاتجاهين',
    check: 'α = ٠٫٥r − ٠٫١٥، وβ = ٠٫٣٥ على مربع r',
    cell: 'α و β',
    note: 'الجدول والمعدلتين بيتفقوا عند r يساوي ١ و١٫٥، وعند ٢ الجدول بيدي ٠٫٠٨ والمعدلة ٠٫٠٨٧٥، فالفرق تقريب في الجدول.',
    clauses: [SlabClause('[٦-٨]', '٦-٨'), SlabClause('جدول ٦-٧', '٦-٨')],
    eq: EqRef(
      node: EqSeq([
        EqSym('α'),
        EqText(' = 0.5 '),
        EqSym('r'),
        EqText(' − 0.15'),
        EqBrk(),
        EqSym('β'),
        EqText(' = '),
        EqFrac(EqText('0.35'), EqSym('r', sup: '2')),
      ]),
      ref: '٦-٨',
      page: '٦-٨',
    ),
    status: SlabStepStatus.inApp,
  ),
  SlabGuideStep(
    key: 'plate',
    n: '١١',
    title: 'جدول معاملات البلاطة',
    check: 'التطبيق بياخد أكبر عزم من مسار الكود ومن مسار الجدول',
    cell: 'β− و β+ للبحرين',
    note: 'التطبيق بياخد أكبر عزم من مسارين: مسار الكود ومسار جدول الشيت. مسار الكود عنده جدول معاملاته بنفسه: جدول ٦-١ ص.٦-٨ بيدي r من ١٫٠ لـ٢٫٠ بخطوة ٠٫١، وα من ٠٫٣٥ لـ٠٫٨٥، وβ من ٠٫٣٥ لـ٠٫٠٨ — وده للطريقة المبسطة في ٦-٢-١-٣-٣، والكود بيدي المعادلة ٦-٨ بديل عنه. وص.٦-٩ بيحوّل للأحمال الحية الأكبر من ٥ ك.ن/م² على جدول تاني (جدول ٦-٣) لسه ما اتقرأش.\n\nومسار الجدول مختلف: ٩ حالات استمرارية × ٤ معاملات، ومكتوب في رأس الملف نفسه إن مصدره غير معرّف في ECP 203-2025 — فالمقارنة بين مسار الكود (⁦α⁩ و ⁦β⁩ من المعادلة ٦-٨) ومسار جدول مصدره مش معروف.',
    clauses: [
      SlabClause(
        '٦-٢-١-٣-٣ (الطريقة المبسطة لعزوم البلاطات ذات الاتجاهين)',
        '٦-٨',
      ),
      SlabClause('جدول ٦-١ (α و β حسب نسبة المستطيلية r)', '٦-٨'),
      SlabClause('معادلة ٦-٨ (α = 0.5r − 0.15 و β = 0.35/r²)', '٦-٨'),
    ],
    status: SlabStepStatus.missing,
  ),
  SlabGuideStep(
    key: 'ribbed',
    n: '١٢',
    title: 'البلاطات المعصبة والمسطحة',
    check: 'البلاطة المصمتة بس هي اللي بتتصمم في التطبيق.',
    cell: '—',
    note: 'الباب السادس بيحط المعصبة والمسطحة في بندين لوحدهم: ٦-٢-٢ للبلاطات ذات الأعصاب والقوالب المفرغة، و٦-٢-٥ للبلاطات المسطحة اللاكمرية. في المعصبة القوالب المفرغة ما تتحسبش إنشائياً، وشكل ٦-٤ بيحدد التباعد بين الأعصاب بحد أقصى ٧٠٠ مم، وعرض العصب ما يقلش عن ١٠٠ مم أو ثلث العمق أيهما أكبر، وصافي عرض البلوك ما يقلش عن ٥٠ مم أو عشر التباعد أيهما أكبر. وفي المسطحة البلاطة بترتكز على أعمدة من غير كمرات، بسقوط في البلاطة أو من غيره، ولها تحليلها الخاص بالإطار المكافئ وبند السقوط في ص.٦-١٩. التطبيق ماشي على البلاطة المصمتة بس، فالاتنين بره الحساب، والفرق مش اسم: كل واحد له حد أدنى للسمك من جدول ٦-٦ في ص.٦-١٨ وهندسة مالهاش مقابل في شاشة البلاطة المصمتة.',
    clauses: [
      SlabClause('٦-٢-٢ (البلاطات ذات الأعصاب والقوالب المفرغة)', '٦-١٤'),
      SlabClause('٦-٢-٥ (البلاطات المسطحة اللاكمرية)', '٦-١٦'),
    ],
    status: SlabStepStatus.missing,
  ),
  SlabGuideStep(
    key: 'det',
    n: '١٣',
    title: 'تفاصيل تسليح البلاطة',
    check: 'تباعد مش أكتر من ٢٠٠ مم، توزيع مش أقل من خُمس الرئيسي وبأربعة أسياخ في المتر على الأقل، وشبكة علوية لسمك أكبر من ١٦٠ مم',
    cell: 'التباعد والتوزيع والشبكة',
    note: 'البند ٦-٢-١-٢-٣ «التسليح» بيبدأ في ص.٦-٦ بحد أدنى التسليح، وبيكمل في ص.٦-٧ ببنود من ٢ لـ ٩: تمديد نصف التسليح الرئيسي عند خمس البحر الخالص، وتباعد لا يزيد على ٢٠٠ مم في مناطق العزوم، وتوزيع عمودي لا يقل عن خُمس مقطع التسليح الرئيسي وبأربعة أسياخ في المتر على الأقل، وأقطار ٦ مم للرئيسي و٨ مم للمكسيحة، وشبكة علوية في البلاطات اللي سمكها أكبر من ١٦٠ مم بنسبة لا تقل عن ٢٠٪ وبحد أدنى ٨٨٥ مم٢ لكل متر. التطبيق مابيتحققش من البنود دي.\n\nوللبلاطات ذات الاتجاهين بند تفاصيل تاني، ٦-٢-١-٣-٦ ص.٦-٩: أكبر مسافة بين أسياخ التسليح الرئيسي في مناطق العزوم ٢٠٠ مم، والتسليح الثانوي ما يقلش عن ربع الرئيسي، والعدد في مناطق العزوم ٥ أسياخ في المتر على الأقل. ومعادلة ٦-٩ بتدي عزم الاتصال بين بلاطتين من مجموع عزم كل بلاطة مضروب في بحرها على مجموع البحرين. التطبيق ما بيفحصش ولا واحدة منهم.',
    clauses: [SlabClause('٦-٢-١-٢-٣', '٦-٦ و ٦-٧')],
    status: SlabStepStatus.missing,
  ),
];
const List<SlabGap> slabGuideGaps = [];
const List<SlabMove> slabGuideMoves = [];
const List<String> slabGuideNotRead = [];
