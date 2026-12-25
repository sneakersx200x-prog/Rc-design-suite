import 'eq/eq_node.dart';

// GENERATED from stairs-guide.json - do not hand-edit.
// Source: ECP 203/2025 where a clause was read, the 2013 stair reference where
// it was not, and the building code 119/2008 where the limit is its own.
// Regenerate with: python3 tools/gen_guides.py --stairs <file.json>

enum StairStepStatus { missing, sheetOnly, partial, inApp, assumption, notRead }

class StairClause {
  final String ref;
  final String page;
  const StairClause(this.ref, this.page);
}

class StairGuideStep {
  final String id;
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<StairClause> clauses;
  final StairStepStatus status;
  final EqRef? eq;
  const StairGuideStep({
    this.id = '',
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

class StairGap {
  final String title, clause, app, why;
  const StairGap(this.title, this.clause, this.app, this.why);
}

class StairMove {
  final String ref, was, now;
  const StairMove(this.ref, this.was, this.now);
}

const List<String> stairGuideIntro = [
  'الباب السادس في الطبعة اللي عندنا مفيهوش بند للسلم. اتأكد من فهرسه ومن الباب الرابع. فالقلبة بتتصمم كبلاطة صلبة باتجاه واحد بالقياس على ٦-٢-١-١-١ و٦-٢-١-٢ و٦-٢-١-٣، والخطوات اللي تحت بتقول البند اللي بتحكمها واللي مش موجود.',
  'المذكرة (٢٧٩ صفحة، ٢٠١٣) بتسمح بتلات قيم مخالفة لكود البناء ١١٩/٢٠٠٨: ناهض ١٨ سم، نائمة ٢٦ سم، عرض قلبة ١٢٠ سم. التلاتة مرفوضين في التطبيق قبل التصميم، والخطوة ١ و٢ و٤ بتقول ليه.',
  'كل خطوة عليها حالتها: منفّذ، أو جزئي، أو ناقص. واللي ناقص بيقول ناقص، مش بيدّعي رقم.',
];
const List<StairGuideStep> stairGuideSteps = [
  StairGuideStep(
    id: 'STAIR-01',
    key: 'riserGoing',
    n: '١',
    title: 'الناهض والنائمة',
    check: 'الناهض ١٧٠ مم على الأكثر، والنائمة ٢٧٠ مم على الأقل',
    cell: 'R و G',
    note: 'نسختان ويب متفقين على الجدول ومختلفين على رقم المادة، ومفيش صفحة جريدة. فالمصدر بيتكتب SECONDARY. المذكرة بتسمح بـ R = ١٨ و G = ٢٦ (ص.٣) والاتنين مرفوضين: ١٨ أكبر من ١٧، و٢٦ أصغر من ٢٧.',
    clauses: [
      StairClause('كود البناء 119/2008', 'المادة غير مؤكدة (100 ضد 103/104)'),
    ],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-02',
    key: 'comfort',
    n: '٢',
    title: 'قاعدة الراحة 2R + T',
    check: 'المجموع بين ٦٠٠ و٦٤٠ مم',
    cell: '2R+T',
    note: 'مش في اللائحة — لا في الجدول ولا في المتن. قاعدة تقليد، فبتتعرض كملاحظة على الشاشة ومش كامتثال. سلمه: 2×167 + 297 = 631، جوه المدى.',
    clauses: const [],
    status: StairStepStatus.assumption,
  ),
  StairGuideStep(
    id: 'STAIR-03',
    key: 'flightLimits',
    n: '٣',
    title: 'عدد الدرجات المتوالية وصافي الارتفاع',
    check: 'أقصى ١٤ درجة متوالية، وصافي الارتفاع ٢١٠٠ مم على الأقل',
    cell: 'عدد القوائم',
    note: 'صافي الارتفاع بيتقاس من خط الأنف للقلبة اللي فوق، ومعاه تشطيب الدرجة وسماكة البسطة. التلات قلبات بتتفحص على بعضها لأن القلبة التالتة بتعدي فوق الأولى.',
    clauses: [StairClause('كود البناء 119/2008', 'المادة غير مؤكدة')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-04',
    key: 'width',
    n: '٤',
    title: 'عرض القلبة',
    check: '١١٠٠ مم لو الوحدات ٤ أو أقل، و١٣٠٠ لو أكتر',
    cell: 'العرض',
    note: 'المذكرة بتقول ≥ ١٢٠٠ (ص.٤) وده مخالف فوق ٤ وحدات. عدد الوحدات بالدور مدخل، ومن غيره الشرط بيفضل REVIEW مش PASS.',
    clauses: [StairClause('كود البناء 119/2008', 'المادة غير مؤكدة')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-05',
    key: 'balustrade',
    n: '٥',
    title: 'ارتفاع الكوبستة',
    check: '٩٠٠ مم على الأقل',
    cell: '—',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) المدخل مش موجود في التطبيق. مدخل ناقص يفضل ناقص: مفيش ٩٠٠ كقيمة افتراضية، والحالة INPUT BLOCKED.',
    clauses: [StairClause('كود البناء 119/2008', 'المادة غير مؤكدة')],
    status: StairStepStatus.missing,
  ),
  StairGuideStep(
    id: 'STAIR-06',
    key: 'thickness',
    n: '٦',
    title: 'سماكة البلاطة المائلة',
    check: 'نسب الكود ٣٠ و٣٥ و٤٠ من البحر، والكابولي ١٠',
    cell: 'ts',
    note: 'الكود بيدي ٣٠/٣٥/٤٠، والمذكرة بتدي ٢٥/٣٠/٣٦ و«٢٥» مرجّح إنها نسبة بحر/عمق من جدول ٤-١٠ اتقريت كسماكة. أقل سماكة مطلقة ٨٠ مم ساكن و١٢٠ مم متحرك.',
    clauses: [
      StairClause('6-2-1-3-2', 'ص.6-7'),
      StairClause('6-2-1-2-1', 'ص.6-4'),
    ],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-07',
    key: 'selfWeight',
    n: '٧',
    title: 'الوزن الذاتي',
    check: 'السماكة مقسومة على جيب تمام الميل، زائد نصف الناهض',
    cell: 'w',
    note: 'طريقة المذكرة t_s + 70 (ص.٢٧) تقريب صالح لقائمة ١٤٠ بس، وبتتعرض جنب طريقتنا للمقارنة مع تعليق. على ٣٠٠/١٧٥ بتدي ٢٢٠ مم، وطريقتنا ٢٦١ مم.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-08',
    key: 'liveLoad',
    n: '٨',
    title: 'الحمل الحي',
    check: 'على المسقط الأفقي، من غير معامل الميل',
    cell: 'L.L',
    note: 'المذكرة بتضرب في cosθ (أقل ١٣.٦٪ على ٣٠°). مرفوض: تقليل الحمل مش بيتاخد من غير نص صريح، والحمل الحي بيتحسب على المسقط الأفقي.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-09',
    key: 'factors',
    n: '٩',
    title: 'معاملات الأحمال',
    check: '١٫٤ للميت و١٫٦ للحي',
    cell: 'wu',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) معادلة ٣-١. المذكرة بتستخدم ١.٥ في المنشوري (ص.١٨٢) و١.٤/١.٤ مع حالة ٠.٩D في Spring (ص.١٣٠) — التطبيق بيمشي على معامل الكود.',
    clauses: [StairClause('3-2-1-1-3', 'ص.3-2')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-10',
    key: 'moment',
    n: '١٠',
    title: 'العزم والمقطع',
    check: 'الحمل في البحر تربيع على ٨، والمقطع بياخد العزم في جيب تمام الميل',
    cell: 'Mu',
    note: 'الكابولي M = wL²/2. مفيش بند سلم، فده بالقياس على بند البلاطة.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-11',
    key: 'mainSteel',
    n: '١١',
    title: 'الحديد الأساسي',
    check: 'القطاع المستطيل بمعاملات الكود',
    cell: 'As',
    note: 'نفس مسار البلاطة. مفيش معادلة سلم في الطبعة.',
    clauses: [StairClause('4-2-1', 'ص.4-1')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-12',
    key: 'minSteel',
    n: '١٢',
    title: 'أقل حديد',
    check: '٠٫٠٠١٥ من المساحة الكلية، و٠٫٠٠٢٥ لو الرتبة ٢٤٠ أو أقل',
    cell: 'As,min',
    note: 'النسبة على المساحة الكلية مش على العمق الفعّال. المذكرة بترسم 5φ8/م = ٢٥١ مم²/م، وده تحت الحد الأدنى فوق سماكة ١٦٨ مم.',
    clauses: [StairClause('6-2-1-2-3', '6-6 و6-7')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-13',
    key: 'distribution',
    n: '١٣',
    title: 'حديد التوزيع والمسافات',
    check: 'خُمس الأساسي و٤ أسياخ في المتر، والمسافة ٢٠٠ مم على الأكثر',
    cell: 'As,dist',
    note: 'البندان ٤ و٧ من ٦-٢-١-٣.',
    clauses: [StairClause('6-2-1-3', 'ص.6-7')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-14',
    key: 'anchorage',
    n: '١٤',
    title: 'طول التماسك L_d',
    check: '٤٠ قطر أو ٣٠٠ مم، أيهما أكبر',
    cell: 'L_d',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) الصف الوحيد في السلم اللي عليه CODE-VERIFIED مع صف الأنشوراج. عند f_cu ٢٥ وφ١٢: المعادلة بتدي ٦٣٩، وجدول ٤-٩ المنقول بيدي ٦٦٠، والتطبيق بياخد الأكبر. بالجنش ٠.٧٥ = ٤٩٥. γ_s و γ_c من الووركبوك مش من نص مقروء.',
    clauses: [
      StairClause('معادلة 4-66', 'ص.4-50'),
      StairClause('معادلة 4-67', 'ص.4-50'),
      StairClause('بند 4-2-5-1-ج', 'ص.4-51'),
      StairClause('جدول 4-7', 'ص.4-52'),
      StairClause('جدول 4-8', 'ص.4-53'),
    ],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-15',
    key: 'detailing',
    n: '١٥',
    title: 'التفصيل: الكرّان والحديد السالب والأنشوراج',
    check: 'الكرّان عند الكوعين، والسالب فوق الركيزة، والتماسك أفقي في البسطة',
    cell: 'S1 · S1A · S2',
    note: 'الكرّان تقليد (٤φ انحناء داخلي)، والغطاء عند الكسر بيتفحص: الغطاء + القطر + ٢×نصف القطر. الحديد السالب فوق مش تحت، لأن عزم الركيزة سالب. الكوع المقعّر بيمشي عليه السيخ مستقيم لأن الكسر عنده بيكسر الغطاء.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-16',
    key: 'landingBeam',
    n: '١٦',
    title: 'كمرة منسوب البسطة',
    check: 'كمرة أو حيطة، حتى لو مش شايلة حمل من السلم',
    cell: 'كمرة البسطة',
    note: 'المرجع ص.٢٠٠ و٢٠٢: كمرة الدور بتشيل السلم حتى لو البلاطة جانبها مش محتاجة كمرة. الحالة بقت FAIL لما مفيش كمرة ولا حيطة، مش «مش متأكد».',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-17',
    key: 'sawTooth',
    n: '١٧',
    title: 'السلم المنشوري',
    check: 'الوزن لكل درجة، سيخان لكل درجة، حوامل ٢ سيخ ١٠ مم، توزيع ٥ أسياخ ٨ مم في المتر',
    cell: 't = R + b',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) المنشوري في العُرف المصري هو بلاطة السلم المائلة نفسها: وش مستقيم موازي لخط الأنوف، والدرجات مصبوبة فوقه. فالمقطع واحد، واللي بيختلف الوزن: بيتحسب لكل درجة ومن غير ردم، والمحرك بيعمل كده. والماركات هي ماركات البلاطة المائلة نفسها، مش ماركات تانية. اللي لسه مرفوض هو تفصيلة البسطة الكابولية، ودي مسألة تانية.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-18',
    key: 'springStairs',
    n: '١٨',
    title: 'Spring stairs',
    check: '—',
    cell: '—',
    note: 'نوعين تحت نفس الاسم (ص.١١٠–١٧٩): سلالم على أعمدة عريضة، وبلاطات محمولة على بلاطات. أرقامهم كلها PRACTICE، والحمل بيتحوّل لعمود أو حائط بعزم M_X و M_Y — فالنوع ده مربوط بمحرك الأعمدة والحوائط.',
    clauses: const [],
    status: StairStepStatus.missing,
  ),
  StairGuideStep(
    id: 'STAIR-19',
    key: 'drop',
    n: '١٩',
    title: 'الهبطة عند البسطة السفلية',
    check: 'التثبيت الرأسي في الهبطة، من وش الكمرة، ٤٠ قطر أو ٣٠٠ مم على الأقل',
    cell: 'dropMm',
    note: 'الهبطة بُعد معماري في المبنى، مش رقم بيختاره البرنامج. مدخلش = «مفيش هبطة» بالنص، مش صفر بيتعدّى. ولما تتحدد، السيخ بينزل فيها وتماسكه رأسي، وبيتقاس من وش الكمرة زي البسطة بالظبط. لو عمق الهبطة أقل من المطلوب، الصف بيقول النقص والحل: هبطة أعمق بكام، أو قطر أصغر بيتثبت في اللي موجود.',
    clauses: [
      StairClause('معادلة 4-66', 'ص.4-50'),
      StairClause('جدول 4-7', 'ص.4-52'),
    ],
    status: StairStepStatus.inApp,
  ),
];
const List<StairGap> stairGuideGaps = [
  StairGap(
    'بند التفاصيل (الكوع، قطر الانحناء، أول سيخ من الارتكاز)',
    '—',
    'APP DECISION',
    'التلاتة قرارات تطبيق مش بنود. أول سيخ ٥٠ مم من الارتكاز، والانحناء الداخلي ٤φ.',
  ),
  StairGap(
    'نص جدول ٤-٩ ص.٤-٥٣',
    'جدول ٤-٩',
    'منقول',
    'الجدول منقول مش مقروء، والتطبيق بياخده كأرضية. الفرق عن المعادلة ٢١ مم عند f_cu ٢٥.',
  ),
  StairGap(
    'بند γ_s و γ_c المطبوع',
    '٣-٥',
    'UNCONFIRMED',
    '١.١٥ و١.٥ من الووركبوك. القيم شغالة والبند مش مقروء.',
  ),
  StairGap(
    'بند الغطاء بالصفحة للفئة التعرضية',
    '٢-٤-٤-٣-٢-١',
    'PRACTICE',
    'المذكرة بتقول ٢٠ مم ثابت لكل الحالات، والكود بيفرّق بالبيئة والحريق وياخد الأكبر.',
  ),
  StairGap(
    'بند قص البلاطات',
    'الباب ٦',
    'مش مقروء',
    'q_cu للبلاطة مش مقروء، والفرق بين ٠.١٦ و٠.٢٤ مش هيتحل بالتخمين.',
  ),
  StairGap(
    'نسخة رسمية من ١١٩/٢٠٠٨',
    '—',
    'SECONDARY',
    'تطلع المصدر من SECONDARY لكود موثّق، وتحدد رقم المادة.',
  ),
];
const List<StairMove> stairGuideMoves = [
  StairMove(
    'الوزن الذاتي',
    'المذكرة: t_s + 70 مم (ص.٢٧)',
    'التطبيق: t_s/cosθ + R/2',
  ),
  StairMove(
    'الحمل الحي',
    'المذكرة: L.L × cosθ',
    'التطبيق: L.L على المسقط الأفقي',
  ),
];
