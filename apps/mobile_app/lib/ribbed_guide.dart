import 'eq/eq_node.dart';

// GENERATED from ribbed-guide.json - do not hand-edit.
// Source: ECP 203/2025 where a clause was read, and the lecture where the rule
// is the lecture's - a card whose rule is practice says so in its note, with
// the slide it came from.
// Regenerate with: python3 tools/gen_guides.py --ribbed <file.json>

enum RibbedStepStatus {
  missing,
  sheetOnly,
  partial,
  inApp,
  assumption,
  notRead,
}

class RibbedClause {
  final String ref;
  final String page;
  const RibbedClause(this.ref, this.page);
}

class RibbedGuideStep {
  final String id;
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<RibbedClause> clauses;
  final RibbedStepStatus status;
  final EqRef? eq;
  const RibbedGuideStep({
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

class RibbedGap {
  final String title, clause, app, why;
  const RibbedGap(this.title, this.clause, this.app, this.why);
}

class RibbedMove {
  final String ref, was, now;
  const RibbedMove(this.ref, this.was, this.now);
}

const List<String> ribbedGuideIntro = [
  'كل خطوة جنبها بندها وصفحتها من ٢٠٣/٢٠٢٥. الرقم اللي مش مطبوع مكتوب كده، واللي مش منفّذ مكتوب كده.',
];
const List<RibbedGuideStep> ribbedGuideSteps = [
  RibbedGuideStep(
    id: 'RIB-01',
    key: 'blocks_inactive',
    n: '١',
    title: 'القوالب المفرغة لا تعتبر فعالة إستاتيكياً',
    check: 'أي مساحة أو جساءة داخلة في الحساب ما تكونش من القوالب.',
    cell: 'عند حساب البلاطة ذات القوالب المفرغة، القوالب نفسها مش بتتحسب كجزء إنشائي، والحساب على الخرسانة والأعصاب بس.',
    note: '**٢٠٣/٢٠٢٥** — ص.٦-١٤: «عند حساب البلاطات ذات القوالب المفرغة **لا تعتبر هذه القوالب فعالة إستاتيكيا**.»\n\n**اتنفذت في المحرك (٢٥/١٢/٢٠٢٦):** `ribbed_slab.dart:370` بيقول بالنص إن القوالب مش فعالة إستاتيكياً فالحمل عليها صفر — «the block carries nothing» — والقاعدة مطبقة على القطاع اللي بيتحسب. (الملاحظة القديمة كانت بتقول «مش منفّذ» — غلط.)',
    clauses: [RibbedClause('6-2-2-1', 'ص.6-14')],
    status: RibbedStepStatus.missing,
  ),
  RibbedGuideStep(
    id: 'RIB-02',
    key: 'spacing',
    n: '٢',
    title: 'المسافة الخالصة بين الأعصاب',
    check: 'e من القطاع، والمقارنة بحد ٧٠٠ مم.',
    cell: 'المسافة الخالصة بين الأعصاب e لا تزيد على ٧٠٠ مم.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **٢٠٣/٢٠٢٥** — ص.٦-١٤ فقرة ١ من اشتراطات الأبعاد، وشكل (٦-٤) «قطاع وأبعاد البلاطات ذات الأعصاب والقوالب المفرغة» على نفس الصفحة.\n\nالتطبيق بيقارن بحد ٧٠٠ مم للهوردي.',
    clauses: [
      RibbedClause('6-2-2-1', 'ص.6-14'),
      RibbedClause('شكل 6-4', 'ص.6-14'),
    ],
    status: RibbedStepStatus.inApp,
  ),
  RibbedGuideStep(
    id: 'RIB-03',
    key: 'rib_width',
    n: '٣',
    title: 'عرض العصب',
    check: 'b يقارن بالأكبر من ١٠٠ مم وثلث العمق.',
    cell: 'عرض العصب b لا يقل عن ١٠٠ مم ولا عن ثلث العمق t، أيهما أكبر.',
    note: '**٢٠٣/٢٠٢٥** — ص.٦-١٤ فقرة ٢: «لا يقل عرض الأعصاب b عن **١٠٠ مم** أو **ثلث العمق t** أيهما أكبر».\n\n**⚠️ وده مش نفسه في الوافل:** البند ٦-٢-٣ ص.٦-١٥ بيدي **ربع** العمق للوافل. **رقمين لنفس البعد في بلاطتين مختلفتين، والخلط بينهم بيطلّع عصب رفيع.**',
    clauses: [
      RibbedClause('6-2-2-1', 'ص.6-14'),
      RibbedClause('شكل 6-4', 'ص.6-14'),
    ],
    status: RibbedStepStatus.inApp,
  ),
  RibbedGuideStep(
    id: 'RIB-04',
    key: 'topping',
    n: '٤',
    title: 'سمك بلاطة الضغط',
    check: 't_e يقارن بالأكبر من ٥٠ مم وe/10.',
    cell: 'سمك بلاطة الضغط t_e لا يقل عن ٥٠ مم ولا عن عُشر المسافة بين الأعصاب e، أيهما أكبر.',
    note: '**٢٠٣/٢٠٢٥** — ص.٦-١٤ فقرة ٣: «لا يقل سمك بلاطة الضغط t_e عن **٥٠ مم** أو **عُشر المسافة e** أيهما أكبر».\n\n**⚠️ والوافل بيدي e/12 مش e/10** (٦-٢-٣ ص.٦-١٥) — نفس عيلة الفرق السابق.',
    clauses: [
      RibbedClause('6-2-2-1', 'ص.6-14'),
      RibbedClause('شكل 6-4', 'ص.6-14'),
    ],
    status: RibbedStepStatus.inApp,
  ),
  RibbedGuideStep(
    id: 'RIB-05',
    key: 'concentrated',
    n: '٥',
    title: 'الأحمال المركزة بين الأعصاب',
    check: 'فحص حمل مركّز على البلاطة بين عصبين، مش على العصب.',
    cell: 'البلاطة بين الأعصاب تتحمل بأمان الأحمال المركزة اللي ممكن تأثر عليها مباشرة.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **٢٠٢٥** — ص.٦-١٤: «يجب أن تتحمل البلاطة بين الأعصاب بأمان **الأحمال المركزة** التي قد تؤثر مباشرة عليها.»\n\n**مفيش في المحرك خطوة للبند ده — مش منفّذ.**',
    clauses: [RibbedClause('6-2-2-1', 'ص.6-14')],
    status: RibbedStepStatus.missing,
  ),
  RibbedGuideStep(
    id: 'RIB-06',
    key: 'transverse',
    n: '٦',
    title: 'الأعصاب العرضية عند الأحمال الحية العالية',
    check: 'الحمل الحي يقارن بـ٣ ك.ن/م²، والبحر يتحدد ٤٠٠–٧٠٠ ولا أكبر من ٧٠٠، وعدد الأعصاب العرضية يتبع.',
    cell: 'لو الحمل الحي زاد على ٣ كيلو نيوتن/م²: بحور من ٤٠٠ إلى ٧٠٠ مم ← عصب عرضي واحد؛ بحور أكبر من ٧٠٠ مم ← ثلاثة أعصاب عرضية بنفس أبعاد وتسليح الأعصاب.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **٢٠٣/٢٠٢٥** — ص.٦-١٥ (تكملة ٦-٢-٢-٢ من ص.٦-١٤): «وإذا زاد الحمل الحي على **٣ كيلو نيوتن/م²** وكانت البحور تتراوح بين **٤٠٠ و ٧٠٠ مم** تزود البلاطة **بعصب عرضي واحد**، أما إذا زادت البحور على **٧٠٠ مم** تزود البلاطة **بثلاثة أعصاب عرضية** وتكون هذه الأعصاب العرضية بنفس الأبعاد والتسليح المذكورة فيما سبق.»\n\n**⚠️ النص بيكمل على الصفحة اللي بعدها — «مقطوع» كان نتيجة قراءة صفحة واحدة، مش حالة الطبعة.**\n\nالتطبيق بيعملها في `TransverseRibs` (عدد + تحذير).',
    clauses: [RibbedClause('6-2-2-2', 'ص.6-15')],
    status: RibbedStepStatus.inApp,
  ),
];
const List<RibbedGap> ribbedGuideGaps = [];
const List<RibbedMove> ribbedGuideMoves = [];
const List<String> ribbedGuideNotRead = [];
