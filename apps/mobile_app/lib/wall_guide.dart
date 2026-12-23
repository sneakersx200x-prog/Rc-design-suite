// GENERATED from walls-guide.json — do not hand-edit.
// Source: ECP 203/2025 printed headings, read in our copy (a 200 ppi scan, no text layer).
// Equations live in the JSON `eq` tree; the app draws them from there.

enum WallStepStatus { missing, sheetOnly, inApp, assumption }

class WallClause { final String ref; final String page; const WallClause(this.ref, this.page); }

class WallGuideStep {
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<WallClause> clauses;
  final WallStepStatus status;
  final bool assumption;
  const WallGuideStep({required this.key, required this.n, required this.title, required this.check,
    this.cell, this.note, required this.clauses, required this.status, this.assumption = false});
}

class WallGap { final String title, clause, app, why; const WallGap(this.title, this.clause, this.app, this.why); }

class WallMove { final String ref, was, now; const WallMove(this.ref, this.was, this.now); }

const List<WallGuideStep> wallGuideSteps = [
  WallGuideStep(key: 't', n: '١', title: 'سمك الحائط', check: 't ≥ ١٢٠ مم',
    cell: 't (الشيت: A10:C10)', note: 'الشيت مابيتحققش من الحد ده.',
    clauses: [WallClause('٦-٥-١-١', '٦-٥٨')], status: WallStepStatus.missing, assumption: false),
  WallGuideStep(key: 'type', n: '٢', title: 'نوع الحائط (زلازل)', check: 'hw/lw ≥ ٢ مطاولة، وأقل منه حائط قصير.',
    cell: null, note: 'hw/lw ≥ ٢ ذو مطاولة، أقل من ٢ حائط قصير، والمرتبط لما كمرات الفتحات تنقل ≥ ٢٥٪ من مجموع عزوم الحوائط\n\nالنوع المرتبط محتاج بيانات فتحات وكمرات رابطة مش في إدخال الحائط، فالمحرك بيحدد النوع من hw/lw بس ويقول كده. و«قصير» هنا نسبة hw/lw مش «حائط قصير» بتاع الشيت (R10 = λ < ١٥) — نفس الكلمة، كميتين مختلفتين.',
    clauses: [WallClause('٦-٨-١-٣ (مفاهيم التصميم — البند اللي فيه تصنيف الحائط، الحرف نفسه غير مؤكد)', '٦-٧٩')], status: WallStepStatus.missing, assumption: false),
  WallGuideStep(key: 'slender', n: '٣', title: 'النحافة λ', check: 'λt: ١٥ و١٠ حد القصير، وحتى ٤٥ و٣٠ للنحيف.',
    cell: 'λt = (k·H) / t (الشيت: O10/P10)', note: 'قصير: λt أقل من ١٥ مقيد / ١٠ غير مقيد — نحيف: λt يساوي أو أكبر، وحتى ٤٠ (ρ > ١٪) أو ٤٥ (ρ ≤ ١٪) مقيد / ٣٠ غير مقيد\n\nالنحافة على الارتفاع الفعال k·H مش على H لوحدها — الشيت بيعمل كده صح. التصنيف بنص ٦-٥-٢-١-١-ج: «يساوي أو أكبر» يعني الحائط عند ١٥ بالظبط نحيف مش قصير. وترتيب جدول ٦-١٣-ب: ٤٠ لنسبة التسليح الأكبر من ١٪ و٤٥ للأصغر أو المساوية — كانوا معكوسين في الشيت والتطبيق.',
    clauses: [WallClause('٦-٥-٢-١-١-ج (تصنيف الحائط نحيف)', '٦-٥٨'), WallClause('جدول ٦-١٣-أ (حوائط قصيرة)', '٦-٥٩'), WallClause('جدول ٦-١٣-ب (حوائط نحيفة)', '٦-٥٩')], status: WallStepStatus.sheetOnly, assumption: false),
  WallGuideStep(key: 'k', n: '٤', title: 'معامل k', check: 'المعامل من المعادلات اللي تحت — مش قيمة ثابتة.',
    cell: 'N10 / O10 / P10', note: 'المعامل من المعادلات اللي تحت — مش قيمة ثابتة. أكثر من دعامة: حالة Lf2. ودعامة واحدة: حالة Lf1. والبندين ٦-٥٤ و٦-٥٥ في صفحة ٦-٥٩ و٦-٦٠.\n\nافتراض الشيت: الحالة بتتاخد من خانة واحدة، مش من ربط بحالة الاستناد الفعلية.',
    clauses: [WallClause('معادلة ٦-٥٤', '٦-٥٩ و ٦-٦٠'), WallClause('معادلة ٦-٥٥', '٦-٦٠')], status: WallStepStatus.sheetOnly, assumption: false),
  WallGuideStep(key: 'method', n: '٥', title: 'طريقة التصميم', check: 'تلات شروط: قلب القطاع، وحد التسليح، وسمك ١٢٠ مم.',
    cell: null, note: 'الشروط الثلاثة: أ) محصلة الأحمال داخل قلب القطاع، ب) التسليح لا يقل عن حد البند ٦-٥-٢-٢، ج) t ≥ ٠٫٠٤ × أصغر من الارتفاع الفعال وطول الحائط، وt ≥ ١٢٠ مم في كل الأحوال\n\nمفيش بوابة في الشيت؛ بيمشي على المبسطة من غير تحقق. شرط أ هو الحاكم: لو المحصلة برّه القلب، ٦-٥-٢-١-٢ بيمنع الطريقة المبسطة، والمحرك بيوقف ٧ و٨ عند كده بدل ما يعرضوا أرقام من طريقة الكود رافضها.',
    clauses: [WallClause('٦-٥-١-٢', '٦-٥٨'), WallClause('٦-٥-٢-١-١ (المسار العام)', '٦-٥٨'), WallClause('٦-٥-٢-١-٢ (المبسطة)', '٦-٦٠')], status: WallStepStatus.missing, assumption: false),
  WallGuideStep(key: 'emin', n: '٦', title: 'اللامركزية الصغرى', check: 'e_min',
    cell: 'X10 = أكبر من ٥٪ من بُعد القطاع أو ٢٠ مم', note: 'باب الحوائط ساكت؛ الرقم من بند الأعمدة ٦-٤-٣ (ص. ٦-٤٢): أكبر من ٠٫٠٥ × بُعد القطاع و٢٠ مم — نفس رقم الشيت. الرقم اللي كان مكتوب هنا قبل كده (٦-٢-١-٢-٣) كان غلط: صفحته ٦-٧ طلعت السمك الأدنى للبلاطات.',
    clauses: [WallClause('٦-٤-٣ (الحد الأدنى للامركزية: أكبر من ٠٫٠٥ × بُعد القطاع و٢٠ مم)', '٦-٤٢'), WallClause('معادلة ٦-٣٨ (العزم التصميمي بياخد P·e_min)', '٦-٤٦')], status: WallStepStatus.sheetOnly, assumption: false),
  WallGuideStep(key: 'md', n: '٧', title: 'عزم التصميم', check: 'Md أكبر من M2 وM1+Madd وP·e_min.',
    cell: 'Y10 = N·e + M', note: 'Md = أكبر من M2 وM1+Madd وM1+Madd/٢ وP·e_min للحائط النحيف — ولغير النحيف أكبر من M2 وP·e_min بس\n\ne_min مش معرّف في ص. ٦-٤٥ و٦-٤٦ — الكود بيستعمله في الحالة الرابعة من ٦-٣٨ بس. قيمته من بند الأعمدة ٦-٤-٣ (ص. ٦-٤٢) اللي في خطوة ٦، ونفس رقم خانة الشيت X10. الطريقة المبسطة لما تُرفض، الكود بيروح للمسار العام ٦-٥-٢-١-١: تصميم الحائط كقطاع عمود بالبنود ٦-٤-٤ إلى ٦-٤-٦. يعني العزم بيتحسب، اللي بيتوقف هو سعة ٦-٥٦ مش العزم. و٦-٤-٥-٢ مكتوب للأعضاء النحيفة، فالحائط القصير بياخد M2 وP·e_min بس.',
    clauses: [WallClause('٦-٥-٢-١-١-أ (التصميم كقطاع عمود)', '٦-٥٨'), WallClause('معادلة ٦-٣٨ (أربع حالات)', '٦-٤٦'), WallClause('معادلة ٦-٣٩ (M1)', '٦-٤٦'), WallClause('٦-٤-٥-٢ (عزوم الأعضاء النحيفة)', '٦-٤٥')], status: WallStepStatus.inApp, assumption: false),
  WallGuideStep(key: 'second_order', n: '٨', title: 'العزم الثاني', check: 'δ وMadd للحائط النحيف المقيد جانبياً.',
    cell: 'U10 = λ²·t / ٢٠٠٠ ؛ V10', note: 'δ و Madd من المعادلتين اللي تحت، للحائط النحيف في مبنى مقيد جانبياً. والزيادة في العزم بتتحسب من قوة محورية ثابتة، مش من لحظة أولى.\n\nالشيت بيطبّق δ على كل الحوائط. الكود: ٦-٤-٥-٢ مكتوب للأعضاء النحيفة، والحائط نحيف إذا كانت λt تساوي أو أكبر حد جدول ٦-١٣-أ (٦-٥-٢-١-١-ج). فالحائط القصير Madd = ٠، والشيت بيديله عزم ثاني مش في الكود.',
    clauses: [WallClause('٦-٤-٥-٢ (الأعمدة النحيفة في المباني المقيدة جانبياً)', '٦-٤٥'), WallClause('معادلة ٦-٣٦ (Madd = P·δ)', '٦-٤٥'), WallClause('معادلة ٦-٣٧-أ (δ = λt²·t / ٢٠٠٠)', '٦-٤٦')], status: WallStepStatus.inApp, assumption: false),
  WallGuideStep(key: 'vertical_steel', n: '٩', title: 'التسليح الرأسي', check: '٠٫٥٪ إلى ٤٪، وقطر ≥ ١٠ مم، وتباعد ≤ ٢٥٠ مم.',
    cell: 'Z10 = t·L ؛ AA10 الأدنى ؛ AB10 = ٠٫٠٠٥·Z ؛ AC10 = ٠٫٠٤·Z', note: 'الأدنى ٠٫٥٪ والأقصى ٤٪ من مقطع الحائط — ونسبة الحالة: ٠٫٢٥٪ صلب عادي / ٠٫١٥–٠٫١٨٪ عالي، والقطاع كله شد ٠٫٨٠/٠٫٤٥٪، وضغط ٠٫٤٠٪ — قطر ≥ ١٠ مم، تباعد ≤ ٢٥٠ مم\n\nحد ٠٫٥٪ الكلي هو اللي بيحكم دايمًا إلا لو القطاع كله في شد، لأن نسبة الحالة (٠٫٢٥ / ٠٫١٥ / ٠٫١٨٪) أصغر منه.',
    clauses: [WallClause('٦-٥-٢-٦-٢', '٦-٦١'), WallClause('جدول ٦-١٤', '٦-٦٢')], status: WallStepStatus.sheetOnly, assumption: false),
  WallGuideStep(key: 'horizontal_steel', n: '١٠', title: 'التسليح الأفقي', check: '٠٫٣٠٪ أو ٠٫٢٥٪، وقطر ≥ ٨ مم، وتباعد ≤ ٢٠٠ مم.',
    cell: null, note: '٠٫٣٠٪ من مقطع الحائط (fy ٢٤٠) أو ٠٫٢٥٪ (fy ≥ ٣٥٠) — قطر ≥ ٨ مم و≥ ٠٫٢٥ قطر الرأسي، تباعد ≤ ٢٠٠ مم\n\nمفيش خانة في الشيت. الرقم بقى من الكود: نسبة من مقطع الحائط، مش من سعة الخطوة اللي بعدها.',
    clauses: [WallClause('٦-٥-٢-٢', '٦-٦٢')], status: WallStepStatus.missing, assumption: false),
  WallGuideStep(key: 'axial', n: '١١', title: 'سعة الحمل المحوري', check: 'N ≤ Pu، و Ac مقطع الحائط بين الأسقف.',
    cell: 'AL10 / AM10 للسعة، و AD10 لسعة العزم', note: 'N ≤ Pu من المعادلة اللي تحت. و Ac مساحة مقطع الحائط بين الأسقف، و k زي ما اتحدد في الخطوة الرابعة.\n\nالشيت بياخد السعة من AL10 / AM10؛ الكود بياخد سعة الحائط من ٦-٥٦ على مقطع الحائط كله — الرقم هنا من الكود مش من الشيت. وk في ٦-٥٦ مش k بتاع خطوة ٤: ص. ٦-٦١ بتعرّفه لوحده كمعامل بيتحدد من تقييد طرفي الحائط (تلات قيم مطبوعة في الصفحة)، فماتخلطش الاتنين.',
    clauses: [WallClause('معادلة ٦-٥٦', '٦-٦١')], status: WallStepStatus.inApp, assumption: false),
  WallGuideStep(key: 'shear', n: '١٢', title: 'القص', check: 'q_max من ٦-٦٥، وαc من ص. ٦-٩٣، وقص الزلازل ×١٫٢٥.',
    cell: null, note: 'الحد الأعلى للمقاومة q_max من المعادلة ٦-٦٥ ص. ٦-٩٢، وتصنيف αc من ص. ٦-٩٣ — الاتنين في المعادلة اللي تحت. وللحوائط ذات المطاولة القص التصميمي ١٫٢٥ × المحسوب من الزلزال. والخرسانة بتُهمل في المنطقة الحرجة بشرط إن أقصى ضغط محوري من أحمال الزلازل أقل من ٠٫٠٥ من مقاومة مقطع الخرسانة، على طول الحائط. ونسبة التسليح الجذعي μst من المعادلة ٤-٣٤.\n\nمفيش خانة قص للحوائط في الشيت — أعمدة الشيت Pu و M1 و M2 بس. الرقم من بند الحوائط ٦-٨-٣-٥ مش من معادلات القص العامة في الباب الرابع. والبند بيدي q_max بس ومش بيحدد عمق فعال، فالمساحة مقطع الحائط الكامل t × Lw مش ٠٫٨ × Lw زي الكمرات.',
    clauses: [WallClause('٦-٨-٣-٥ (مقاومة القص لحوائط القص)', '٦-٩٢ و ٦-٩٣'), WallClause('٦-٨-٣-٤ (مقاومة الانحناء لحوائط القص)', '٦-٩٢'), WallClause('معادلة ٦-٦٥', '٦-٩٢')], status: WallStepStatus.missing, assumption: false),
  WallGuideStep(key: 'cover', n: '١٣', title: 'الغطاء والمتانة', check: 'الغطاء الأدنى حسب فئة التعرض من جدول ٤-١٣.',
    cell: 'AH10 = cov_w + d_cs + d_c/٢ = ٤١ مم ثابت', note: 'الغطاء الأدنى للحوائط والبلاطات المصمتة حسب فئة التعرض: fcu ≤ ٢٥ ← ٢٠ / ٢٥ / ٣٠ / ٤٠ مم، وfcu > ٢٥ ← ٢٠ / ٢٠ / ٢٥ / ٣٥ مم — و Wmax = ٠٫٣٠ / ٠٫٢٠ / ٠٫١٥ / ٠٫١٠ مم\n\nافتراض الشيت: ٢٥ مم ثابت (cov_w) لكل الحالات، مش مربوط بفئة التعرض ولا بفحص جدول ٤-١٣. والـ٤١ في AH10 هو البعد لمركز التسليح مش الغطاء الصافي. النتيجة: ٢٥ مم بيعدي فئة ١ و٢ بس — فئة ٣ عايزة ٣٠ وفئة ٤ عايزة ٤٠، فغطاء الحائط في الشيت غلط في فئتين من الأربعة. وفئة التعرض نفسها من جدول ٤-١١ (بيئة العنصر) مش رقم يتختار بحرية. وعرض الشرخ Wmax (جدول ٤-١٢) وعوامله (ص. ٤-٧٠) مش محسوبين في الشيت ولا في المحرك.',
    clauses: [WallClause('جدول ٤-١١ (فئة التعرض حسب بيئة العنصر)', '٤-٦٨'), WallClause('جدول ٤-١٢ (Wmax حسب الفئة)', '٤-٦٩'), WallClause('جدول ٤-١٣ (الغطاء الأدنى)', '٤-٧٢')], status: WallStepStatus.sheetOnly, assumption: true),
  WallGuideStep(key: 'fire', n: '١٤', title: 'الحريق', check: 'السمك والغطاء من جدول ٢-٢٩ حسب مدة الحريق.',
    cell: null, note: 'سمك الحائط والغطاء من جدول ٢-٢٩ حسب المدة (٣٠ دقيقة إلى ٤ ساعات) ونسبة التسليح μ — والغطاء الأكبر بين الحريق وجدول ٤-١٣\n\nالشيت مابيفحصش الحريق للحوائط خالص؛ الفحص في المصنف للأعمدة بس (جدول ٢-٢٨ ص. ٢-٤١).',
    clauses: [WallClause('٢-٤-٤-٣-٢-٥', '٢-٤٠'), WallClause('جدول ٢-٢٩', '٢-٤١')], status: WallStepStatus.missing, assumption: false),
  WallGuideStep(key: 'seismic', n: '١٥', title: 'الزلازل', check: 'المنطقة الحرجة، ورتبة الخرسانة ≥ ٢٥ N/mm².',
    cell: null, note: 'للحوائط ذات المطاولة: المنطقة الحرجة لا تقل عن الأكبر من سدس الارتفاع الكلي وطول الحائط، وبسقف ضعف طول القطاع — ورتبة الخرسانة ≥ ٢٥ N/mm² في كل الأحوال. وللحوائط القصيرة: التصنيف والتسليح العام بس\n\nقراءة ما بعد ص. ٦-٨٠: الكود يصنّف الحائط القصير (hw/lw < ٢، ص. ٦-٧٨) ويقول بيقاوم الزلزال بمقاومة القص، وبعدها مفيش بند تفصيلي خاص بيه. تسليح ٦-٨-٣-٣ (ص. ٦-٩١) مكتوب للحوائط عموماً، والمنطقة الحرجة و١٫٢٥× للقص للحوائط ذات المطاولة بس. الباب بينتهي بـ ٦-٩ خرسانة سابقة الصب ص. ٦-٩٤.',
    clauses: [WallClause('٦-٨-١-٣-١', '٦-٨٠'), WallClause('٦-٨-٣-٣', '٦-٩١'), WallClause('٦-٨-٣-٥', '٦-٩٢ و ٦-٩٣')], status: WallStepStatus.missing, assumption: false),
];
