import 'eq/eq_node.dart';

// GENERATED from panelled-guide.json - do not hand-edit.
// Source: ECP 203/2025 where a clause was read, and lecture 2 (panelled beams)
// where the rule is the lecture's - each card names its slide, and a rule that
// disagrees with the code carries both numbers in its note.
// Regenerate with: python3 tools/gen_guides.py --panelled <file.json>

enum PanelledStepStatus {
  missing,
  sheetOnly,
  partial,
  inApp,
  assumption,
  notRead,
}

class PanelledClause {
  final String ref;
  final String page;
  const PanelledClause(this.ref, this.page);
}

class PanelledGuideStep {
  final String id;
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<PanelledClause> clauses;
  final PanelledStepStatus status;
  final EqRef? eq;
  const PanelledGuideStep({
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

class PanelledGap {
  final String title, clause, app, why;
  const PanelledGap(this.title, this.clause, this.app, this.why);
}

class PanelledMove {
  final String ref, was, now;
  const PanelledMove(this.ref, this.was, this.now);
}

const List<String> panelledGuideIntro = [
  'الكمرات المتقاطعة شبكة في الاتجاهين، الكود بيحكمها بند نوعي (6-2-4 ص.٦-١٦) مفيهوش معاملات توزيع — والتوزيع والمعاملات اللي هنا من محاضرة ٢ ومكتوب على كل كارت سلایده.',
  'أي رقم من المحاضرة مش بند كود، وأي تعارض بين المحاضرة والكود مسجّل في ملاحظة الكارت بالاتنين.',
];
const List<PanelledGuideStep> panelledGuideSteps = [
  PanelledGuideStep(
    id: 'PAN-01',
    key: 'system',
    n: '١',
    title: 'النظام ومتى يصلح',
    check: 'ترتيب التصميم: البلاطات ثم الكمرات المتقاطعة B1 وB2 ثم كمرات المحيط B3 وB4.',
    cell: 'كمرات متقاطعة في الاتجاهين، لا كمرة تحمل أخرى، والكمرات كلها في مستوى واحد؛ تصلح لبحور 2.0–5.0 م ومساحات 80–160 م² (وحتى 400 م² بإطارات معصبة).',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ١–٦. البند اللي بيحكم النظام في الكود هو 6-2-4 ص.٦-١٦ وهو **نوعي**: شبكة مستطيلة أو مثلثة أو مائلة، ونسبة بحرين بين 1.0 و1.5، وتحليل بطريقة خطوط الكسر — ومفيهوش معاملات توزيع. **التطبيق:** الشاشة موجودة (panelled_beams.dart) وبتحسب الشبكة والكمرات.',
    clauses: const [],
    status: PanelledStepStatus.inApp,
  ),
  PanelledGuideStep(
    id: 'PAN-02',
    key: 'stiffness_ratio',
    n: '٢',
    title: 'شرط الجساءة ونسبة البحرين',
    check:
        'نسبة البحرين تتحقق قبل التوزيع، وميل الكمرات المايلة بالكمبيوتر فقط.',
    cell: '(EI/Ls)B1 ≈ (EI/L)B2، وE واحد فيلزم تساوي I (b1=b2 وt1=t2)؛ والكود بيشترط L/Ls ≥ 1.5، وعمليًا ≥ 4/3.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ٣–٤. شرط النسبة ده موجود في الكود (6-2-4 ص.٦-١٦) لكن التطبيق مابيفحصهوش: مفيش تحقق من L/Ls عند إدخال الشبكة. مفيش في الكود بند بيقول تساوي العطالة بالصيغة دي — ده استنتاج المحاضرة.',
    clauses: const [],
    status: PanelledStepStatus.missing,
  ),
  PanelledGuideStep(
    id: 'PAN-03',
    key: 'slab_thickness',
    n: '٣',
    title: 'سماكة البلاطة',
    check: 'السماكة تُختار من البحر الأصغر قبل حساب أي حمل.',
    cell: 'ts = Ls/(35 أو 40 أو 45) حسب حالة الاستمرارية.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ٧. **مفيش في الكود بند بيقول ts = Ls/35–45** لهذا النظام؛ الكمرات المتقاطعة عندها بندها 6-2-4 (ص.6-16)، وبيحوّل تصميم باكو البلاطات لبند البلاطات المصمتة 6-2-1 (ص.6-3)، وحد السمك الأدنى في 6-2-1-2-1 (ص.6-4). **التطبيق:** السماكة مُدخلة، مفيش اقتراح من البحر.',
    clauses: const [],
    status: PanelledStepStatus.missing,
  ),
  PanelledGuideStep(
    id: 'PAN-04',
    key: 'slab_load',
    n: '٤',
    title: 'حمل البلاطة',
    check: 'معاملات الأحمال من الكود 3-2-1-1 ص.٣-٢: معادلة (3-1) 1.40 ميت + 1.60 حي.',
    cell: 'ws = 1.4(ts·δc + F.C.) + 1.6·L.L.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ٧. **مش تعارض:** المحاضرة بتستخدم 1.50 للـ(dead+live) في سلاید ٤٤ و٥١، والكود في نفس البند 3-2-1-1 ص.٣-٢ بيسمح بالاتنين: U = 1.40 D.L + 1.60 L.L (Eq [3-1])، وU = 1.50 (D.L + L.L) (Eq [3-2]) لما الحمل الحي ≤ ٧٥٪ من الدائم. **التطبيق ماشي على 1.4/1.6.**',
    clauses: const [],
    status: PanelledStepStatus.inApp,
  ),
  PanelledGuideStep(
    id: 'PAN-05',
    key: 'distribution',
    n: '٥',
    title: 'توزيع الحمل بين الاتجاهين',
    check: 'المعامل بيتحسب من نسبة البحرين ونوع التوزيع، مش من جدول.',
    cell: 'لو L.L ≤ 5.0 → طريقة C.P.: α = 0.5γ − 0.15 وβ = 0.35/γ²؛ ولو L.L > 5.0 → Grashoff: α = γ⁴/(1+γ⁴) وβ = 1/(1+γ⁴)، حيث γ = m·L/(m̄·Ls).',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ٧. الكود 6-2-4 ص.٦-١٦ **مالوش معاملات توزيع مطبوعة** — التوزيع ده من المحاضرة، والتطبيق بيعرضه على أنه PRACTICE | lecture 2 slide 7 مش بند.\n\n**⚠️ تعارض داخلي في المحاضرة:** نفس النسبة r = 1.2 بتطلع α/β مختلفين من جدولين في ص.١٧٨ لشاكر (0.45/0.25 مقابل قيم تانية مجموعها 0.70 مش 1.00) — مسجّل ومش متحوّل لرقم في الحساب.',
    clauses: const [],
    status: PanelledStepStatus.inApp,
  ),
  PanelledGuideStep(
    id: 'PAN-06',
    key: 'covers',
    n: '٦',
    title: 'الأغطية في الاتجاهين',
    check: 'الغطاء بيدخل في العمق الفعال لكل اتجاه على حدة.',
    cell: '20 مم في الاتجاه القصير (d = ts − 20)، و30 مم في الطويل (d = ts − 30).',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ٨. الكود بيحدد الغطاء بجدولين للتحمل للحرق — جدول (٢٥-٢) للبلاطات وجدول (٢٦-٢) للكمرات، ص.٢-٣٩، تحت البند 2-3-4-4-2 ص.٢-٣٨ — والقيم دي تبسيط المحاضرة؛ التطبيق بياخد الغطاء من المدخلات.',
    clauses: const [],
    status: PanelledStepStatus.inApp,
  ),
  PanelledGuideStep(
    id: 'PAN-07',
    key: 'beam_section',
    n: '٧',
    title: 'مقطع الكمرة المتقاطعة',
    check: 'عمق الكمرة من البحر الأصغر، والعرض من القيمتين.',
    cell: 'b = 250 أو 300 مم، وt = Ls/16 مقرّبة إلى 0.5 سم.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ٩. **مفيش في الكود بند بيقول t = Ls/16** للكمرات المتقاطعة؛ 6-2-4 بيحيل على 6-3-1-6 للكمرات. **التطبيق:** أبعاد الكمرة مُدخلة.',
    clauses: const [],
    status: PanelledStepStatus.missing,
  ),
  PanelledGuideStep(
    id: 'PAN-08',
    key: 'avg_load',
    n: '٨',
    title: 'متوسط الحمل على الشبكة',
    check: 'ثلاث حالات: مصمتة فقط، مصمتة مع فراغ، مصمتة + بلوكات (بحمل العصب لكل 1.0 م × S).',
    cell: 'W_av = مجموع الأوزان/المساحة؛ وزن البلاطة = ws·L·Ls، ووزن الكمرة = 1.4·b(t−ts)(2L+2Ls)·δc.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ٩–١٠. **مفيش في الكود بند بالصيغة دي** — ده حساب المحاضرة لمتوسط الحمل. **التطبيق:** مفيش W_av في panelled_beams.dart.',
    clauses: const [],
    status: PanelledStepStatus.missing,
  ),
  PanelledGuideStep(
    id: 'PAN-09',
    key: 'moments_rf',
    n: '٩',
    title: 'العزوم ومعامل التخفيف',
    check: 'تباعد متساوٍ → M1 = M2؛ وكمرة محيط عند منتصف البحر → M1 < M2.',
    cell: 'w1 = W_av·α·b، M1 = w1·Ls²/8 · RF؛ وw2 = W_av·b·β، M2 = w2·L²/8 · RF؛ وRF = δ1/δ2 = sinθ/sin90 مع θ = X/(L/2)·90°.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ١١–١٧. **تعارض مسجّل ومش متحوّل:** سلاید ١١ بيطبع w1 = W_av·α·α (تكرار مطبوع)، والصيغة المنطقية w1 = W_av·α·b زي ما سلاید ٢٧ بيحسب فعلاً. **التطبيق:** مفيش معامل تخفيف RF في المحرك. مفيش في الكود بند بيقول القاعدة دي — قاعدة محاضرة، مش بند.',
    clauses: const [],
    status: PanelledStepStatus.missing,
  ),
  PanelledGuideStep(
    id: 'PAN-10',
    key: 'beam_design',
    n: '١٠',
    title: 'تصميم الكمرة (مقطع T وL)',
    check: 'd = t − الغطاء، ثم C1 ثم J ثم As = Mu/(J·Fy·d).',
    cell: 'مقطع T: B = min(C.L.-C.L.، 16ts + b، K·L/5 + b) بـK = 1.0؛ وعند الفراغ مقطع L: B = min(C.L.-C.L.slab(α/2 أو b/2)، 6ts + b، K·L/10 + b).',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ١٧–١٨. عرض الشفة الفعال في الكود هو 6-3-1-8 معادلتا [6-27a] و[6-27b] ص.٦-٣٨ و٦-٣٩، والتطبيق بيستخدمه (panelled_beams.dart). الصيغ اللي فوق تبسيط المحاضرة.',
    clauses: const [],
    status: PanelledStepStatus.inApp,
  ),
  PanelledGuideStep(
    id: 'PAN-11',
    key: 'shear',
    n: '١١',
    title: 'القص في الكمرة المتقاطعة',
    check: 'الكانات تُحسب من الفرق بين q_s والمقاومة الخرسانية.',
    cell: 'q_cu = 0.24√(Fcu/δc)، q_u,max = 0.70√(Fcu/δc)، وq_s = Qmax/(bd)؛ أقل من q_cu → 5φ8/م، وأكبر من q_u,max → تكبير المقطع، وبينهما → q_s − q_cu/2 = n·As(Fy/δs)/(b·S).',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ١٨. **تعارض مقصود:** المحاضرة بتاخد q_cu = 0.24√(Fcu/δc) وده **ضعف** القيمة المطبوعة في الكود 4-2-2-1-3 ص.٤-٢٠: q_cu(cracked) = 0.12√(Fcu/δc) — والتطبيق ماشي على 0.12 (Eq [4-30] ص.٤-٢٠، واللي جنبه q_cu(uncracked) = 0.16√ في Eq [4-29] ص.٤-١٨) ومابياخدش 0.24. والسقف q_u,max = 0.70√(Fcu/δc) هو Eq [4-27] ص.٤-١٧.',
    clauses: const [],
    status: PanelledStepStatus.inApp,
  ),
  PanelledGuideStep(
    id: 'PAN-12',
    key: 'hangers',
    n: '١٢',
    title: 'كانات التعليق',
    check: 'التعليق بيتحسب من مساحة حديد الكمرة اللي بتحملها.',
    cell: 'كانات تعليق = (0.1–0.2) من حديد الكمرة المتقاطعة.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ١٩. **مفيش في الكود بند بيقول النسبة دي**؛ التطبيق بيعرضها PRACTICE | lecture 2 slide 19 (panelled_beams.dart) — يعني معروضة كقاعدة محاضرة مش كبند.',
    clauses: const [],
    status: PanelledStepStatus.inApp,
  ),
  PanelledGuideStep(
    id: 'PAN-13',
    key: 'perimeter_beams',
    n: '١٣',
    title: 'كمرات المحيط',
    check: 'حالتان: كل الكمرات المتقاطعة على كمرات المحيط، أو على الأعمدة أيضًا باستخدام ws.',
    cell: 'ركيزة صلبة بلا معامل تخفيف: w3 = وزن الكمرة + (Σمساحة/بحر)·W_av، وΣمساحة/بحر = Ls/8 لـB3، وصيغة w4 لـB4.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ٢٠–٢١. **مفيش في الكود بند بالصيغ دي** — ده مسار المحاضرة. **التطبيق:** كمرات المحيط مش محسوبة في panelled_beams.dart.',
    clauses: const [],
    status: PanelledStepStatus.missing,
  ),
  PanelledGuideStep(
    id: 'PAN-14',
    key: 'detailing',
    n: '١٤',
    title: 'التفصيل والرسم',
    check: 'الرسم لازم يطلّع الحديد العلوي والسفلي وكانات التعليق في مكانها.',
    cell: 'قطاع طولي 1:25 وقطاع عرضي 1:10، مع كانات التعليق وكانات القص وحديد الشفة.',
    note: '(حالة الكود ٢٥/١٢/٢٠٢٦) **من المحاضرة (محاضرة ٢ — الكمرات المتقاطعة)**، سلاید ٢٩ و٤٢ و٥٥. **مفيش في الكود بند للرسم** — دي تفاصيل المحاضرة. **التطبيق:** مفيش رسم تفصيلي للكمرات المتقاطعة.',
    clauses: const [],
    status: PanelledStepStatus.missing,
  ),
];
const List<PanelledGap> panelledGuideGaps = [];
const List<PanelledMove> panelledGuideMoves = [];
const List<String> panelledGuideNotRead = [];
