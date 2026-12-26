// What has to be tested on site, from chapters 8 and 9 of the 2025 print.
//
// Every row was read out of the code and carries its clause, its printed page
// and the text the clause states. Nothing is carried across from another
// element, and nothing is carried from the prestressed appendix: the sampling
// frequency printed there (one sample per 100 m3) belongs to prestressed works,
// and putting it on ordinary reinforced concrete would be a number with a real
// page behind it and the wrong element in front of it.
//
// Three things about the shape, all of them the code's own:
//
//  * The frequency is a frequency per pour, not per element. Clause 8-2-ج asks
//    for cubes every pour day and per 50 m3 of the first truck, then per 100 m3
//    more, and it triggers on a change of element as well as a change of grade -
//    so the same rows belong on the slab, the column and the footing, and none
//    of them is "the element's test".
//  * Acceptance (clause 8-8) is a statement about a SET of results: a percentage
//    of results below the characteristic strength, and a running mean of three.
//    It cannot be evaluated from one element's numbers, so it is written here as
//    a rule to satisfy on site and never as a verdict the engine passes.
//  * Two of these are the code being SILENT rather than the app forgetting:
//    chapter 9 prints no cover number at all (it refers out to 3-3-4-3-b and
//    tables 2-5 to 2-9), and no test is stated for welding or for a mechanical
//    splice anywhere in chapters 4 and 9 or in table 8-2-a. Both are rows here,
//    with the pages that show the silence, because a gap a reader can see is
//    not the same as a gap nobody mentions.
import '../l10n.dart';
import '../source_ref.dart';
import 'verification_check.dart';

const String _before = 'قبل الصب';
const String _beforeEn = 'BEFORE THE POUR';
const String _during = 'أثناء الصب';
const String _duringEn = 'DURING THE POUR';
const String _after = 'بعد الصب';
const String _afterEn = 'AFTER THE POUR';

/// Chapters 8 and 9 as read. One list, so a row cannot exist on one element's
/// tab and be missing from another's for the same clause.
const List<SiteTest> kSiteTests = [
  SiteTest(
    id: 'cement-physical-mechanical-and-chemical-',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: الأسمنت — الخصائص الفيزيائية والميكانيكية والكيميائية',
    nameEn: 'Cement - physical, mechanical and chemical properties',
    conditionAr: 'عند بداية التوريد وكلما تغير المصدر ومرة كل شهر أو كل ٥٠٠ طن أيهما أقرب حديثاً وكلما استدعى الأمر. القبول: تحقيق متطلبات المواصفة. جدول (٨-٢-أ) دورية اختبارات ضبط جودة مواد الخرسانة المسلحة',
    conditionEn: 'At the start of supply and whenever the source changes, once a month or per 500 t whichever is sooner, and whenever required. Acceptance: the standard\'s requirements are met.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'cement-setting-time-soundness-mortar-com',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: الأسمنت — زمن الشك · ثبات الحجم · مقاومة الضغط للمونة الأسمنتية · التحليل الكيميائي',
    nameEn: 'Cement - setting time, soundness, mortar compressive strength, chemical analysis',
    conditionAr: 'عند اعتماد المصدر وبداية التوريد وإذا استدعى الأمر. القبول: تحقيق متطلبات المواصفة',
    conditionEn: 'At source approval and the start of supply, and if required. Acceptance: the standard\'s requirements are met.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'aggregate-crushing-or-abrasion-resistanc',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: الركام — مقاومة التهشيم أو مقاومة البري (لوس أنجلوس)',
    nameEn: 'Aggregate - crushing or abrasion resistance (Los Angeles)',
    conditionAr: 'عند اعتماد المصدر وكل ٢٠٠٠ م٣ وتوريد وعند تغير المصدر وكما استدعى الأمر. القبول: تحقيق متطلبات المواصفة',
    conditionEn: 'At source approval and every 2000 m3, on supply and on a change of source, and as required. Acceptance: the standard\'s requirements.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'aggregate-alkali-activity-x-ray-diffract',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: الركام — النشاط القلوي · التحليل بالأشعة السينية المتفرقة · التحليل البتروجرافي · ثبات الحجم',
    nameEn: 'Aggregate - alkali activity, X-ray diffraction, petrographic analysis, soundness',
    conditionAr: 'عند اعتماد المصدر وعند تغير المصدر أو كلما لزم الأمر وعلى الأقل مرة سنوياً. القبول: تحقيق متطلبات المواصفة',
    conditionEn: 'At source approval, on a change of source or whenever needed, and at least once a year. Acceptance: the standard\'s requirements.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'aggregate-visual-inspection',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: الركام — الفحص البصري',
    nameEn: 'Aggregate - visual inspection',
    conditionAr: 'كل شحنة. القبول: تحقيق متطلبات المواصفة',
    conditionEn: 'Every load. Acceptance: the standard\'s requirements.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'aggregate-grading-clay-and-fine-material',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: الركام — التدرج · الطين والمواد الناعمة',
    nameEn: 'Aggregate - grading, clay and fine materials',
    conditionAr: 'عند بداية التوريد وكل ٥٠٠ م٣. القبول: تحقيق متطلبات المواصفة',
    conditionEn: 'At the start of supply and every 500 m3. Acceptance: the standard\'s requirements.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'aggregate-organic-impurities-in-the-fine',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: الركام — الشوائب العضوية بالنسبة للركام الصغير',
    nameEn: 'Aggregate - organic impurities in the fine aggregate',
    conditionAr: 'عند بداية التوريد وكل ١٠٠٠ م٣ من كل شحنة وعند تغير المصدر وكما استدعى الأمر. القبول: تحقيق متطلبات المواصفة',
    conditionEn: 'At the start of supply and every 1000 m3 of each load, on a change of source, and as required. Acceptance: the standard\'s requirements.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'aggregate-sulphates-so3-chlorides-cl-abs',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: الركام — محتوى الكبريتات SO3 · محتوى الكلوريدات Cl · نسبة الامتصاص · معامل التقطيع ومعامل الشكل',
    nameEn: 'Aggregate - sulphates SO3, chlorides Cl, absorption, crushing and shape index',
    conditionAr: 'عند بداية التوريد وكل ٥٠٠ م٣ من كل شحنة وعند تغير المصدر. القبول: تحقيق متطلبات المواصفة',
    conditionEn: 'At the start of supply and every 500 m3 of each load, and on a change of source. Acceptance: the standard\'s requirements.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'mixing-water-suspended-matter-chlorides-',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: ماء الخلط — تقدير المواد العالقة · الكلوريدات · الكبريتات · الأملاح الكلية الذائبة',
    nameEn: 'Mixing water - suspended matter, chlorides, sulphates, total dissolved salts',
    conditionAr: 'عند البدء في الاستخدام لأول مرة (باستثناء الماء الصالح للشرب) وكلما تغير المصدر ومرة كل ٣ أشهر. القبول: تحقيق متطلبات المواصفة',
    conditionEn: 'At first use, except for potable water; on every change of source; and once every 3 months. Acceptance: the standard\'s requirements.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'admixtures-homogeneity-and-performance-r',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: الإضافات — متطلبات التجانس · متطلبات الأدائية',
    nameEn: 'Admixtures - homogeneity and performance requirements',
    conditionAr: 'قبل التعاقد والتوريد لكل شحنة (التجانس) وقبل التعاقد والتوريد وكلما استدعى الأمر (الأدائية). القبول: تحقيق متطلبات المواصفة',
    conditionEn: 'Homogeneity: before the contract and supply, and for every load. Performance: before the contract and supply, and whenever required. Acceptance: the standard\'s requirements.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'reinforcement-steel-dimensions-and-weigh',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'المواد: صلب التسليح — المقاسات والأوزان (عينة واحدة) · الشد (عينتان) · الثني على البارد · الشكل الهندسي · التحليل الكيميائي',
    nameEn: 'Reinforcement steel - dimensions and weights (one sample), tension (two samples), cold bending, geometry, chemical analysis',
    conditionAr: 'رسالة حتى ٥٠ طن: عينة لكل قطر من نفس الرتبة · رسالة أكبر من ٥٠ طن: عينتان لكل قطر من نفس الرتبة · عند بداية التوريد وعند تغير المصدر. القبول: تحقيق متطلبات المواصفة. حاشية *: العينة ٤ قطع بطول لا يقل عن ١ م لكل قطعة',
    conditionEn: 'A consignment up to 50 t: one sample per diameter of the same grade. Over 50 t: two samples per diameter of the same grade. Also at the start of supply and on a change of source. The table\'s footnote: a sample is 4 pieces, each at least 1 m long.',
    source: SourceRef.code('Table 8-2-a', page: '8-8'),
  ),
  SiteTest(
    id: 'fresh-concrete-the-trial-mix',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'الخرسانة الطازجة: الخلطة التأكيدية — التحقق من صلاحية الخلطة',
    nameEn: 'Fresh concrete - the trial mix',
    conditionAr: 'قبل التوريد للموقع لكل رتبة (جاهزة) · قبل التنفيذ لكل رتبة (معلوبة بالموقع). القبول: التحقق من صلاحية الخلطة',
    conditionEn: 'Before supply to site for every grade of ready-mixed concrete, and before execution for every grade mixed on site.',
    source: SourceRef.code('Table 8-2-b', page: '8-9'),
  ),
  SiteTest(
    id: 'cover-the-minimum-cover-to-be-held',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'التسليح: الغطاء الخرساني — تحديد الحد الأدنى للغطاء',
    nameEn: 'Cover - the minimum cover to be held',
    conditionAr: 'القبول: ألا يقل سمك الغطاء عن القيم المعطاة في بند (٣-٣-٤-٣-ب) · وللمنشآت التي قد تتعرض للتخريب: القيم الواردة بالجداول من (٢-٥) إلى (٢-٩). الباب التاسع نفسه ما فيهوش أرقام غطاء — بيحيل لبند ٣-٣-٤-٣-ب وجداول ٢-٥…٢-٩',
    conditionEn: 'The cover is not less than the values of clause 3-3-4-3-b, and for structures exposed to attack, the values of tables 2-5 to 2-9. Chapter 9 itself prints no cover number.',
    source: SourceRef.code('9-8 (مطبوع 8-9)', page: '9-18'),
  ),
  SiteTest(
    id: 'reinforcement-rust-mill-scale-and-oil',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'التسليح: حالة الأسياخ — الصدأ وقشور الصناعة والزيوت',
    nameEn: 'Reinforcement - rust, mill scale and oil',
    conditionAr: 'القبول: خالٍ تماماً من الزيوت والشحومات · الصدأ/القشور يجوز إزالته بفرش السلك أو السفع بالرمال بشرط ألا يزيد نقص الوزن على ٢٪ وألا يزيد نقص القطر على ٠٫٢ مم (≤١٠ مم) / ٠٫٣ مم (>١٠ حتى ٢٠ مم) / ٠٫٥ مم (>٢٠ مم)',
    conditionEn: 'Free of oil and grease. Rust and scale may be removed by wire brushing or sand blasting provided the weight loss is not over 2 % and the diameter loss not over 0.2 mm (to 10 mm), 0.3 mm (over 10 to 20 mm), 0.5 mm (over 20 mm).',
    source: SourceRef.code('9-7-ج', page: '9-17'),
  ),
  SiteTest(
    id: 'welded-crossing-bars',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'وصلات التسليح: اللحام — تجميع الأسياخ المتقاطعة باللحام',
    nameEn: 'Welded crossing bars',
    conditionAr: 'القبول: غير مسموح إلا بموافقة المهندس المشرف · والوصل نفسه: تراكب أو لحام إذا كان مسموحاً به طبقاً لنوعية الصلب أو وصل ميكانيكي، مع عدم الوصل في مناطق الإجهادات القصوى. مفيش فحص منصوص عليه للحام أو للوصل الميكانيكي في البابين ٤ و٩ ولا في جدول (٨-٢-أ) — الفحص الوحيد المطلوب على الصلب هو عينات الشد/الثني قبل الصب',
    conditionEn: 'Not permitted without the supervising engineer\'s approval. The splice itself: a lap, welding where the steel type allows it, or a mechanical splice, with no splice in the highest-stress zones. No test is stated for welding or for a mechanical splice in chapters 4 and 9 or in table 8-2-a: the only test the steel carries is the tension and bending samples before the pour.',
    source: SourceRef.code('9-7-ط · 4-2-5-4', page: '9-17 · 4-57'),
  ),
  SiteTest(
    id: 'fresh-concrete-slump',
    stageAr: _during,
    stageEn: _duringEn,
    nameAr: 'الخرسانة الطازجة: الهبوط — تقييم الهبوط',
    nameEn: 'Fresh concrete - slump',
    conditionAr: 'عند أخذ عينات مقاومة الضغط ولكل سيارة خرسانة في حالة الأجواء الحارة وكلما استدعى الأمر. القبول: الهبوط المطلوب ± ٥٠ مم للهبوط المطلوب < ١٠٠ مم · ± ١٠ مم للهبوط المطلوب ١٠٠ مم · ± ٣٠ مم للهبوط المطلوب > ١٠٠ مم',
    conditionEn: 'When the compressive-strength samples are taken, for every truck in hot weather, and whenever required. Acceptance: the required slump plus or minus 50 mm below 100 mm, plus or minus 10 mm at 100 mm, and plus or minus 30 mm above 100 mm.',
    source: SourceRef.code('Table 8-2-b', page: '8-9'),
  ),
  SiteTest(
    id: 'fresh-concrete-entrained-air',
    stageAr: _during,
    stageEn: _duringEn,
    nameAr: 'الخرسانة الطازجة: الهواء المحبوس — تحديد نسبة الهواء',
    nameEn: 'Fresh concrete - entrained air',
    conditionAr: 'عند إجراء الخلطة التأكيدية ومرة كل شهر وعند تغير نوع الإضافات (جاهزة) · وفي حالة عدم استخدام إضافات مرة كل ٣ شهور (معلوبة). القبول: الزيادة في الهواء على خلطة التحكم لا يزيد على ٢٪ · محتوى الهواء الكلي بالخلطة لا يزيد على ٣٪',
    conditionEn: 'At the trial mix, once a month, and on a change of admixture type (ready-mixed); once every 3 months where no admixture is used (site-mixed). Acceptance: the increase over the control mix is not more than 2 %, and total air content not more than 3 %.',
    source: SourceRef.code('Table 8-2-b', page: '8-9'),
  ),
  SiteTest(
    id: 'fresh-concrete-density',
    stageAr: _during,
    stageEn: _duringEn,
    nameAr: 'الخرسانة الطازجة: الكثافة — كثافة الخرسانة',
    nameEn: 'Fresh concrete - density',
    conditionAr: 'عند إجراء الخلطة التأكيدية',
    conditionEn:
        'At the trial mix. The table states no acceptance value for density.',
    source: SourceRef.code('Table 8-2-b', page: '8-9'),
  ),
  SiteTest(
    id: 'fresh-concrete-temperature',
    stageAr: _during,
    stageEn: _duringEn,
    nameAr: 'الخرسانة الطازجة: الحرارة — قياس درجة الحرارة',
    nameEn: 'Fresh concrete - temperature',
    conditionAr: 'لكل سيارة خرسانة في حالة الأجواء الحارة ولكل عينة يجري عليها اختبار الهبوط. القبول: لا تزيد على ٣٥° م. ملاحظة الجدول: العينة تُسحب من منتصف السيارة أو بعد تفريغ ١٥٪ من الحمولة للجاهزة، ومن الثلث الأوسط للمخلوطة بالموقع',
    conditionEn: 'For every truck in hot weather and for every sample the slump test is made on. Acceptance: not above 35 C. The table\'s note: the sample is taken from the middle of the truck or after 15 % of the load is discharged for ready-mixed, and from the middle third for site-mixed.',
    source: SourceRef.code('Table 8-2-b', page: '8-9'),
  ),
  SiteTest(
    id: 'hardened-concrete-compressive-strength-c',
    stageAr: _during,
    stageEn: _duringEn,
    nameAr: 'الخرسانة المتصلدة: مقاومة الضغط — أخذ مكعبات مقاومة الضغط',
    nameEn: 'Hardened concrete - compressive-strength cubes',
    conditionAr: 'عند اختلاف رتبة الخرسانة أو اختلاف العناصر الإنشائية (أساسات – حوائط – أعمدة – أسقف) وكل يوم صب: ٦ مكعبات لأول ٥٠ م٣ من سيارة أو قلبة واحدة، و٦ مكعبات لكل ١٠٠ م٣ زيادة في نفس يوم الصب. القبول: تحقيق متطلبات البند ٨-٨. نصف العينات عند عمر أسبوع والنصف الآخر عند ٢٨ يوماً · ويمكن اختبار عينات إضافية عند ٥٦ أو ٩٠ يوماً في حالة رغبة المهندس الاستشاري',
    conditionEn: 'On a change of concrete grade or of structural element (footings, walls, columns, slabs), and every pour day: 6 cubes for the first 50 m3 of a truck or one batch, and 6 cubes for every 100 m3 more in the same pour. Acceptance follows clause 8-8. The table\'s note: half the samples at one week and half at 28 days, with extra samples at 56 or 90 days if the consultant asks.',
    source: SourceRef.code('Table 8-2-c', page: '8-10'),
  ),
  SiteTest(
    id: 'compaction-immersion-vibrators-or-form-v',
    stageAr: _during,
    stageEn: _duringEn,
    nameAr: 'أثناء الصب: الدمك — الدمك الميكانيكي بالهزازات الغاطسة أو هزازات سطح الفرم',
    nameEn: 'Compaction - immersion vibrators or form vibrators',
    conditionAr: 'أثناء صب الخلطة وحتى انتهاء الصب. القبول: شخص متخصص مدرب · التوقف عند انتهاء ظهور فقاقيع الهواء · عدم إحداث انفصال حبيبي · إبعاد الهزاز الغاطس عن صلب التسليح · عدم إحداث قلقلة في الخرسانة السابقة أو زحزحة الأسياخ أو تغيير مقاسات الفرم',
    conditionEn: 'During the pour and until it ends. Acceptance: a trained operator; stop when air bubbles stop appearing; no segregation; keep the immersion vibrator clear of the reinforcement; do not disturb concrete already placed, move bars, or change the formwork.',
    source: SourceRef.code('9-6-4', page: '9-14'),
  ),
  SiteTest(
    id: 'cover-spacers-and-chairs',
    stageAr: _during,
    stageEn: _duringEn,
    nameAr: 'التسليح: البطايات والكراسي — المحافظة على سمك الغطاء أثناء الصب',
    nameEn: 'Cover - spacers and chairs',
    conditionAr: 'القبول: قطع أسمنتية لا تقل مقاومتها عن المقاومة المميزة للخرسانة، أو كراسي صلب أو بلاستيك، على مسافات مناسبة في كلا الاتجاهين وبطريقة تضمن عدم حدوث صدأ · كراسي للشبكة العلوية بقطر يتحمل أوزان التسليح والعمالة · يُمنع ظهور صلب التسليح على السطح. الكراسي بنوعيات أخرى مسموحة بشرط مقاومة لا تقل عن المميزة وخالية من المواد الضارة وبعد اعتماد استشاري المشروع',
    conditionEn: 'Concrete spacers not weaker than the concrete\'s characteristic strength, or steel or plastic chairs, at suitable spacing in both directions and in a way that prevents corrosion; chairs for the top mesh sized to carry the steel and the labour; no bar may show on the surface.',
    source: SourceRef.code('9-7-و · 9-7-ز · 9-7-ه', page: '9-17'),
  ),
  SiteTest(
    id: 'acceptance-of-compressive-strength-resul',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr: 'الخرسانة المتصلدة: قبول النتائج — تقييم النتائج الروتينية للخرسانة المتصلدة',
    nameEn: 'Acceptance of compressive-strength results',
    conditionAr: 'كل نتيجة اختبار = متوسط نتائج المكعبات من نفس القلبة (لا تقل عن ٣ مكعبات). القبول: أ: ألا تقل نتيجة أي اختبار عن ٩٠٪ من المقاومة المميزة وألا تزيد نسبة الاختبارات التي لم تحقق المقاومة المميزة على ٥٪ من العدد الكلي · ب: ألا يقل متوسط نتائج هذا الاختبار والاختبارين السابقين له إن وجدا لنفس الرتبة ولنفس المورد (المقاول) عن المقاومة المميزة. يتم استبعاد نتيجة أي مكعب يقل عن أو يزيد على متوسط نتائج المكعبات بأكثر من ٢٠٪ ويحسب الاختبار كمتوسط للمكعبات الباقية',
    conditionEn: 'Each test result is the mean of the cubes of one batch, at least 3 cubes. (a) No result below 90 % of the characteristic strength, and not more than 5 % of all results below the characteristic strength. (b) The mean of this result and the two before it, for the same grade and the same supplier, is not below the characteristic strength. A cube more than 20 % away from its batch mean is excluded and the test is the mean of the rest.',
    source: SourceRef.code('8-8', page: '8-10'),
  ),
  SiteTest(
    id: 'striking-formwork-and-the-inspection-aft',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr: 'بعد الصب: الفرم والفك — فك الشدات والفرم في المواعيد المحددة · الفحص البصري للهيكل الخرساني بعد فك الشدات والفرم والأمر بترميم العيوب السطحية المرصودة · إجراء اختبارات مقاومة الضغط للعينات في مواعيدها',
    nameEn: 'Striking formwork and the inspection after it',
    conditionAr: 'في المواعيد المحددة',
    conditionEn: 'Strike the formwork at the stated times, inspect the frame visually after striking, order the repair of the surface defects found, and run the compressive-strength tests on their dates.',
    source: SourceRef.code('8-7', page: '8-10'),
  ),
  SiteTest(
    id: 'curing-wet-curing-duration',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr: 'بعد الصب: المعالجة — مدة المعالجة الرطبة',
    nameEn: 'Curing - wet curing duration',
    conditionAr: 'ابتداءً من وقت تصلد السطح. القبول: مدة لا تقل عن ٧ أيام · ويجوز تخفيضها في حالة استخدام إضافات معالجة/الوصول لـ٨٠٪ من المقاومة. «يلزم معالجة الخرسانة بحيث تكون في حالة رطبة تماماً ابتداءً من وقت تصلد السطح لمدة لا تقل عن سبعة أيام» — الطرق: رش مياه خالية من الأملاح، تغطية بالخيش مع رش مستمر، أو مركبات معالجة معتمدة، أو بخار',
    conditionEn: 'Starts at the moment the surface sets. Not less than 7 days, and it may be shortened where a curing admixture is used or 80 % of the strength is reached. The clause: the concrete is kept fully wet from the moment the surface sets for not less than seven days. Methods: clean water spray, hessian with continuous spraying, approved curing compounds, or steam.',
    source: SourceRef.code('9-6-5-أ', page: '9-14'),
  ),
  SiteTest(
    id: 'curing-the-steam-cycle-for-precast-eleme',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr: 'بعد الصب: المعالجة بالبخار — دورة البخار للعناصر سابقة الصب',
    nameEn: 'Curing - the steam cycle for precast elements',
    conditionAr: 'تُستخدم للعناصر سابقة الصب بعد مرور ساعتين من زمن الصب. القبول: رفع حرارة العنصر إلى ٦٠° م خلال ٤ ساعات (وقد تمتد إلى ٦ ساعات حسب سمك العنصر) ثم تخفيضها إلى حرارة الجو خلال ٣ ساعات ثم استمرار الترطيب',
    conditionEn: 'Used for precast elements after two hours from casting. Acceptance: raise the element to 60 C over 4 hours (up to 6 hours by element thickness), reduce to ambient over 3 hours, then keep it wet.',
    source: SourceRef.code('9-6-5-ب', page: '9-14'),
  ),
  SiteTest(
    id: 'protecting-fresh-concrete-from-rain-and-',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr:
        'بعد الصب: الوقاية — وقاية الخرسانة حديثة الصب من المطر والجفاف السريع',
    nameEn: 'Protecting fresh concrete from rain and rapid drying',
    conditionAr: 'فور الصب. القبول: تغطية كاملة بغطاء مناسب من وقت انتهاء الصب حتى الوقت الذي يصبح فيه السطح صلداً بدرجة كافية',
    conditionEn: 'Immediately after the pour. Acceptance: full covering from the end of the pour until the surface is hard enough.',
    source: SourceRef.code('9-6-5-ج', page: '9-14'),
  ),
  SiteTest(
    id: 'tolerances-of-the-built-dimensions',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr: 'الخرسانة: التفاوتات — تفاوتات الأبعاد المنفذة',
    nameEn: 'Tolerances of the built dimensions',
    conditionAr: 'القبول: محاور الأعمدة والكمرات والحوائط: ± ٥ مم في أي مكان أو لكل ٦٠٫٠ متر · البعد الكلي للمنشأ (بحد أقصى ٣٥ متر): ± ٢٥ مم · الاستقامة الرأسية طبقاً للجدول (٩-١)',
    conditionEn: 'Column, beam and wall axes: plus or minus 5 mm anywhere or per 60.0 m. Overall dimension of the structure (35 m maximum): plus or minus 25 mm. Verticality per table 9-1.',
    source: SourceRef.code('9-9-2', page: '9-18'),
  ),
  SiteTest(
    id: 'records-kept-signed-and-indexed',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr: 'التسجيلات: حفظ المستندات والتقارير وفهرستها',
    nameEn: 'Records - kept, signed and indexed',
    conditionAr:
        'نظام ضبط الجودة يحدد طرق حفظ المستندات والتسجيلات وطرق المحافظة عليها '
        'والمدة اللازمة للحفظ، وعلى المقاول التأكد من توقيع أو موافقة الجهة '
        'المختصة على كل التسجيلات والتقارير، مع فهارس للمحتويات لتسهيل الرجوع '
        'إليها. وتشمل: تقارير اختبارات المعامل · إصلاح الأجهزة والمعدات · نماذج '
        'الفحص والاستلام · المواصفات والكودات المستخدمة · محاضر فحص المواد · '
        'شهادات المنشأ · حالات عدم المطابقة وطرق التصرف فيها · تدريب ومؤهلات '
        'فريق ضبط الجودة · تقارير تصميم الخلطات · نتائج التقييم الإحصائي · '
        'الصور الفوتوغرافية للمراحل الهامة · تقارير معايرة الأجهزة. '
        'القبول: كل تسجيل محفوظ ومدة حفظه محددة وموقّع من الجهة المختصة ومفهرس.',
    conditionEn:
        'The quality system sets how documents and records are kept, for how '
        'long, and how they are preserved; the contractor makes sure every '
        'record and report is signed or approved by the competent authority, '
        'and the contents are indexed so they can be found again. The set '
        'covers laboratory test reports, equipment repair, inspection and '
        'handover forms, the standards and codes used, material inspection '
        'minutes, certificates of origin, non-conformities and how they were '
        'disposed of, training and qualifications of the quality team, mix '
        'design reports, statistical evaluation results, photographs of the '
        'important stages, and equipment calibration reports. Acceptance: every '
        'record is kept, its retention period is set, it is signed by the '
        'competent authority, and it is indexed.',
    source: SourceRef.code('8-11', page: '8-17'),
  ),
  SiteTest(
    id: 'non-destructive-tests-for-guidance-only',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr: 'الاختبارات غير المتلفة — للاسترشاد فقط',
    nameEn: 'Non-destructive tests - guidance only',
    conditionAr:
        'تُستخدم عند عدم استيفاء نتائج الضغط للمقاومة، أو عند الشك في مقاومة '
        'عنصر لا توجد لخرسانته نتائج اختبارات: مطرقة الارتداد أو الموجات '
        'الصوتية أو أي جهاز آخر، وذلك للاسترشاد، مع كل احتياطات المواصفات '
        'والمعايرة ودليل الاختبارات المعملية. ومطرقة الارتداد يُسترشد بنتائجها '
        'بشرط توافر أحد أمرين: منحنيات تصحيحية تربط قيم المطرقة بالإجهادات '
        'الفعلية لخرسانة مماثلة المقاومة، أو مقارنة جزء من نتائج المطرقة مع '
        'نتائج قلوب لنفس العناصر ونفس مكان الاختبار، وألا تقل عينة المقارنة عن '
        '٢٠٪ من مجموع نتائج المطرقة وبما لا يقل عن ست نتائج.',
    conditionEn:
        'Used when compressive results do not meet the required strength, or '
        'where an element in doubt has no test results: the rebound hammer, '
        'ultrasonic waves or any other device, for guidance only, with every '
        'precaution in the device standard, its calibration and the laboratory '
        'manual. The rebound hammer guides only if one of two things holds: the '
        'user has correction curves relating hammer readings to actual stresses '
        'in concrete of comparable strength, or part of the hammer results are '
        'compared with cores from the same elements at the same test location, '
        'with the comparison sample at least 20% of the total hammer results and '
        'at least six results.',
    source: SourceRef.code('8-12', page: '8-17'),
  ),
  SiteTest(
    id: 'concrete-cores-three-at-least',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr: 'اختبار القلب الخرساني',
    nameEn: 'Concrete cores',
    conditionAr:
        'تُؤخذ القلوب عند عدم استيفاء نتائج الضغط للمقاومة أو الشك في مقاومة عنصر '
        'لا توجد لخرسانته نتائج أثناء الإنشاء، ولا يؤثر أخذها على أمان المنشأ، '
        'وتُحدد أماكنها بمعرفة المهندس الاستشاري أو ممثله. القبول: متوسط '
        'المقاومة الفعلية للمكعبات المحسوبة من نتائج ثلاثة قلوب على الأقل لا يقل '
        'عن ٧٥٪ من المقاومة المطلوبة، وألا تقل مقاومة أي مكعب من نتائج أي قلب عن '
        '٦٥٪ منها. وتُملأ الفتحات بمونة غير قابلة للانكماش بسمك ١٠ مم حتى ٣٠٪ من '
        'العمق، وتُبخ لمدة ٦ ساعات على الأقل.',
    conditionEn:
        'Cores are taken when compressive results do not meet the required '
        'strength, or where an element in doubt has no construction-time '
        'results. Taking them must not affect the safety of the structure, and '
        'the consultant or his representative sets their locations. Acceptance: '
        'the mean strength of the cubes calculated from at least three cores is '
        'not less than 75% of the required strength, and no cube from any core '
        'is below 65% of it. The holes are filled with non-shrink mortar to '
        '10 mm at 30% of the depth and cured by spraying for at least six hours.',
    source: SourceRef.code('8-13', page: '8-17 · 8-18'),
  ),
  SiteTest(
    id: 'load-test-of-elements-and-structures',
    stageAr: _after,
    stageEn: _afterEn,
    nameAr: 'تجربة تحميل العناصر والمنشآت الخرسانية',
    nameEn: 'Load test of concrete elements and structures',
    conditionAr:
        'تُجرى للكمرات والبلاطات عند الشك في كفاءة المنشأ، ولا يجوز إجراؤها قبل '
        'مرور ٢٨ يوماً على الأقل من تاريخ صب الخرسانة. تُؤخذ القراءات الأساسية '
        'لسهم الانحناء قبل التحميل مباشرة، ثم يُعرض الجزء لحمل يعادل ١٫٠٤ من '
        'الأحمال الدائمة + ١٫٦ من الأحمال الحية على أربع مراحل متساوية تقريباً، '
        'وتُقلَّل الأحمال المكافئة بمقدار الأحمال الدائمة الموجودة فعلاً وقت '
        'الاختبار. قراءات السهم الأقصى وعرض الشروخ بعد ٢٤ ساعة من وضع الأعمال '
        'النهائية، ثم يُرفع الحمل وتُؤخذ القراءة بعد ٢٤ ساعة من رفعه. القبول: '
        'δmax لا يزيد على L²/(20000·t) — المعادلتان (٨-٧) و(٨-٨) — وألا يقل '
        'الجزء المسترد من السهم بعد ٢٤ ساعة من رفع الحمل عن ٨٥٪ (و٨٠٪ إذا زاد '
        'السهم على الحد) وأن تكون الشروخ في الحدود المسموح بها وبدون شروخ جديدة '
        'في البلاطات سابقة الإجهاد. وإلا يُعاد الاختبار بعد ٧٢ ساعة من رفع '
        'الأحمال بحمل ٠٫٨٥ [١٫٤ الدائمة + ١٫٦ الحية] ناقص الدائمة وقت الاختبار.',
    conditionEn:
        'Carried out on beams and slabs where the adequacy of the structure is '
        'in doubt, and never before 28 days from the date of casting. Deflection '
        'readings are taken immediately before loading, then the part is loaded '
        'to 1.04 dead + 1.6 live in four roughly equal stages, with the '
        'equivalent load reduced by the dead load actually present at the time '
        'of the test. Maximum deflection and crack widths are read 24 hours '
        'after the final load is placed, and again 24 hours after the test load '
        'is removed. Acceptance: deflection not more than L2/(20000 t) - '
        'equations (8-7) and (8-8) - recovery 24 hours after removal not less '
        'than 85% of the maximum deflection (80% where the deflection exceeded '
        'the limit), cracks within the permitted widths, and no new cracks in '
        'prestressed slabs. Otherwise the test is repeated after 72 hours at '
        '0.85 [1.4 dead + 1.6 live] minus the dead load at the time of test.',
    source: SourceRef.code('8-14', page: '8-18 · 8-20'),
  ),
  SiteTest(
    id: 'ready-mixed-concrete-quality-control',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'ضبط جودة الخرسانة الجاهزة',
    nameEn: 'Quality control of ready-mixed concrete',
    conditionAr:
        'التأكد من استيفاء كافة المواد ومراحل صناعة الخرسانة لمتطلبات الصب '
        'للخرسانة الجاهزة، وكذلك متطلبات المشروع طبقاً لما هو وارد في المواصفة '
        'الفنية للخرسانة الجاهزة عادية الوزن الصادرة عن المركز القومي لبحوث '
        'الإسكان والبناء والباب الثاني من هذا الكود.',
    conditionEn:
        'Every material and every stage of manufacture is checked against the '
        'placing requirements for ready-mixed concrete and against the project '
        'requirements, as stated in the technical specification for normal-weight '
        'ready-mixed concrete issued by the Housing and Building National '
        'Research Centre, and in chapter 2 of this code.',
    source: SourceRef.code('8-15', page: '8-20'),
  ),
  SiteTest(
    id: 'hot-weather-concrete-quality-control',
    stageAr: _during,
    stageEn: _duringEn,
    nameAr: 'ضبط جودة خرسانة الأجواء الحارة',
    nameEn: 'Quality control of concrete in hot weather',
    conditionAr:
        'التأكد من استيفاء كافة المواد ومراحل صناعة الخرسانة متطلبات الصب في '
        'الأجواء الحارة، وكذلك متطلبات المشروع طبقاً لما هو وارد في المواصفة '
        'الفنية لصناعة الخرسانة في الأجواء الحارة الصادرة عن المركز القومي لبحوث '
        'الإسكان والبناء والباب الثاني من هذا الكود.',
    conditionEn:
        'Every material and every stage of manufacture is checked against the '
        'placing requirements in hot weather and against the project '
        'requirements, as stated in the technical specification for concrete in '
        'hot weather issued by the Housing and Building National Research '
        'Centre, and in chapter 2 of this code.',
    source: SourceRef.code('8-16', page: '8-21'),
  ),
  SiteTest(
    id: 'self-compacting-concrete-quality-control',
    stageAr: _before,
    stageEn: _beforeEn,
    nameAr: 'ضبط جودة الخرسانة ذاتية الدمك',
    nameEn: 'Quality control of self-compacting concrete',
    conditionAr:
        'التأكد من استيفاء كافة المواد وعمليات التصميم لمتطلبات الصب للخرسانة '
        'ذاتية الدمك، وكذلك متطلبات المشروع طبقاً لما هو وارد في المواصفة الفنية '
        'للخرسانة ذاتية الدمك الصادرة عن المركز القومي لبحوث الإسكان والبناء '
        'والباب الثاني من هذا الكود.',
    conditionEn:
        'Every material and every design operation is checked against the '
        'placing requirements for self-compacting concrete and against the '
        'project requirements, as stated in the technical specification for '
        'self-compacting concrete issued by the Housing and Building National '
        'Research Centre, and in chapter 2 of this code.',
    source: SourceRef.code('8-17', page: '8-21'),
  ),
];

/// The note every element carries under its site rows: what the list is, and
/// where it stops.
const String kSiteTestsScopeAr =
    'البنود دي بتتطبق على الصبة، مش على العنصر: التكرار لكل يوم صب ولكل ٥٠ م٣، '
    'وبيتغير بتغير العنصر أو الرتبة (بند ٨-٢-ج). وقبول النتائج (٨-٨) حكم على '
    'مجموعة نتائج مش على عنصر واحد، فمكانه هنا كشرط يتنفّذ في الموقع مش كحكم '
    'بيطلع من أرقام العنصر. وغطاء الخرسانة ما لوش رقم في الباب التاسع — البند '
    'بيحيل لبند ٣-٣-٤-٣-ب وجداول ٢-٥ إلى ٢-٩. واللحام والوصل الميكانيكي مفيش '
    'لهم فحص منصوص عليه في البابين ٤ و٩ ولا في جدول ٨-٢-أ. '
    'وصياغة الشرط في كل صف هي صياغة البند نفسه من الطبعة — عربي فصيح زي '
    'الكود — وأي كلام من التطبيق حوالين الصف بيفضل بالعامية زي باقي الشاشات.';
const String kSiteTestsScopeEn =
    'These clauses apply to the pour, not to the element: the frequency is per '
    'pour day and per 50 m3, and it changes with a change of element or grade '
    '(clause 8-2-ج). Acceptance (8-8) is a rule about a set of results and not '
    'about one element, so it sits here as something to satisfy on site, not as '
    'a verdict the element numbers produce. Cover has no number in chapter 9: '
    'the clause refers out to 3-3-4-3-b and tables 2-5 to 2-9. And welding and '
    'mechanical splices have no stated test in chapters 4 and 9 or in table '
    '8-2-a. The condition in each row is the clause\'s own wording from the '
    'print, in the code\'s formal Arabic; everything the app says around a row '
    'stays in the app\'s own voice.';

/// The site rows for one element.
///
/// Chapters 8 and 9 are written for the work rather than for the element, so
/// every cast element carries the same rows. An element the code says nothing
/// element-specific about is not given a borrowed row: it gets this list and
/// the note that says where the list stops.
/// What each element actually has, and so which scopes of chapter 8 apply to
/// it. An element whose id is not here gets no rows at all: a list borrowed
/// from another element is worse than an empty one, because it reads as that
/// element's own requirements.
const Map<String, Set<SiteScope>> kElementScopes = {
  'slabs': {SiteScope.pour, SiteScope.reinforcement},
  'beams': {SiteScope.pour, SiteScope.reinforcement},
  'columns': {SiteScope.pour, SiteScope.reinforcement},
  'footings': {SiteScope.pour, SiteScope.reinforcement},
  'combined_footings': {SiteScope.pour, SiteScope.reinforcement},
  'pile_caps': {SiteScope.pour, SiteScope.reinforcement},
  'walls': {SiteScope.pour, SiteScope.reinforcement},
  'stairs': {SiteScope.pour, SiteScope.reinforcement},
  'ribbed': {SiteScope.pour, SiteScope.reinforcement},
  'waffle': {SiteScope.pour, SiteScope.reinforcement},
  'panelled': {SiteScope.pour, SiteScope.reinforcement},
  'punching': {SiteScope.pour, SiteScope.reinforcement},
  'portal_frame': {SiteScope.pour, SiteScope.reinforcement},
};

/// The site tests that belong to this element: the rows whose scope the
/// element has, and nothing else.
List<SiteTest> siteTestsFor(String elementId) {
  final scopes = kElementScopes[elementId];
  if (scopes == null) return const <SiteTest>[];
  return kSiteTests.where((t) => scopes.contains(t.scope)).toList();
}

/// Chapter 8 clauses that apply to this work and whose bodies have not been
/// read: the number, the printed page and the title come off the chapter index
/// (contents page, PDF 21), and nothing else does. They are listed so the reader
/// sees the gap with its page instead of a shorter list that looks complete.
///
/// A title is not a reading. The moment a clause body is read, its line moves
/// out of here and its row appears above with the frequency and the acceptance
/// rule the clause actually prints.
const List<UnreadClause> kChapter8Pending = <UnreadClause>[];

/// What the unread list above is, and the two rules that keep a number from
/// turning into a different number.
const String kChapter8PendingNoteAr =
    'الأرقام دي من فهرس الباب الثامن نفسه (صفحة المحتويات)، والبند نفسه لسه ما '
    'اتقريش — والعنوان مش قراءة. وحاجة تانية لازم تتقرا قبل أي رقم من الباب ده: '
    'في عنوان الجدول الحرف لاحقة — (٨-٢-أ) و(٨-٢-ب) — وفي رقم البند الحرف بادئة — '
    'ح-٢-١-٢-٤. اللي يحوّل واحد للتاني وهو مش عارف هو بيبص على إيه بيحوّل حرف '
    'لمستوى، وده بالظبط اللي خلى (٨-٢-أ) يبقى بند «تعريفات».';
const String kChapter8PendingNoteEn =
    'These numbers come from chapter 8\'s own contents index, and the clause '
    'bodies have not been read: a title is not a reading. One more rule before '
    'any number out of this chapter is used: in a TABLE title the letter is a '
    'SUFFIX - (8-2-a), (8-2-b) - and in a CLAUSE number the letter is a PREFIX - '
    'ح-2-1-2-4. Converting one into the other without knowing which you are '
    'looking at turns a letter into a level, and that is how (8-2-a) became a '
    'clause about definitions.';
String kChapter8PendingNote() =>
    pickText(kChapter8PendingNoteAr, kChapter8PendingNoteEn);
