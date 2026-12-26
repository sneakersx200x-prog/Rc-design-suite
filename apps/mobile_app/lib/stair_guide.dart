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
  'الباب السادس في الطبعة اللي عندنا مفيهوش بند للسلم. اتأكد من فهرسه ومن الباب الرابع. فالقلبة بتتصمم كبلاطة صلبة باتجاه واحد بالقياس على 6-2-1-1-1 و6-2-1-2 و6-2-1-3، والخطوات اللي تحت بتقول البند اللي بتحكمها واللي مش موجود.',
  'المذكرة (279 صفحة، 2013) بتسمح بتلات قيم مخالفة لكود البناء 119/2008: ناهض 18 سم، نائمة 26 سم، عرض قلبة 120 سم. التلاتة مرفوضين في التطبيق قبل التصميم، والخطوة 1 و2 و4 بتقول ليه.',
  'كل خطوة عليها حالتها: منفّذ، أو جزئي، أو ناقص. واللي ناقص بيقول ناقص، مش بيدّعي رقم.',
];
const List<StairGuideStep> stairGuideSteps = [
  StairGuideStep(
    id: 'STAIR-01',
    key: 'riserGoing',
    n: '1',
    title: 'الناهض والنائمة',
    check: 'الناهض 170 مم على الأكثر، والنائمة 270 مم على الأقل',
    cell: 'R و G',
    note: 'نسختان ويب متفقين على الجدول ومختلفين على رقم المادة، ومفيش صفحة جريدة. فالمصدر بيتكتب SECONDARY. المذكرة بتسمح بـ R = 18 و G = 26 (ص.3) والاتنين مرفوضين: 18 أكبر من 17، و26 أصغر من 27.',
    clauses: [
      StairClause('كود البناء 119/2008', 'المادة غير مؤكدة (100 ضد 103/104)'),
    ],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-02',
    key: 'comfort',
    n: '2',
    title: 'قاعدة الراحة 2R + T',
    check: 'المجموع بين 600 و640 مم',
    cell: '2R+T',
    note: 'مش في اللائحة — لا في الجدول ولا في المتن. قاعدة تقليد، فبتتعرض كملاحظة على الشاشة ومش كامتثال. سلمه: 2×167 + 297 = 631، جوه المدى.',
    clauses: const [],
    status: StairStepStatus.assumption,
  ),
  StairGuideStep(
    id: 'STAIR-03',
    key: 'flightLimits',
    n: '3',
    title: 'عدد الدرجات المتوالية وصافي الارتفاع',
    check: 'أقصى 14 درجة متوالية، وصافي الارتفاع 2100 مم على الأقل',
    cell: 'عدد القوائم',
    note: 'صافي الارتفاع بيتقاس من خط الأنف للقلبة اللي فوق، ومعاه تشطيب الدرجة وسماكة البسطة. التلات قلبات بتتفحص على بعضها لأن القلبة التالتة بتعدي فوق الأولى.',
    clauses: [StairClause('كود البناء 119/2008', 'المادة غير مؤكدة')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-04',
    key: 'width',
    n: '4',
    title: 'عرض القلبة',
    check: '1100 مم لو الوحدات 4 أو أقل، و1300 لو أكتر',
    cell: 'العرض',
    note: 'المذكرة بتقول ≥ 1200 (ص.4) وده مخالف فوق 4 وحدات. عدد الوحدات بالدور مدخل، ومن غيره الشرط بيفضل REVIEW مش PASS.',
    clauses: [StairClause('كود البناء 119/2008', 'المادة غير مؤكدة')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-05',
    key: 'balustrade',
    n: '5',
    title: 'ارتفاع الكوبستة',
    check: '900 مم على الأقل',
    cell: '—',
    note: 'المدخل مش موجود في التطبيق. مدخل ناقص يفضل ناقص: مفيش 900 كقيمة افتراضية، والحالة INPUT BLOCKED.',
    clauses: [StairClause('كود البناء 119/2008', 'المادة غير مؤكدة')],
    status: StairStepStatus.missing,
  ),
  StairGuideStep(
    id: 'STAIR-06',
    key: 'thickness',
    n: '6',
    title: 'سماكة البلاطة المائلة',
    check: 'نسب الكود 30 و35 و40 من البحر، والكابولي 10',
    cell: 'ts',
    note: 'الكود بيدي 30/35/40، والمذكرة بتدي 25/30/36 و«25» مرجّح إنها نسبة بحر/عمق من جدول 4-10 اتقريت كسماكة. أقل سماكة مطلقة 80 مم ساكن و120 مم متحرك.',
    clauses: [
      StairClause('6-2-1-3-2', 'ص.6-7'),
      StairClause('6-2-1-2-1', 'ص.6-4'),
    ],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-07',
    key: 'selfWeight',
    n: '7',
    title: 'الوزن الذاتي',
    check: 'السماكة مقسومة على جيب تمام الميل، زائد نصف الناهض',
    cell: 'w',
    note: 'طريقة المذكرة t_s + 70 (ص.27) تقريب صالح لقائمة 140 بس، وبتتعرض جنب طريقتنا للمقارنة مع تعليق. على 300/175 بتدي 220 مم، وطريقتنا 261 مم.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-08',
    key: 'liveLoad',
    n: '8',
    title: 'الحمل الحي',
    check: 'على المسقط الأفقي، من غير معامل الميل',
    cell: 'L.L',
    note: 'المذكرة بتضرب في cosθ (أقل 13.6٪ على 30°). مرفوض: تقليل الحمل مش بيتاخد من غير نص صريح، والحمل الحي بيتحسب على المسقط الأفقي.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-09',
    key: 'factors',
    n: '9',
    title: 'معاملات الأحمال',
    check: '1.4 للميت و1.6 للحي',
    cell: 'wu',
    note: 'معادلة 3-1. المذكرة بتستخدم 1.5 في المنشوري (ص.182) و1.4/1.4 مع حالة 0.9D في Spring (ص.130) — التطبيق بيمشي على معامل الكود.',
    clauses: [StairClause('3-2-1-1-3', 'ص.3-2')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-10',
    key: 'moment',
    n: '10',
    title: 'العزم والمقطع',
    check: 'الحمل في البحر تربيع على 8، والمقطع بياخد العزم في جيب تمام الميل',
    cell: 'Mu',
    note: 'الكابولي M = wL²/2. مفيش بند سلم، فده بالقياس على بند البلاطة.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-11',
    key: 'mainSteel',
    n: '11',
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
    n: '12',
    title: 'أقل حديد',
    check: '0.0015 من المساحة الكلية، و0.0025 لو الرتبة 240 أو أقل',
    cell: 'As,min',
    note: 'النسبة على المساحة الكلية مش على العمق الفعّال. المذكرة بترسم 5φ8/م = 251 مم²/م، وده تحت الحد الأدنى فوق سماكة 168 مم.',
    clauses: [StairClause('6-2-1-2-3', '6-6 و6-7')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-13',
    key: 'distribution',
    n: '13',
    title: 'حديد التوزيع والمسافات',
    check: 'خُمس الأساسي و4 أسياخ في المتر، والمسافة 200 مم على الأكثر',
    cell: 'As,dist',
    note: 'البندان 4 و7 من 6-2-1-3.',
    clauses: [StairClause('6-2-1-3', 'ص.6-7')],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-14',
    key: 'anchorage',
    n: '14',
    title: 'طول التماسك Ld',
    check: '40 قطر أو 300 مم، أيهما أكبر',
    cell: 'Ld',
    note: 'الصف الوحيد في السلم اللي عليه CODE-VERIFIED مع صف الأنشوراج. عند f_cu 25 وφ12: المعادلة بتدي 639، وجدول 4-9 المنقول بيدي 660، والتطبيق بياخد الأكبر. بالجنش 0.75 = 495. γ_s و γ_c من الووركبوك مش من نص مقروء.',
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
    n: '15',
    title: 'التفصيل: الكرّان والحديد السالب والأنشوراج',
    check: 'الكرّان عند الكوعين، والسالب فوق الركيزة، والتماسك أفقي في البسطة',
    cell: 'S1 · S1A · S2',
    note: 'الكرّان تقليد (4φ انحناء داخلي)، والغطاء عند الكسر بيتفحص: الغطاء + القطر + 2×نصف القطر. الحديد السالب فوق مش تحت، لأن عزم الركيزة سالب. الكوع المقعّر بيمشي عليه السيخ مستقيم لأن الكسر عنده بيكسر الغطاء.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-16',
    key: 'landingBeam',
    n: '16',
    title: 'كمرة منسوب البسطة',
    check: 'كمرة أو حيطة، حتى لو مش شايلة حمل من السلم',
    cell: 'كمرة البسطة',
    note: 'المرجع ص.200 و202: كمرة الدور بتشيل السلم حتى لو البلاطة جانبها مش محتاجة كمرة. الحالة بقت FAIL لما مفيش كمرة ولا حيطة، مش «مش متأكد».',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-17',
    key: 'sawTooth',
    n: '17',
    title: 'السلم المنشوري',
    check: 'الوزن لكل درجة، سيخان لكل درجة، حوامل 2 سيخ 10 مم، توزيع 5 أسياخ 8 مم في المتر',
    cell: 't = R + b',
    note: 'المنشوري في العُرف المصري هو بلاطة السلم المائلة نفسها: وش مستقيم موازي لخط الأنوف، والدرجات مصبوبة فوقه. فالمقطع واحد، واللي بيختلف الوزن: بيتحسب لكل درجة ومن غير ردم، والمحرك بيعمل كده. والماركات هي ماركات البلاطة المائلة نفسها، مش ماركات تانية. اللي لسه مرفوض هو تفصيلة البسطة الكابولية، ودي مسألة تانية.',
    clauses: const [],
    status: StairStepStatus.inApp,
  ),
  StairGuideStep(
    id: 'STAIR-18',
    key: 'springStairs',
    n: '18',
    title: 'Spring stairs',
    check: '—',
    cell: '—',
    note: 'نوعين تحت نفس الاسم (ص.110–179): سلالم على أعمدة عريضة، وبلاطات محمولة على بلاطات. أرقامهم كلها PRACTICE، والحمل بيتحوّل لعمود أو حائط بعزم M_X و M_Y — فالنوع ده مربوط بمحرك الأعمدة والحوائط.',
    clauses: const [],
    status: StairStepStatus.missing,
  ),
  StairGuideStep(
    id: 'STAIR-19',
    key: 'drop',
    n: '19',
    title: 'الهبطة عند البسطة السفلية',
    check: 'التثبيت الرأسي في الهبطة، من وش الكمرة، 40 قطر أو 300 مم على الأقل',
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
    'التلاتة قرارات تطبيق مش بنود. أول سيخ 50 مم من الارتكاز، والانحناء الداخلي 4φ.',
  ),
  StairGap(
    'نص جدول 4-9 ص.4-53',
    'جدول 4-9',
    'منقول',
    'الجدول منقول مش مقروء، والتطبيق بياخده كأرضية. الفرق عن المعادلة 21 مم عند f_cu 25.',
  ),
  StairGap(
    'بند γ_s و γ_c المطبوع',
    '3-5',
    'UNCONFIRMED',
    '1.15 و1.5 من الووركبوك. القيم شغالة والبند مش مقروء.',
  ),
  StairGap(
    'بند الغطاء بالصفحة للفئة التعرضية',
    '2-4-4-3-2-1',
    'PRACTICE',
    'المذكرة بتقول 20 مم ثابت لكل الحالات، والكود بيفرّق بالبيئة والحريق وياخد الأكبر.',
  ),
  StairGap(
    'بند قص البلاطات',
    'الباب 6',
    'مش مقروء',
    'q_cu للبلاطة مش مقروء، والفرق بين 0.16 و0.24 مش هيتحل بالتخمين.',
  ),
  StairGap(
    'نسخة رسمية من 119/2008',
    '—',
    'SECONDARY',
    'تطلع المصدر من SECONDARY لكود موثّق، وتحدد رقم المادة.',
  ),
];
const List<StairMove> stairGuideMoves = [
  StairMove(
    'الوزن الذاتي',
    'المذكرة: t_s + 70 مم (ص.27)',
    'التطبيق: t_s/cosθ + R/2',
  ),
  StairMove(
    'الحمل الحي',
    'المذكرة: L.L × cosθ',
    'التطبيق: L.L على المسقط الأفقي',
  ),
];
