// GENERATED from slabs-guide.json — do not hand-edit.
// Source: ECP 203/2025 printed headings, read in our copy (a 200 ppi scan, no text layer).
// Equations live in the JSON `eq` tree; the app draws them from there.

enum SlabStepStatus { missing, sheetOnly, inApp, assumption }

class SlabClause { final String ref; final String page; const SlabClause(this.ref, this.page); }

class SlabGuideStep {
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<SlabClause> clauses;
  final SlabStepStatus status;
  final bool assumption;
  const SlabGuideStep({required this.key, required this.n, required this.title, required this.check,
    this.cell, this.note, required this.clauses, required this.status, this.assumption = false});
}

class WallGap { final String title, clause, app, why; const WallGap(this.title, this.clause, this.app, this.why); }

class WallMove { final String ref, was, now; const WallMove(this.ref, this.was, this.now); }

const List<SlabGuideStep> wallGuideSteps = [
  SlabGuideStep(key: 'type', n: '١', title: 'نوع البلاطة', check: 'لو النسبة أقل من ٢ تبقى اتجاهين، والتطبيق بيقف عندها ومش بيصممها',
    cell: 'نسبة البحرين L / S', note: 'التعريف المطبوع بيقول إن المستطيلة المرتكدة على حوافها الأربع تسري عليها قواعد الاتجاه الواحد لو نسبة المستطيلية r زادت على ٢، وده نفس الحد اللي التطبيق بيستخدمه في الاتجاه التاني.',
    clauses: [SlabClause('٦-٢-١-٢', '٦-٤'), SlabClause('٦-٢-١-٣', '٦-٧')], status: SlabStepStatus.inApp, assumption: false),
  SlabGuideStep(key: 'tmin', n: '٢', title: 'السمك الأدنى للاتجاه الواحد', check: 't لا تقل عن L/30 أو L/35 أو L/40 حسب الاستناد، ولا عن ٨٠ مم أو ١٢٠ مم',
    cell: 't', note: 'السمك في التطبيق مدخل بيكتبه المستخدم، ومفيش خطوة بتقارنه بالحد الأدنى المطبوع. والبند بيسمح بالاستغناء عن حساب الترخيم لو السمك مش أقل من قيم جدول ٤-١٠، والجدول ده أرقامه نسبة بحر إلى عمق كلي مش L/30 وL/35 وL/40.',
    clauses: [SlabClause('٦-٢-١-٢-١', '٦-٤'), SlabClause('جدول ٤-١٠', '٤-٦٥')], status: SlabStepStatus.missing, assumption: false),
  SlabGuideStep(key: 't2w', n: '٣', title: 'السمك في الاتجاهين', check: 't ≥ أكبر من ١٠٠ مم ومن قيمة المعادلة ٤-٨٢',
    cell: 't', note: 'المعادلة بتشتغل بشرط بحور أقل من ٦ متر وحمل حي لا يزيد على ٥ كن/م² وعناصر غير إنشائية لا تتأثر بالترخيم. التطبيق بيستخدم المعادلة ويقرّب السمك لعشرة مم فوقها.',
    clauses: [SlabClause('٤-٣-١-٢-٤', '٤-٦٦'), SlabClause('[٤-٨٢]', '٤-٦٦')], status: SlabStepStatus.inApp, assumption: false),
  SlabGuideStep(key: 'mom1', n: '٤', title: 'عزوم البلاطة المستمرة', check: 'المقام ٨ أو ١٠ أو ١٢ للموجب، و١٠ أو ١٢ للسالب، و٢٤ للطرف الحر',
    cell: 'موجب وسالب', note: 'البند بيقبل تحليل البلاطة ككمرة مستمرة على كراكيز جاسئة حرة الدوران، بشرط ضمان وضع تسليح العزوم السالبة في مكانه أثناء الصب. والشكل ٦-٢ بيرسم توزيع العزوم على البحور المتساوية.',
    clauses: [SlabClause('٦-٤-ب', '٦-٦'), SlabClause('٦-٤-ج', '٦-٦'), SlabClause('٦-٤-د', '٦-٦'), SlabClause('شكل ٦-٢', '٦-٦')], status: SlabStepStatus.inApp, assumption: false),
  SlabGuideStep(key: 'mmin', n: '٥', title: 'عزم منتصف البحر عند حمل حي ثقيل', check: 'لو الحمل الحي أكبر من ضعف الميت يتحسب عزم سالب في منتصف البحر',
    cell: 'mMinTop', note: 'البند بيقول العزوم السالبة في منتصف البحور تتحسب عند الأحمال الحية الثقيلة، وفي الصب الميلبي يُسمح بتخفيضها للنصف لأن الكمرات بتساعد في مقاومة الانحناء.',
    clauses: [SlabClause('[٦-٥]', '٦-٦')], status: SlabStepStatus.inApp, assumption: false),
  SlabGuideStep(key: 'd', n: '٦', title: 'العمق الفعّال', check: 'd = t − الغطاء − نصف القطر، وd1 = d − القطر',
    cell: 'd و d1', note: 'd1 هو العمق اللي البند بيستخدمه في حد أدنى التسليح، وهو أرضية الشيت نفسه.',
    clauses: [], status: SlabStepStatus.inApp, assumption: false),
  SlabGuideStep(key: 'asmin', n: '٧', title: 'الحد الأدنى للتسليح', check: 'نسبة لا تقل عن 0.6/fy من مساحة القطاع الخرساني الفعلي Ac، ولا عن ٠٫١٥٪ أو ٠٫١٨٪',
    cell: 'Asmin', note: 'البند بيسميها «مساحة القطاع الخرساني الفعلي Ac»، يعني في شريحة عرضها متر: ألف في السمك. والصلب الطري العادي حدوده ٠٫٢٥٪، والنتوءات عالية المقاومة ٠٫١٥٪ عند fcu من 30 وأقل، و٠٫١٨٪ عند fcu من 40 وأعلى.',
    clauses: [SlabClause('٦-٢-١-٢-٣', '٦-٦')], status: SlabStepStatus.inApp, assumption: false),
  SlabGuideStep(key: 'shear', n: '٨', title: 'القص', check: 'q = Q على b·d، وq_cu من جذر نسبة fcu إلى γc في الشيت',
    cell: 'q و q_cu', note: 'التطبيق بيقارن إجهاد القص بمقاومة الخرسانة، ولو الإجهاد عدى الحد الأول بينزل بالمقاومة لنسبة أقل. بند القص للبلاطات لسه مقروءش، والحدين اللي في الكود متسجلين هنا من الشيت.',
    clauses: [], status: SlabStepStatus.inApp, assumption: false),
  SlabGuideStep(key: 'defl', n: '٩', title: 'الترخيم', check: 'الترخيم بيتحكم فيه السمك، ومفيش حساب ترخيم تاني في التطبيق',
    cell: '—', note: 'السمك هو اللي بيحكم على الترخيم في الاتجاهين، والاتجاه الواحد بيمشي على حد السمك الأدنى. جدول ٤-١٠ بيقيس نسبة البحر إلى العمق الكلي، والاتجاه الواحد في التطبيق مش بيتحقق منه.',
    clauses: [SlabClause('جدول ٤-١٠', '٤-٦٥'), SlabClause('٤-٣-١-٢-٤', '٤-٦٦')], status: SlabStepStatus.inApp, assumption: false),
  SlabGuideStep(key: 'ab', n: '١٠', title: 'نصيب كل اتجاه في الاتجاهين', check: 'α = ٠٫٥r − ٠٫١٥، وβ = ٠٫٣٥ على مربع r',
    cell: 'α و β', note: 'الجدول والمعدلتين بيتفقوا عند r يساوي ١ و١٫٥، وعند ٢ الجدول بيدي ٠٫٠٨ والمعدلة ٠٫٠٨٧٥، فالفرق تقريب في الجدول.',
    clauses: [SlabClause('[٦-٨]', '٦-٨'), SlabClause('جدول ٦-٧', '٦-٨')], status: SlabStepStatus.inApp, assumption: false),
  SlabGuideStep(key: 'plate', n: '١١', title: 'جدول معاملات البلاطة', check: 'التطبيق بياخد أكبر عزم من مسار الكود ومن مسار الجدول',
    cell: 'β− و β+ للبحرين', note: 'مصدر الجدول غير معرّف في الكود، والشيت نفسه بيسجل ده. عزم السالب بيتاخد من مسار الجدول لوحده لأن مسار الكود مابيدي عزم سند من عنده.',
    clauses: [], status: SlabStepStatus.sheetOnly, assumption: true),
  SlabGuideStep(key: 'ribbed', n: '١٢', title: 'البلاطات المعصبة والمسطحة', check: 'مش بتتصمم في التطبيق، والسطر بيقول كده',
    cell: '—', note: 'الشاشة بتقول إن المعصبة والمسطحة مش داخلة في التصميم، والبلاطة المصمتة بس هي اللي بتتصمم.',
    clauses: [], status: SlabStepStatus.missing, assumption: false),
  SlabGuideStep(key: 'det', n: '١٣', title: 'تفاصيل تسليح البلاطة', check: 'تباعد ≤ ٢٠٠ مم، توزيع ≥ خُمس الرئيسي وبأربعة أسياخ في المتر على الأقل، وشبكة علوية لسمك أكبر من ١٦٠ مم',
    cell: 'التباعد والتوزيع والشبكة', note: 'البند ٦-٢-١-٢-٣ «التسليح» بيبدأ في ص. ٦-٦ بحد أدنى التسليح، وبيكمل في ص. ٦-٧ ببنود من ٢ لـ ٩: تمديد نصف التسليح الرئيسي عند خمس البحر الخالص، وتباعد لا يزيد على ٢٠٠ مم في مناطق العزوم، وتوزيع عمودي لا يقل عن خُمس مقطع التسليح الرئيسي وبأربعة أسياخ في المتر على الأقل، وأقطار ٦ مم للرئيسي و٨ مم للمكسيحة، وشبكة علوية في البلاطات اللي سمكها أكبر من ١٦٠ مم بنسبة لا تقل عن ٢٠٪ وبحد أدنى ٨٨٥ مم²/م. التطبيق مابيتحققش من البنود دي.',
    clauses: [SlabClause('٦-٢-١-٢-٣', '٦-٦ و ٦-٧')], status: SlabStepStatus.missing, assumption: false),
];
