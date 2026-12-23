import 'eq/eq_node.dart';

// GENERATED from beams-guide.json — do not hand-edit.
// Source: ECP 203/2025 printed headings, read at 400-600 dpi.
// Regenerate with: python3 tools/gen_guides.py --beams <file.json> ...

enum BeamStepStatus { missing, sheetOnly, inApp, assumption }

class BeamClause {
  final String ref;
  final String page;
  const BeamClause(this.ref, this.page);
}

class BeamGuideStep {
  final String key, n, title, check;
  final String? cell, note;
  final List<BeamClause> clauses;
  final BeamStepStatus status;

  /// The law this step applies, as parts, with its clause and page. A step the
  /// guide has no equation for carries none, and the card draws nothing.
  final EqRef? eq;
  const BeamGuideStep({
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.eq,
  });
}

class BeamGap {
  final String title, clause, app, why;
  const BeamGap(this.title, this.clause, this.app, this.why);
}

class BeamMove {
  final String ref, was, now;
  const BeamMove(this.ref, this.was, this.now);
}

const List<String> beamGuideIntro = [
  'الكتاب بيختصر نفسه في متنه: عناوين ص.٤-٩ و٤-١٠ بتطبع خمس مجموعات وبعدها حرف (٤-٢-١-٢-٤-ح)، والإحالة في متن ص.٤-٩ بتطبع أربع مجموعات (٤-٢-١-٢-د، ج، هـ). اللي بيدوّر على البند يلاقي العنوان، مش الاختصار.',
  'الملحق الرابع في آخر الكتاب بيعيد نفس المعادلات بوحدات كجم/سم² وبمعاملات مختلفة — ٠٫٧٥ مكان ٠٫٢٤ — والصيغة اللي فوق هي SI وهي اللي التطبيق بيحسب بيها.',
];
const List<BeamGuideStep> beamGuideSteps = [
  BeamGuideStep(
    key: 'section',
    n: '١',
    title: 'اختيار مقطع الكمرة b × h',
    check: 'b وh داخل الارتفاع المتاح',
    cell: 'أعمدة العرض والعمق',
    note: 'مفيش بند مقروء بيحكم اختيار المقطع — الشيت والتطبيق بياخدوا المُدخل. سايبها بلا رقم.',
    clauses: const [],
    status: BeamStepStatus.missing,
  ),
  BeamGuideStep(
    key: 'cover',
    n: '٢',
    title: 'الغطاء من فئة التعرض',
    check: 'الغطاء الأدنى من جدول ٤-١٣ حسب فئة التعرض',
    cell: 'cov_b',
    note: 'جدول ٤-١٣ تحت البند ٤-٢-٣-٢-ب، ومعاه شكل ٤-٢٤ اللي بيحدد المسافة الصافية الصغرى (٢٫٥(Cc+φ/2) أو b/2).',
    clauses: [BeamClause('جدول ٤-١١', '٤-٦٨'), BeamClause('جدول ٤-١٣', '٤-٧٢')],
    status: BeamStepStatus.sheetOnly,
  ),
  BeamGuideStep(
    key: 'd',
    n: '٣',
    title: 'العمق الفعال d',
    check: 'd = h − الغطاء − قطر الكانة − نصف قطر السيخ',
    cell: 'AY8 = cov_b + d_bs + d_bb/2',
    note: 'حساب مباشر، مش بند.',
    clauses: const [],
    status: BeamStepStatus.inApp,
  ),
  BeamGuideStep(
    key: 'asmin',
    n: '٤',
    title: 'الحد الأدنى للتسليح As,min',
    check: 'نسبة التسليح لا تقل عن ٠٫٣٪ بعد الزيادة (معادلة ٤-٩)',
    cell: 'AS8 = MAX(bm_k1√fcu/fy, bm_k2/fy)·b·d',
    note: 'قاعدة الحد الأدنى للتسليح ساكنة في **الحرف ح تحت ٤-٢-١-٢-٤** ص.٤-١٠، مش بند مستقل — اللي بيدور عليها كبند رقم لوحده مش هيلاقيها.',
    clauses: [BeamClause('٤-٢-١-٢-٤-ح', '٤-١٠')],
    eq: EqRef(
      node: EqSeq([
        EqSym('μ', sub: 'min'),
        EqText(' = 0.225'),
        EqSqrt(EqFrac(EqSym('f', sub: 'cu'), EqSym('f', sub: 'y'))),
        EqText(' ≥ '),
        EqFrac(EqText('1.1'), EqSym('f', sub: 'y')),
      ]),
      ref: '٤-٩',
      page: '٤-١٠',
    ),
    status: BeamStepStatus.sheetOnly,
  ),
  BeamGuideStep(
    key: 'mulim',
    n: '٥',
    title: 'Mu,lim للسطح العلوي',
    check: 'Rmax وμmax حسب رتبة الصلب، وبإعادة توزيع ±١٠٪ الجدول ٤-٢',
    cell: 'AZ8 = K_lim·fcd·b·d_top²/1e6',
    note: 'الشيت مش مرتبط برتبة الصلب: خلية C15 فيها معادلة بحث بتختار الجدول الصح من قائمة fy، وخلية C16 بتساوي ٠٫٨ من C15.',
    clauses: [BeamClause('جدول ٤-١', '٤-٦'), BeamClause('جدول ٤-٢', '٤-٧')],
    status: BeamStepStatus.inApp,
  ),
  BeamGuideStep(
    key: 'md',
    n: '٦',
    title: 'عزم التصميم وقيد muLim',
    check: 'mu ≤ muLim، وإلا القطاع مش كفاية أو إعادة توزيع بشروطها',
    cell: 'من التحليل',
    note:
        'إعادة التوزيع في ص.٤-٧ بشروطها — البند نفسه لسه مش مقروء عند عنوانه.',
    clauses: const [],
    status: BeamStepStatus.inApp,
  ),
  BeamGuideStep(
    key: 'aspos',
    n: '٧',
    title: 'تسليح الشد السفلي As+',
    check: 'As من المعادلة وحسب، مع الحد الأدنى في الخطوة ٤',
    cell: 'AT8 وما بعدها',
    note: 'بند التصميم لعزم الانحناء (٤-٢-١-٢) لسه مش مقروء عند عنوانه، فمفيش رقم هنا.',
    clauses: const [],
    status: BeamStepStatus.inApp,
  ),
  BeamGuideStep(
    key: 'asneg',
    n: '٨',
    title: 'تسليح الشد العلوي عند الأسانيد As−',
    check: 'قطاع بضغط (معادلتا ٤-٦ و٤-٧)',
    cell: 'BA8 / BG8',
    note: 'نفس السبب: ص.٤-٨ مقروءة كصفحة، لكن عنوان البند اللي فوقها مش متأكد منه.',
    clauses: const [],
    status: BeamStepStatus.inApp,
  ),
  BeamGuideStep(
    key: 'flange',
    n: '٩',
    title: 'مقطع T: العرض الفعال bf',
    check: 'bf مش مُشتق؛ لو صفر التصميم مستطيل (أكثر تحفظاً)',
    cell: 'flangeWidth',
    note: 'قاعدة التطبيق، مش بند.',
    clauses: const [],
    status: BeamStepStatus.inApp,
  ),
  BeamGuideStep(
    key: 'shear',
    n: '١٠',
    title: 'القص عند وجه العمود qu = Q/(b·d)',
    check: 'qu من القوة والقطاع',
    cell: 'BL8 = Q، BM8 = qu',
    note: 'حساب مباشر.',
    clauses: const [],
    status: BeamStepStatus.inApp,
  ),
  BeamGuideStep(
    key: 'qcu',
    n: '١١',
    title: 'مقاومة الخرسانة للقص qcu',
    check: 'qcu من معادلة الكود',
    cell: 'qcu بعد التشريح من المعادلة ٤-٣٠ على ص.٤-٢١، وقبل التشريح من المعادلة ٤-٢٩ على ص.٤-١٩',
    note: 'معادلتين مش معادلة واحدة، والقيم في كل واحدة لوحدها. التصميم بياخد اللي بعد التشريح، لأن القص بيحصل بعد ما الخرسانة تتشرخ. والسقف اللي في الخطوة اللي بعدها من نفس الصفحة.',
    clauses: const [],
    eq: EqRef(
      node: EqSeq([
        EqCited(
          EqSeq([
            EqSym('q', sub: 'cu(uncracked)'),
            EqText(' = 0.16'),
            EqSqrt(EqFrac(EqSym('f', sub: 'cu'), EqSym('γ', sub: 'c'))),
            EqText('  N/'),
            EqSym('mm', sup: '2'),
          ]),
          ref: '٤-٢٩',
          page: '٤-١٩',
        ),
        EqCited(
          EqSeq([
            EqSym('q', sub: 'cu(cracked)'),
            EqText(' = 0.12'),
            EqSqrt(EqFrac(EqSym('f', sub: 'cu'), EqSym('γ', sub: 'c'))),
            EqText('  N/'),
            EqSym('mm', sup: '2'),
          ]),
          ref: '٤-٣٠',
          page: '٤-٢١',
        ),
      ]),
      ref: '',
      page: '',
    ),
    status: BeamStepStatus.inApp,
  ),
  BeamGuideStep(
    key: 'stirrups',
    n: '١٢',
    title: 'الكانات: asv وsMax وsReq والتباعد القابل للتنفيذ',
    check: 'الحد الأدنى لنسبة تسليح الكانات: ٠٫٤ مقسومة على fy، أو ٠٫١٥٪ أو ٠٫١٠٪ حسب البند ٤-٤٠. أربع فروع على الأقل لو عرض الجذع ٤٠٠ مم أو أكبر، أو لو العرض أكبر من الارتفاع. والمسافة بين الفروع ٢٥٠ مم أو أقل. والسطر اللي فوق حرف ب بيحدد حد أدنى لمساحة الكانات في المتر، لكن رقمه مش مقروء في النسخة اللي معانا فمش هيتكتب. fy لازم تكون ٤٢٠ أو أقل. المسافة الأفقية بين الكانات الرأسية ٢٠٠ مم أو أقل. والسقف الأعلى لمقاومة تسليح القص ٠٫٢٤ في جذر قسمة fcu على γc.',
    cell: 'BP8',
    note: 'الترقيم اللي كان مكتوب هنا قبل كده — «أقصى مسافة بين الكانات» — اتشال بالكامل. **سقف مقاومة تسليح القص هو معادلة ٤-٣٩**، مطبوعة أعلى ص.٤-٢٣ تحت البند **٤-٢-٢-١-٥ «التسليح الجذعي في الكمرات»** اللي بيبدأ على ص.٤-٢١ ويعدّي على ص.٤-٢٢ (صفحة جسم مافيهاش ولا عنوان). أما **٤-٢-٢-١-٤** فهو بند موجود لكنه بند تاني: «مقاومة صلب التسليح الجذعي الاعتبارية للقص في الكمرات» على ص.٤-٢١، وآخر معادلة فيه ٤-٣٣ — فالسقف مش تحته. والمسافة القصوى بين الكانات هي **٤-٢-٢-١-٦-و ص.٤-٢٣** (٢٠٠ مم). البند ٤-٢-٢-١-٦-ح لسه مش مقروء، والشيت بيستشهد بيه — مش هيتكتب رقمه. **والحد الأدنى للكانات في المتر:** السطر اللي فوق حرف ب بيقول إن الكانات مالهاش تقل عن قيمة معينة في المتر، لكن الرقم في النسخة اللي معانا مش مقروء (سكان ٢٠٠ ppi، مفيش طبقة نص) — فمش هكتب قيمة وأدّعي إنها من الصفحة. التطبيق مابيطبقش البند ده: بياخد حد جدول الشيت ٠٫٤ ÷ fys، يعني ٤١٧ مم²/م عند fys = ٢٤٠، وبيوفر ٥٠٣ مم²/م.',
    clauses: [
      BeamClause('٤-٢-٢-١-٦', '٤-٢٣'),
      BeamClause('٤-٢-٢-١-٦-ب', '٤-٢٣'),
      BeamClause('٤-٢-٢-١-٦-و', '٤-٢٣'),
      BeamClause('٤-٢-٢-١-٥ (٤-٣٩)', '٤-٢٣'),
    ],
    eq: EqRef(
      node: EqSeq([
        EqCited(
          EqSeq([
            EqSym('μ', sub: 'min'),
            EqText(' = '),
            EqFrac(EqText('0.4'), EqSym('f', sub: 'y')),
          ]),
          ref: '٤-٤٠',
          page: '٤-٢٣',
        ),
        EqCited(
          EqSeq([
            EqSym('q', sub: 'sub'),
            EqText(' ≤ 0.24'),
            EqSqrt(EqFrac(EqSym('f', sub: 'cu'), EqSym('γ', sub: 'c'))),
            EqText('  N/'),
            EqSym('mm', sup: '2'),
          ]),
          ref: '٤-٣٩',
          page: '٤-٢٣',
        ),
        EqCited(
          EqSeq([
            EqSym('q', sub: 'su'),
            EqText(' = '),
            EqSym('q', sub: 'u'),
            EqText(' − '),
            EqSym('q', sub: 'cu(cracked)'),
          ]),
          ref: '٤-٣٣',
          page: '٤-٢١',
        ),
      ]),
      ref: '',
      page: '',
    ),
    status: BeamStepStatus.inApp,
  ),
  BeamGuideStep(
    key: 'torsion',
    n: '١٣',
    title: 'اللي: qu_tu مقابل qu,max، وكانات اللي، والتسليح الطولي',
    check: '٤-٢-٣-١ إلى ٤-٢-٣-٥: معادلات ٤-٥٧ إلى ٤-٦٥-ب، وجدولا ٤-٥ و٤-٦',
    cell: 'CH8 وما حولها',
    note: 'التطبيق فيه torsionKnm جزئي: القوة موجودة، وفحص المقاومة والكانات مش منفّذ.',
    clauses: [BeamClause('٤-٢-٣', '٤-٤٣'), BeamClause('٤-٢-٣-١', '٤-٤٣')],
    status: BeamStepStatus.missing,
  ),
  BeamGuideStep(
    key: 'deflection',
    n: '١٤',
    title: 'الترخيم: قيد العمق للباع',
    check: 'قيد L/d حسب الجدول، والترخيم الكامل ٤-٧٠ إلى ٤-٧٩',
    cell: '—',
    note: 'مش منفّذ خالص. الشيت بيقيد L/d (C686 إلى C693) وبيكتب «احسب الترخيم بدقة» فوق fy 500.',
    clauses: [
      BeamClause('٤-٣-١-١-١', '٤-٦١'),
      BeamClause('٤-٣-١-١-٢', '٤-٦٢'),
      BeamClause('٤-٣-١-١-٣', '٤-٦٣'),
      BeamClause('٤-٣-١-٢', '٤-٦٣'),
    ],
    eq: EqRef(
      node: EqSeq([
        EqCited(
          EqSeq([EqFrac(EqSym('L'), EqText('250'))]),
          ref: '٤-٧٤',
          page: '٤-٦٣',
        ),
        EqCited(
          EqSeq([EqFrac(EqSym('L'), EqText('450'))]),
          ref: '٤-٧٥',
          page: '٤-٦٣',
        ),
        EqCited(
          EqSeq([EqFrac(EqSym('L'), EqText('360'))]),
          ref: '٤-٧٦',
          page: '٤-٦٣',
        ),
      ]),
      ref: '',
      page: '',
    ),
    status: BeamStepStatus.missing,
  ),
  BeamGuideStep(
    key: 'fire',
    n: '١٥',
    title: 'الحريق: الغطاء والسمك حسب المدة',
    check: 'الغطاء والسمك الأدنى حسب مدة المقاومة للحريق',
    cell: 'firePeriodHours, fireLine',
    note: '',
    clauses: [
      BeamClause('جدول ٢-٢٦', '٢-٣٩'),
      BeamClause('٢-٤-٤-٣-٢-٢', '٢-٤٠'),
    ],
    status: BeamStepStatus.sheetOnly,
  ),
  BeamGuideStep(
    key: 'detailing',
    n: '١٦',
    title: 'تفاصيل التسليح: التباعد الصافي، القطر الأدنى، عدد الأسياخ في العرض',
    check: 'المسافة الصافية الدنيا بتتحدد بتلاتة رموز. a هو الأكبر من: القطر المكافئ للحزمة، أو مرة ونصف المقاس الاعتباري الأكبر للركام، أو المقاس الاعتباري الأكبر للركام زائد ١٥ مم. b هو الأكبر من: قطر أكبر سيخ، أو القطر المكافئ، أو مرة ونصف المقاس الاعتباري الأكبر للركام. وc هو الغطاء الخرساني من جدول ٤-١٣.',
    cell: '—',
    note: 'مش منفّذ، **ومش ممكن يتحسب** قبل ما يبقى فيه مُدخل للمقاس الاعتباري الأكبر للركام في المم — التطبيق عنده نوع ركام للغطاء بس. والقطر الأدنى للمسياخ لسه مش مقروء عند عنوانه.',
    clauses: [BeamClause('٧-٣-٣-١', '٧-٦'), BeamClause('٧-٣-٣-٢', '٧-٧')],
    status: BeamStepStatus.missing,
  ),
  BeamGuideStep(
    key: 'anchorage',
    n: '١٧',
    title: 'الطول الفعال والتثبيت والقطع',
    check: 'طول التماسك من معادلتي ٤-٦٦ و٤-٦٧ وجدولي ٤-٧ و٤-٨؛ وطول التراكب يساوي طول التماسك نفسه؛ والتوقف للعزوم الموجبة والسالبة',
    cell: 'devLen (مكتوب بالإيد ٨٠٠ للتراكب)',
    note: '`devLen` في المحرك **مش طول تماسك**: بيحسب طول سيخ الكانة ويستخدمه في الوزن. الاسم مضلل.',
    clauses: [
      BeamClause('٤-٢-٥-١', '٤-٥٠'),
      BeamClause('٤-٢-٥-٤-١', '٤-٥٧'),
      BeamClause('٤-٢-٥-٣', '٤-٥٤'),
      BeamClause('٤-٢-٥-٣-١', '٤-٥٦'),
      BeamClause('٤-٢-٥-٣-٢', '٤-٥٦'),
      BeamClause('٤-٢-٥-٢', '٤-٥٣'),
    ],
    status: BeamStepStatus.missing,
  ),
  BeamGuideStep(
    key: 'governing',
    n: '١٨',
    title: 'الحاكم: أي شرط حكم وترتيب البحث',
    check: 'عمق ← عرض ← كانات',
    cell: 'governing, governingKey',
    note: 'قاعدة تطبيق، مش بند كود — ولازم تبان مختلفة على الشاشة.',
    clauses: const [],
    status: BeamStepStatus.assumption,
  ),
  BeamGuideStep(
    key: 'verify',
    n: '١٩',
    title: 'التحقق النهائي: القطاع سليم مع كل الفحوص',
    check: 'كل فحص من بنوده، والتجميع بتاعه',
    cell: 'flexureOk, shearOk, fireLine',
    note: 'قاعدة تطبيق.',
    clauses: const [],
    status: BeamStepStatus.assumption,
  ),
];
const List<BeamGap> beamGuideGaps = [
  BeamGap(
    'الترخيم',
    '٤-٣-١-١-١ إلى ٤-٣-١-٢، ص.٤-٦١ إلى ٤-٦٣',
    'مش منفّذ',
    'المحرك مابيحسبش I_e ولا الترخيم الكلي ولا يقارنه بالحدود ٤-٧٤ إلى ٤-٧٩.',
  ),
  BeamGap(
    'طول التماسك والتراكب L_d',
    '٤-٢-٥-١ ص.٤-٥٠ و٤-٢-٥-٤-١ ص.٤-٥٧',
    'مش منفّذ',
    '`devLen` طول كانة مش طول تماسك، والشيت حاطط التراكب ٨٠٠ مم بالإيد.',
  ),
  BeamGap(
    'نقاط توقف الأسياخ',
    '٤-٢-٥-٣ و٤-٢-٥-٣-١ و٤-٢-٥-٣-٢، ص.٤-٥٤ إلى ٤-٥٦',
    'مش منفّذ',
    'مفيش فحص لامتداد التوقف للعزم السالب أو الموجب.',
  ),
  BeamGap(
    'تثبيت صلب تسليح القص',
    '٤-٢-٥-٢-أ، ص.٤-٥٣',
    'مش منفّذ',
    'طول تثبيت الكانة = طول التماسك، ومفيش فحص ليه في المحرك خالص.',
  ),
  BeamGap(
    'عرض الشرخ',
    'الباب الرابع ٤-٣-٢ — لسه مش مقروء عند عنوانه',
    'مش منفّذ',
    'مفيش حساب لعرض الشرخ ولا مقارنة بالحد.',
  ),
  BeamGap(
    'الحد الأدنى للكانات في المتر',
    '٤-٢-٢-١-٦ ص.٤-٢٣ — السطر اللي فوق حرف ب',
    'مش منفّذ كبند',
    'الرقم مش مقروء في النسخة اللي معانا، فمفيش قيمة مؤكدة تتكتب. التطبيق بيستخدم حد جدول الشيت ٠٫٤ ÷ fys (٤١٧ مم²/م عند fys = ٢٤٠) وبيوفر ٥٠٣ مم²/م.',
  ),
  BeamGap(
    'التباعد الصافي الأدنى',
    '٧-٣-٣-١، ص.٧-٦',
    'مش منفّذ ومش قابل للتنفيذ',
    'الحد الأدنى بيتحدد بـ ١٫٥× المقاس الاعتباري الأكبر للركام، والتطبيق ماعندوش المُدخل ده في المم.',
  ),
];
const List<BeamMove> beamGuideMoves = [
  BeamMove('٤-٢-٥-٢', '«الارتكاز»', '«تثبيت صلب تسليح القص» ص.٤-٥٣'),
  BeamMove(
    '٤-٢-٥-٣',
    '«الكانات»',
    '«توقف أسياخ التسليح المعرضة لعزوم انحناء» ص.٤-٥٤',
  ),
  BeamMove(
    '٤-٢-٥-٢-٤-١-ب',
    'رقم التراكب اللي كان في الشيت',
    '٤-٢-٥-٤-١-ب ص.٤-٥٧',
  ),
  BeamMove('٤-٣-١-١', 'الترخيم', '٤-٣-١-١-١ ص.٤-٦١'),
  BeamMove('٤-٢-١-٣', 'ص.٤-١٢', 'ص.٤-١١'),
  BeamMove(
    '٤-٢-١-٢-٤-ح',
    'بند مستقل للحد الأدنى للتسليح',
    'حرف ح تحت ٤-٢-١-٢-٤ ص.٤-١٠',
  ),
  BeamMove(
    '٤-٢-٢-١-٤',
    'كان مكتوب إنه سقف مقاومة تسليح القص ص.٤-٢١',
    'السقف معادلة ٤-٣٩ أعلى ص.٤-٢٣ تحت ٤-٢-٢-١-٥ «التسليح الجذعي في الكمرات» (ص.٤-٢١ ← ٤-٢٢ ← ٤-٢٣)؛ و٤-٢-٢-١-٤ بند تاني على ص.٤-٢١، آخر معادلة فيه ٤-٣٣',
  ),
  BeamMove('٤-٢-٥-٣-٢ حرف د', 'د', 'ح (البند الرابع)'),
];
const List<String> beamGuideNotRead = [
  '٤-٢-١-٢',
  '٤-٢-١-٢-٦',
  '٤-٢-٢-١-١',
  '٤-٢-٢-١-٢',
  '٤-٢-٢-١-٣',
  '٤-٢-٢-٢',
  '٤-٢-٢-٧-١',
  '٤-٢-٤-١',
  '٤-٢-٤-٢-٣-١',
  '٤-٣-٢',
  '٤-٢-٢-١-٦-ح',
];
