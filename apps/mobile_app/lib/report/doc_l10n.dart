import '../l10n.dart';
import '../schedule_engine.dart';

/// The language of the document, which is not the language of the interface.
///
/// He asked for both: «التقارير تتعمل عربي و انجليزي و انا اختار». A man reading
/// the app in English may hand a sheet to an Arabic-speaking site engineer, and
/// the other way round, so the sheet carries its own language, chosen once and
/// passed down to every writer as a parameter. Nothing here reads
/// AppState.instance.language or the platform locale: a report that changed
/// language because a phone was set to Arabic is the bug this exists to stop.
///
/// The key is the English sentence, the same convention lib/l10n.dart uses, so a
/// phrase that already has an Arabic translation there is not typed twice. A
/// missing entry returns the English rather than an empty line, and the test
/// beside this file refuses a missing entry instead of leaving it to be seen.
class DocLang {
  const DocLang._();

  static const String english = 'en';
  static const String arabic = 'ar';

  /// The stored value, or English for anything that is not 'ar'.
  static String of(String? code) => code == arabic ? arabic : english;

  static bool isArabic(String lang) => of(lang) == arabic;
}

/// The Arabic of one phrase, or null when this file has no entry for it.
///
/// [docAr] is the report's own dictionary. [translations] is lib/l10n.dart's,
/// read as a second source: a sentence that already carries an Arabic
/// translation for a screen is the same sentence on paper, and two copies of it
/// are two translations that drift.
String? docArabicOf(String en) => docAr[en] ?? translations[en];

/// One phrase in the document's language.
String docTr(String lang, String en) {
  if (!DocLang.isArabic(lang)) return en;
  return docArabicOf(en) ?? en;
}

/// A phrase with slots. The numbers keep the order the Arabic sentence wants,
/// not the order the English one had, because the Arabic is a whole sentence
/// and not a word-for-word replacement.
String docTrf(String lang, String en, List<String> args) {
  var s = docTr(lang, en);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', args[i]);
  }
  return s;
}

/// A sentence the writer assembled at runtime: the numbers in it are cut back to
/// `{0}`, `{1}` … and the sentence is looked up as a template, so a row that
/// says "required 4 bars, 16 mm" and the same row on another project saying
/// "required 6 bars, 20 mm" are one entry and not two.
///
/// This is how the writers that interpolate directly - `'required ${n} bars'` -
/// are translated without rewriting eight thousand lines of them. A template
/// that is not in the dictionary comes back as the sentence itself, which is
/// visible on the page and caught by the coverage test.
final RegExp _numberRun = RegExp(r'\d+(?:[.\-/×,\u060CΦφ]\d+)*');

/// A run of slots, with only punctuation between them, is one slot: the key
/// written from a source literal says `{}{}` where the sentence prints '4-2-5-1'
/// and the writer cuts it into two numbers, and the same sentence at runtime
/// says `{}` because the whole clause number is one run. Both sides are put
/// through this before they are compared, so a key never misses because of how
/// many numbers a clause reference happens to contain.
final RegExp _slotRun = RegExp(r'(\{\}[\s\-/×,.\u060C]*)+');

String _canonNumbers(String s) => s.replaceAll(_numberRun, '{}');
String _canonSlots(String s) => s.replaceAll(_slotRun, '{}');

/// The dictionary as it is looked up: keys and values through the same two
/// cuts, so a key and the sentence it was written from meet in the middle.
final Map<String, String> _canon = () {
  final m = <String, String>{};
  for (final e in docAr.entries) {
    m.putIfAbsent(
      _canonSlots(_canonNumbers(e.key)),
      () => _canonSlots(e.value),
    );
  }
  return m;
}();

/// The Arabic of a sentence the writer assembled at runtime, or null when this
/// file has no entry for it.
String? _sentenceArabic(String en) {
  final direct = docArabicOf(en);
  if (direct != null) return direct;
  return _canon[_canonSlots(_canonNumbers(en))];
}

/// A writer that appends a note to a finished sentence ('... the same engine.
/// $kSeismicNote') hands over two sentences in one string, and the dictionary
/// carries each of them. This translates what it can and leaves what it cannot:
/// a half-translated line is visible on the page and named by the leak test,
/// which is better than the whole line going back to English.
String? _bySentence(String en) {
  // The longest opening that is in the dictionary wins, and what is left is
  // translated the same way. A note a writer appended after a finished sentence
  // is exactly this: the dictionary carries the sentence, and the tail is either
  // another entry or is left as it is, visible and named by the leak test.
  for (
    var cut = en.lastIndexOf('. ');
    cut > 0;
    cut = en.lastIndexOf('. ', cut - 1)
  ) {
    final head = en.substring(0, cut + 1);
    final headArabic = _sentenceArabic(head);
    if (headArabic == null) continue;
    final tail = en.substring(cut + 1).trim();
    final tailArabic = _sentenceArabic(tail) ?? _bySentence(tail) ?? tail;
    return '$headArabic $tailArabic';
  }
  return null;
}

/// The Arabic of a sentence with its numbers in place, or the sentence itself
/// when nothing matches.
String docTrSentence(String lang, String en) {
  if (!DocLang.isArabic(lang)) return en;
  final slots = _numberRun.allMatches(en).map((m) => m.group(0)!).toList();
  final arabic = _sentenceArabic(en) ?? _bySentence(en);
  if (arabic == null) return en;
  var out = arabic;
  for (final v in slots) {
    if (!out.contains('{}')) break;
    out = out.replaceFirst('{}', v);
  }
  return out;
}

/// Every phrase the report writers print, in Arabic.
///
/// Keyed by the English sentence. A sentence that has slots carries `{0}`, `{1}`
/// in the order the numbers were written in the English, and the Arabic places
/// those same slots where its own word order wants them.
const Map<String, String> docAr = {
  'This sheet has no project name, so it cannot be filed or traced back to a job. Give the project a name and the sheet will print it in the title block.': 'الورقة دي مفيهاش اسم مشروع، فمش ممكن تتحفظ في ملف ولا ترجع لحاجة. سمّي المشروع، والورقة هتطبعه في بلوك العنوان.',
  'REVIEW: a check on this wall has no verdict at all, so the wall is not closed':
      'مراجعة: فيه فحص على الحيطة دي مالوش حكم خالص، فالحيطة مش مقفولة.',

  // --- the shell: the words every sheet carries -------------------------
  'Project': 'المشروع',
  'Date': 'التاريخ',
  'Revision': 'المراجعة',
  'DRAWING': 'الرسم',
  'demo model, not a project of his': 'موديل تجريبي، مش مشروع بتاعه',
  'Integrated RC Design & Quantity Takeoff':
      'تصميم المنشآت الخرسانية المسلحة وحصر الكميات',

  'WIND ON THE BUILDING': 'الريح على المبنى',
  'WHAT THIS PAGE DOES NOT DO': 'اللي الصفحة دي مش بتعمله',
  'ECP {}{} · chapter {} · V to q to k to the net on a surface': 'الكود المصري {}{} · الباب {} · من V إلى q إلى k إلى الضغط الصافي على السطح',
  'NOT COMPUTED, {} refused': 'لم يُحسب، {} مرفوض',
  'The refusals are printed where the numbers would have been, in the same words the screen uses. A page that printed a pressure without the gate behind it would be worse than a blank one.': 'الرفض مطبوع في المكان اللي كان هيكون فيه الأرقام، بنفس كلمات الشاشة. ورقة تطبع ضغط من غير البوابة اللي أنتجته أسوأ من ورقة فاضية.',
  'DRAWN SECTION, WITH ITS DIMENSIONS AND ITS BARS':
      'قطاع مرسوم، بأبعاده وأسياخه',
  'MAIN BARS': 'الحديد الرئيسي',
  '{} mm to the links': '{} مم للكانات',
  "Bars, links, section and cover are the section schedule's own row for {}. The bar mark on this drawing is the mark on that row.": 'الحديد والكانات والقطاع والغطاء هم نفس صف جدول القطاعات للعنصر {}. وعلامة السيخ على الرسم هي العلامة اللي على الصف ده.',
  'Dimension lines print the section in millimetres. The link is the dashed line; the bars are the filled circles, each at the cover, the link and half a bar from the face.': 'خطوط الأبعاد بتحط القطاع بالمليمتر. الكانة هي الخط المتقطع، والأسياخ هي الدواير المليانة، كل سيخ على الغطاء والكانة ونص قطر من الوش.',
  'Column drawing {}': 'رسم العمود {}',
  'cover {} to links': 'غطاء {} للكانات',
  'Bar schedule': 'جدول الحديد',
  'Schedules · bars, counts, weights': 'الجداول · الحديد والأعداد والأوزان',
  'BARS BY MEMBER': 'الحديد حسب العنصر',
  'Stirrups end / max': 'نهاية الكانة / الأقصى',
  'ld (cl {}{}{}{}) {} mm · needs ld + {}d = {} mm · has {}(Mu/Qu) + la = {} mm ·': 'ld (بند {}{}{}{}) {} مم · محتاج ld + {}d = {} مم · عنده {}(Mu/Qu) + la = {} مم ·',
  'Slab marks': 'علامات البلاطات',
  'ECP {}{} · bar-bending schedule · the marks of every slab sheet':
      'الكود المصري {}{} · جدول تقطيع الحديد · علامات كل ورقة بلاطة',
  'SLAB MARKS, FROM THEIR OWN SHEETS': 'علامات البلاطات، من ورقاتها',
  'hooked both': 'بعقافتين',
  'hooked one': 'بعقافة واحدة',
  'main bars only': 'الحديد الرئيسي بس',
  "The schedule is built from the designs this set carries, so a bar here is the bar the member was designed with and not a second opinion. Nothing on this page carries a lap, and the lengths stop at the support. The line under each row prints the code's ld, what cl {}{}{}{}{} asks at a simple support, what the row's own geometry gives, and his ladder beside it as his own sheet's test. This sheet carries the beam lines; the slab marks are on the next sheet, each naming the slab sheet it comes from. The column and wall bars are on their own sheets.": 'الجدول مبني على التصميمات اللي في المجموعة دي، فالسيخ هنا هو السيخ اللي العنصر اتصمم بيه ومش رأي تاني. مفيش وصلة تراكب على الصفحة دي، والأطوال بتقف عند الركيزة. والسطر اللي تحت كل صف بيطبع ld من الكود، واللي بيطلبه البند {}{}{}{}{} عند ركيزة بسيطة، واللي هندسة الصف نفسه بتديه، وسلّمه جنبهم كاختبار ورقته. الورقة دي فيها خطوط الكمرات؛ وعلامات البلاطات في الورقة اللي بعدها، وكل واحدة بتقول ورقة البلاطة اللي جاية منها. وحديد الأعمدة والحيطان في ورقاتهم.',
  'Each mark is the mark its own slab sheet prints, with the same cut length and the same weight, so the two cannot disagree. The cut lengths carry the anchorage his own rules give them and no lap: cl {}{}{}{}{} on printed {}{} is not transcribed. The weights use his own d squared over {}.': 'كل علامة هي نفس العلامة اللي بتطبعها ورقة البلاطة بتاعتها، بنفس طول القطع ونفس الوزن، فمش ممكن الاتنين يختلفوا. وأطوال القطع شايلة التثبيت اللي قواعدَه بتديه ومفيش تراكب: البند {}{}{}{}{} في ص {}{} مش منقول. والأوزان بستخدم d تربيع على {}.',
  'Design report': 'تقرير التصميم',
  'ASTRUCT design report': 'تقرير تصميم ASTRUCT',
  'Abdelrahman Mamdouh Khalaf': 'عبدالرحمن ممدوح خلف',
  'ECP {}{} · one floor, every member designed':
      'الكود المصري {}{} · دور واحد، كل عنصر متصمم',
  'WHAT IS IN THIS SET': 'اللي في المجموعة دي',
  'not in set': 'مش في المجموعة',
  // The cover's contents table: the member names, the page range and the sheet
  // count. A reader of an Arabic set decides what to open from this table.
  'Inputs and loads': 'المدخلات والأحمال',
  'Slab panels': 'البلاطات',
  'Column groups': 'مجموعات الأعمدة',
  'Stair': 'السلم',
  'p {}': 'ص {}',
  'p {} to {}': 'ص {} إلى {}',
  '{} sheet': '{} ورقة',
  '{} sheets': '{} ورقة',
  // The lines that stand in a member's place when the set carries none of it.
  'no combined footing in this project': 'مفيش قاعدة مشتركة في المشروع ده',
  'no pile cap in this project': 'مفيش قاعدة خازوق في المشروع ده',
  'no stair in this project': 'مفيش سلم في المشروع ده',
  'the stair does not fit the room it has, so there is no flight to draw':
      'السلم مش داخل في الحيز اللي عنده، فمفيش قلبة تترسم',
  'The seismic page has not been filled in this project: no zone, no soil class, no storeys. Chapter 8 needs them before a base shear exists.': 'صفحة الزلازل مش متعبّية في المشروع ده: مفيش منطقة ولا نوع تربة ولا أدوار. الباب 8 محتاجهم قبل ما يبقى فيه قوة قاعدة.',
  // The verdict word on the sheet, and the sentence under it. The word is the
  // one the legend at the foot of the page explains, so a sheet that prints
  // REVIEW under a legend that says «مراجعة» explains a word it does not print.
  'DEFINITION': 'تعريف',
  'CLEARS': 'سليم',
  'A route is over its capacity, or the wall is under the seismic minimum of 6-8-3-3, and the numbers are printed above.': 'مسار واحد فوق قدرته، أو الحيطة أقل من الحد الزلزالي في 6-8-3-3، والأرقام مطبوعة فوق.',
  'The exact stress clears qcup. The model still disclaims itself: C_CD is defined in neither print, and the Eq 6-25 pairing is a REVIEW on his own page.': 'الإجهاد بالظبط بيعدّي qcup. والموديل لسه بيبرّئ نفسه: C_CD مش معرّفة في ولا واحد من الطبعتين، وتزويج معادلة 6-25 مراجعة على ورقته هو.',
  'The sheet refuses to pass this row: {}.': 'الورقة بترفض تعدّي الصف ده: {}.',
  'the block is gated on an interior column': 'البلوك مشروط بعمود داخلي',
  'M is not held, so there is nothing to compare':
      'M مش متحقق، فمفيش حاجة تتحط في المقارنة',
  '{} sheets including this cover.': '{} ورقة بما فيها الغلاف ده.',
  'HOW TO READ A SHEET': 'إزاي تقرا الورقة',
  'WHAT THIS SET IS NOT': 'اللي المجموعة دي مش هي',
  "Every quantity on every sheet carries a tag. HIS SHEET means the workbook's own cell or line, reproduced. CODE-VERIFIED means the check was made against the clause named beside it. ARITHMETIC ONLY means the arithmetic was checked and the clause behind it was not. REVIEW means a value could not be established and nothing was assumed to fill it.": 'كل قيمة على كل ورقة معاها تصنيف. «ورقته» معناها خلية أو سطر من الشيت بتاعه، منقول زي ما هو. و«متحقق من الكود» معناه إن الفحص اتعمل على البند المكتوب جنبه. و«حساب فقط» معناه إن الحساب اتراجع والبند اللي وراه لأ. و«مراجعة» معناه إن قيمة مش اتأسست ومفيش حاجة افترضت تملاها.',
  'Each sheet also checks itself: a cover, a bar diameter or a section that appears in two places has to agree in both, and the arithmetic printed beside a number has to reproduce that number.': 'وكل ورقة بتفحص نفسها كمان: الغطاء أو قطر السيخ أو القطاع اللي بيظهر في مكانين لازم يتفق في الاتنين، والحساب المطبوع جنب أي رقم لازم يطلع نفس الرقم.',
  "It is not a checked drawing set. What is in it is listed above and nothing else: the members this set carries, the bar schedule built from their own designs, the punching check when the project holds one, and the foundation sheet. The foundation sheet prints the twelve footings of his workbook through the app engine, which reproduces his own summary block; it is not a footing designed from this model yet, and it says so on the page. The set carries no frame analysis, and the bar schedule carries no lap lengths. The anchorage verdict on the bar schedule is pending the clause that says what a simple support needs, so it is printed as pending and not as a verdict. Every number is the app's own computation, written so a man can read it and check it by hand.": 'المجموعة دي مش طقم رسومات متحقق منه. اللي فيها مكتوب فوق ومفيش غيره: العناصر اللي المجموعة شايلاها، وجدول الحديد المبني على تصميماتها، وفحص الثقب لو المشروع فيه واحد، وورقة الأساسات. وورقة الأساسات بتطبع الاتناشر قاعدة اللي في شيتّه من محرك التطبيق، وده بينتج نفس بلوك الملخص بتاعه؛ ومش قاعدة متصممة من الموديل ده لسه، وده مكتوب على الصفحة. والمجموعة مفيش فيها تحليل إطارات، وجدول الحديد مفيش فيه أطوال تراكب. وحكم التثبيت في جدول الحديد موقوف على البند اللي بيقول الركيزة البسيطة محتاجة إيه، فمطبوع كـ«معلّق» ومش حكم. وكل رقم هو حساب التطبيق نفسه، مكتوب بشكل يقدر راجل يقراه ويتحقق منه بإيده.',

  'SECTION, mm': 'القطاع، مم',
  'As, mm{}': 'As، مم{}',
  'BARS, dir B': 'الحديد، اتجاه B',
  'BARS, dir L': 'الحديد، اتجاه L',
  'Sections and bars': 'القطاعات والحديد',
  'every member the set designs, with the bars it was given':
      'كل عنصر بتصممه المجموعة، بالحديد اللي اتحط له',
  'COLUMNS, ONE ROW PER GROUP': 'الأعمدة، صف لكل مجموعة',
  'BEAMS, ONE ROW PER LINE': 'الكمرات، صف لكل خط',
  'Lines': 'السطور',
  'overview': 'نظرة عامة',
  'the ld line, one for the table': 'طول التماسك: البند 4-2-5-1',
  scheduleNote:
      'سطر ld تحت كل صف هو طول التماسك من الكود مقابل اللي السيخ عنده: '
      'البند 4-2-5-1 بمعاملاته المكتوبة على السطر، ومقارنة البند 4-2-5-3-1 '
      'عند ركيزة بسيطة، (Mu/Qu) + la مقابل ld + 0.30 d. '
      'والسطر ما يقدرش يفحص حاجتين وبيقولها: إن تلت الحديد الموجب داخل في '
      'الركيزة، والـ150 mm من محور الركيزة لنهاية السيخ. '
      'وأطوال التراكب مش مبنية، فمفيش طول هنا شامل وصلة. '
      'والأوزان بمعامل d تربيع على 162.2 وبتعد الحديد الرئيسي بس. '
      'الورقة دي فيها خطوط الكمرات؛ وعلامات البلاطات في ورقة كل بلاطة، '
      'وحديد الأعمدة والحيطان في ورقاتهم.',
  'Beams': 'الكمرات',
  'Tonnes': 'الأطنان',
  'Every row is the design object that produced the sheet for that member, so a mark here and a mark there are the same mark. The column cover is the family cover the design used; where a family chooses no bar the row says so on the next sheet rather than leaving a blank.': 'كل صف هو نفس كائن التصميم اللي طلعت منه ورقة العنصر، فالعلامة هنا والعلامة هناك هي نفس العلامة. وغطاء العمود هو غطاء العائلة اللي التصميم استخدمه؛ ولما عائلة متختارش سيخ، الصف بيقول كده في الورقة اللي بعدها بدل ما يسيب خانة فاضية.',
  'footings, and the families that choose no bar':
      'القواعد، والعائلات اللي متختارش سيخ',
  '{} designed, no bar chosen': '{} متصمم، ومفيش سيخ متختار',
  'FOOTINGS, ONE ROW PER FOOTING': 'القواعد، صف لكل قاعدة',
  'The slab marks are on the bar schedule: {} bars across the panels, each with its mark, its shape, its number and its cut length. They are not repeated here, because the schedule is the sheet the fixer works from and a second copy is a second thing to keep in step.': 'علامات البلاطات في جدول الحديد: {} سيخ على البلاطات، كل واحد بعلامته وشكله وعدده وطول قطعه. ومش مكررة هنا، لأن الجدول هو الورقة اللي الحدّاد بيشتغل منها، والنسخة التانية حاجة تانية لازم تتظبط معاها.',
  'No wall is designed in this set.': 'مفيش حيطة متصممة في المجموعة دي.',
  '{} walls are designed on the Wall pages. That engine chooses no bar and computes no steel, so no row is printed here: the section it designed is on the wall page, and its reinforcement is a REVIEW until the engine makes the choice.': '{} حيطة متصممة في صفحات الحيطان. والمحرك ده مش بيختار سيخ ومش بيحسب تسليح، فمفيش صف مطبوع هنا: القطاع اللي صممه على صفحة الحيطة، وتسليحه «مراجعة» لحد ما المحرك يختار.',
  'A schedule is only as good as its worst row. The footing bar diameter is the family diameter the design used, and the count and spacing on each row are that footing own; a row that could not be designed would say so rather than print a section.': 'الجدول بقدر أضعف صف فيه. وقطر حديد القاعدة هو قطر العائلة اللي التصميم استخدمه، والعدد والتباعد في كل صف بتاع القاعدة نفسها؛ وأي صف مش قادر يتصمم هيقول كده بدل ما يطبع قطاع.',
  'NOT COMPUTED, {} open': 'لم يُحسب، {} مفتوح',
  'A CHECK FAILS': 'في فحص راسب',
  'The place': 'المكان',
  'read from the map': 'مقروء من الخريطة',
  'The soil class': 'رتبة التربة',
  'The importance group': 'مجموعة الأهمية',
  'The spectral type': 'نوع الطيف',
  'The ductility': 'المطاوعة',
  'below limited': 'أقل من المحدودة',
  'The storeys': 'الأدوار',
  'The plan': 'المسقط',
  'eq ({}{}) p.{} and {}{}{}{} p.{}': 'معادلة ({}{}) ص.{} و {}{}{}{} ص.{}',
  'The period from': 'الدور من',
  'the code formula': 'معادلة الكود',
  'the analysis': 'التحليل',
  'annex {}-B p.{} and {}{}{}{} p.{}': 'الملحق {}-ب ص.{} و {}{}{}{} ص.{}',
  'ECP {}{} · chapter {} · the zone to the base shear and the storey forces':
      'الكود المصري {}{} · الباب {} · من المنطقة إلى القص القاعدي وقوى الأدوار',
  'Every line names the clause and the page it came from in ECP {} ({}) chapter {}. A missing input is printed where the number would have been, with the clause that asks for it, and nothing under it was filled in with a plausible number.': 'كل سطر بيسمّي البند والصفحة اللي جاء منها في الكود المصري {} ({}) الباب {}. وأي مدخل ناقص بيتطبع في مكان الرقم مع البند اللي بيطلبه، ومفيش حاجة تحتيه اتملت برقم معقول.',
  'THE CHAIN': 'السلسلة',
  'THE INPUTS': 'المدخلات',
  'Seismic (storeys and checks)': 'الزلازل (الأدوار والفحوص)',
  'Seismic (assumptions and limits)': 'الزلازل (الافتراضات والحدود)',
  'ECP {}{} · chapter {} · what the numbers assume and what is not carried':
      'الكود المصري {}{} · الباب {} · اللي الأرقام بتفترضه واللي مش متحمَّل',
  'Every assumption the calculation made, said out loud, and every part of the chapter this sheet does not carry - each with the clause and page it would have come from.': 'كل افتراض عمله الحساب بيتقال صريح، وكل جزء من الباب الشيت ده مابيشيلهوش، كل واحد ببنده وصفحته اللي كان هيجي منها.',
  'ECP {}{} · chapter {} · the storey forces, the checks, and what is not carried':
      'الكود المصري {}{} · الباب {} · قوى الأدوار والفحوص واللي مش متحمَّل',
  'Storey forces top down, one line per storey; each check carries the limit the chapter states, and every gap is named.': 'قوى الأدوار من فوق لتحت، سطر لكل دور؛ وكل فحص معاه الحد اللي الباب بيقوله، وكل نقص مسمّى.',
  'THE STOREYS': 'الأدوار',
  'THE CHECKS': 'الفحوص',
  'ASSUMPTIONS ON THE RECORD': 'الافتراضات المسجّلة',
  'WHAT THIS SHEET DOES NOT DO': 'اللي الورقة دي مش بتعمله',
  "The sheet's language": 'لغة الورقة',
  'A sheet is set in one language from top to bottom, the one the document was given, so no line is half of each. The screen follows the interface language and the sheet does not: they are two choices and either can be the other.': 'الورقة بتتحط بلغة واحدة من فوق لتحت، هي اللي المستند اداها، فمفيش سطر نصه من هنا ونصه من هنا. والشاشة بتتبع لغة الواجهة والورقة لأ: دي اختيارين وكل واحد يقدر يبقى التاني.',

  'ECP {}{} · shear wall · Eq {}{} and {}{}{} to {}{}{}':
      'الكود المصري {}{} · حيطة قص · معادلة {}{} و {}{}{} إلى {}{}{}',
  'SLENDERNESS AND THE STATE WORD': 'النحافة وكلمة الحالة',
  'H over the laterally supported length': 'H على الطول المدعوم جانبيا',
  'from r and the bracing class': 'من r ورتبة التدعيم',
  'limit {}: {}, or {} when ρ ≥ {} %; {} for bracing {}':
      'الحد {}: {}، أو {} لما ρ ≥ {} %؛ و{} لتدعيم {}',
  'short below {}, slender above it': 'قصيرة تحت {}، ونحيفة فوقها',
  'Slenderness check': 'فحص النحافة',
  'CAPACITY, EQ {}{}': 'المقاومة، معادلة {}{}',
  'Pu over {} × {} f_cu ({} − (kH/{}t)²)':
      'Pu على {} × {} f_cu ({} − (kH/{}t)²)',
  'As,min / As,max': 'As,min / As,max',
  '{} % of Areq, {} % of Ac': '{} % من Areq، و{} % من Ac',
  'the same bracket, on Ac': 'نفس الشريحة، على Ac',
  'Pu over the capacity printed above': 'Pu على المقاومة المطبوعة فوق',
  'MOMENT ROUTE, {}{}{} TO {}{}{}': 'مسار العزم، {}{}{} إلى {}{}{}',
  'mm / kN·m': 'مم / kN·m',
  'λ² t / {}, then Pu δ / {}; zero for a short wall':
      'λ² t / {}، وبعدها Pu δ / {}؛ وصفر للحيطة القصيرة',
  'the largest of M{}, Mi + Madd, M{} + Madd/{} and Pu emin':
      'الأكبر من M{}، وMi + Madd، وM{} + Madd/{}، وPu emin',
  'cover + d_cs + d_c/{}, then L − {} d-prime':
      'الغطاء + d_cs + d_c/{}، وبعدها L − {} d-prime',
  'As,prov / per face': 'As,prov / لكل وش',
  'ρ % of Ac, split between the two faces': 'ρ % من Ac، مقسومة على الوشين',
  'Pb {} kN, Mcb {} kN·m, P{} {} kN': 'Pb {} kN، Mcb {} kN·m، P{} {} kN',
  'A route is over its capacity, or the wall is under the seismic minimum of {}{}{}{}, and the numbers are printed above.': 'مسار فوق مقاومته، أو الحيطة أقل من الحد الزلزالي الأدنى {}{}{}{}، والأرقام مطبوعة فوق.',
  'A value could not be established, so nothing was assumed to fill it.':
      'قيمة مش اتأسست، فمفيش حاجة افترضت تملاها.',
  'Both routes clear on the numbers printed above. The clause behind them has not been checked against a worked example of his, because his walls table holds no rows.': 'المسارين عدوا على الأرقام المطبوعة فوق. والبند اللي وراهم مش متحقق منه على مثال محلول بتاعه، لأن جدول حيطانه مفيهوش صفوف.',
  'short wall': 'حيطة قصيرة',
  'slender wall': 'حيطة نحيفة',
  'PASS on both routes; wall code/model not otherwise verified':
      'ناجح في المسارين؛ حيطة الكود/الموديل مش متحقق منها غير كده',
  'The wall in elevation, to its own proportions, with the vertical bars as placed and the beam it carries across the top. Not computed here, as his own sheet says: the biaxial moment ({}{}, {}{}) because a wall bends in its own plane, the β factor, and the distribution of the steel along the length. In-plane shear is not computed either: section {}{} has one shear clause, {}{}{}{} (p {}{}), and it is for walls treated as plain concrete, waived when the horizontal shear is under {} of the axial or the working shear stress is under {} N/mm². Nothing on this sheet is a shear pass for a reinforced wall. Bar selection is not made here either: the steel is stated as the area each face needs, and no bar size is chosen, so no Ld is printed for a bar this sheet never picked.': 'الحيطة في مسقط رأسي، بنسبها، والحديد الرأسي زي ما اتحط، والكمرة اللي شايلاها فوق. ومش محسوب هنا، زي ما ورقته بتقول: العزم ثنائي الاتجاه ({}{}، {}{}) لأن الحيطة بتلتوي في مستواها، ومعامل β، وتوزيع الحديد على الطول. والقص في المستوى مش محسوب كمان: القسم {}{} فيه بند قص واحد، {}{}{}{} (ص {}{})، وهو لحيطان بتتعامل كخرسانة عادية، ومعفى لما القص الأفقي يبقى أقل من {} من المحوري أو إجهاد القص التشغيلي أقل من {} N/mm². ومفيش حاجة على الورقة دي تعدي قص لحيطة مسلحة. واختيار الأسياخ مش بيتم هنا كمان: التسليح مكتوب كمساحة كل وش محتاجها، ومفيش قطر سيخ متختار، فمفيش Ld مطبوع لسيخ الورقة دي عمرها ما اختارته.',

  'the minimum)': 'الحد الأدنى)',
  'This stair is not detailed, so there is no sheet to draw.':
      'السلم ده مش مفصل، فمفيش ورقة تترسم.',
  'Stair: plan, side view, elevation, sections and schedule':
      'السلم: مسقط، منظر جانبي، واجهة، قطاعات وجدول',
  'FLIGHT {} · {} risers · span {} m': 'القلبة {} · {} قائمة · بحر {} م',
  'As {} mm{}/m  ·  S{} top · S{} across': 'As {} مم{}/م · S{} علوي · S{} عرضي',
  'ECP {}{} has no design clause for stairs: the flight is designed as a one-way solid slab under {}{}{}{}{}, {}{}{}{} and {}{}{}{}.': 'الكود المصري {}{} مفيهوش بند تصميم للسلالم: القلبة متصممة كبلاطة مصمتة باتجاه واحد تحت {}{}{}{}{} و{}{}{}{} و{}{}{}{}.',
  'Geometry limits: {} (the building code, not ECP {}). Top steel over a support: the moment there is negative. L_d = {} mm.': 'حدود الهندسة: {} (كود المباني، مش الكود المصري {}). والحديد العلوي على الركيزة: العزم هناك سالب. L_d = {} مم.',
  'WHAT IT IS': 'إيه هو',
  'TOTAL LENGTH': 'الطول الكلي',
  'BAR SCHEDULE': 'جدول الحديد',
  'Stair: plan, elevation, sections, schedule':
      'السلم: مسقط، واجهة، قطاعات، جدول',
  'SHEET NO.': 'رقم الورقة',
  'ONE FLIGHT': 'قلبة واحدة',
  'TWO FLIGHTS': 'قلبتين',
  'THREE FLIGHTS': 'تلات قلبات',
  'ECP {}{} has no stair clause: the flight is designed as a one-way solid slab under {}{}{}{}{}, {}{}{}{} and {}{}{}{}. Geometry limits: {} (the building code, not ECP {}). The steel over a support is at the top face: the moment there is negative. Landing bars: L_d = {} mm straight, {} mm with a {} deg hook, {} mm available (bearing {} plus a {} mm support).': 'الكود المصري {}{} مفيهوش بند للسلم: القلبة متصممة كبلاطة مصمتة باتجاه واحد تحت {}{}{}{}{} و{}{}{}{} و{}{}{}{}. وحدود الهندسة: {} (كود المباني، مش الكود المصري {}). والحديد على الركيزة في الوش العلوي: العزم هناك سالب. وحديد البسطة: L_d = {} مم على طول، و{} مم بعقافة {} درجة، والمتاح {} مم (ارتكاز {} زائد ركيزة {} مم).',

  'ECP {}{} · punching shear · Eqs {}{}, {}{} to {}{}, {}{}':
      'الكود المصري {}{} · قص الثقب · معادلات {}{} و{}{} إلى {}{} و{}{}',
  'Punching check': 'فحص الثقب',
  'not computed': 'لم يحسب',
  'not entered': 'مش مدخل',
  "Nothing on this sheet is a capacity: the block divides by sqrt(fcu / gamma_c), so without the project's grade there is no capacity to print.": 'مفيش حاجة على الورقة دي مقاومة: البلوك بيقسم على جذر (fcu / gamma_c)، فمن غير رتبة المشروع مفيش مقاومة تتطبع.',
  'This sheet': 'الورقة دي',
  'the concrete grade f_cu is not entered': 'رتبة الخرسانة f_cu مش مُدخلة',
  'CRITICAL PERIMETER AND CAPACITY, EQ {}{}':
      'المحيط الحرج والمقاومة، معادلة {}{}',
  'Fig {}{}: {}(a+b+{}d) interior, {}a+b+{}d edge, a+b+d corner':
      'شكل {}{}: {}(a+b+{}d) داخلي، و{}a+b+{}d حافة، وa+b+d ركن',
  '{} interior, {} edge, {} corner': '{} داخلي، و{} حافة، و{} ركن',
  '({}/d)^{}, capped at {}': '({}/d)^{}، بحد أقصى {}',
  'Eq {}{}-a, -b and -c': 'معادلة {}{}-أ و-ب و-ج',
  'qcup used': 'qcup المستخدم',
  'the smallest of the three, with the {} N/mm² cap':
      'أصغر التلاتة، بحد {} N/mm²',
  'qup = Qup / (bo d)': 'qup = Qup / (bo d)',
  'qup / qcup': 'qup / qcup',
  'Capacity = qcup bo d': 'المقاومة = qcup bo d',
  'MOMENT TRANSFER, SIMPLIFIED, EQ {}{}': 'نقل العزم، مبسّط، معادلة {}{}',
  'q = Q beta / (bo d)': 'q = Q beta / (bo d)',
  'Q max = qcup bo d / beta': 'أقصى Q = qcup bo d / beta',
  'EXACT METHOD, EQS {}{} TO {}{}': 'الطريقة الدقيقة، معادلات {}{} إلى {}{}',
  'interior column only': 'عمود داخلي فقط',
  'his sheet computes this block only at C{} = {}, and leaves it blank otherwise':
      'ورقته بتحسب البلوك ده عند C{} = {} بس، وتسيبها فاضية غير كده',
  'term {} of Jcy': 'الحد {} من Jcy',
  'd((c{}+d)/{})^{}, built as printed': 'd((c{}+d)/{})^{}، مبني زي ما هو مطبوع',
  'term {} / Jcy': 'الحد {} / Jcy',
  'from the two figures beside it on this sheet':
      'من الرقمين اللي جنبه على الورقة دي',
  'The pairing of the Eq {}{} capacity with the Eq {}{} stress is a REVIEW on his own page, not a pass. Nothing on this sheet transfers a moment for an edge or corner column.': 'ربط مقاومة معادلة {}{} بإجهاد معادلة {}{} «مراجعة» على ورقته هو، ومش تعدية. ومفيش حاجة على الورقة دي بتنقل عزم لعمود حافة أو ركن.',
  'interior only': 'داخلي فقط',
  'M not held': 'العزم مش متحمَّل',
  'The exact stress is above the capacity printed above, on the numbers on this sheet.':
      'الإجهاد الدقيق فوق المقاومة المطبوعة فوق، على أرقام الورقة دي.',
  'The exact stress clears qcup. The model still disclaims itself: C_CD is defined in neither print, and the Eq {}{} pairing is a REVIEW on his own page.': 'الإجهاد الدقيق أقل من qcup. والموديل لسه بيتبرأ من نفسه: C_CD مش معرّف في أي نسخة مطبوعة، وربط معادلة {}{} «مراجعة» على ورقته هو.',
  'bo = {} mm, {} column': 'bo = {} مم، عمود {}',

  'ECP {}{} · isolated footings · cl {}{}{}, {}{}{}{}':
      'الكود المصري {}{} · قواعد منفصلة · بند {}{}{} و{}{}{}{}',
  'Foundation sheet': 'ورقة الأساسات',
  'each column ground group, named on its row':
      'كل مجموعة عمود عند الأرض، مسمّاة على صفها',
  'net allowable {} kN/m²': 'صافي المسموح {} kN/m²',
  'Service ratio': 'نسبة الخدمة',
  'Pu / not entered: the dead-to-live split comes from the loads':
      'Pu / مش مُدخل: تقسيم الدائم والحيّ جاي من الأحمال',
  "Pu / {}, this project's loads": 'Pu / {}، أحمال المشروع ده',
  'THE FOOTINGS OF THIS MODEL, FROM ITS OWN COLUMNS':
      'قواعد الموديل ده، من أعمدته',
  '{} · d {} · As {} / {} mm²/m · steel {} kg · q {} kN/m²':
      '{} · d {} · As {} / {} مم²/م · حديد {} كجم · q {} kN/m²',
  '{} · d {} · As {} / {} mm²/m · steel {} kg · q {} kN/m² · {}':
      '{} · d {} · As {} / {} مم²/م · حديد {} كجم · q {} kN/m² · {}',
  'M from the frame, first storey: Mx {} / My {} kNm · ':
      'M من الإطار، الدور الأول: Mx {} / My {} كيلو نيوتن.متر · ',
  'M not from a frame · ': 'مفيش إطار ورا العزم ده · ',
  'Footings, detail': 'القواعد، التفصيل',
  'Nothing on this sheet is a design: with no allowable bearing pressure there is no size to draw.':
      'مفيش حاجة على الورقة دي تصميم: من غير ضغط تحمل مسموح مفيش مقاس يترسم.',
  'NO FOOTING IS DESIGNED': 'مفيش قاعدة متصممة',
  'the design produced no footing': 'التصميم مطلعش قاعدة',
  'THE GOVERNING FOOTING: THE DEPTH IT NEEDED AND THE DOWELS IT CARRIES':
      'القاعدة الحاكمة: العمق اللي احتاجته والdowels اللي شايلاها',
  'Governing footing': 'القاعدة الحاكمة',
  'the highest utilisation of the {} rows above': 'أعلى استغلال في {} صف فوق',
  'd for punching': 'd للثقب',
  'from the punching check, cl {}{}{}{}': 'من فحص الثقب، بند {}{}{}{}',
  'd for shear': 'd للقص',
  'from one-way shear, cl {}{}{}{} with eq {}{}, p.{}{}':
      'من القص باتجاه واحد، بند {}{}{}{} بمعادلة {}{}، ص.{}{}',
  'd for flexure': 'd للانحناء',
  'from the flexure check, cl {}{}{}': 'من فحص الانحناء، بند {}{}{}',
  'the largest of the three, which is what fixes the thickness':
      'أكبر التلاتة، وهو اللي بيحدد السمك',
  'Thickness adopted': 'السمك المعتمد',
  'at {} mm, {} mm²/m against {} minimum':
      'عند {} مم، {} مم²/م مقابل حد أدنى {}',
  'Band B, central strip': 'شريحة B، الشريط الأوسط',
  'Band L, central strip': 'شريحة L، الشريط الأوسط',
  'Bar length B / L': 'طول السيخ B / L',
  'the cut length the detail needs, before laps (laps are not carried)':
      'طول القطع اللي التفصيل محتاجه، قبل التراكب (التراكب مش متحمل)',
  'Dowel count': 'عدد الdowels',
  'Dowel anchorage into the footing': 'تثبيت الdowels في القاعدة',
  'Dowel steel / mesh steel': 'حديد الdowels / حديد الشبكة',
  'the two quantities that are in the total but were never on this page':
      'الكميتين اللي في الإجمالي ومكانوش على الورقة دي',
  'SUMMARY OF THIS MODEL, RECOMPUTED FROM THE ROWS ABOVE':
      'ملخص الموديل ده، محسوب تاني من الصفوف اللي فوق',
  'Footing area': 'مساحة القاعدة',
  'Reinforced concrete': 'خرسانة مسلحة',
  'Plain concrete': 'خرسانة عادية',
  'The governing footing is the one whose utilisation is highest. {} The dowel count and its compression length are what the column detail needs and were never on this page before. The summary below is recomputed from the rows on page one and not copied from anywhere.': 'القاعدة الحاكمة هي اللي استغلالها أعلى. {} وعدد الdowels وطول ضغطها هما اللي تفصيل العمود محتاجه ومكانوش على الورقة دي قبل كده. والملخص اللي تحت محسوب تاني من صفوف الصفحة الأولى ومش منقول من أي مكان.',
  'Every number on this page is the app footing engine on this model, the same call the Footings screen makes: each footing takes its column ground group axial and moments, the column section and the column bar count, because the dowels continue the column bars. The service action is his method, the factored load over one global ratio, labelled as a ratio wherever it prints, and the net allowable pressure is an input from the geotechnical report. Where a size differs from his, the row says by how many grid steps; where it is smaller than his, the row is REVIEW and says both plan areas rather than printing a smaller footing. His own twelve are on the next sheet, through the same engine.': 'كل رقم على الصفحة دي هو محرك قواعد التطبيق على الموديل ده، نفس النداء اللي شاشة القواعد بتعمله: كل قاعدة بتاخد الحمل المحوري والعزوم لمجموعة عمودها عند الأرض، وقطاع العمود وعدد أسياخه، لأن الdowels بتكمل حديد العمود. والفعل الخدمي هو طريقته، الحمل المصمم على نسبة عامة واحدة، ومكتوب «نسبة» في كل مكان بيتطبع فيه، وصافي الضغط المسموح مدخل من تقرير الجيوتقنية. ولما مقاس يختلف عن مقاسه، الصف بيقول بكام خط شبكة؛ ولما يبقى أصغر منه، الصف «مراجعة» وبيقول مساحتي المسقط بدل ما يطبع قاعدة أصغر. والاتناشر بتوعه في الورقة اللي بعدها، بنفس المحرك.',

  '{} × {} m, {} mm, set by {}': '{} × {} م، {} مم، محدد ب{}',
  'd actual {} mm, so the depth check clears by {} mm. cl {}{}{}, p.{}{}: not less than {} mm, not less than the smaller column dimension, with shear on the concrete alone per {}{}{}{} (eq {}{}) and punching per {}{}{}{}': 'd الفعلي {} مم، ففحص العمق بيعدي ب{} مم. بند {}{}{}، ص.{}{}: مش أقل من {} مم، ومش أقل من أصغر بعد في العمود، والقص على الخرسانة لوحدها حسب {}{}{}{} (معادلة {}{}) والثقب حسب {}{}{}{}',
  'the middle {} mm carries {}% of the B steel: {} mm²/m in the strip against {} mm²/m spread evenly, the rest taken from the edges, cl {}{}{}{}{}, Eq [{}{}], p.{}{}': 'النص الأوسط {} مم شايل {}% من حديد B: {} مم²/م في الشريط مقابل {} مم²/م موزعة بالتساوي، والباقي بياخده من الأطراف، بند {}{}{}{}{}، معادلة [{}{}]، ص.{}{}',
  'the middle {} mm carries {}% of the L steel: {} mm²/m against {} mm²/m spread evenly, cl {}{}{}{}{}, Eq [{}{}]': 'النص الأوسط {} مم شايل {}% من حديد L: {} مم²/م مقابل {} مم²/م موزعة بالتساوي، بند {}{}{}{}{}، معادلة [{}{}]',

  'bored cast in situ': 'خازوق مصبوب في المكان',
  'driven precast': 'خازوق مدقوق سابق الصب',
  'micro pile': 'خازوق دقيق',
  'continuous flight auger': 'خازوق حفر مستمر (CFA)',
  'Foundation and piles': 'الأساسات والخوازيق',
  'The {} print has no pile chapter: no capacity clause, no spacings and no minimum pile reinforcement. The capacity on this sheet is an engineering practice calculation, stated as such, with its factors printed.': 'نسخة {} المطبوعة مفيهاش باب للخوازيق: مفيش بند مقاومة، ولا تباعدات، ولا حد أدنى لتسليح الخازوق. والمقاومة على الورقة دي حساب ممارسة هندسية، ومكتوب كده، بمعاملاتها مطبوعة.',
  'Borehole {} · practice calculation, no pile clause in this print':
      'جسة {} · حساب ممارسة، مفيش بند خوازيق في النسخة دي',
  'Capacity source': 'مصدر المقاومة',
  'engineering practice, not a clause': 'ممارسة هندسية، مش بند',
  'see the note above': 'شوف الملاحظة اللي فوق',
  'FOUNDATION TYPE': 'نوع الأساس',
  'The soil recommends': 'التربة بتوصي ب',
  'from the boreholes and the founding level': 'من الجسات ومنسوب التأسيس',
  'The engineer chose': 'المهندس اختار',
  'chosen against the recommendation, no reason entered':
      'مختار عكس التوصية، ومفيش سبب مدخل',
  'YOUR CHOICE': 'اختيارك',
  'rejected by the soil; the reason is on the screen':
      'مرفوض من التربة؛ والسبب على الشاشة',
  'SOIL PROFILE': 'قطاع التربة',
  'level {} to {}': 'منسوب {} إلى {}',
  'level not entered': 'المنسوب مش مدخل',
  'PILE CAPACITY': 'مقاومة الخازوق',
  'Base area': 'مساحة القاعدة',
  'from diameter': 'من القطر',
  'Shaft perimeter': 'محيط الساق',
  'Unit end bearing': 'مقاومة ارتكاز الوحدة',
  '{} cu or Nq sigma': '{} cu أو Nq sigma',
  'End bearing': 'ارتكاز القاعدة',
  'unit × area': 'الوحدة × المساحة',
  'Skin friction': 'الاحتكاك الجانبي',
  'sum over the layers': 'مجموع على الطبقات',
  'bearing + skin': 'ارتكاز + احتكاك',
  'FROM THE TOTAL LOAD': 'من الحمل الكلي',
  'Total load': 'الحمل الكلي',
  'Pile count': 'عدد الخوازيق',
  'load ÷ capacity at the chosen length': 'الحمل ÷ المقاومة عند الطول المختار',
  'Load per pile': 'الحمل على الخازوق',
  'load ÷ count': 'الحمل ÷ العدد',
  'Length that carries it': 'الطول اللي بيشيله',
  'shortest length whose capacity carries the share':
      'أقصر طول مقاومته بتشيل النصيب',
  'Tip level': 'منسوب النهاية',
  'ground level less founding less length':
      'منسوب الأرض ناقص التأسيس ناقص الطول',
  'Bearing layer': 'طبقة الارتكاز',
  'the layer at the tip': 'الطبقة عند النهاية',
  'the design as entered': 'التصميم زي ما اتدخل',
  'INCOMPLETE INPUTS': 'مدخلات ناقصة',
  'A sand layer carries SPT and no friction angle, so its skin is zero. The capacity above is short, not a result.': 'طبقة رملية فيها SPT ومفيش زاوية احتكاك، فاحتكاكها صفر. والمقاومة اللي فوق ناقصة، ومش نتيجة.',
  'enter phi from the report': 'اكتب phi من التقرير',
  'REVIEW: {} warning(s) about where the pile tip lands':
      'مراجعة: {} تحذير عن مكان نهاية الخازوق',
  'PRACTICE: the capacity is an engineering calculation; this print of the code has no pile clause': 'ممارسة: المقاومة حساب هندسي؛ والنسخة المطبوعة من الكود مفيهاش بند خوازيق',

  'Footings, reinforced': 'قواعد مسلحة',
  'the {} footings on the Footings pages': 'ال{} قاعدة اللي في صفحات القواعد',
  'Footings, plain (lean)': 'قواعد عادية (نظافة)',
  'the same pages, the blinding under each footing':
      'نفس الصفحات، النظافة تحت كل قاعدة',
  'the {} column groups on the Column pages':
      'ال{} مجموعة أعمدة في صفحات الأعمدة',
  'Footings': 'القواعد',
  'Pile cap': 'قاعدة الخازوق',
  'the cap on the Pile cap pages: {} × {} × {} mm':
      'القاعدة اللي في صفحات قاعدة الخازوق: {} × {} × {} مم',
  'Combined footing': 'قاعدة مشتركة',
  'from its self weight {} kN over {} kN/m³, on the Combined footing pages':
      'من وزنها الذاتي {} kN على {} kN/m³، في صفحات القاعدة المشتركة',
  'Concrete, total': 'الخرسانة، الإجمالي',
  'the five lines above, added': 'الخمس سطور اللي فوق، مجموعة',
  'REINFORCEMENT, kg': 'التسليح، كجم',
  'bars, dowels and mesh, summed from the Footings pages':
      'أسياخ وdowels وشبكة، مجموعة من صفحات القواعد',
  'main steel and stirrups, summed from the Column pages':
      'حديد رئيسي وكانات، مجموعة من صفحات الأعمدة',
  'bottom {} and top {}, from the Pile cap pages':
      'سفلي {} وعلوي {}، من صفحات قاعدة الخازوق',
  'the bar schedule is one storey: {} x \$storeys storeys; stirrups are outside that schedule':
      'جدول الحديد لدور واحد: {} × \$storeys دور؛ والكانات بره الجدول ده',
  'the slab marks are one floor: {} x \$storeys floors':
      'علامات البلاطات لدور واحد: {} × \$storeys دور',
  'Steel, total': 'الحديد، الإجمالي',
  'the five lines above, added; laps and beam stirrups are in no page of this set': 'الخمس سطور اللي فوق، مجموعة؛ والتراكب وكانات الكمرات مش في أي صفحة في المجموعة دي',
  'from the Footings pages': 'من صفحات القواعد',
  'Formwork, footings': 'الشدات، القواعد',
  'the sides of the {} footings': 'جوانب ال{} قاعدة',
  'Formwork, pile cap': 'الشدات، قاعدة الخازوق',
  'the four sides of the cap': 'الأربع جوانب للقاعدة',
  'Formwork, total': 'الشدات، الإجمالي',
  'the two lines above, added': 'السطرين اللي فوق، مجموعين',
  'SETTING OUT, m²': 'التوقيع، م²',
  'Footing plan area': 'مساحة مسقط القواعد',
  'the sum of the {} plan areas, for the setting out':
      'مجموع {} مساحة مسقط، للتوقيع',
  'Bill of quantities': 'حصر الكميات',
  'summed from the designs in this set, each line naming its sheets':
      'مجموع من التصميمات اللي في المجموعة دي، وكل سطر بيسمي ورقاته',
  '{} footings, {} column groups': '{} قاعدة، و{} مجموعة أعمدة',
  'NOT CARRIED, AND WHY': 'مش متحمل، وليه',
  'no quantity': 'مفيش كمية',
  '\$wallCount walls are designed on the Wall pages; that engine picks no bar and rolls up no steel or concrete, so a line would be a guess': '\$wallCount حيطة متصممة في صفحات الحيوط؛ والمحرك ده مش بيختار سيخ ومش بيجمع حديد ولا خرسانة، فالسطر هيكون تخمين',
  'Combined footing steel': 'حديد القاعدة المشتركة',
  'the sheet designs the area per metre and the bar count, but rolls nothing into kilograms, so no line is printed': 'الورقة بتصمم المساحة لكل متر وعدد الأسياخ، بس مش بتحول حاجة لكيلوجرام، فمفيش سطر مطبوع',
  'Slabs and beams, concrete': 'البلاطات والكمرات، خرسانة',
  'no page in this set computes their concrete; the bar schedule carries their reinforcement only':
      'مفيش صفحة في المجموعة بتحسب خرسانتهم؛ وجدول الحديد شايل تسليحهم بس',
  'not applied': 'مش مطبق',
  'no page in this set carries a wastage factor, so every figure here is net':
      'مفيش صفحة في المجموعة شايلة معامل هالك، فكل رقم هنا صافي',
  'not included': 'مش داخل',
  'no page in this set carries lap lengths, so no quantity may assume them':
      'مفيش صفحة في المجموعة شايلة أطوال تراكب، فمفيش كمية تفترضها',
  'Blockwork, finishes, waterproofing': 'مباني وتشطيبات وعزل',
  'not in this set': 'مش في المجموعة دي',
  'nothing in this set designs them': 'مفيش حاجة في المجموعة بتصممهم',
  'Every figure here is the sum of numbers the pages in this set print, and each line names the sheets it came from, so a reader can walk a quantity back to the member that produced it. The lines under NOT CARRIED are as important as the totals: a bill that quietly omits a family looks complete and is not, and one that guesses it is worse. Read this page as the bill of what this set designs, not of the whole building.': 'كل رقم هنا هو مجموع أرقام بتطبعها صفحات المجموعة دي، وكل سطر بيسمي الورقات اللي جاء منها، فيقدر القارئ يرجع أي كمية للعنصر اللي أنتجها. والسطور اللي تحت «مش متحمل» زي الإجماليات في الأهمية: حصر بيسيب عائلة في السكوت يبان كامل ومش كامل، واللي يخمنها أسوأ. اقرا الصفحة دي كحصر اللي المجموعة بتصممه، مش المبنى كله.',

  '{} − {} cover − {} stirrup − half a {} bar':
      '{} − {} غطاء − {} كانة − نص سيخ {}',
  'T{} stirrups at {} mm': 'كانات T{} كل {} مم',
  'shear stress  V over b d': 'إجهاد القص  V على b d',
  'effective depth  depth less cover, stirrup and half a bar':
      'العمق الفعال = العمق ناقص الغطاء والكانة ونص سيخ',
  'a stirrup diameter is missing from the strip, the note or the drawing':
      'قطر الكانة ناقص من الشريط أو الملاحظة أو الرسم',
  'effective depth: the note gives {}, the design says {}':
      'العمق الفعال: الملاحظة بتدي {}، والتصميم بيقول {}',
  'shear stress: V over b d gives {}, the design says {}':
      'إجهاد القص: V على b d بيدي {}، والتصميم بيقول {}',
  'ECP {}{} · reinforced concrete beam · one line':
      'الكود المصري {}{} · كمرة خرسانة مسلحة · خط واحد',
  'This row is not a design': 'السطر ده مش تصميم',
  'LOADS AND SECTION': 'الأحمال والقطاع',
  'Design moment  M+': 'عزم التصميم  M+',
  "the beam line's own solve": 'حل خط الكمرة نفسه',
  'Redistribution': 'إعادة التوزيع',
  'redistribution {} % on the interior supports; the end supports and the sum of the moments are unchanged': 'إعادة توزيع {}٪ على السنادات الداخلية؛ سنادات الطرف ومجموع العزوم ما بيتغيروش',
  'redistribution {} % - the section ratio allows no more, so the requested {} % is reduced to it': 'إعادة توزيع {}٪ — نسبة تسليح المقطع ما تسمحش بأكتر، فالـ{}٪ المطلوبة اتنزلت ليه',
  // The split sheets, in Arabic: the titles and captions the page split added
  // printed English on an Arabic set until these lines existed, and the
  // coverage test that guards them was the one test nobody ran.
  'Sections and bars (beams)': 'القطاعات والأسياخ (كمرات)',
  'every beam line the set designs, with the bars it was given':
      'كل خط كمرة المجموعة صممته، بالأسياخ اللي اتاخدت له',
  'on the sheet before this one': 'في الورقة اللي قبل دي',
  'One row per beam line, with its bars. Column groups: the sheet before. Footings: the sheet after.': 'صف لكل خط كمرة، بأسياكه. مجموعات الأعمدة: الورقة اللي قبل. القواعد: الورقة اللي بعد.',
  'Foundation and piles (soil profile)': 'الأساسات والخوازيق (قطاع التربة)',
  'Borehole {} · the layers the capacity was taken from':
      'الجسة {} · الطبقات اللي القدرة اتاخدت منها',
  'The log as entered, with the founding level. Sheet one\'s capacity is their sum; nothing here is a design.': 'السجل زي ما اتسجل بمنسوب التأسيس. قدرة الورقة الأولى مجموعهم؛ ومفيش هنا تصميم.',
  '{} of the log': '{} من السجل',
  'Loads (each beam line)': 'الأحمال (كل خط كمرة)',
  'the load every beam line was designed against, moment and shear':
      'الحمل اللي كل خط كمرة اتصمم عليه، عزم وقص',
  'Each line\'s arithmetic adds up. Shear uses his Q, a different slab load: it sizes the stirrups.':
      'حساب كل سطر بيجمع. القص بحمله الـQ، حمل بلاطة تاني: بيسيّز الكانات.',
  'after the {} % redistribution on this line':
      'بعد إعادة التوزيع {}٪ على الخط ده',
  'after the {} % redistribution; {} kN·m before it':
      'بعد إعادة التوزيع {}٪؛ {} ك.ن.م قبلها',
  'Hogging moment  M-': 'عزم عند الركيزة  M-',
  'Design shear  V': 'قص التصميم  V',
  'taken at the face of the {} m column': 'مأخوذ عند وش العمود {} م',
  'the shallowest section that works, in {} mm steps':
      'أقل قطاع بيمشي، بخطوات {} مم',
  'Effective depth  d': 'العمق الفعّال  d',
  'Sagging  As': 'حديد السفلي  As',
  'the flexure route on M+': 'مسار الانحناء على M+',
  'Hogging  As': 'حديد العلوي  As',
  'the flexure route on M-': 'مسار الانحناء على M-',
  'Minimum  As,min': 'الحد الأدنى  As,min',
  'his own minimum rule': 'قاعدة الحد الأدنى بتاعته',
  'Moment capacity  Mu,lim': 'مقاومة العزم  Mu,lim',
  'his own Mu,lim expression': 'تعبير Mu,lim بتاعه',
  'SHEAR AND STIRRUPS': 'القص والكانات',
  'Shear stress  q': 'إجهاد القص  q',
  'V × {} over b × d = {} × {} over {} × {}':
      'V × {} على b × d = {} × {} على {} × {}',
  'Concrete shear  q_cu': 'قص الخرسانة  q_cu',
  '{} × √(f_cu / {}) = {} × √({} / {}), {} when q exceeds it':
      '{} × √(f_cu / {}) = {} × √({} / {})، و{} لما q يعديه',
  'Stirrup spacing': 'تباعد الكانات',
  'not a design: this is the minimum-spacing fallback, and the review at the top of this sheet says why': 'مش تصميم: ده الحد الأدنى للتباعد كحل احتياطي، والمراجعة اللي فوق الورقة بتقول ليه',
  'from the shear the concrete does not carry':
      'من القص اللي الخرسانة مش شايلاه',
  'NOT A DESIGN': 'مش تصميم',
  'Maximum spacing': 'أقصى تباعد',
  'his own cap on the spacing': 'سقف التباعد بتاعه',
  'FIRE, AND WHAT GOVERNED THE SECTION': 'الحريق، واللي حكم القطاع',
  "HIS SHEET · the sheet's own fire line, quoted":
      'ورقته · سطر الحريق بتاع ورقته، منقول',
  'ARITHMETIC ONLY · what governed the section': 'حساب فقط · اللي حكم القطاع',
  'The section to scale, the stirrup inside the cover and a bar at each corner of it. The steel areas are the ones in the table; this drawing is not a bar schedule.': 'القطاع بمقياس رسم، والكانة جوه الغطاء وسيخ في كل ركن. ومساحات الحديد هي اللي في الجدول؛ والرسم ده مش جدول حديد.',
  "The section, the steel and the stirrups are the beam engine's own route, and their arithmetic was checked. Nothing on this sheet is claimed as verified against a code clause. The fire line is his sheet's own words, printed as they are.": 'القطاع والحديد والكانات هي مسار محرك الكمرة نفسه، وحسابهم اتراجع. ومفيش حاجة على الورقة دي متحقق منها على بند من الكود. وسطر الحريق هو كلام ورقته، مطبوع زي ما هو.',
  "ARITHMETIC ONLY means the arithmetic was checked and the clause behind it was not. HIS SHEET means the line is the workbook's own, reproduced. REVIEW would mean a value could not be established and nothing was assumed to fill it.": '«حساب فقط» معناه إن الحساب اتراجع والبند اللي وراه لأ. و«ورقته» معناه إن السطر من الشيت نفسه، منقول. و«مراجعة» معناها إن قيمة مش اتأسست ومفيش حاجة افترضت تملاها.',
  'As {} / {} mm²': 'As {} / {} مم²',

  'axial utilisation  Pd / P cap': 'استغلال المحوري  Pd / P cap',
  'steel ratio  As / (b h)': 'نسبة الحديد  As / (b h)',
  'bending utilisation  the higher of Meq x / M cap x and Meq y / M cap y':
      'استغلال الانحناء = الأكبر من Meq x / M cap x وMeq y / M cap y',
  'axial utilisation: Pd {} over P cap {} gives {}, the design says {}':
      'الاستغلال المحوري: Pd {} على P cap {} بيدّي {}، والتصميم بيقول {}',
  'steel ratio: As over b h gives {} %, the design says {} %':
      'نسبة الحديد: As على b h بتدّي {} %، والتصميم بيقول {} %',
  'bending utilisation: the two ratios give {}, the design says {}':
      'استغلال الانحناء: النسبتين بيدّوا {}، والتصميم بيقول {}',
  'ECP {}{} · tied column · group {}':
      'الكود المصري {}{} · عمود مربوط · مجموعة {}',
  'LOADS AND MOMENTS': 'الأحمال والعزوم',
  'Axial  Pu': 'المحوري  Pu',
  "the beam line's reaction at this column": 'رد فعل خط الكمرة عند العمود ده',
  'Design moment  Md x / y': 'عزم التصميم  Md x / y',
  'checked against these; each already carries his {} factor {}':
      'بيتحقق عليها؛ وكل واحد شايل معامل {} بتاعه {}',
  'his own slenderness expression': 'تعبير النحافة بتاعه',
  'SECTION AND STEEL': 'القطاع والحديد',
  'raised to the group above': 'مرفوع لمجموعة اللي فوق',
  'settled one grid step up, where its own demand asked for it':
      'اتظبط خط شبكة لفوق، حيث طلبه الحمل بتاعه',
  'the engine sized it from the load': 'المحرك حجمه من الحمل',
  'Steel required  As, axial route': 'الحديد المطلوب  As، مسار المحوري',
  'from the axial demand': 'من الحمل المحوري',
  'Steel minimum  As,min': 'الحد الأدنى للحديد  As,min',
  'Steel provided  As': 'الحديد الموضوع  As',
  '{}, ratio {} %; {} bars on b, {} on h':
      '{}، بنسبة {} %؛ و{} سيخ على b و{} على h',
  'CAPACITIES AND UTILISATIONS': 'المقاومات والاستغلال',
  'Axial capacity  P cap': 'مقاومة المحوري  P cap',
  'Design axial  Pd': 'المحوري المصمم  Pd',
  'Pu raised for slenderness and the joint moments':
      'Pu مرفوع للنحافة وعزوم الوصلة',
  'Axial utilisation  Pd / P cap': 'استغلال المحوري  Pd / P cap',
  'Equivalent moment  Meq x / y': 'العزم المكافئ  Meq x / y',
  'the joint moments after the biaxial beta':
      'عزوم الوصلة بعد بيتا ثنائي الاتجاه',
  'Moment capacity  Mx / My': 'مقاومة العزم  Mx / My',
  'Bending utilisation': 'استغلال الانحناء',
  'STIRRUPS AND QUANTITIES': 'الكانات والكميات',
  'Stirrup spacing, middle': 'تباعد الكانات، الوسط',
  'Stirrup spacing, ends': 'تباعد الكانات، الأطراف',
  'Confinement length': 'طول الإحاطة',
  'Stirrup count': 'عدد الكانات',
  'Steel, main / stirrups': 'الحديد، رئيسي / كانات',
  'main steel and stirrups for this group':
      'الحديد الرئيسي والكانات للمجموعة دي',
  'The section to scale, the main bars as placed and the stirrup around them. The bars are drawn where the layout puts them, not to their own scale.': 'القطاع بمقياس رسم، والحديد الرئيسي زي ما اتحط، والكانة حواليهم. والأسياخ مرسومة في مكانها اللي التوزيع بيحطه، مش بمقياسها.',
  'The published size does not carry its own demand: at {} x {} mm the demand asks for {} x {} mm, and the capacity at the published size is {} kN against a demand of {} kN at that same size. The numbers below belong to the size shown, and the size itself is a decision, not a result.': 'المقاس المنشور مش شايل حمله: عند {} × {} مم الحمل بيطلب {} × {} مم، والمقاومة عند المقاس المنشور {} kN مقابل حمل {} kN عند نفس المقاس. والأرقام اللي تحت بتاعة المقاس المعروض، والمقاس نفسه قرار، مش نتيجة.',
  'The section was raised to the size of the group above: this group sized smaller on its own load and was lifted to match. The numbers below belong to the size shown.': 'القطاع اترفع لمقاس المجموعة اللي فوق: المجموعة دي كانت هتطلع أصغر على حملها، فاترفعت عشان تطابق. والأرقام اللي تحت بتاعة المقاس المعروض.',
  "Every quantity tagged HIS SHEET reproduces the workbook's own cached cell for this row, pinned row by row by the column engine test. The quantities tagged ARITHMETIC ONLY are the engine's own route and were checked as arithmetic; the clause behind them was not checked. Nothing on this sheet is claimed as verified against a code clause.": 'كل كمية مصنفة «ورقته» هي خلية الشيت المخزنة لنفس الصف، مثبتة صف بصف بتست محرك الأعمدة. والكميات المصنفة «حساب فقط» هي مسار المحرك نفسه واترجعت كحساب؛ والبند اللي وراها مش اتراجع. ومفيش حاجة على الورقة دي متحقق منها على بند من الكود.',
  "HIS SHEET means the workbook's own cell, reproduced. ARITHMETIC ONLY means the arithmetic was checked and the clause behind it was not. REVIEW means a value could not be established and nothing was assumed to fill it.": '«ورقته» معناه خلية الشيت نفسه، منقولة. و«حساب فقط» معناه إن الحساب اتراجع والبند اللي وراه لأ. و«مراجعة» معناها إن قيمة مش اتأسست ومفيش حاجة افترضت تملاها.',
  'Φ{} @ {} ends, {} middle': 'Φ{} @ {} في الأطراف، و{} في الوسط',

  'Two-way solid slab': 'بلاطة مصمتة باتجاهين',
  '{} mm · REVIEW': '{} مم · مراجعة',
  '{} − {} cover − half a {} bar': '{} − {} غطاء − نص سيخ {}',
  'shear stress  w_u s/{} share factor over d':
      'إجهاد القص  w_u s/{} معامل النصيب على d',
  'effective depth  thickness less cover and half a bar':
      'العمق الفعّال = السمك ناقص الغطاء ونص سيخ',
  'shear stress: w_u s/{} share factor over d gives {}, the design says {}':
      'إجهاد القص: w_u s/{} معامل النصيب على d بيدّي {}، والتصميم بيقول {}',
  'the drawing dimension does not match the panel':
      'بُعد الرسم مش مطابق للبلاطة',
  'the strip panel does not match the design': 'بلاطة الشريط مش مطابقة للتصميم',
  'GEOMETRY AND LOAD': 'الهندسة والحمل',
  'Thickness required': 'السمك المطلوب',
  'his own solid-slab expression': 'تعبير البلاطة المصمتة بتاعه',
  'the model': 'الموديل',
  'Design load w_u': 'حمل التصميم w_u',
  'the loads screen': 'شاشة الأحمال',
  'Shear share  ratio⁴ / ({} + ratio⁴)': 'نصيب القص  ratio⁴ / ({} + ratio⁴)',
  '× {} for a continuous panel': '× {} للبلاطة المستمرة',
  'Effective depth d': 'العمق الفعّال d',
  'Shear stress at the support q_u': 'إجهاد القص عند الركيزة q_u',
  'w_u × s / {} × share × {}, over d': 'w_u × s / {} × النصيب × {}، على d',
  'Concrete shear q_cu': 'قص الخرسانة q_cu',
  'MOMENTS, kN·m': 'العزوم، kN·m',
  'M+ short, code route': 'M+ القصير، مسار الكود',
  'M+ short, table route': 'M+ القصير، مسار الجدول',
  'M+ short, design': 'M+ القصير، التصميم',
  'the larger of the two routes': 'الأكبر من المسارين',
  'M+ long, design': 'M+ الطويل، التصميم',
  'M− short / long': 'M− القصير / الطويل',
  'the table route alone': 'مسار الجدول لوحده',
  'STEEL, mm²/m': 'الحديد، مم²/م',
  'Sagging, short': 'سفلي، القصير',
  'Hogging, short': 'علوي، القصير',
  'Sagging, long': 'سفلي، الطويل',
  'Hogging, long': 'علوي، الطويل',
  'PLAN OF THE PANEL': 'مسقط البلاطة',
  'page content does not fit: {} pt left for the plan':
      'محتوى الصفحة مش داخل: فاضل {} نقطة للمسقط',
  'Both bar directions at the bar diameter above, drawn schematically; this design does not state a spacing, so none is printed. Hatched sides are the two continuous (supported) edges; the other two are free.': 'اتجاهي الحديد بنفس القطر اللي فوق، مرسومين تخطيطي؛ والتصميم ده مش بيحدد تباعد، فمفيش تباعد مطبوع. والجوانب المتهشّرة هي الحافتين المستمرتين (المسندوتين)، والاتنين التانيين حرّين.',
  'ECP {}{} · two-way solid slab · one panel':
      'الكود المصري {}{} · بلاطة مصمتة باتجاهين · بلاطة واحدة',
  'minimum steel, cl {}{}{}{}{}; this sheet puts {}/fy on d instead of Ac and reads the steel class from fy instead of the steel type': 'الحد الأدنى للحديد، بند {}{}{}{}{}؛ والورقة دي بتحط {}/fy على d بدل Ac وبتقرا رتبة الحديد من fy بدل نوع الحديد',

  'Eq {}{} / Eq {}{}': 'معادلة {}{} / معادلة {}{}',
  'Table {}{}, cl {}{}{}{}, Eqs {}{}a/b/c and {}{}':
      'جدول {}{}، بند {}{}{}{}، معادلات {}{}أ/ب/ج و{}{}',

  'the values every sheet in this set was designed with':
      'القيم اللي كل ورقة في المجموعة دي اتصممت بيها',
  'fcu / fy': 'fcu / fy',
  '{} families, see below': '{} عائلة، شوف تحت',
  'Moved since': 'اتغير من',
  'MATERIALS, THE SAME ON EVERY SHEET': 'المواد، نفسها على كل ورقة',
  'his Inputs C{}; slabs, beams, columns, walls, footings and the cap all read it': 'Inputs بتاعته C{}؛ والبلاطات والكمرات والأعمدة والحيوط والقواعد وقاعدة الخازوق كلهم بيقروا منها',
  'his Inputs C{}; every flexure routine in the set':
      'Inputs بتاعته C{}؛ وكل روتين انحناء في المجموعة',
  'fcu / γc, the design stress': 'fcu / γc، إجهاد التصميم',
  'k = {} fcu / γc with γc {}, the stress block every section uses':
      'k = {} fcu / γc وγc {}، وده بلوك الإجهاد اللي كل قطاع بيستخدمه',
  'his Inputs C{}, C{}': 'Inputs بتاعته C{} وC{}',
  'COVERS, AND THE FIRE CHECK EACH ONE CARRIES':
      'الأغطية، وفحص الحريق اللي كل واحد شايله',
  'Slab cover': 'غطاء البلاطة',
  'his Inputs C{}; used by every slab sheet':
      'Inputs بتاعته C{}؛ وكل ورقة بلاطة بتستخدمه',
  'Slab design fcu': 'fcu تصميم البلاطة',
  'not set': 'مش متحدد',
  'the project has not set it, so no slab sheet is designed':
      'المشروع مكتبهاش، فمفيش ورقة بلاطة متصممة',
  'the Slab screen; every slab sheet reads it':
      'شاشة البلاطة؛ وكل ورقة بلاطة بتقراها',
  'Slab design fy': 'fy تصميم البلاطة',
  'the project has not set it': 'المشروع مكتبهاش',
  'the Slab screen': 'شاشة البلاطة',
  'Slab design bar': 'سيخ تصميم البلاطة',
  'Slab durability cover': 'غطاء دوام البلاطة',
  'not set in this project, so the greater of durability and fire cannot be taken':
      'مش متحدد في المشروع ده، فمش ممكن ناخد الأكبر من الدوام والحريق',
  'the cover card; cov_s = MAX(durability, fire)':
      'كارت الغطاء؛ cov_s = MAX(الدوام، الحريق)',
  'Beam cover': 'غطاء الكمرة',
  'his Inputs C{}; used by every beam line sheet':
      'Inputs بتاعته C{}؛ وكل ورقة خط كمرة بتستخدمه',
  'Column cover': 'غطاء العمود',
  'his Inputs C{}; used by every column sheet. This is the one the fire table refuses: {} mm is asked at {} h': 'Inputs بتاعته C{}؛ وكل ورقة عمود بتستخدمه. وده اللي جدول الحريق بيرفضه: مطلوب {} مم عند {} ساعة',
  'Footing cover': 'غطاء القاعدة',
  'his Inputs C{}; used by the footing sheets':
      'Inputs بتاعته C{}؛ وصفحات القواعد بتستخدمه',
  'Durability cover': 'غطاء الدوام',
  'read off Tables {}{} to {}{} and typed by the user':
      'مقروء من جدول {}{} إلى {}{} ومكتوب بيد المستخدم',
  'not read off the table yet, so no durability verdict is claimed anywhere in this set': 'لسه مش مقروء من الجدول، فمفيش حكم دوام متدَّعى في أي مكان في المجموعة دي',
  'Exposure class': 'قسم التعرض',
  'Tables {}{} to {}{} print {}; the class does not pick the number, the user does': 'جدول {}{} إلى {}{} بيطبع {}؛ والقسم مش هو اللي بيختار الرقم، المستخدم هو اللي بيختاره',
  'Fire period': 'زمن مقاومة الحريق',
  'his own setting; the fire covers above are read at this period':
      'إعداده هو؛ وأغطية الحريق اللي فوق بتتقرا عند الزمن ده',
  'BAR SIZES, AS EACH FAMILY USES THEM':
      'أقطار الأسياخ، زي ما كل عائلة بتستخدمها',
  'main / secondary, his Inputs C{}, C{}':
      'رئيسي / ثانوي، Inputs بتاعته C{} وC{}',
  'bottom / top / stirrup, the ones the beam sheets were designed with':
      'سفلي / علوي / كانة، اللي ورقات الكمرات اتصممت بيهم',
  'main / stirrup, his Inputs C{}, C{}': 'رئيسي / كانة، Inputs بتاعته C{} وC{}',
  'main / stirrup, the ones the wall sheets were designed with':
      'رئيسي / كانة، اللي ورقات الحيوط اتصممت بيهم',
  'footing bar / column bar, which the dowel lengths are multiples of':
      'سيخ القاعدة / سيخ العمود، وأطوال الـdowels مضاعفاتهم',
  'GEOTECHNICAL AND SOIL INPUTS': 'المدخلات الجيوتقنية والتربة',
  'Allowable bearing': 'ضغط التحمّل المسموح',
  'an input from the geotechnical report, never derived here':
      'مُدخل من تقرير الجيوتقنية، ومش مستنتج هنا أبدًا',
  'Soil density': 'كثافة التربة',
  'used by the footing sheets for the overburden':
      'بتستخدمها صفحات القواعد للتربة اللي فوق',
  'Founding depth': 'منسوب التأسيس',
  'used by the footing sheets': 'بتستخدمها صفحات القواعد',
  'Concrete density': 'كثافة الخرسانة',
  'self weight in the footing and cap sheets':
      'الوزن الذاتي في صفحات القواعد وقاعدة الخازوق',
  'THE SCREEN HAS MOVED ON SINCE THIS DESIGN': 'الشاشة اتغيرت بعد التصميم ده',
  'Every value on this page is the one the sheets in this set were designed with, taken from the design objects and not from the screens. Where the two disagree the row above says so and names both, because a report that prints a load the numbers were not computed from is worse than a report with no load page. The soil pressure, the elastic modulus and the subgrade modulus are inputs from the geotechnical report; nothing here derives them.': 'كل قيمة على الصفحة دي هي اللي اتصممت بيها ورقات المجموعة، مأخوذة من كائنات التصميم مش من الشاشات. ولما الاتنين يختلفوا، الصف اللي فوق بيقول كده وبيسمّي الاتنين، لأن تقرير بيطبع حمل الأرقام ماتحسبتش منه أسوأ من تقرير مفيهوش صفحة أحمال. وضغط التربة ومعامل المرونة ومعامل التربة تحت الأساس مدخلات من تقرير الجيوتقنية؛ ومفيش حاجة هنا بتستنتجهم.',
  'the loads the beams, columns and slabs were designed against':
      'الأحمال اللي الكمرات والأعمدة والبلاطات اتصممت عليها',
  'Factored areal': 'الحمل المصمم للمساحة',
  'Beam lines': 'خطوط الكمرات',
  'from the designs': 'من التصاميم',
  'AREAL LOADS, HIS LOADS SHEET': 'أحمال المساحة، ورقة أحماله',
  'Slab self weight': 'الوزن الذاتي للبلاطة',
  'his Loads C{}: {} mm of concrete at {}':
      'Loads بتاعته C{}: {} مم خرسانة عند {}',
  'Superimposed dead': 'الدائم المضاف',
  'his Loads C{}: flooring, soffit plaster, partitions':
      'Loads بتاعته C{}: أرضيات ومحارة باطن وقواطيع',
  'Dead factor / live factor': 'معامل الدائم / معامل الحيّ',
  'Factored areal load': 'الحمل المصمم للمساحة',
  'dead and live, each with its factor; the figure the columns were sized on':
      'دائم وحيّ، كل واحد بمعامله؛ والرقم اللي الأعمدة اتحجمت عليه',
  'Wall line load': 'حمل خط الحيطة',
  'his Loads C{}: added, factored, to every exterior beam line':
      'Loads بتاعته C{}: مضاف، مصمم، لكل خط كمرة خارجي',
  'EACH BEAM LINE, WITH THE LOADS IT WAS DESIGNED AGAINST':
      'كل خط كمرة، بالأحمال اللي اتصمم عليها',
  'slab {} (factored) + wall {} x {} = {} + self {} x {} = {}':
      'بلاطة {} (مصممة) + حيطة {} × {} = {} + ذاتي {} × {} = {}',
  'THE SHEAR SIDE, A DIFFERENT SLAB LOAD': 'ناحية القص، حمل بلاطة مختلف',
  'his Q: the slab equivalent that reproduces the panel shear, lower than the {} moment equivalent; it sizes the stirrups and the support reaction, not the moment steel': 'Q بتاعه: المكافئ من البلاطة اللي بيطلّع نفس قص البلاطة، وأقل من مكافئ العزم {}؛ بيحجم الكانات ورد الفعل عند الركيزة، مش حديد العزم',
  'These are the loads the beam sheets in this set were designed against, read from the designs themselves and not from the Loads screen, so the number a checker finds here is the number the section was measured with. Each row prints its own arithmetic and the parts add up to the total: the slab figure is already factored, and the wall and the beam self weight are each multiplied by the dead factor on the row itself. The shear side is a different slab load, his Q, which reproduces the panel shear and sizes the stirrups; printing it beside the moment load without saying so is what made the two look like they should agree.': 'دي الأحمال اللي ورقات الكمرات في المجموعة دي اتصممت عليها، مقروءة من التصاميم نفسها مش من شاشة الأحمال، فالرقم اللي المراجع بيلاقيه هنا هو الرقم اللي القطاع اتقاس بيه. وكل صف بيطبع حسابه، والأجزاء بتجمع للإجمالي: رقم البلاطة مصمم أصلاً، والحيطة والوزن الذاتي للكمرة كل واحد مضروب في معامل الدائم على الصف نفسه. وناحية القص حمل بلاطة مختلف، Q بتاعه، بيعيد إنتاج قص البلاطة وبيحجم الكانات؛ وطبعه جنب حمل العزم من غير ما يتقال كده هو اللي خلّى الاتنين يبانوا المفروض يتفقوا.',

  'his Loads C{}': 'Loads بتاعته C{}',
  'his Tables C{}': 'Tables بتاعته C{}',

  'ECP {}{} · combined footing · cl {}{}{}, {}{}{}, {}{}{}{}{}':
      'الكود المصري {}{} · قاعدة مشتركة · بند {}{}{} و{}{}{} و{}{}{}{}{}',
  'GEOMETRY AND CENTROID, CL {}{}{}': 'الهندسة ومركز الثقل، بند {}{}{}',
  'Sum of service loads': 'مجموع أحمال الخدمة',
  'the two columns service loads, summed': 'حملَي العمودين عند الخدمة، مجموعين',
  'Resultant from column {}': 'المحصلة من العمود {}',
  'each column load times its distance from column {}':
      'حمل كل عمود في مسافته من العمود {}',
  'Required area': 'المساحة المطلوبة',
  'the service load over the allowable bearing pressure':
      'حمل الخدمة على ضغط التحمّل المسموح',
  'Required length': 'الطول المطلوب',
  'the required area over the width': 'المساحة المطلوبة على العرض',
  'Adopted length': 'الطول المعتمد',
  'rounded up to {} mm': 'مقرَّب لفوق لـ{} مم',
  'Footing self weight': 'الوزن الذاتي للقاعدة',
  'the footings own weight, from its size and depth':
      'وزن القاعدة نفسها، من مقاسها وعمقها',
  'Total service load': 'إجمالي حمل الخدمة',
  'the service loads plus the footing self weight':
      'أحمال الخدمة زائد الوزن الذاتي للقاعدة',
  'the adopted length less the columns, halved':
      'الطول المعتمد ناقص الأعمدة، على اتنين',
  'Eccentricity of the resultant': 'لا مركزية المحصلة',
  'the resultant against the centre of the adopted length':
      'المحصلة بالنسبة لمركز الطول المعتمد',
  'q average / max / min': 'q المتوسط / الأقصى / الأدنى',
  'the load over the area, with the eccentricity both ways':
      'الحمل على المساحة، باللامركزية في الاتجاهين',
  'q max / q allowable': 'q الأقصى / q المسموح',
  'q max against the allowable pressure': 'أقصى q مقابل الضغط المسموح',
  'RIGIDITY GATE, CL {}{}{}{}{}, EQ {}{}':
      'بوابة الجساءة، بند {}{}{}{}{}، معادلة {}{}',
  'I per metre of strip': 'I لكل متر من الشريط',
  'b t cubed over {} for a metre strip': 'b t تكعيب على {} لمتر شريط',
  'Relative stiffness K_r': 'الجساءة النسبية K_r',
  'the column stiffness against the strips, limit {}':
      'جساءة العمود على الشرائط، الحد {}',
  'from the relative stiffness K_r': 'من الجساءة النسبية K_r',
  '{} over beta': '{} على beta',
  'Adjacent spacing': 'المسافة للقاعدة المجاورة',
  'the clear distance to the adjacent footing':
      'المسافة الصافية للقاعدة المجاورة',
  'linear pressure allowed, so no redistribution is taken':
      'الضغط الخطي مسموح، فمفيش إعادة توزيع متاخدة',
  'a linear pressure is not allowed': 'الضغط الخطي مش مسموح',
  'ULTIMATE PRESSURE AND THE GOVERNING SECTIONS':
      'الضغط النهائي والقطاعات الحاكمة',
  'the factored loads of the two columns': 'الأحمال المصممة للعمودين',
  'q ultimate max / min': 'q النهائي الأقصى / الأدنى',
  'the factored load over the area, with the eccentricity':
      'الحمل المصمم على المساحة، باللامركزية',
  'Strip load w': 'حمل الشريط w',
  'the factored columns only, spread over the strip':
      'الأعمدة المصممة بس، موزعة على الشريط',
  'Largest sagging M': 'أكبر عزم سفلي M',
  'the factored strip load on the span, at the column centre':
      'حمل الشريط المصمم على البحر، عند مركز العمود',
  'Largest hogging M': 'أكبر عزم علوي M',
  'the factored strip load at the support': 'حمل الشريط المصمم عند الركيزة',
  'ONE-WAY SHEAR AND PUNCHING': 'القص باتجاه واحد والثقب',
  'Sections at d from the faces': 'قطاعات على d من الأوشاش',
  'd from each column face': 'd من وش كل عمود',
  'V at those sections': 'V عند القطاعات دي',
  'the factored load outside each section': 'الحمل المصمم بره كل قطاع',
  'q_u / q_cu, length': 'q_u / q_cu، الطولي',
  'demand against capacity, ratio {}': 'الطلب مقابل المقاومة، نسبة {}',
  'q_u / q_cu, transverse': 'q_u / q_cu، العرضي',
  'the transverse section, demand against capacity':
      'القطاع العرضي، الطلب مقابل المقاومة',
  'Punching perimeter b_o': 'محيط الثقب b_o',
  'at d/{} from the column, with rounded corners':
      'على d/{} من العمود، بأركان مدوّرة',
  'Punching load / stress': 'حمل / إجهاد الثقب',
  '{} kN / {} N/mm²': '{} kN / {} N/mm²',
  'the punching load over the perimeter area': 'حمل الثقب على مساحة المحيط',
  'q_cup used': 'q_cup المستخدم',
  'the lesser of the three {}{} expressions': 'الأقل من تعبيرات {}{} التلاتة',
  'q_up / q_cup': 'q_up / q_cup',
  'demand against capacity': 'الطلب مقابل المقاومة',
  'Combined footing, steel': 'القاعدة المشتركة، الحديد',
  'ECP {}{} · flexure cl {}{}{}, minimum steel {}{}{}, strap beam block {}': 'الكود المصري {}{} · انحناء بند {}{}{}، حد أدنى للحديد {}{}{}، بلوك كمرة الربط {}',
  'FLEXURE, CL {}{}{} AND {}{}{}': 'الانحناء، بند {}{}{} و{}{}{}',
  'Moments, strip basis': 'العزوم، على أساس الشريط',
  'Bottom steel from M+': 'الحديد السفلي من M+',
  '{} mm² across the {} mm width': '{} مم² على عرض {} مم',
  'Minimum / strip minimum': 'الحد الأدنى / الحد الأدنى للشريط',
  '{} percent at fy {} ({} mm² total), and {} phi {} per metre ({} total)':
      '{} في المية عند fy {} ({} مم² إجمالي)، و{} قطر {} لكل متر ({} إجمالي)',
  'Adopted bottom steel': 'الحديد السفلي المعتمد',
  'Which moment designs the bottom steel': 'أنهي عزم بيصمم الحديد السفلي',
  'the sagging one': 'السفلي',
  'Top steel from the hogging moment': 'الحديد العلوي من عزم الركيزة',
  'APP DESIGN': 'تصميم التطبيق',
  'Adopted top steel': 'الحديد العلوي المعتمد',
  'Transverse moment per metre': 'العزم العرضي لكل متر',
  'Transverse steel per metre': 'الحديد العرضي لكل متر',
  'Transverse shear stress / capacity': 'إجهاد / مقاومة القص العرضي',
  'Strap beam limit / stress': 'حد / إجهاد كمرة الربط',
  'kN·m / N/mm²': 'kN·m / N/mm²',
  'Strap beam': 'كمرة الربط',
  'NOT REQUIRED: e = {}': 'مش مطلوبة: e = {}',
  'the resultant sits at the centre, so there is no eccentricity for the beam to carry':
      'المحصلة في المركز، فمفيش لامركزية للكمرة تشيلها',
  'the moments are for the full {} mm strip, as the steel formula above shows (it multiplies by the width); per metre they are {} and {} kN·m/m': 'العزوم للشريط الكامل {} مم، زي ما معادلة الحديد فوق بتوضح (بتضرب في العرض)؛ ولكل متر هما {} و{} kN·m/م',
  '{} mm² provided against {} required, bars along the {} mm length at {} mm across the {} mm width, {} mm clear': '{} مم² موضوع مقابل {} مطلوب، أسياخ على طول {} مم كل {} مم على عرض {} مم، و{} مم صافي',
  'the bottom steel is designed from the sagging moment at the column centre; the hogging moment at the support designs the top steel. Both moments are printed above, so the basis of each is on the page': 'الحديد السفلي متصمم من العزم السفلي عند مركز العمود؛ وعزم الركيزة بيصمم الحديد العلوي. والعزمين مطبوعين فوق، فأساس كل واحد على الصفحة',
  'the app design: {} mm² across the {} mm width, d {} mm from the top face, cover per {}{}; the ported sheet carries none for this moment': 'تصميم التطبيق: {} مم² على عرض {} مم، وd {} مم من الوش العلوي، والغطاء حسب {}{}؛ والورقة المُرحَّلة مفيهاش حاجة للعزم ده',
  '{} mm across the {} mm width, {} mm clear against the {} mm cl {}{}{}{} floor (the greater of the bar and {} x the {} mm aggregate); provided {} mm² against {} required': '{} مم على عرض {} مم، و{} مم صافي مقابل حد {} مم بند {}{}{}{} (الأكبر من السيخ و{} × الركام {} مم)؛ والموضوع {} مم² مقابل {} مطلوب',
  'the cantilever measured from the column face, half the projection, not the full projection: a doubled arm would give four times the moment. The transverse steel is the minimum either way, so the choice of arm does not change it': 'الكتليف مقاس من وش العمود، نص البروز، مش البروز كله: ذراع مضاعف بيدّي أربع أضعاف العزم. والحديد العرضي حد أدنى في الحالتين، فاختيار الذراع مش بيغيره',
  'required / adopted in the transverse direction from the app arm, the same terms in the transverse direction; the minimum is {} mm²/m': 'المطلوب / الموضوع في الاتجاه العرضي من ذراع التطبيق، بنفس الحدود في الاتجاه العرضي؛ والحد الأدنى {} مم²/م',
  'the transverse section the app uses, computed and never printed until now':
      'القطاع العرضي اللي التطبيق بيستخدمه، محسوب ومكانش مطبوع قبل كده',
  'the limit the strap ratio above divides by, and the stress it is a ratio of; with the resultant at e = {} the beam is not required, so the stress is zero and no verdict is claimed': 'الحد اللي نسبة كمرة الربط فوق بتقسم عليه، والإجهاد اللي هي نسبة منه؛ ولما المحصلة عند e = {} الكمرة مش مطلوبة، فالإجهاد صفر ومفيش حكم متدَّعى',
  'clear span {} mm, d {} mm, As {} mm², q/q_cu {}':
      'بحر صافي {} مم، d {} مم، As {} مم²، q/q_cu {}',

  'required: M {} kN·m, V {} kN': 'مطلوبة: M {} kN·m، وV {} kN',
  'The bottom steel is designed from the sagging moment at the column centre and the top steel from the hogging moment at the support; both moments are printed above so the basis of each is on the page. The top steel is the app own design - the sheet this was ported from carries none for the hogging moment. The transverse arm is the cantilever from the column face, half the projection, because a doubled arm gives four times the moment; the transverse steel is the minimum either way. The strap beam is designed in full: with the resultant at the centre there is no eccentricity, so it prints NOT REQUIRED, and with the resultant off centre it designs and says so when a {} x {} section cannot carry the moment it is given. The soil pressure, the elastic modulus and the subgrade modulus are inputs from the geotechnical report; nothing here derives them.': 'الحديد السفلي متصمم من العزم السفلي عند مركز العمود، والعلوي من عزم الركيزة؛ والعزمين مطبوعين فوق فأساس كل واحد على الصفحة. والحديد العلوي تصميم التطبيق، الورقة اللي اترحّل منها مفيهاش حاجة لعزم الركيزة. والذراع العرضي هو الكتليف من وش العمود، نص البروز، لأن ذراع مضاعف بيدّي أربع أضعاف العزم؛ والحديد العرضي حد أدنى في الحالتين. وكمرة الربط متصممة بالكامل: لما المحصلة في المركز مفيش لامركزية، فبتطبع «مش مطلوبة»، ولما تكون بعيدة عن المركز بتصمم وبتقول لما قطاع {} × {} مش قادر يشيل العزم اللي اداها. وضغط التربة ومعامل المرونة ومعامل التربة تحت الأساس مدخلات من تقرير الجيوتقنية؛ ومفيش حاجة هنا بتستنتجهم.',

  'REVIEW: the strut-and-tie stress limit is not in this print of the code, so the tie is sized and its stress is not checked. Every other check on this sheet is computed and within limit.': 'مراجعة: حد إجهاد الشدّة والعضادة مش في النسخة المطبوعة دي من الكود، فالشدّة متحجَّمة وإجهادها مش متحقق. وكل فحص تاني على الورقة دي محسوب وداخل الحد.',
  'The soil pressure, the elastic modulus and the subgrade modulus are inputs from the geotechnical report; nothing here derives them.': 'ضغط التربة ومعامل المرونة ومعامل التربة تحت الأساس مدخلات من تقرير الجيوتقنية؛ ومفيش حاجة هنا بتستنتجهم.',
  'ECP {}{} · punching {}{}{}{}, shear {}{}{}{} (eq {}{}), flexure {}{}{}, cracking {}{}{}': 'الكود المصري {}{} · ثقب {}{}{}{}، قص {}{}{}{} (معادلة {}{})، انحناء {}{}{}، تشقق {}{}{}',
  'INPUTS AND GRID': 'المدخلات والشبكة',
  'Cap length B': 'طول القاعدة B',
  'Cap width L': 'عرض القاعدة L',
  'Cap thickness t': 'سمك القاعدة t',
  't less cover less one bar diameter': 't ناقص الغطاء ناقص قطر سيخ',
  'Column centre x / y': 'مركز العمود x / y',
  'the column is not over the pile group': 'العمود مش فوق مجموعة الخوازيق',
  'Pile capacity Qall': 'مقاومة الخازوق Qall',
  'from the geotechnical report, never derived here':
      'من تقرير الجيوتقنية، ومش مستنتج هنا أبدًا',
  'Edge distance': 'مسافة الحافة',
  'against φ/{} + {} = {} mm; the {} is practice, not code':
      'مقابل φ/{} + {} = {} مم؛ والـ{} ممارسة، مش كود',
  'Pile spacing': 'تباعد الخوازيق',
  'against {} φ = {} mm': 'مقابل {} φ = {} مم',
  'Group capacity': 'مقاومة المجموعة',
  'n times Qall against Pu {} kN': 'n في Qall مقابل Pu {} kN',
  'Eccentricity ex / ey': 'اللامركزية ex / ey',
  'the moments are zero, so the resultant sits at the centre':
      'العزوم صفر، فالمحصلة في المركز',
  'PILE REACTIONS': 'ردود فعل الخوازيق',
  'the pile grid, from the count and the fractions':
      'شبكة الخوازيق، من العدد والكسور',
  'Sum of squares': 'مجموع المربعات',
  'identical both ways, the group is symmetric':
      'متساوي في الاتجاهين، المجموعة متماثلة',
  'Q max / Q min': 'أقصى Q / أدنى Q',
  'rigid distribution, every pile equal': 'توزيع جاسئ، كل خازوق زي التاني',
  'Q max / Q allowable': 'أقصى Q / Q المسموح',
  'no service load entered: Q allowable is a service value and Q max here is the ultimate one':
      'مفيش حمل خدمة مُدخل: Q المسموح قيمة خدمية وأقصى Q هنا نهائي',
  'Q max at the service load against the pile capacity':
      'أقصى Q عند حمل الخدمة مقابل مقاومة الخازوق',
  'PUNCHING AT THE COLUMN': 'الثقب عند العمود',
  '{}(b+h) + {}d, sharp corners, Fig {}{}':
      '{}(b+h) + {}d، أركان حادة، شكل {}{}',
  'Piles deducted': 'الخوازيق المخصومة',
  'the taper runs over one pile diameter at d/{}':
      'المخروط بيمتد على قطر خازوق عند d/{}',
  'Pu less the piles inside the perimeter': 'Pu ناقص الخوازيق اللي جوه المحيط',
  'Q_up over b_o d': 'Q_up على b_o d',
  'q_cup adopted': 'q_cup المعتمد',
  'the lesser of the three; λs {} and q_umax {}':
      'الأقل من التلاتة؛ λs {} وq_umax {}',
  'demand over capacity': 'الطلب على المقاومة',
  'PUNCHING AT THE PILE AND ONE-WAY SHEAR':
      'الثقب عند الخازوق والقص باتجاه واحد',
  'Perimeter at the pile': 'المحيط عند الخازوق',
  'q_up at the pile': 'q_up عند الخازوق',
  'Q max over b_o d': 'أقصى Q على b_o d',
  'q_cup {}{}-a at the pile': 'q_cup {}{}-أ عند الخازوق',
  'the first of the three, computed and not printed until now':
      'أول التلاتة، محسوب ومكانش مطبوع قبل كده',
  'q_cup at the pile': 'q_cup عند الخازوق',
  'the {}{}-c cap governs again': 'سقف {}{}-ج هو الحاكم تاني',
  'q_up / q_cup at the pile': 'q_up / q_cup عند الخازوق',
  'Shear section right / left': 'قطاع القص يمين / شمال',
  'd from the column face': 'd من وش العمود',
  'Q at the governing section': 'Q عند القاطع الحاكم',
  'three piles beyond the section': 'تلات خوازيق بعد القاطع',
  'Q at the section over b d': 'Q عند القاطع على b d',
  '{} sqrt(fcu/γc), cl {}{} via {}{}{}{}{}':
      '{} جذر (fcu/γc)، بند {}{} عن طريق {}{}{}{}{}',
  'q_u against q_cu, each way': 'q_u مقابل q_cu، في كل اتجاه',
  'Every figure here is computed by the app engine, and each row names where its number comes from. The reactions are a rigid distribution: the cap and the soil are not in the calculation. The punching perimeter is the sharp corner {}(b+h) + {}d of Fig {}{}.': 'كل رقم هنا محسوب بمحرك التطبيق، وكل صف بيسمّي مصدر رقمه. وردود الفعل توزيع جاسئ: القاعدة والتربة مش في الحساب. ومحيط الثقب هو الركن الحاد {}(b+h) + {}d من شكل {}{}.',
  'Pile cap, steel': 'قاعدة الخازوق، الحديد',
  'ECP {}{} · flexure {}{}{}, minimum steel {}{}{}, cracking {}{}{} and Table {}{}': 'الكود المصري {}{} · انحناء {}{}{}، حد أدنى للحديد {}{}{}، تشقق {}{}{} وجدول {}{}',
  '{} φ{} at {} mm': '{} φ{} كل {} مم',
  'Moment at the face, x': 'العزم عند الوش، x',
  'pile reaction times the arm to the column face':
      'رد فعل الخازوق في الذراع لوش العمود',
  'Moment at the face, y': 'العزم عند الوش، y',
  'As required, x': 'As المطلوب، x',
  'k {} N/mm², d {} mm': 'k {} N/mm²، d {} مم',
  'As required, y': 'As المطلوب، y',
  'M over fy {} d': 'M على fy {} d',
  'Mu,max, x': 'أقصى Mu، x',
  'Rmax {} from Table {}{} at fy {}': 'أقصى R {} من جدول {}{} عند fy {}',
  'Mu,max, y': 'أقصى Mu، y',
  'Rmax from Table {}{} at fy': 'أقصى R من جدول {}{} عند fy',
  'at {} mm centres': 'كل {} مم',
  'Minimum steel': 'الحد الأدنى للحديد',
  '{} percent of Ac at fcu {}': '{} في المية من Ac عند fcu {}',
  'Strip minimum': 'الحد الأدنى للشريط',
  '{} φ{} per metre': '{} φ{} لكل متر',
  'Clear spacing': 'المسافة الصافية',
  'the floor is the greater of the bar and {} x the {} mm aggregate, {} mm; no maximum applies':
      'الحد هو الأكبر من السيخ و{} × الركام {} مم، {} مم؛ ومفيش حد أقصى',
  'Crack steel, x / y': 'حديد التشقق، x / y',
  'x from the cracked section; both directions are computed and the cap is square':
      'x من القطاع المتشقق؛ والاتجاهين محسوبين والقاعدة مربعة',
  'Governing requirement, x / y': 'المطلب الحاكم، x / y',
  'the greater of the flexure and the crack requirement, each direction':
      'الأكبر من مطلب الانحناء والتشقق، في كل اتجاه',
  'As provided per metre': 'As الموضوع لكل متر',
  '{} bars over {} mm': '{} سيخ على {} مم',
  'measured from the bar centre, cover plus half a bar':
      'مقاس من مركز السيخ، الغطاء زائد نص سيخ',
  'As over A_cef': 'As على A_cef',
  '{} + {} k{} k{} φ / rho, Eq {}{}': '{} + {} k{} k{} φ / rho، معادلة {}{}',
  'Service moment': 'عزم الخدمة',
  'M over {}; the {} is an assumption, not a code factor':
      'M على {}؛ والـ{} افتراض، مش معامل من الكود',
  'M over As {} d': 'M على As {} d',
  'beta {}, Eq {}{}': 'beta {}، معادلة {}{}',
  'against Table {}{}, exposure class {} mm':
      'مقابل جدول {}{}، قسم التعرض {} مم',
  'DIAMETER LOOP': 'حلقة الأقطار',
  'Pile cap, checks and status': 'قاعدة الخازوق، الفحوص والحالة',
  'ECP {}{} · strut and tie {}{}{}, bearing {}{}{}{}, anchorage {}{}{}{}':
      'الكود المصري {}{} · عضادة وشدّة {}{}{}، ارتكاز {}{}{}{}، تثبيت {}{}{}{}',
  'Strut angle': 'زاوية العضادة',
  'STRUT AND TIE': 'العضادة والشدّة',
  'Strut arm': 'ذراع العضادة',
  'from the column face to the governing pile': 'من وش العمود للخازوق الحاكم',
  'd over the arm; θ = {}°': 'd على الذراع؛ θ = {}°',
  'Tie force T': 'قوة الشدّة T',
  'Q max over tan θ': 'أقصى Q على tan θ',
  'Strut force C': 'قوة العضادة C',
  'Q max over sin θ': 'أقصى Q على sin θ',
  'Strut and node stress': 'إجهاد العضادة والعقدة',
  'this edition prints no strut or node stress limit, and {}{}{}{} permits the model without one. Closing it needs a limit from another print': 'النسخة دي مش بتطبع حد إجهاد للعضادة أو العقدة، والبند {}{}{}{} بيسمح بالموديل من غيره. وقفلها محتاج حد من نسخة تانية',
  'BEARING AND ANCHORAGE': 'الارتكاز والتثبيت',
  'Bearing area': 'مساحة الارتكاز',
  'the column footprint': 'مسقط العمود',
  'Bearing factor': 'معامل الارتكاز',
  'sqrt(A{}/A{}) capped at {}': 'جذر (A{}/A{}) بحد أقصى {}',
  'cl {}{}{}{}; Pu {} kN, ratio {}': 'بند {}{}{}{}؛ Pu {} kN، النسبة {}',
  'Eq {}{}; the minimum is {} φ = {} mm':
      'معادلة {}{}؛ والحد الأدنى {} φ = {} مم',
  'column face to cap edge less cover; ratio {}':
      'من وش العمود لحافة القاعدة ناقص الغطاء؛ النسبة {}',
  'Bottom steel': 'الحديد السفلي',
  '{} φ{} each way': '{} φ{} في كل اتجاه',
  'Top steel': 'الحديد العلوي',
  '{} φ{} at {} each way, from {}% of the section ({}{}{}{}{})':
      '{} φ{} كل {} في كل اتجاه، من {}% من القطاع ({}{}{}{}{})',
  'the plan size and the depth, less the lean':
      'مقاس المسقط والعمق، ناقص النظافة',
  'the sides and the soffit': 'الجوانب والباطن',
  'STATUS AND OPEN ITEMS': 'الحالة والبنود المفتوحة',
  'no stress limit in this print of the code, as above':
      'مفيش حد إجهاد في النسخة دي من الكود، زي ما فوق',
  'Settlement and group effects': 'الهبوط وتأثيرات المجموعة',
  'settlement, group interaction and negative skin friction are outside this sheet':
      'الهبوط وتفاعل المجموعة والاحتكاك الجانبي السالب بره الورقة دي',
  'Soil pressure under the cap': 'ضغط التربة تحت القاعدة',
  'the reaction is a rigid distribution, so no pressure under the cap is formed':
      'رد الفعل توزيع جاسئ، فمفيش ضغط تحت القاعدة بيتكوّن',
  'not read': 'مش مقروء',
  'cl {}{}{} is not in this print of the code and is not covered':
      'البند {}{}{} مش في النسخة دي من الكود ومش مغطى',
  'Unbalanced column moments': 'عزوم الأعمدة غير المتوازنة',
  'not carried': 'مش متحمَّل',
  'the moment is not transferred to the punching perimeter; the distribution is rigid':
      'العزم مش منقول لمحيط الثقب؛ والتوزيع جاسئ',
  'Punching reinforcement': 'تسليح الثقب',
  'not designed': 'مش متصمم',
  'this sheet checks concrete only; if a ratio ever exceeds {} the detail of Fig {}{} is required':
      'الورقة دي بتفحص الخرسانة بس؛ ولو نسبة عدّت {} يبقى مطلوب تفصيل شكل {}{}',
  'Service-load factor': 'معامل حمل الخدمة',
  'the crack check uses M / {} and the f_r term is omitted, which is conservative; the {} is an assumption, not a code factor': 'فحص التشقق بيستخدم M / {} وحد f_r محذوف، وده في الجانب الآمن؛ والـ{} افتراض، مش معامل من الكود',
  'The status is REVIEW, and the limits behind it are listed here one row each: a reader can act on a named gap and cannot act on a number. Nothing on this page is an app assumption except the {} service factor, which is marked as an assumption and not as a code factor.': 'الحالة «مراجعة»، والحدود اللي وراها مسرودة هنا صف لكل واحد: القارئ يقدر يتصرف في نقص مسمّى ومش يقدر يتصرف في رقم. ومفيش حاجة على الصفحة دي افتراض من التطبيق غير معامل الخدمة {}، وهو معلَّم كافتراض مش كمعامل من الكود.',

  "{} bars: his count. φ{} at {} mm gives {} each way, from {}% of the section ({}{}{}{}{}). The count is his, the bar and the spacing are the engine's.": '{} سيخ: عدد بتاعه. وφ{} كل {} مم بيدي {} في كل اتجاه، من {}% من القطاع ({}{}{}{}{}). العدد بتاعه، والسيخ والتباعد بتوع المحرك.',

  'Drawing colours: black = outline, dimensions, text - red = main steel - blue = links - green = secondary steel and mesh - orange = notes - mustard = warning. Line widths follow the same order.': 'ألوان الرسم: أسود = الحدود والأبعاد والنص، أحمر = الحديد الرئيسي، أزرق = الكانات، أخضر = الحديد الثانوي والشبكة، برتقالي = الملاحظات، أصفر خردلي = التحذير. وسماكات الخطوط بنفس الترتيب.',
  'Tables {} to {} print {} to {} ({}) mm; the class does not pick the number, the user does': 'جدول {} إلى {} بيطبع {} إلى {} ({}) مم؛ والقسم مش هو اللي بيختار الرقم، المستخدم هو اللي بيختاره',
  'the concrete grade f_cu is not entered; the steel grade f_y is not entered':
      'رتبة الخرسانة f_cu مش مدخلة؛ ورتبة الحديد f_y مش مدخلة',
  'checked against these; each already carries his corner factor {}':
      'بيتحقق عليها؛ وكل واحد شايل معامل الركن بتاعه {}',
  'checked against these; each already carries his edge factor {}':
      'بيتحقق عليها؛ وكل واحد شايل معامل الحافة بتاعه {}',
  'checked against these; each already carries his interior factor {}':
      'بيتحقق عليها؛ وكل واحد شايل معامل الداخلي بتاعه {}',
  'Meq x {} / {} = {}, the higher of the two':
      'Meq x {} / {} = {}، الأكبر من الاتنين',
  'Meq y {} / {} = {}, the higher of the two':
      'Meq y {} / {} = {}، الأكبر من الاتنين',

  '{} on the bar schedule': '{} في جدول الحديد',
  '{} walls are designed on the Wall pages; that engine picks no bar and rolls up no steel or concrete, so a line would be a guess': '{} حيطة متصممة في صفحات الحيوط؛ والمحرك ده مش بيختار سيخ ومش بيجمع حديد ولا خرسانة، فالسطر هيكون تخمين',
  'Two-way solid slab {}': 'بلاطة مصمتة باتجاهين {}',
  'the bar schedule is one storey: {} x {} storeys; stirrups are outside that schedule':
      'جدول الحديد لدور واحد: {} × {} دور؛ والكانات بره الجدول ده',
  'the slab marks are one floor: {} x {} floors':
      'علامات البلاطات لدور واحد: {} × {} دور',

  'Two-way solid slab S{}': 'بلاطة مصمتة باتجاهين S{}',
  'ECP {} · depth {} and {}, dowel anchorage {}-ج':
      'الكود المصري {} · عمق {} و{}، تثبيت الdowels {}-ج',

  'Not checked against seismic actions: no seismic case reaches this calculation. This design carries gravity and the other loads alone; carry the seismic case in yourself until the two are joined.': 'مش متحقق من أحمال الزلازل: مفيش تركيبة زلزالية وصلت للحساب ده لسه، مفيش حالة زلزالية وصلت للحساب ده.',
  'This design carries gravity and the other loads alone; carry the seismic case in yourself until the two are joined.': 'التصميم ده شايل الجاذبية وباقي الأحمال لوحدها؛ وحمل حالة الزلازل بنفسك لحد ما الاتنين يتوصلوا.',

  'Sheet {} of {}': 'ورقة {} من {}',
  'Revision  {}': 'المراجعة  {}',
  'Date  {}': 'التاريخ  {}',

  'nothing': 'مفيش',

  'OK {} (Eq {}{}, p {}{})': 'سليم {} (معادلة {}{}، ص {}{})',
  'PASS | qu ≤ q_cu (Eq {}{})': 'ناجح | qu ≤ q_cu (معادلة {}{})',
  'FAIL | qu > q_cu (Eq {}{})': 'راسب | qu > q_cu (معادلة {}{})',

  'ECP {}{} · combined footing · cl {}{}{}{}, {}{}{}, {}{}{}{}':
      'الكود المصري {}{} · قاعدة مشتركة · بند {}{}{}{} و{}{}{} و{}{}{}{}',
  'RIGIDITY GATE, CL {}{}{}{}, EQ {}{}':
      'بوابة الجساءة، بند {}{}{}{}، معادلة {}{}',
  'this edition prints no strut or node stress limit, and {}{}{}{} (item {}, printed p.{}{}) permits the model without one. Closing it needs a limit from another print': 'النسخة دي مش بتطبع حد إجهاد للعضادة أو العقدة، والبند {}{}{}{} (البند {}، ص.{}{}) بيسمح بالموديل من غيره. وقفلها محتاج حد من نسخة تانية',

  'ARITHMETIC': 'حساب',
  'Backfill': 'ردم',
  'Beam': 'كمرة',
  'Bracing': 'تدعيم',
  'CONCRETE': 'خرسانة',
  'Capacity': 'المقاومة',
  'Case': 'حالة',
  'Check': 'فحص',
  'Column': 'عمود',
  'Covers': 'الأغطية',
  'EARTHWORK': 'أعمال ترابية',
  'Eq': 'معادلة',
  'Excavation': 'حفر',
  'FAIL': 'راسب',
  'FORMWORK': 'شدات',
  'Factors': 'المعاملات',
  'Families': 'العائلات',
  'Formwork': 'شدات',
  'Group': 'مجموعة',
  'Laps': 'التراكبات',
  'MEASURE': 'القياس',
  'OK': 'سليم',
  'Panel': 'بلاطة',
  'SLABS': 'البلاطات',
  'STEEL': 'الحديد',
  'Section': 'القطاع',
  'Slenderness': 'النحافة',
  'Soil': 'التربة',
  'State': 'الحالة',
  'Status': 'الحالة',
  'Tables': 'الجداول',
  'Utilisation': 'الاستغلال',
  'Wall': 'حيطة',
  'Wastage': 'الهالك',
  'cap': 'سقف',
  'clears': 'بيعدي',
  'exact': 'دقيق',
  'groups': 'مجموعات',
  'legs': 'أرجل',
  'lines': 'سطور',
  'lim': 'حد',

  'Sheet': 'ورقة',
  'of': 'من',

  // --- tags ------------------------------------------------------------
  'HIS SHEET': 'ورقته',
  'REFUSED': 'مرفوض',
  'WITHIN': 'داخل المسموح',
  'OVER': 'فوق المسموح',
  'PENDING': 'معلق',
  'UNVERIFIED': 'غير متحقق',
  'AS HIS FILE': 'زي ملفه',
  'LOCAL': 'محلي',
  'CODE-VERIFIED': 'متحقق من الكود',
  'ARITHMETIC ONLY': 'حساب فقط',
  'REVIEW': 'مراجعة',
  'VERDICT': 'الحكم',
  'EMPTY': 'فاضي',
  'corner': 'ركنية',
  'edge': 'طرفية',
  'interior': 'داخلية',
  'The published size does not carry its own demand: at {0} x {1} mm the demand asks for {2} x {3} mm, and the capacity at the published size is {4} kN against a demand of {5} kN at that same size. The numbers below belong to the size shown, and the size itself is a decision, not a result.': 'المقاس المنشور مش شايل الطلب بتاعه: على {0} × {1} مم الطلب بيطلب {2} × {3} مم، والقدرة على المقاس المنشور {4} ك.نيوتن مقابل طلب {5} ك.نيوتن على نفس المقاس. الأرقام اللي تحت بتاعة المقاس الظاهر، والمقاس نفسه قرار مش نتيجة.',
  'Open': 'مفتوح',
  'Checks marked CODE-VERIFIED were made against the clause named beside them. ARITHMETIC ONLY means the arithmetic was checked and the clause behind it was not. REVIEW means a value could not be established and nothing was assumed to fill it.': 'الفحوصات المكتوب عليها «متحقق من الكود» اتعملت على البند المكتوب جنبها. «حساب فقط» معناها إن الحساب اتراجع والبند اللي وراه لأ. «مراجعة» معناها إن قيمة مش اتأسست ومفيش حاجة افترضت تملاها.',

  'CODE-VERIFIED: plate coefficients ECP 203-2025 Table 6-1, cl 6-3-1-2 (pp 6-8), divisors Eq 6-7a/b/c, closed forms Eq 6-8; his alpha and beta pairs match the table. The clause limits the live load to 5 kN/m2 and this model is at 2. The code route, Eq 4-82 and Eq 6-8, gives {0} and {1} sagging; the table gives {2} and {3}. The design takes the larger, so the sagging steel is {4} and {5} mm²/m, and the hogging steel comes from the table route alone, because the code route gives no support moment of its own.': 'متحقق من الكود: معاملات البلاطة من جدول 6-1 في الكود المصري 203/2025، بند 6-3-1-2 (ص 6-8)، والمقسومات من معادلات 6-7أ/ب/ج، والصيغ المقفولة من معادلة 6-8؛ وأزواج ألفا وبيتا بتاعته مطابقة للجدول. البند بيحدد الحمل الحي ب5 ك.نيوتن/م² والموديل ده على 2. مسار الكود، معادلة 4-82 ومعادلة 6-8، بيدي {0} و{1} عزم موجب؛ والجدول بيدي {2} و{3}. التصميم بياخد الأكبر، فحديد العزم الموجب {4} و{5} مم²/م، وحديد العزم السالب جاي من مسار الجدول لوحده، لأن مسار الكود مش بيدي عزم عند الركيزة من عنده.',

  'Dimension lines print the section in millimetres. The link is the dashed line, hooked at {} degrees; the bars are the filled circles, each at the cover, the link and half a bar from the face, and the four ringed circles are the corner bars.': 'خطوط الأبعاد بترسم القطاع بالمليمتر. الكانة هي الخط المتقطع، وليتها على {} درجة؛ والأسياخ هي الدواير المليانة، كل واحد على الغطاء والكانة ونص سيخ من السطح، والدواير الأربعة المحلوقة هي أسياخ الأركان.',
  'To scale: the bars as placed, the link hooked at {} degrees, the corner bars ringed. HIS SHEET = his own cell, reproduced · ARITHMETIC ONLY = arithmetic checked, clause not · REVIEW = a value not established, nothing assumed. The bars are drawn where the layout puts them, not to their own scale. {}': 'بمقياس الرسم: الأسياخ زي ما اتحطت، والكانة ليتها على {} درجة، وأسياخ الأركان محلوقة. «ورقته» = خليته منقولة زي ما هي · «حساب فقط» = الحساب اتراجع والبند لأ · «مراجعة» = قيمة مش اتأسست ومفيش حاجة افترضت. الأسياخ مرسومة في مكانها اللي التوزيع بيحطه، مش بمقياسها. {}',

  'not designed: the project has not entered f_cu and f_y':
      'مش متصمم: المشروع مفيهوش f_cu و f_y',
  'Thickness {0} the required {1} mm; flexure {2}, shear {3}, deflection {4} on the span/depth rule that set the thickness.{5}{6}': 'السماكة {0} المطلوب {1} مم؛ الانحناء {2}، القص {3}، الترخيم {4} على قاعدة البحر/العمق اللي حددت السماكة.{5}{6}',
  'meets': 'مستوفية',
  'does not meet': 'مش مستوفية',
  'passes': 'ناجح',
  'fails': 'فاشل',
  'ld (cl 4-2-5-1) {0} mm · needs ld + 0.30d = {1} mm · has 1.00(Mu/Qu) + la = {2} mm · {3} · his ladder {4} / {5} mm': 'ld (بند 4-2-5-1) {0} مم · محتاج ld + 0.30d = {1} مم · عنده 1.00(Mu/Qu) + la = {2} مم · {3} · سلمه {4} / {5} مم',
  'met': 'مستوفي',
  'below': 'أقل',
  'His M294 sentence, English half: {0}':
      'جملة M294 بتاعته، الجزء الإنجليزي: {0}',
  'Every law on this sheet is a printed clause of ECP 203/2025, cited to its page. Nothing here is an office rule.': 'كل قانون على الورقة دي بند مطبوع من الكود المصري 203/2025، ومكتوب معاه صفحته. مفيش هنا قاعدة مكتب.',
  'NOT VERIFIED - NOT A CODE CLAUSE': 'مش متحقق، مش بند كود',
  '{0}: {1}. The number is computed on a rule of this office, not on a printed clause, and it is not to be cited as one.': '{0}: {1}. الرقم محسوب على قاعدة من قواعد المكتب، مش على بند مطبوع، ومينفعش يتستشهد بيه كبند.',
  '{0} sheets including this cover.': '{0} ورقة بالغلاف ده.',
  'The slab marks are on the bar schedule: {0} bars across the panels, each with its mark, its shape, its number and its cut length. They are not repeated here, because the schedule is the sheet the fixer works from and a second copy is a second thing to keep in step.': 'علامات البلاطات في جدول التسليح: {0} سيخ على البلاطات، كل واحد بعلامته وشكله وعدده وطول قطعه. مش مكررة هنا، لأن الجدول هو الورقة اللي الحداد بيشتغل منها، والنسخة التانية حاجة تانية لازم تتظبط معاه.',
  "Bars, links, section and cover are the section schedule's own row for {0}. The bar mark on this drawing is the mark on that row.": 'الأسياخ والكانات والقطاع والغطاء كلهم من صف جدول القطاعات بتاع {0}. علامة السيخ على الرسمة دي هي نفس العلامة على الصف ده.',

  'INVALID INPUT': 'مدخل غير صحيح',
  'NOT COMPUTED': 'لم يُحسب',
  'COMPUTED': 'محسوب',
  'PASS': 'ناجح',
  'CLEAN': 'سليم',
  'OPEN': 'مفتوح',
};
