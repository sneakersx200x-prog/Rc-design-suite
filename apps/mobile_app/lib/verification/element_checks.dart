// The rows each module's verification tab is made of.
//
// Every row reads a number an engine already produced - a demand, a capacity, a
// spacing, a verdict - and never computes one of its own. That is the whole
// point of the tab: the module's results and its verification cannot disagree,
// because there is one number and it is the engine's.
//
// A row whose check the engine did not run says so with [CheckVerdict
// .notComputed] and names the input it is waiting for. It is never a pass, and
// it is never a zero.
import '../beam_design.dart';
import '../column_engine.dart';
import '../combined_footing_engine.dart';
import '../footing_engine.dart';
import '../pile_cap_engine.dart';
import '../frame_joint_checks.dart';
import '../panelled_beams.dart';
import '../portal_frame_engine.dart';
import '../punching_engine.dart';
import '../ribbed_slab.dart';
import '../slab_engine.dart';
import '../stair_detailing.dart';
import '../stair_engine.dart';
import '../wall_engine.dart';
import '../walls_engine.dart' show WallsEngine;
import '../l10n.dart';
import '../source_ref.dart';
import 'site_tests.dart';
import 'verification_check.dart';

String _mm(double v) => '${v.toStringAsFixed(0)} mm';
String _kn(double v) => '${v.toStringAsFixed(1)} kN';
String _knm(double v) => '${v.toStringAsFixed(1)} kN·m';
String _mpa(double v) => '${v.toStringAsFixed(2)} MPa';

/// A demand or a capacity with whatever precision its size deserves: three
/// decimals for a crack width, one for a force.
String _n(double v) => v.abs() >= 100
    ? v.toStringAsFixed(0)
    : (v.abs() >= 1 ? v.toStringAsFixed(1) : v.toStringAsFixed(3));

/// What a row can say when the clause behind it has been read only as far as
/// its heading, or not at all.
///
/// A row that says «not read» and stops tells a reader to trust nothing on the
/// element, which is as useless as a row that says nothing at all. The two
/// halves of this sentence are the useful part: which piece of the clause is
/// missing, and what this row will check once that piece is read. Then a
/// reader knows exactly how far the number in front of him goes.
///
/// Keyed by `<element>/<row id>`, the same ids the rows carry, so a renamed row
/// loses its sentence loudly (the test asserts every key is on a row) instead
/// of keeping a neighbour's.
const Map<
  String,
  ({String missingAr, String wouldAr, String missingEn, String wouldEn})
>
kReadingGaps = {
  'beams/stirrup_max': (
    missingAr:
        'نص البند 4-2-2-1-6 نفسه: نسبة الحد الأدنى لتسليح القص، والصيغة اللي '
        'بيطلع منها أقصى تباعد',
    wouldAr:
        'أقصى تباعد من صيغة البند نفسها، ونسبة الحد الأدنى اللي البند بيفرضها '
        'مقابل النسبة المنفذة',
    missingEn:
        'the body of 4-2-2-1-6: the minimum shear-reinforcement ratio and the '
        'expression the maximum spacing comes out of',
    wouldEn:
        'the maximum spacing from the clause\'s own expression, and the '
        'minimum ratio it imposes against the one placed',
  ),
  'punching/punch_moment_transfer': (
    missingAr:
        'صفحة Eq 6-25 المطبوعة: تعريف β وموضع تطبيقه، والمقاومة اللي البند '
        'بيقرن المعادلة بيها',
    wouldAr:
        'β وq من نص المعادلة نفسها، والمقاومة اللي البند بيقرنها بيها — بدل '
        'قرنها بمقاومة 4-2-2-3',
    missingEn:
        'the printed page of Eq 6-25: how beta is defined, where it applies, '
        'and the resistance the clause pairs the equation with',
    wouldEn:
        'beta and q from the clause\'s own text, and the resistance it pairs '
        'them with, instead of the 4-2-2-3 resistance',
  ),
  'punching/punch_exact': (
    missingAr:
        'نص 6-2-5-6: توزيع العزم على أوجه المحيط، ومعامل γ، والمقاومة اللي '
        'البند بيقارنها بالطريقة الدقيقة',
    wouldAr:
        'الطريقة الدقيقة بنص البند نفسه بدل المعادلة المنقولة في التطبيق، '
        'والمقاومة اللي البند بيقرنها بيها',
    missingEn:
        'the body of 6-2-5-6: how the moment is distributed round the '
        'perimeter, the gamma factor, and the resistance the clause compares',
    wouldEn:
        'the exact method as the clause states it rather than as the app '
        'transcribed it, and the resistance the clause pairs with it',
  ),
  'pile_caps/pile_spacing': (
    missingAr:
        'نص 6-7-2-3-4: الحد الأدنى للتباعد بين الخوازيق، وهل هو ٣φ ولا غيره، '
        'وهل بيفرق بين خازوق وخازوق',
    wouldAr:
        'التباعد المنفذ مقابل الحد اللي البند بيقوله بنفسه، بدل ٣φ المنقولة',
    missingEn:
        'the body of 6-7-2-3-4: the minimum pile spacing, whether it is 3 phi '
        'or another figure, and whether it differs by pile type',
    wouldEn:
        'the spacing placed against the clause\'s own minimum, instead of the '
        'transcribed 3 phi',
  ),
  // The pile cap's crack-width row carries a number in doubt. The citation
  // register records 4-2-3-4 as the REDISTRIBUTION OF TORSION MOMENTS, read on
  // p.4-47, and the chapter-4 index lists 4-3-2-4 at p.4-70 - while this row
  // cites 4-2-3-4 at p.4-70 for crack width. One of the two numbers is the
  // wrong one, and the row says so instead of carrying a citation it cannot
  // stand behind.
  'pile_caps/crack_width': (
    missingAr:
        'رقم البند نفسه في شك: السجل بيقول إن 4-2-3-4 هو «إعادة توزيع عزوم اللي» '
        'على ص.٤-٤٧، وفهرس الفصل الرابع بيحط 4-3-2-4 على ص.٤-٧٠ — والصفحة '
        'اللي البند بندور عليها (حد التشخير) لسه ما اتقرأتش بالرقم الصح',
    wouldAr:
        'حد التشخير w_max بنص البند الصح على صفحته، مش بالرقم المنقول — والصف '
        'هيسمّي الرقم الصح بعد ما يتأكد',
    missingEn:
        'the clause number itself is in doubt: the register records 4-2-3-4 as '
        'the redistribution of torsion moments, read on p.4-47, and the '
        'chapter-4 index lists 4-3-2-4 at p.4-70 - while this row cites 4-2-3-4 '
        'at p.4-70 for crack width. The crack-width clause has not been read '
        'under its right number',
    wouldEn:
        'the w_max limit from the crack-width clause on its own page, under its '
        'confirmed number, instead of the transcribed figure',
  ),
  'pile_caps/one_way_shear': (
    missingAr: 'نص 4-2-2-2 — مقاومة القص للقطاعات بدون تسليح قص، اللي q_cu بيتطلع منها',
    wouldAr:
        'q_cu بنص البند نفسه مقابل إجهاد القص، بدل الرقم المنقول في المحرك',
    missingEn:
        'the body of 4-2-2-2 - the shear resistance of a section without shear '
        'reinforcement, which is where q_cu comes from',
    wouldEn:
        'q_cu from the clause\'s own expression against the shear stress, '
        'instead of the figure transcribed in the engine',
  ),
  // The ribbed and waffle panels: only the HEADING of the clause has been
  // read on p.6-14 (ribbed) and p.6-15 (waffle), and the other three clauses
  // the engine leans on - 6-2-2-2, 6-2-2-3, 6-2-2-4 - are undetermined. The
  // three limits the dimensions row prints are therefore the app's figures
  // until the bodies are read, and the row says so instead of presenting them
  // as the clause's.
  'combined_footings/rigidity': (
    missingAr:
        'نص 6-7-3-1 و6-7-3-2: الشروط اللي بتخلي القاعدة المشتركة جاسئة، وصيغة '
        'الجساءة النسبية نفسها. اللي اتقرأ من البند هو العنوان على ص.٦-٧٣ بس',
    wouldAr:
        'تعريف البند للجساءة مقابل K_r المحسوب هنا، والحد اللي البند بيقوله — '
        'و٠٫٥٠ في الخانة حد التطبيق، مش رقم البند',
    missingEn:
        'the bodies of 6-7-3-1 and 6-7-3-2: the conditions that make a '
        'combined footing stiff, and the relative-stiffness expression itself. '
        'Only the heading on p.6-73 has been read',
    wouldEn:
        'the clause\'s own definition of stiffness against the K_r computed '
        'here, and the threshold it states - the 0.50 in the limit cell is the '
        'app\'s threshold, not the clause\'s',
  ),
};

/// A row's note with the reading gap appended, when the clause behind it has
/// been read only as far as its heading. Empty gap, unchanged note.
String _withGap(
  String note,
  String elementId,
  String rowId, {
  required bool arabic,
}) {
  final g = kReadingGaps['$elementId/$rowId'];
  if (g == null) return note;
  final tail = arabic
      ? ' الناقص: ${g.missingAr}. ولما يتقرا، الصف هيفحص: ${g.wouldAr}.'
      : ' Missing: ${g.missingEn}. Once that is read, this row will check: '
            '${g.wouldEn}.';
  return note.isEmpty ? tail.trim() : '$note$tail';
}

// ---- beams ---------------------------------------------------------------

/// One beam line's checks, read off the design the line was drawn from.
ElementVerification beamVerification(BeamDesign d) {
  final rows = <VerificationCheck>[
    VerificationCheck(
      id: 'flexure_sagging',
      nameAr: 'مقاومة العزم الموجب عند البحر',
      nameEn: 'Sagging moment capacity at midspan',
      value: _knm(d.muLimKNm),
      limit: _knm(d.saggingKNm),
      verdict: d.muLimKNm <= 0
          ? CheckVerdict.notComputed
          : (d.saggingKNm <= d.muLimKNm
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('Eq 4-1', page: '4-4'),
      noteAr: 'قدرة المقطع عند الوجه السفلي، بذراعها هي لا بذراع الوجه العلوي.',
      noteEn:
          'The section capacity at the bottom face, at its own lever arm and '
          'not the top face\'s.',
    ),
    VerificationCheck(
      id: 'flexure_hogging',
      nameAr: 'مقاومة العزم السالب عند الوجه العلوي',
      nameEn: 'Hogging moment capacity at the top face',
      value: _knm(d.muLimHogKNm),
      limit: d.hoggingKNm <= 0 ? '' : _knm(d.hoggingKNm),
      // A face with no hogging moment has nothing to check: the capacity is
      // there and no demand is. A pass would read as a check that was made.
      verdict: d.hoggingKNm <= 0
          ? CheckVerdict.notApplicable
          : d.muLimHogKNm <= 0
          ? CheckVerdict.notComputed
          : (d.hoggingKNm <= d.muLimHogKNm
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('Eq 4-1', page: '4-4'),
      // The sentence is conditional on there being top steel at all. It used
      // to say the top face's lever arm is the shorter one, which is true of a
      // beam with two layers on top and false of a single span whose top face
      // needs no steel: that beam has As = 0 on top, one layer of one bar at
      // the same cover as the bottom, and two equal depths.
      noteAr: d.asNegMm2 <= 0
          ? 'الحد ${_knm(d.muLimHogKNm)} عند الوجه العلوي على عمق '
                '${_mm(d.dTopMm)}، والسفلي على ${_mm(d.dBottomMm)}. والكمرة دي '
                'مطلوب لها صفر تسليح علوي (مفيش عزم سالب)، فالرقم ده سقف '
                'القطاع عند العمق ده — مش مقاومة أسياخ موجودة — والعمقين '
                'اتساووا عشان الوجه العلوي بيتحط فيه سيخ واحد بنفس الغطاء.'
          : 'الحد ${_knm(d.muLimHogKNm)} عند الوجه العلوي على عمق '
                '${_mm(d.dTopMm)}، والسفلي على ${_mm(d.dBottomMm)}، وتسليح '
                'الوجه العلوي ${d.asNegMm2.toStringAsFixed(0)} مم².',
      noteEn: d.asNegMm2 <= 0
          ? 'The limit ${_knm(d.muLimHogKNm)} at the top face on a depth of '
                '${_mm(d.dTopMm)}, against ${_mm(d.dBottomMm)} at the bottom. '
                'This beam needs no top steel - there is no hogging moment - '
                'so the number is the section\'s limit at that depth, not the '
                'capacity of bars that are there, and the two depths are equal '
                'because the top face carries one bar at the same cover.'
          : 'The limit ${_knm(d.muLimHogKNm)} at the top face on a depth of '
                '${_mm(d.dTopMm)}, against ${_mm(d.dBottomMm)} at the bottom, '
                'with ${d.asNegMm2.toStringAsFixed(0)} mm² of top steel.',
    ),
    VerificationCheck(
      id: 'shear_stress',
      nameAr: 'سقف إجهاد القص المتاح للقطاع',
      nameEn: 'Shear stress ceiling of the section',
      value: _mpa(d.qUmaxMPa),
      limit: _mpa(d.qMPa),
      verdict: d.qUmaxMPa <= 0
          ? CheckVerdict.notComputed
          : (d.qMPa <= d.qUmaxMPa ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code('Eq 4-27 on p.4-18'),
      noteAr:
          'المتاح هو سقف القطاع من Eq 4-27: 0.70√(f_cu/γ_c) = '
          '${_mpa(d.qUmaxMPa)}، والمطلوب هو إجهاد القص من الأحمال '
          '${_mpa(d.qMPa)}. وq_cu من معادلتي 4-29/4-30 = ${_mpa(d.qcuMPa)}، '
          'واللي فوقه الكانات شايلة الزيادة (التباعد '
          '${_mm(d.stirrupSpacingMm)}) — فتجاوز q_cu مش فشل، وتجاوز السقف هو '
          'الفشل.',
      noteEn:
          'The limit is the section ceiling of Eq 4-27. q_cu from Eq 4-29/4-30 '
          'is ${_mpa(d.qcuMPa)}; above it the stirrups carry the excess (at '
          '${_mm(d.stirrupSpacingMm)}), so passing q_cu is not a failure - '
          'passing the ceiling is.',
    ),
    VerificationCheck(
      id: 'stirrup_buildable',
      nameAr: 'أقل تباعد كانات ينفذه الموقع',
      nameEn: 'Smallest stirrup spacing a site can build',
      value: _mm(d.stirrupSpacingMm),
      limit: _mm(75),
      verdict: d.stirrupSpacingMm >= 75
          ? CheckVerdict.pass
          : CheckVerdict.review,
      source: SourceRef.office(
        pickText(
          'حد تنفيذي اختاره التطبيق، مش بند من الكود',
          'the app\'s buildability floor, not a clause of the code',
        ),
      ),
      atMost: false,
      noteAr: '٧٥ مم حد تنفيذي اختاره التطبيق، مش رقم من الكود — ولذلك حالته مراجعة مش فشل.',
      noteEn:
          '75 mm is a buildability floor the app chose, not a code value, so its '
          'state is a review and not a failure.',
    ),
    VerificationCheck(
      id: 'stirrup_max',
      nameAr: 'أكبر تباعد كانات تسمح به أدنى نسبة تسليح للقص',
      nameEn: 'Largest stirrup spacing the minimum shear reinforcement allows',
      value: _mm(d.stirrupSpacingMm),
      limit: _mm(d.stirrupMaxSpacingMm),
      verdict: d.stirrupMaxSpacingMm <= 0
          ? CheckVerdict.notComputed
          : (d.stirrupSpacingMm <= d.stirrupMaxSpacingMm + 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      atMost: true,
      source: const SourceRef.code('4-2-2-1-6', page: '4-22'),
      noteAr:
          'التباعد المنفذ ${_mm(d.stirrupSpacingMm)} مقابل أكبر تباعد تسمح به '
          'أدنى نسبة تسليح للقص ${_mm(d.stirrupMaxSpacingMm)}. وده السقف اللي '
          'بيسأل عنه اللي بيقرا: كاناته واسعة ولا لأ — والصف اللي فوقه بيسأل '
          'السؤال التاني: قريبة أكتر من اللازم ولا لأ. والبند 4-2-2-1-6 مذكور '
          'بصفحته، ونصه لسه ما اتقرأش بالكامل.'
          '${_withGap('', 'beams', 'stirrup_max', arabic: true)}',
      noteEn:
          'The spacing placed against the widest spacing the minimum shear '
          'reinforcement allows. This is the ceiling a reader asks about - are '
          'the stirrups too wide - and the row above asks the other end: too '
          'close to build. Clause 4-2-2-1-6 is named with its page; its body '
          'Clause 4-2-2-1-6 is named with its page; its body '
          'has not been read in full.'
          '${_withGap('', 'beams', 'stirrup_max', arabic: false)}',
    ),
    // The three rows below used to carry a verdict and no numbers at all: a
    // pass on a comparison nobody could see. Each one now prints the two
    // numbers its clause compares, and where the engine did not hold the input
    // the comparison needs, the state says it was not computed instead of
    // borrowing the word PASS.
    VerificationCheck(
      id: 'lateral',
      nameAr: 'الطول غير المستند للكمرة مقابل حده',
      nameEn: 'Unbraced length against its clause limit',
      value: d.lateralUnbracedMm == null ? '' : _mm(d.lateralUnbracedMm!),
      limit: d.lateralLimitMm == null ? '' : _mm(d.lateralLimitMm!),
      atMost: true,
      verdict: d.lateralUnbracedMm == null || d.lateralLimitMm == null
          ? CheckVerdict.notComputed
          : (d.lateralUnbracedMm! <= d.lateralLimitMm! + 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('6-3-1-7', page: '6-38'),
      noteAr: d.lateralUnbracedMm == null || d.lateralLimitMm == null
          ? 'مش محسوب: البند 6-3-1-7 بيقارن الطول غير المستند بحد، والطول ده '
                'مش مدخل للكمرة — فمفيش رقمين يتقارنوا، والحالة بتقول كده بدل '
                'ما تدّي عدّى على مقارنة ماحصلتش.'
          : 'الطول غير المستند ${_mm(d.lateralUnbracedMm!)} مقابل الحد '
                '${_mm(d.lateralLimitMm!)} من البند 6-3-1-7، والحد سقف: الطول '
                'مايزيدش عنه. الحد متقاس على بحر أو كابولي حسب ما المحرك '
                'بيقول في نصه على شاشة الكمرة.',
      noteEn:
          'The unbraced length against the limit of clause 6-3-1-7 on p.6-38, '
          'read as a ceiling. Not computed when the unbraced length is not '
          'held: two numbers are what a verdict needs.',
    ),
    VerificationCheck(
      id: 'bearing',
      nameAr: 'قدرة ارتكاز الخرسانة تحت الركيزة مقابل رد الفعل',
      nameEn: 'Bearing capacity under the support against the reaction',
      value: d.bearingCapacityKN == null ? '' : _kn(d.bearingCapacityKN!),
      limit: d.bearingDemandKN == null ? '' : _kn(d.bearingDemandKN!),
      verdict: d.bearingCapacityKN == null || d.bearingDemandKN == null
          ? CheckVerdict.notComputed
          : (d.bearingDemandKN! <= d.bearingCapacityKN! + 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('4-2-4-1', page: '4-49'),
      noteAr: d.bearingCapacityKN == null || d.bearingDemandKN == null
          ? 'مش محسوب: البند 4-2-4-1 بيقارن رد الفعل بقدرة الخرسانة تحت '
                'الركيزة، والقدرة دي محتاجة عرض الركيزة — وهو مش مدخل، فمفيش '
                'مقارنة والحالة بتقول كده.'
          : 'قدرة الارتكاز ${_kn(d.bearingCapacityKN!)} من 0.67 × مساحة '
                'التحميل × f_cu/γ_c، ورد الفعل ${_kn(d.bearingDemandKN!)}. '
                'معامل زيادة المساحة مأخوذ من A2/A1 لما A2 معروف، ومسجّل في '
                'نص المحرك على شاشة الكمرة.',
      noteEn:
          'The bearing capacity of clause 4-2-4-1 against the support reaction, '
          'with the area factor from A2/A1 where A2 is held. Not computed when '
          'the support width is not held.',
    ),
    VerificationCheck(
      id: 'fire_cover',
      nameAr: 'الغطاء الخرساني مقابل غطاء الحريق المطلوب',
      nameEn: 'Concrete cover against the fire cover required',
      value: d.fireCoverEquivalentMm == null
          ? ''
          : _mm(d.fireCoverEquivalentMm!),
      limit: d.fireCoverRequiredMm == null ? '' : _mm(d.fireCoverRequiredMm!),
      verdict: d.fireCoverEquivalentMm == null || d.fireCoverRequiredMm == null
          ? CheckVerdict.notComputed
          : (d.fireCoverEquivalentMm! >= d.fireCoverRequiredMm! - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('2-4-4-3-2-2, Table 2-26', page: '2-37'),
      noteAr: d.fireCoverEquivalentMm == null || d.fireCoverRequiredMm == null
          ? 'مش محسوب: صف الساعتين من جدول ٢٦-٢ هو الوحيد المنقول، ومفيش صف '
                'مدة تانية ولا صف بيتطبق على الكمرة دي — فمفيش غطاء مطلوب '
                'يتقارن بيه، والحالة بتقول كده.'
          : 'الغطاء المحسوب ${_mm(d.fireCoverEquivalentMm!)} مقابل '
                '${_mm(d.fireCoverRequiredMm!)} المطلوبين لفترة الحريق من صف '
                'الساعتين في جدول ٢٦-٢ ص.٢-٣٧. والمتاح بيشمل أي طبقة بياض '
                'بمعاملها من ملاحظة ص.٢-٤١ — يعني ٢٥ مم خرسانة + بياض مش ٢٥.',
      noteEn:
          'The cover in place against the two-hour row of table 2-26 on p.2-37, '
          'with plaster counted at the equivalent the note on p.2-41 allows. '
          'Not computed where no fire row applies to this beam.',
    ),
  ];
  rows.add(
    VerificationCheck(
      id: 'steel_min',
      nameAr: 'مساحة تسليح الشد مقابل حدها الأدنى',
      nameEn: 'Tensile steel area against its minimum',
      value: '${d.asPosMm2.toStringAsFixed(0)} mm²',
      limit: '${d.asMinMm2.toStringAsFixed(0)} mm²',
      verdict: d.asMinMm2 <= 0
          ? CheckVerdict.notComputed
          : (d.asPosMm2 >= d.asMinMm2 - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('4-2-1-2-ح', page: '4-10'),
      noteAr:
          'الحد الأدنى من البند ح-٢-١-٢-٤ ص.٤-١٠: النسب على القطاع الفعلي، '
          'وزيادة نسبية تحت μ_min. المحرك بياخد زيادة ٠٫٣٠ نقطة مئوية بدل '
          'الـ٣٠٪ النسبية، وهي أكبر هنا فحده مش أقل من حد الصفحة.',
      noteEn:
          'Bottom steel against the minimum. 4-2-1-2-ح on p.4-10 has three '
          'parts: mu_min = 0.225 sqrt(f_cu)/f_y floored at 1.1/f_y times b·d, a '
          '30 % relative uplift on the computed ratio when it is below mu_min, '
          'and the 0.25 % / 0.15 % / 0.18 % floors on the actual section. The '
          'engine adds 0.30 percentage points instead of the relative 30 %, '
          'which is more steel here, so its floor is not below the page; the '
          'deviation is logged with the engine owner.',
    ),
  );

  // 6-3-1-9 item 2, read on p.6-39 on 26 Dec 2026: for a T or L beam the top
  // steel in the flange, in the transverse direction, shall not be less than
  // 0.30 % of the section area, shall continue over the full flange width by
  // the anchorage the clause refers to, and its spacing shall not exceed 200 mm.
  // That anchorage clause is not read here, so its number is not written. The
  // engine details no transverse flange steel at all, so the row says the
  // engine does not check it rather than showing a provided value it does not
  // have.
  rows.add(
    VerificationCheck(
      id: 'flange_transverse_steel',
      nameAr: 'تسليح الشفة العرضي: ٠٫٣٪ من مساحة القطاع بتباعد ٢٠٠ مم',
      nameEn: 'Transverse top steel in the flange: 0.30 % at 200 mm',
      verdict: CheckVerdict.notChecked,
      source: const SourceRef.code('6-3-1-9 item 2', page: '6-39'),
      noteAr:
          'البند بيطلب في الكمرات على شكل T أو L تسليحاً علوياً عرضياً في '
          'الشفة لا يقل عن ٠٫٣٪ من مساحة القطاع، يفضل على عرض الشفة كله '
          'بالمرساة اللي البند بيحيل عليها (ومقراتهاش، فمش مكتوب رقمها)، وبتباعد ما يزيدش عن ٢٠٠ مم. '
          'والمحرك مابيفصّلش تسليح شفة عرضي خالص — بيفصّل التسليح الطولي '
          'والكانات، فالصف بيقول «المحرك مابيفحصه» بدل ما يعرض نسبة '
          'المنفذ. ولما يتفصّل، هيفحص مساحة التسليح العرضي مقابل ٠٫٣٪ من '
          'مساحة القطاع، والتباعد مقابل ٢٠٠ مم، والامتداد على عرض الشفة.',
      noteEn:
          'The clause asks, for a T or L beam, for transverse top steel in the '
          'flange of not less than 0.30 % of the section area, continued over '
          'the full flange width by the anchorage the clause refers to - which is not '
          'read here, so its number is not written - at a spacing not '
          'over 200 mm. The engine details no transverse flange steel at all - '
          'it details the longitudinal bars and the links - so this row says the '
          'engine does not check it instead of showing a provided percentage it '
          'does not have. Once the steel is detailed, the row will compare its '
          'area against 0.30 % of the section, its spacing against 200 mm, and '
          'its extent against the flange width.',
    ),
  );

  return ElementVerification(
    elementId: 'beams',
    checks: rows,
    siteTests: siteTestsFor('beams'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

// ---- columns -------------------------------------------------------------

/// One column group's checks. [lambdaLimit] is the code's limit for the
/// building's bracing state, read off the config the design was made with.
ElementVerification columnVerification(
  ColumnGroupResult g, {
  required double lambdaLimit,
}) {
  final rows = <VerificationCheck>[
    VerificationCheck(
      id: 'axial',
      nameAr: 'مقاومة الحمل المحوري',
      nameEn: 'Axial capacity',
      value: _kn(g.pCapKN),
      limit: _kn(g.puKN),
      verdict: g.pCapKN <= 0
          ? CheckVerdict.notComputed
          : (g.axialUtil <= 1.0 ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code('Eq 4-12-a', page: '4-11'),
      noteAr:
          'P_u مقابل مقاومة القطاع، بنسبة استغلال '
          '${(g.axialUtil * 100).toStringAsFixed(0)}٪.',
      noteEn:
          'P_u against the section capacity, at '
          '${(g.axialUtil * 100).toStringAsFixed(0)} % utilisation.',
    ),
    VerificationCheck(
      id: 'bending_x',
      nameAr: 'العزم في الاتجاه X بعد معامل β',
      nameEn: 'Moment in X after the biaxial factor',
      value: _knm(g.mCapXKNm),
      limit: _knm(g.mEqXKNm),
      verdict: g.mCapXKNm <= 0
          ? CheckVerdict.notComputed
          : (g.mEqXKNm <= g.mCapXKNm ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code('Eq 6-44 on p.6-52, Table 6-12-a on p.6-51'),
      noteAr: 'العزم المكافئ بعد β مقابل قدرة الاتجاه.',
      noteEn: 'The equivalent moment after beta against that direction\'s capacity.',
    ),
    VerificationCheck(
      id: 'bending_y',
      nameAr: 'العزم في الاتجاه Y بعد معامل β',
      nameEn: 'Moment in Y after the biaxial factor',
      value: _knm(g.mCapYKNm),
      limit: _knm(g.mEqYKNm),
      verdict: g.mCapYKNm <= 0
          ? CheckVerdict.notComputed
          : (g.mEqYKNm <= g.mCapYKNm ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code('Eq 6-44 on p.6-52, Table 6-12-a on p.6-51'),
      noteAr: 'نفس المقارنة في الاتجاه التاني.',
      noteEn: 'The same comparison in the other direction.',
    ),
    VerificationCheck(
      id: 'steel_min',
      nameAr: 'الحد الأدنى للتسليح الطولي',
      nameEn: 'Longitudinal steel, minimum',
      value: '${g.asProvidedMm2.toStringAsFixed(0)} mm²',
      limit: '${g.asMinMm2.toStringAsFixed(0)} mm²',
      verdict: g.asMinMm2 <= 0
          ? CheckVerdict.notComputed
          : (g.asProvidedMm2 >= g.asMinMm2 - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('6-4-7-أ', page: '6-55'),
      noteAr:
          'المُسلَّح ${g.asProvidedMm2.toStringAsFixed(0)} مم² مقابل الحد '
          'الأدنى ${g.asMinMm2.toStringAsFixed(0)} مم²، والحد هو الأعلى من: '
          '٠٫٦٠٪ من القطاع الفعلي = '
          '${g.asMinFloorMm2.toStringAsFixed(0)} مم²، وحد المقاومة عند '
          'μ = ${(g.lambda > lambdaLimit ? (0.25 + 0.052 * g.lambda) : 0.8).toStringAsFixed(2)}٪ '
          'على P_d = ${g.pdKN.toStringAsFixed(0)} kN = '
          '${g.asMinStrengthMm2.toStringAsFixed(0)} مم². الحاكم: '
          '${g.asMinFloorMm2 >= g.asMinStrengthMm2 ? "٠٫٦٠٪ من القطاع" : "حد المقاومة"}'
          '${g.lambda > lambdaLimit ? '، والعمود نحيف (λ = ${g.lambda.toStringAsFixed(1)} > ${lambdaLimit.toStringAsFixed(1)}) فـ μ = 0.25 + 0.052λ' : '، والعمود مش نحيف (λ = ${g.lambda.toStringAsFixed(1)} ≤ ${lambdaLimit.toStringAsFixed(1)}) فـ μ = ٠٫٨٠٪'}.',
      noteEn:
          'Provided ${g.asProvidedMm2.toStringAsFixed(0)} mm² against a minimum '
          'of ${g.asMinMm2.toStringAsFixed(0)} mm², which is the greater of '
          '0.60 % of the actual section = '
          '${g.asMinFloorMm2.toStringAsFixed(0)} mm², and the strength limb at '
          'mu = ${(g.lambda > lambdaLimit ? (0.25 + 0.052 * g.lambda) : 0.8).toStringAsFixed(2)} % '
          'on P_d = ${g.pdKN.toStringAsFixed(0)} kN = '
          '${g.asMinStrengthMm2.toStringAsFixed(0)} mm². Governing: '
          '${g.asMinFloorMm2 >= g.asMinStrengthMm2 ? "the 0.60 % floor" : "the strength limb"}'
          '${g.lambda > lambdaLimit ? ', with the slender branch firing (lambda = ${g.lambda.toStringAsFixed(1)} > ${lambdaLimit.toStringAsFixed(1)}), mu = 0.25 + 0.052 lambda' : ', the column not slender (lambda = ${g.lambda.toStringAsFixed(1)} <= ${lambdaLimit.toStringAsFixed(1)}), mu = 0.80 %'}.',
    ),
    VerificationCheck(
      id: 'steel_pct',
      nameAr: 'الحد الأقصى لنسبة التسليح الطولي',
      nameEn: 'Longitudinal steel ratio, ceiling',
      value: '${g.steelPct.toStringAsFixed(2)} %',
      limit: '${g.steelMaxPct.toStringAsFixed(2)} %',
      verdict: g.steelPct > g.steelMaxPct + 1e-9
          ? CheckVerdict.fail
          : CheckVerdict.pass,
      source: const SourceRef.code('6-4-7-ب', page: '6-55'),
      noteAr:
          'الحد الأقصى حسب موضع العمود، والنسبة المحسوبة على القطاع الفعلي. '
          'ده السقف، والصف اللي فوقه هو الأرضية — الاتنين مش واحد.',
      noteEn:
          'The ceiling by the column\'s position, with the ratio taken on the '
          'actual section. This is the ceiling; the row above is the floor, and '
          'they are not the same check.',
      atMost: true,
    ),
    VerificationCheck(
      id: 'slenderness',
      nameAr: 'النحافة',
      nameEn: 'Slenderness',
      value: g.lambda.toStringAsFixed(1),
      limit: lambdaLimit.toStringAsFixed(1),
      verdict: lambdaLimit <= 0
          ? CheckVerdict.notComputed
          : (g.lambda <= lambdaLimit ? CheckVerdict.pass : CheckVerdict.review),
      source: const SourceRef.code('Table 6-7, p.6-43'),
      noteAr:
          'لو النحافة عدّت الجدول، الكود بيرفع الحد الأدنى للتسليح بمعادلة ٦-٤٨ أو ٦-٤٩ — '
          'والحالة مراجعة لأن العمود بياخد عزوم إضافية بعد كده.',
      noteEn:
          'Past the table the code raises the minimum steel by Eq 6-48 or 6-49, '
          'and the column then takes an additional moment, so the state is a '
          'review.',
      atMost: true,
    ),
  ];
  return ElementVerification(
    elementId: 'columns',
    checks: rows,
    siteTests: siteTestsFor('columns'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

/// The verdict the engine's own sentence carries.
///
/// The engines state a check as a sentence that opens with its own word: OK,
/// FAIL, or REVIEW. A REVIEW that asks for an input is not a question the
/// engineer has to answer - nothing was computed - so it reads NOT COMPUTED
/// here, which is the difference between "enter the wall thickness" and "this
/// number needs your judgement".
CheckVerdict verdictFromSentence(String s) {
  final t = s.trim();
  if (t.startsWith('FAIL')) return CheckVerdict.fail;
  if (t.startsWith('OK')) return CheckVerdict.pass;
  if (t.startsWith('REVIEW')) {
    return t.contains('ادخل') || t.contains('enter')
        ? CheckVerdict.notComputed
        : CheckVerdict.review;
  }
  return CheckVerdict.review;
}

// ---- pile caps -----------------------------------------------------------

/// The clause and page behind each row of [PileCapResult.checks], keyed by the
/// check's own id - never by its position.
///
/// A positional list passes every length check and still fails: two entries
/// that swap places keep the count at thirteen and give every row its
/// neighbour's clause. The key is on the check itself ([CapCheck.key]), it is
/// the same in both languages, and a check whose id is not in this table says
/// its clause is unknown instead of taking the one next to it.
const Map<String, ({String clause, String page})> kPileCapCheckSources = {
  // The allowable capacity is a service value: the row compares the service
  // pile load with it, and cl 6-7-2-3-1 is where the cap's pile loads sit.
  'pile_capacity': (clause: '6-7-2-3-1 on p.6-71', page: ''),
  // cl 6-7-5-1-3: a pile in uplift needs top steel for the tension moment.
  'pile_in_uplift': (clause: '6-7-5-1-3 on p.6-74', page: ''),
  'punching_column': (clause: '4-2-2-3 on p.4-28', page: ''),
  'punching_pile': (clause: '4-2-2-3 on p.4-28', page: ''),
  'one_way_shear': (clause: '4-2-2-2 on p.4-19', page: ''),
  'flexure_x': (clause: '4-1 on p.4-4', page: ''),
  'flexure_y': (clause: '4-1 on p.4-4', page: ''),
  'clear_spacing': (clause: '7-3-3-1 on p.7-6', page: ''),
  // The crack clause is 4-3-2-2 «حالات حدود التشرخ» on p.4-66, with [4-83] to
  // [4-85] on p.4-67, k2 and [4-86] on p.4-70, and the limits in Table 4-12 on
  // p.4-69. It is not 4-2-3-4: that number is the redistribution of torsion
  // moments on p.4-47, as tool/citations.txt records, so the old mapping sent a
  // crack check to a torsion clause.
  'crack_width': (clause: '4-3-2-2 on p.4-66, Table 4-12 on p.4-69', page: ''),
  'bearing': (clause: '4-2-4-1 on p.4-49', page: ''),
  'anchorage': (clause: '4-2-5-1 on p.4-50', page: ''),
  // The strut and node stress is not computed: the edition permits the model
  // and prints no limit for it, so the row is the code being silent.
  'strut_and_tie': (clause: '6-7-2-4 on p.6-73', page: ''),
  'pile_spacing': (clause: '6-7-2-3-4 on p.6-72', page: ''),
};

/// One pile cap's checks, taken from the list the cap engine already made for
/// its own screen: the same rows, the same demand and capacity, the same
/// verdict - plus the clause, the page and the proof word. Nothing is recomputed
/// and no check is dropped, so the tab and the screen cannot disagree and a row
/// cannot vanish between them.
ElementVerification pileCapVerification(PileCapResult r) {
  final rows = <VerificationCheck>[];
  for (var i = 0; i < r.checks.length; i++) {
    final c = r.checks[i];
    final src = kPileCapCheckSources[c.key];
    final source = src == null
        ? SourceRef.unaccounted(
            pickText(
              'الفحص ده معرّفهوش التاب، فبنده مش معروف',
              'this check carries no id this tab knows, so its clause is not '
                  'known',
            ),
          )
        : SourceRef.code(src.clause, page: src.page);
    rows.add(
      VerificationCheck(
        id: c.key.isEmpty ? 'cap_$i' : c.key,
        // The engine builds these names in the reader's language already, so
        // the same word is the row's word in either language.
        nameAr: c.name,
        nameEn: c.name,
        // The engine's demand/capacity pair, printed the way every other row
        // reads: المتاح is what the cap can take, المطلوب is what it is asked
        // to take. They were the other way round, so every cap row passed with
        // its two numbers under the wrong headings.
        value: c.capacity == null ? '' : '${_n(c.capacity!)} ${c.unit}',
        limit: c.demand == null ? '' : '${_n(c.demand!)} ${c.unit}',
        verdict: switch (c.verdict) {
          CapVerdict.withinLimit => CheckVerdict.pass,
          CapVerdict.overLimit => CheckVerdict.fail,
          CapVerdict.notComputed => CheckVerdict.notComputed,
          CapVerdict.notApplicable => CheckVerdict.notApplicable,
        },
        source: source,
        noteAr: _withGap(c.note ?? '', 'pile_caps', c.key, arabic: true),
        noteEn: _withGap(c.note ?? '', 'pile_caps', c.key, arabic: false),
      ),
    );
  }
  rows.add(
    VerificationCheck(
      id: 'steel_min',
      nameAr: 'الحد الأدنى لتسليح الشد',
      nameEn: 'Minimum tensile steel',
      value: '${r.asProvidedPerM.toStringAsFixed(0)} mm²/m',
      limit: '${r.asMin.toStringAsFixed(0)} mm²/m',
      verdict: r.asMin <= 0
          ? CheckVerdict.notComputed
          : (r.asProvidedPerM >= r.asMin - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('6-7-1', page: '6-69'),
      noteAr:
          '٠٫٢٥٪ للصلب الطري و٠٫١٥٪/٠٫١٨٪ للمششر حسب f_cu على القطاع الفعلي، '
          'وبحد أدنى ٥ أسياخ ١٢ مم في المتر. ونفس الصفحة (البند ٥) بتحط سمك '
          'اللبشة ٤٠٠ مم على الأقل.',
      noteEn:
          '0.25 % mild and 0.15 % / 0.18 % high-bond by f_cu on the actual '
          'section, with a floor of five 12 mm bars per metre. The same page '
          '(item 5) sets the cap thickness at 400 mm or more.',
    ),
  );

  return ElementVerification(
    elementId: 'pile_caps',
    checks: rows,
    siteTests: siteTestsFor('pile_caps'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

// ---- footings ------------------------------------------------------------

ElementVerification footingVerification(FootingResult f) {
  final rows = <VerificationCheck>[
    VerificationCheck(
      id: 'soil_pressure',
      nameAr: 'إجهاد التربة تحت القاعدة',
      nameEn: 'Soil pressure under the footing',
      // المتاح is the gross allowable the soil gives, المطلوب is the service
      // gross pressure the loads put under the footing - the same two numbers
      // utilisation is taken from. The row used to print the NET allowable
      // against the FACTORED pressure, which are not the same quantity, and
      // then passed on a comparison a reader could not reproduce.
      value: '${f.grossAllowableKPa.toStringAsFixed(1)} kN/m²',
      limit: '${f.maxGrossPressure.toStringAsFixed(1)} kN/m²',
      verdict: f.netAllowable <= 0
          ? CheckVerdict.notComputed
          : (f.pressureWithinAllowable ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code('6-7-1 item 1', page: '6-69'),
      noteAr:
          'الإجهاد الإجمالي المسموح ${f.grossAllowableKPa.toStringAsFixed(1)} '
          'kN/m² مقابل أعلى إجهاد إجمالي من الأحمال مع وزن القاعدة والردم '
          '${f.maxGrossPressure.toStringAsFixed(1)} kN/m². والإجهاد الصافي '
          'المسموح ${f.netAllowable.toStringAsFixed(1)} kN/m² مذكور هنا لأنه '
          'اللي اتسّمت بيه القاعدة، ومش هو اللي بيتقارن في الصف ده.',
      noteEn:
          'The gross allowable ${f.grossAllowableKPa.toStringAsFixed(1)} kN/m² '
          'against the highest gross service pressure, self weight and fill '
          'included, ${f.maxGrossPressure.toStringAsFixed(1)} kN/m². The net '
          'allowable ${f.netAllowable.toStringAsFixed(1)} kN/m² is named because '
          'it sized the footing; it is not the number this row compares.',
    ),
    VerificationCheck(
      id: 'full_contact',
      nameAr: 'لامركزية الحمل مقابل نواة مقطع القاعدة',
      nameEn: 'Load eccentricity against the section kern',
      value: _mm(f.eccentricityMm),
      limit: _mm(f.kernMm),
      atMost: true,
      verdict: f.fullContact ? CheckVerdict.pass : CheckVerdict.fail,
      source: SourceRef.method(
        pickText(
          'ستاتيكا: وش الشد معناه إن القاعدة اتشالت عن التربة',
          'statics: a tension face is a footing that has lifted off the soil',
        ),
      ),
      noteAr:
          'اللامركزية ${_mm(f.eccentricityMm)} مقابل نواة المقطع '
          '${_mm(f.kernMm)} = سُدس أصغر بعد في القاعدة. فوق النواة بيطلع وش '
          'شد، يعني القاعدة مش ملامسة للتربة كلها. النواة هندسة وستاتيكا مش '
          'بند من الكود — والبند اللي بيحكمها لسه ما اتقرأش، فالمرجع ستاتيكا.',
      noteEn:
          'The eccentricity against the kern, a sixth of the shorter side. Past '
          'the kern a face is in tension and the footing is not in full '
          'contact. The kern is geometry and statics, not a clause: the clause '
          'that would govern it has not been read, so the source says statics.',
    ),
    VerificationCheck(
      id: 'thickness',
      nameAr: 'سمك القاعدة مقابل العمق المطلوب',
      nameEn: 'Footing thickness against the depth required',
      value: _mm(f.thicknessMm),
      limit: _mm(f.dRequired),
      verdict: f.dRequired <= 0
          ? CheckVerdict.notComputed
          : (f.thicknessMm >= f.dRequired
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('6-7-1 item 5', page: '6-69'),
      noteAr: 'الحاكم على العمق: ${f.thicknessGoverns}',
      noteEn: 'What set the depth: ${f.thicknessGoverns}',
    ),
    VerificationCheck(
      id: 'dowel_anchorage',
      nameAr: 'طول تماسك وتد العمود في القاعدة',
      nameEn: 'Column dowel anchorage in the footing',
      value: _mm(f.availableEmbedmentMm),
      limit: _mm(f.requiredEmbedmentMm),
      verdict: f.anchorageSatisfied
          ? CheckVerdict.pass
          : CheckVerdict.notComputed,
      source: const SourceRef.code(
        '4-2-5-1, Eq 4-66, Table 4-9',
        page: '4-50 / 4-53',
      ),
      noteAr: f.anchorageRouteAr,
      noteEn: f.anchorageRoute,
    ),
  ];
  rows.add(
    VerificationCheck(
      id: 'steel_min',
      nameAr: 'الحد الأدنى لتسليح الشد',
      nameEn: 'Minimum tensile steel',
      value: '${f.asB.toStringAsFixed(0)} mm²',
      limit: '${f.asMinTotalMm2.toStringAsFixed(0)} mm²',
      verdict: f.asMinTotalMm2 <= 0
          ? CheckVerdict.notComputed
          : (f.asB >= f.asMinTotalMm2 - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('6-7-1', page: '6-69'),
      noteAr:
          'الحد الأدنى في الاتجاه B، ونفسه بيتطبق على الاتجاه L '
          '(As,L = ${f.asL.toStringAsFixed(0)} مم²). البند 6-7-1 بيحط '
          '٠٫٢٥٪ للصلب الطري و٠٫١٥٪/٠٫١٨٪ للمششر حسب f_cu على القطاع الفعلي، '
          'وبحد أدنى ٥ أسياخ ١٢ مم في المتر (١٠ أسياخ ١٠ مم للأساسات الشريطية).',
      noteEn:
          'The minimum in direction B; the same floor applies in L '
          '(As,L = ${f.asL.toStringAsFixed(0)} mm²). 6-7-1 on p.6-69 sets '
          '0.25 % mild and 0.15 % / 0.18 % high-bond by f_cu on the actual '
          'section, with a floor of five 12 mm bars per metre (ten 10 mm for '
          'strip footings).',
    ),
  );

  // 6-7-1 item 3, printed p.6-69: the shrinkage and temperature steel is on the
  // steel perpendicular to the tension steel, at 0.10 % of the concrete section
  // and not less than 20 % of the main steel, the greater governing.
  //
  // The clause's number is the one this row reports: both limbs are computed
  // here from the clause's own rules and compared with what the engine carries,
  // and a disagreement is said out loud rather than the engine being adopted.
  // That is the whole reason the tab exists.
  //
  // The 0.10 % limb's unit - a one-metre strip at the footing thickness - is
  // not printed in item 3 itself. It comes from the line above it («٥ اسياخ
  // قطر ١٢ مم في المتر») and from the ratio being of a steel section to a
  // concrete section in the same plane. The note says that rather than
  // presenting the unit as the clause's own sentence.
  final clausePercentLimb = 0.20 * f.asMainProvidedMm2;
  final clauseStripLimb = 0.0010 * 1000 * f.thicknessMm;
  final clauseRequired = clausePercentLimb > clauseStripLimb
      ? clausePercentLimb
      : clauseStripLimb;
  final limbAgrees =
      (clausePercentLimb - f.asSecondaryPercentMm2).abs() <= 0.5 &&
      (clauseStripLimb - f.asShrinkageFloorMm2).abs() <= 0.5;
  final stripGoverns = clauseStripLimb >= clausePercentLimb;
  rows.add(
    VerificationCheck(
      id: 'shrinkage_steel',
      nameAr: 'تسليح الانكماش والحرارة في الاتجاه الثانوي',
      nameEn: 'Shrinkage and temperature steel, secondary direction',
      value: '${f.asSecondaryProvidedMm2.toStringAsFixed(0)} mm²/m',
      limit: '${clauseRequired.toStringAsFixed(0)} mm²/m',
      verdict: clauseRequired <= 0
          ? CheckVerdict.notComputed
          : (f.asSecondaryProvidedMm2 >= clauseRequired - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('6-7-1 item 3', page: '6-69'),
      noteAr:
          'البند بيطلب ليمبين على التسليح العمودي على تسليح الشد وفي مستواه، '
          'والأكبر هو اللي بيحكم: ٠٫١٠٪ من مساحة القطاع الخرساني = '
          '${clauseStripLimb.toStringAsFixed(0)} مم²/م (شريحة متر على سمك '
          'القاعدة ${_mm(f.thicknessMm)})، ومش أقل من ٢٠٪ من التسليح الرئيسي = '
          '${clausePercentLimb.toStringAsFixed(0)} مم²/م. الحاكم: '
          '${stripGoverns ? 'ليمب الـ٠٫١٠٪' : 'ليمب الـ٢٠٪'}، والمُنفَّذ في '
          'الاتجاه الثانوي ${f.asSecondaryProvidedMm2.toStringAsFixed(0)} مم²/م. '
          'ووحدة «في المتر» مش مطبوعة في البند نفسه — جاية من السطر اللي فوقه '
          '(«بحد أدنى عدد ٥ اسياخ قطر ١٢ مم في المتر») ومن إن النسبة بين مساحة '
          'تسليح ومساحة خرسانة في نفس المستوى، فالقسم لازم يكون الشريحة اللي '
          'التسليح قاعد فيها.'
          '${limbAgrees ? '' : ' وتنبيه: رقم المحرك مش مطابق لنص البند — الصف بيعرض رقم البند.'}',
      noteEn:
          'The clause asks two limbs on the steel perpendicular to the tension '
          'steel and in its plane, the greater governing: 0.10 % of the '
          'concrete section = ${clauseStripLimb.toStringAsFixed(0)} mm²/m (a '
          'one-metre strip at the footing\'s ${_mm(f.thicknessMm)} thickness), '
          'and not less than 20 % of the main steel = '
          '${clausePercentLimb.toStringAsFixed(0)} mm²/m. Governing: '
          '${stripGoverns ? 'the 0.10 % limb' : 'the 20 % limb'}, against '
          '${f.asSecondaryProvidedMm2.toStringAsFixed(0)} mm²/m placed in the '
          'secondary direction. The per-metre unit is not printed in item 3 '
          'itself: it comes from the line above it (five 12 mm bars per metre) '
          'and from the ratio being of a steel section to a concrete section in '
          'the same plane, so the concrete section is the strip the steel sits '
          'in.'
          '${limbAgrees ? '' : ' Note: the engine\'s figures do not match the clause\'s, and the row reports the clause\'s.'}',
    ),
  );

  return ElementVerification(
    elementId: 'footings',
    checks: rows,
    siteTests: siteTestsFor('footings'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

// ---- combined footings ---------------------------------------------------

/// One combined footing's checks. The soil, the two shear directions and the
/// punching are the engine's own ratios; nothing is recomputed here.
ElementVerification combinedFootingVerification(CombinedFootingDesign d) {
  final allow = d.i.qAllKnm2;
  final rows = <VerificationCheck>[
    VerificationCheck(
      id: 'soil_pressure',
      nameAr: 'أقصى ضغط على التربة',
      nameEn: 'Maximum soil pressure',
      value: allow == null ? '' : '${allow.toStringAsFixed(1)} kN/m²',
      limit: '${d.qMaxKnm2.toStringAsFixed(1)} kN/m²',
      verdict: allow == null
          ? CheckVerdict.notComputed
          : (d.qMaxKnm2 <= allow ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code('6-7-1 item 1', page: '6-69'),
      noteAr:
          'الأحمال التشغيلية على مساحة القاعدة، وأقل ضغط '
          '${d.qMinKnm2.toStringAsFixed(1)} kN/m².',
      noteEn:
          'Service loads over the footing area; the lowest pressure is '
          '${d.qMinKnm2.toStringAsFixed(1)} kN/m².',
    ),
    VerificationCheck(
      id: 'rigidity',
      nameAr: 'معيار الجساءة للقاعدة المشتركة',
      nameEn: 'Rigidity criterion',
      value: d.relativeStiffnessKr.toStringAsFixed(2),
      limit: '0.50',
      verdict: d.rigid ? CheckVerdict.pass : CheckVerdict.review,
      source: const SourceRef.code('6-7-3-1, 6-7-3-2', page: '6-73, 6-74'),
      // The 0.50 is the app's threshold: only the heading of 6-7-3 has been
      // read, so nothing here may present it as the clause's own number. The
      // gap sentence says which part is missing and what the row will check
      // once it is read.
      noteAr:
          'K_r مقابل ٠٫٥٠ — وده حد التطبيق، مش رقم من البند — ومعيار التباعد '
          'المجاور ${d.adjacentSpacingMm.toStringAsFixed(0)} مم.'
          '${_withGap('', 'combined_footings', 'rigidity', arabic: true)}',
      noteEn:
          'K_r against 0.50, which is the app\'s threshold and not a number '
          'from the clause, with the adjacent-spacing criterion at '
          '${d.adjacentSpacingMm.toStringAsFixed(0)} mm.'
          '${_withGap('', 'combined_footings', 'rigidity', arabic: false)}',
    ),
    VerificationCheck(
      id: 'shear_longitudinal',
      nameAr: 'القص في الاتجاه الطويل',
      nameEn: 'Shear in the longitudinal direction',
      value: d.qcuNmm2.toStringAsFixed(2),
      limit: d.quLongitudinalNmm2.toStringAsFixed(2),
      verdict: d.qcuNmm2 <= 0
          ? CheckVerdict.notComputed
          : (d.shearRatioLongitudinal <= 1
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code(
        '4-2-2-2, Eq 4-29 / 4-30',
        page: '4-19 / 4-21',
      ),
      noteAr: 'القص الحاكم ${d.vGovernKn.toStringAsFixed(1)} kN.',
      noteEn: 'The governing shear is ${d.vGovernKn.toStringAsFixed(1)} kN.',
    ),
    VerificationCheck(
      id: 'shear_transverse',
      nameAr: 'القص في الاتجاه العرضي',
      nameEn: 'Shear in the transverse direction',
      value: d.qcuNmm2.toStringAsFixed(2),
      limit: d.quTransverseNmm2.toStringAsFixed(2),
      verdict: d.qcuNmm2 <= 0
          ? CheckVerdict.notComputed
          : (d.shearRatioTransverse <= 1
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code(
        '4-2-2-2, Eq 4-29 / 4-30',
        page: '4-19 / 4-21',
      ),
      noteAr:
          'القطاع العرضي على ${d.transverseSectionMm.toStringAsFixed(0)} مم.',
      noteEn:
          'The transverse section at ${d.transverseSectionMm.toStringAsFixed(0)} mm.',
    ),
    VerificationCheck(
      id: 'punching',
      nameAr: 'القص الثاقب',
      nameEn: 'Punching shear',
      value: d.qcupUsedNmm2.toStringAsFixed(2),
      limit: d.qupNmm2.toStringAsFixed(2),
      verdict: d.qcupUsedNmm2 <= 0
          ? CheckVerdict.notComputed
          : (d.punchingRatio <= 1 ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code('4-2-2-3', page: '4-28'),
      noteAr:
          'المحيط ${d.punchingPerimeterMm.toStringAsFixed(0)} مم، والحمل '
          '${d.punchingLoadKn.toStringAsFixed(1)} kN.',
      noteEn:
          'Perimeter ${d.punchingPerimeterMm.toStringAsFixed(0)} mm, load '
          '${d.punchingLoadKn.toStringAsFixed(1)} kN.',
    ),
    VerificationCheck(
      id: 'flexure_steel',
      nameAr: 'تسليح الانحناء المطلوب مقابل المُتخذ',
      nameEn: 'Flexural steel required against adopted',
      value: '${d.asAdoptedMm2.toStringAsFixed(0)} mm²',
      limit: '${d.asBottomRequiredMm2.toStringAsFixed(0)} mm²',
      verdict: d.asBottomRequiredMm2 <= 0
          ? CheckVerdict.notComputed
          : (d.asAdoptedMm2 >= d.asBottomRequiredMm2
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('Eq 4-1', page: '4-4'),
      noteAr:
          'الحد الأدنى ${d.asMinMm2.toStringAsFixed(0)} مم²، والعزم الأقصى '
          '${d.maxSaggingKnm.toStringAsFixed(1)} kN·m موجب و'
          '${d.maxHoggingKnm.toStringAsFixed(1)} kN·m سالب.',
      noteEn:
          'Minimum ${d.asMinMm2.toStringAsFixed(0)} mm²; the largest moments are '
          '${d.maxSaggingKnm.toStringAsFixed(1)} kN·m sagging and '
          '${d.maxHoggingKnm.toStringAsFixed(1)} kN·m hogging.',
    ),
  ];
  rows.add(
    VerificationCheck(
      id: 'steel_min',
      nameAr: 'الحد الأدنى لتسليح الشد',
      nameEn: 'Minimum tensile steel',
      value: '${d.asAdoptedMm2.toStringAsFixed(0)} mm²',
      limit: '${d.asMinMm2.toStringAsFixed(0)} mm²',
      verdict: d.asMinMm2 <= 0
          ? CheckVerdict.notComputed
          : (d.asAdoptedMm2 >= d.asMinMm2 - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('6-7-1', page: '6-69'),
      noteAr:
          'التسليح المتبنى هو الأكبر من العزم والحد الأدنى وحد الشريحة '
          '(٥ أسياخ ١٢ مم في المتر = ${d.stripMinMm2.toStringAsFixed(0)} مم² '
          'على العرض ده). النسب ٠٫٢٥٪ / ٠٫١٥٪ / ٠٫١٨٪ على القطاع الفعلي.',
      noteEn:
          'The adopted steel is the greatest of the moment requirement, the '
          'minimum, and the strip floor (five 12 mm per metre = '
          '${d.stripMinMm2.toStringAsFixed(0)} mm² over this width). The '
          'percentages 0.25 / 0.15 / 0.18 are on the actual section.',
    ),
  );

  return ElementVerification(
    elementId: 'combined_footings',
    checks: rows,
    siteTests: siteTestsFor('combined_footings'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

// ---- slabs ---------------------------------------------------------------

/// The solid-slab checks, read off the rows the slab engine already produced.
///
/// The engine's own rows carry their clause and page inside the note, and the
/// state it gave each one. Nothing is recomputed here: a row the engine marked
/// REVIEW stays a review, and a row it could not compute stays unevaluated.
ElementVerification slabVerification(SlabInputs i) {
  final rows = <VerificationCheck>[];

  /// The engine's own row for a label fragment, so its note and its state are
  /// the engine's and not a second copy written here.
  Computed? rowFor(String match) {
    for (final c in i.results) {
      if (c.label.contains(match)) return c;
    }
    return null;
  }

  final minSteel = rowFor('Minimum steel');
  final fireRow = rowFor('Required cover, ');
  final durabilityRow = rowFor('Required cover, durability');

  // The minimum steel is a requirement, not a comparison: the area the clause
  // asks for, with the provided steel on the design screen. It stays REVIEW for
  // the reason the engine gives, and it claims no pass.
  rows.add(
    VerificationCheck(
      id: 'min_steel',
      nameAr: 'الحد الأدنى لتسليح البلاطة',
      nameEn: 'Minimum slab steel',
      value: minSteel == null || minSteel.value == '—'
          ? ''
          : '${minSteel.value} ${minSteel.unit}',
      verdict: minSteel == null
          ? CheckVerdict.notComputed
          : (minSteel.value == '—'
                ? CheckVerdict.notComputed
                : CheckVerdict.review),
      source: const SourceRef.code('6-2-1-2-3 item 1', page: '6-6'),
      // The clause is read, and applied in part. The percentage floor depends
      // on the steel TYPE - 0.25 % for mild, 0.15 / 0.18 % for deformed - and
      // the app takes the class from fy instead, which is not the same
      // question. So the row says which part is applied and which is not,
      // rather than a REVIEW with no reason under it.
      noteAr:
          '${minSteel?.note ?? ''}'
          ' والناقص في البند: تصنيف الصلب من نوعه (طري ولا مششر) اللي بيحدد '
          'النسبة — والتطبيق بياخد التصنيف من fy، وده سؤال تاني. ولما التصنيف '
          'يتقرا، الصف هيفحص النسبة اللي تخص الصلب المستخدم فعلاً.',
      noteEn:
          '${minSteel?.note ?? ''}'
          ' What is not applied: the steel CLASS from the steel type - mild or '
          'deformed - which is what picks the percentage. The app takes the '
          'class from fy, which is a different question. Once the steel type is '
          'read, this row will check the percentage that belongs to the steel '
          'actually specified.',
    ),
  );

  // The three cover rows are comparisons, and they were not: the tab took the
  // engine's word CODE-VERIFIED - which says the NUMBER was read off the table -
  // as a PASS on the cover in place, and printed a green row for a 20 mm cover
  // against the 25 mm the two-hour row asks for. The number is the limit; the
  // cover he typed is the value.
  final fire = i.requiredCover;
  final durability = (i.durabilityCoverMm ?? 0) > 0
      ? i.durabilityCoverMm
      : null;
  final governing = i.governingCover;

  rows.add(
    VerificationCheck(
      id: 'fire_cover',
      nameAr: 'الغطاء الخرساني مقابل غطاء الحريق المطلوب',
      nameEn: 'Concrete cover against the fire cover required',
      value: _mm(i.cover),
      limit: fire == null ? '' : _mm(fire),
      verdict: fire == null
          ? CheckVerdict.notComputed
          : (i.cover >= fire - 1e-9 ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code(
        '2-4-4-3-2-1, Table 2-25',
        page: '2-38, 2-39',
      ),
      noteAr: fireRow?.note ?? '',
      noteEn: fireRow?.note ?? '',
    ),
  );
  rows.add(
    VerificationCheck(
      id: 'durability_cover',
      nameAr: 'الغطاء الخرساني مقابل غطاء الدوام المطلوب',
      nameEn: 'Concrete cover against the durability cover required',
      value: _mm(i.cover),
      limit: durability == null ? '' : _mm(durability),
      verdict: durability == null
          ? CheckVerdict.notComputed
          : (i.cover >= durability - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('Tables 2-1 to 2-3', page: '2-1 to 2-5'),
      noteAr: durabilityRow?.note ?? '',
      noteEn: durabilityRow?.note ?? '',
    ),
  );
  rows.add(
    VerificationCheck(
      id: 'cover_verdict',
      nameAr: 'الغطاء المُنفَّذ مقابل الحاكم من الدوام والحريق',
      nameEn: 'Cover in place against the greater of durability and fire',
      value: _mm(i.cover),
      limit: governing == null ? '' : _mm(governing),
      verdict: governing == null
          ? CheckVerdict.notComputed
          : (i.cover >= governing - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code(
        '2-4-4-3-2-1, Table 2-25',
        page: '2-38, 2-39',
      ),
      noteAr:
          'الحاكم هو الأكبر من غطاء الدوام وغطاء الحريق، زي cov_s = '
          'MAX(durability, fire) في الشيت. ولما واحد منهم مش محدد، الأكبر '
          'مش رقم — والحالة بتقول مش محسوب بدل ما تفترض الحد الأخف.',
      noteEn:
          'The governing cover is the greater of the durability value and the '
          'fire value, as the workbook\'s cov_s = MAX(durability, fire) takes '
          'it. With one of the two unset, the greater is not a number, and the '
          'row says not computed rather than assuming the lighter limit.',
    ),
  );

  // 6-2-1-3-4 on p.6-9: the slab's bar spacing ceiling and the quarter and
  // five-bar rules. The app holds a 250 mm cap where the clause prints 200,
  // and applies neither the quarter nor the five bars, so the row says the
  // engine does not check the clause's own figures rather than printing a
  // ceiling that is the app's under the clause's name.
  rows.add(
    VerificationCheck(
      id: 'spacing_ceiling',
      nameAr: 'سقف تباعد أسياخ البلاطة',
      nameEn: 'Slab bar spacing ceiling',
      verdict: CheckVerdict.notChecked,
      source: const SourceRef.code('6-2-1-3-4', page: '6-9'),
      noteAr:
          'البند بيحط سقف للتباعد وقاعدة ربع الرئيسي وخمسة أسياخ في المتر. '
          'والتطبيق ماسك ٢٥٠ مم بدل ٢٠٠، ومابيفحصش الربع ولا الخمسة. '
          'فالصف بيقول «المحرك مابيفحصه» بدل ما يعرض سقف التطبيق تحت اسم '
          'البند. ولما يتطبق، هيفحص التباعد مقابل سقف البند نفسه، والقاعدتين '
          'التانيتين معاه.',
      noteEn:
          'The clause prints a spacing ceiling, a quarter-of-the-main rule and '
          'five bars per metre. The app holds a 250 mm cap where the clause '
          'prints 200, and checks neither the quarter nor the five bars, so '
          'this row says the engine does not check it instead of showing the '
          'app\'s ceiling under the clause\'s name. Once it is applied, the row '
          'will check the spacing against the clause\'s own ceiling and the two '
          'rules beside it.',
    ),
  );

  return ElementVerification(
    elementId: 'slabs',
    checks: rows,
    siteTests: siteTestsFor('slabs'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

/// One wall's checks. The engine states each of them as a sentence with its own
/// verdict word, and the numbers beside it are the ones that sentence was made
/// from.
ElementVerification wallVerification(WallDesign w) {
  final rows = <VerificationCheck>[
    VerificationCheck(
      id: 'slenderness',
      nameAr: 'نحافة الحائط',
      nameEn: 'Wall slenderness',
      value: w.lambda == null ? '' : w.lambda!.toStringAsFixed(2),
      limit: w.lambdaLimit == null ? '' : w.lambdaLimit!.toStringAsFixed(2),
      // Slenderness is a ceiling: a wall passes while lambda is not ABOVE the
      // limit. Without this flag the row was a floor, and a wall at 60 against
      // a limit of 40 read as a pass.
      atMost: true,
      verdict: verdictFromSentence(w.slendernessCheck),
      source: const SourceRef.code(
        '6-5-2-1-1-ج on p.6-58, Table 6-13 on p.6-59',
      ),
      noteAr: w.slendernessCheck,
      noteEn: w.slendernessCheck,
    ),
    VerificationCheck(
      id: 'axial',
      nameAr: 'سعة الحمل المحوري',
      nameEn: 'Axial capacity',
      value: w.capacityKn == null ? '' : _kn(w.capacityKn!),
      limit: w.input.puKn == null ? '' : _kn(w.input.puKn!),
      verdict: verdictFromSentence(w.capacityCheck),
      source: const SourceRef.code('Eq 6-56, p.6-61'),
      noteAr: w.capacityCheck,
      noteEn: w.capacityCheck,
    ),
    VerificationCheck(
      id: 'moment',
      nameAr: 'مسار العزم كقطاع عمود',
      nameEn: 'Moment path as a column section',
      value: w.md == null ? '' : _knm(w.md!),
      limit: w.mCap == null ? '' : _knm(w.mCap!),
      verdict: verdictFromSentence(w.momentCheck),
      source: const SourceRef.code('6-5-2-1-1 on p.6-58, Eq 6-38 on p.6-46'),
      noteAr: w.momentCheck,
      noteEn: w.momentCheck,
    ),
    VerificationCheck(
      id: 'steel_max',
      nameAr: 'الحد الأقصى للتسليح الرأسي',
      nameEn: 'Maximum vertical steel',
      value: w.asProvided == null
          ? ''
          : '${w.asProvided!.toStringAsFixed(0)} mm²',
      limit: w.asMax == null ? '' : '${w.asMax!.toStringAsFixed(0)} mm²',
      verdict: verdictFromSentence(w.steelMaxCheck),
      source: const SourceRef.code('6-5-2-2-1, p.6-61'),
      noteAr: w.steelMaxCheck,
      noteEn: w.steelMaxCheck,
      atMost: true,
    ),
    VerificationCheck(
      id: 'bar_spacing',
      nameAr: 'ترتيب الأسياخ والتباعد',
      nameEn: 'Bar arrangement and spacing',
      value: w.barSpacingMm == null
          ? ''
          : 'Ø${w.barDiaMm?.toStringAsFixed(0) ?? '?'} @ '
                '${w.barSpacingMm!.toStringAsFixed(0)} mm',
      limit: w.barSpacingCapMm == null ? '' : _mm(w.barSpacingCapMm!),
      atMost: true,
      verdict: verdictFromSentence(w.steelSpacingCheck),
      source: SourceRef.method(
        pickText(
          'قواعد الترتيب بتاعة التطبيق، مطبوعة على شاشة الحائط',
          'the app\'s own arrangement rules, printed on the wall sheet',
        ),
      ),
      noteAr: w.steelSpacingCheck,
      noteEn: w.steelSpacingCheck,
    ),
  ];
  rows.add(
    VerificationCheck(
      id: 'steel_min',
      nameAr: 'الحد الأدنى للتسليح الرأسي',
      nameEn: 'Minimum vertical steel',
      value: w.asProvided == null
          ? ''
          : '${w.asProvided!.toStringAsFixed(0)} mm²',
      limit: w.asMinTotalMm2 == null
          ? ''
          : '${w.asMinTotalMm2!.toStringAsFixed(0)} mm²',
      verdict: (w.asMinTotalMm2 == null || w.asProvided == null)
          ? CheckVerdict.notComputed
          : (w.asMinTotalMm2! <= 0
                ? CheckVerdict.notComputed
                : (w.asProvided! >= w.asMinTotalMm2! - 1e-9
                      ? CheckVerdict.pass
                      : CheckVerdict.fail)),
      source: const SourceRef.code('6-5-2-1', page: '6-61'),
      noteAr:
          '٠٫٥٠٪ من مساحة القطاع المطلوبة في التصميم A_c,req، والسقف ٤٪ من '
          'القطاع الفعلي A_c — مساحتين مختلفتين، واللي بيستخدم واحدة للاتنين '
          'بيغلط في واحدة منهم.',
      noteEn:
          '0.50 % of the area required in design, A_c,req, and a ceiling of 4 % '
          'of the actual section, A_c - two different areas, and using one for '
          'both gets one of them wrong.',
    ),
  );

  // 6-8-3-3 on p.6-91, the shear wall's reinforcement. The engine computes
  // every one of these — the seismic floors, the greater-of against 6-5, the
  // bar and spacing limits and the tie rule — and the tab showed none of them,
  // so a wall read as fully checked while the clause it was designed to was
  // invisible. These rows print what the engine already holds.
  final seismic = w.seismic;
  if (seismic == null) {
    rows.add(
      const VerificationCheck(
        id: 'seismic_vertical',
        nameAr: 'التسليح الرأسي الموزع — الحد الأدنى الزلزالي',
        nameEn: 'Vertical distributed steel - seismic minimum',
        verdict: CheckVerdict.notComputed,
        source: SourceRef.code('6-8-3-3-1', page: '6-91'),
        noteAr:
            'الحد الأدنى الزلزالي مش محسوب: المحرك محتاج مساحة القطاع '
            'والتسليح المُنفَّذ قبل ما يقارن، وواحد منهم مش مدخل.',
        noteEn:
            'The seismic minimum is not computed: the engine needs the section '
            'and the steel placed before it compares, and one of them is not '
            'entered.',
      ),
    );
  } else {
    rows.add(
      VerificationCheck(
        id: 'seismic_vertical',
        nameAr: 'التسليح الرأسي الموزع — الأكبر من ٦-٥ والحد الزلزالي',
        nameEn:
            'Vertical distributed steel - the greater of 6-5 and the '
            'seismic floor',
        value: '${seismic.verticalProvidedMm2.toStringAsFixed(0)} mm²',
        limit: '${seismic.verticalRequiredMm2.toStringAsFixed(0)} mm²',
        verdict: seismic.verticalOk ? CheckVerdict.pass : CheckVerdict.fail,
        source: const SourceRef.code('6-8-3-3-1 (أ)', page: '6-91'),
        noteAr:
            'الحد الأدنى الزلزالي ٠٫٢٥٪ من مساحة القطاع ('
            '${seismic.acMm2.toStringAsFixed(0)} مم²) = '
            '${seismic.verticalSeismicMm2.toStringAsFixed(0)} مم²، و٦-٥ بيطلب '
            '${seismic.vertical65Mm2.toStringAsFixed(0)} مم² — والحاكم '
            '${seismic.verticalFromSeismic ? 'الحد الزلزالي' : 'بند ٦-٥'}. '
            'والنسبة على التسليح الكلي الموزع بالوجهين، مش على وجه واحد.',
        noteEn:
            'The seismic floor is 0.25 % of the section '
            '(${seismic.acMm2.toStringAsFixed(0)} mm²) = '
            '${seismic.verticalSeismicMm2.toStringAsFixed(0)} mm², and 6-5 asks '
            '${seismic.vertical65Mm2.toStringAsFixed(0)} mm²; the governing limb '
            'is ${seismic.verticalFromSeismic ? 'the seismic floor' : 'clause 6-5'}. '
            'The percentage is on the total distributed over BOTH faces, not on '
            'one face.',
      ),
    );
    rows.add(
      VerificationCheck(
        id: 'seismic_vertical_bar',
        nameAr: 'قطر أسياخ التسليح الرأسي',
        nameEn: 'Vertical bar diameter',
        value: seismic.verticalBarMm == null ? '' : _mm(seismic.verticalBarMm!),
        limit: _mm(WallsEngine.seismicMinBarMm),
        verdict: seismic.verticalBarOk == null
            ? CheckVerdict.notComputed
            : (seismic.verticalBarOk! ? CheckVerdict.pass : CheckVerdict.fail),
        source: const SourceRef.code('6-8-3-3-1 (ب)', page: '6-91'),
        noteAr:
            'البند بيقول «لا يقل قطر أسياخ التسليح المستخدمة عن ١٠ مم» — ونسبة '
            'التسليح مابتحددش القطر: ٠٫٣٠٪ في حائط ٢٠٠ مم ستة أسياخ ١٢ أو تسعة '
            '١٠. فالقطر مدخل، والصف بيقارنه بالحد.',
        noteEn:
            'The clause says the bar is not less than 10 mm, and a percentage '
            'does not fix a diameter: 0.30 % of a 200 mm wall is six 12 mm bars '
            'or nine 10 mm ones. The bar is an input and the row compares it.',
      ),
    );
    rows.add(
      VerificationCheck(
        id: 'seismic_vertical_spacing',
        nameAr: 'تباعد الأسياخ الرأسية',
        nameEn: 'Vertical bar spacing',
        value: seismic.verticalSpacingMm == null
            ? ''
            : _mm(seismic.verticalSpacingMm!),
        limit: _mm(WallsEngine.seismicMaxSpacingMm),
        atMost: true,
        verdict: seismic.verticalSpacingOk == null
            ? CheckVerdict.notComputed
            : (seismic.verticalSpacingOk!
                  ? CheckVerdict.pass
                  : CheckVerdict.fail),
        source: const SourceRef.code('6-8-3-3-1 (ب)', page: '6-91'),
        noteAr:
            'سقف على التباعد، مش أرضية: البند بيقول «لا تزيد ... على ٢٠٠ مم».',
        noteEn:
            'A ceiling on the spacing, not a floor: the clause says it does not '
            'exceed 200 mm.',
      ),
    );
    rows.add(
      VerificationCheck(
        id: 'seismic_horizontal_bar',
        nameAr: 'قطر أسياخ التسليح الأفقي',
        nameEn: 'Horizontal bar diameter',
        value: seismic.horizontalBarMm == null
            ? ''
            : _mm(seismic.horizontalBarMm!),
        limit: _mm(WallsEngine.seismicMinBarMm),
        verdict: seismic.horizontalBarOk == null
            ? CheckVerdict.notComputed
            : (seismic.horizontalBarOk!
                  ? CheckVerdict.pass
                  : CheckVerdict.fail),
        source: const SourceRef.code('6-8-3-3-2 (ب)', page: '6-91'),
        noteAr:
            'نفس حد الرأسي في الاتجاه الأفقي، والحد الأدنى للمساحة الأفقي '
            '${seismic.horizontalRequiredMm2.toStringAsFixed(0)} مم² — الأكبر '
            'من ${seismic.horizontal65Mm2.toStringAsFixed(0)} مم² من ٦-٥ و'
            '${seismic.horizontalSeismicMm2.toStringAsFixed(0)} مم² زلزالي.',
        noteEn:
            'The same limits in the horizontal direction. The horizontal area '
            'required is ${seismic.horizontalRequiredMm2.toStringAsFixed(0)} mm² '
            '- the greater of ${seismic.horizontal65Mm2.toStringAsFixed(0)} mm² '
            'from 6-5 and ${seismic.horizontalSeismicMm2.toStringAsFixed(0)} mm² '
            'seismic.',
      ),
    );
    rows.add(
      VerificationCheck(
        id: 'seismic_horizontal_spacing',
        nameAr: 'تباعد الأسياخ الأفقية',
        nameEn: 'Horizontal bar spacing',
        value: seismic.horizontalSpacingMm == null
            ? ''
            : _mm(seismic.horizontalSpacingMm!),
        limit: _mm(WallsEngine.seismicMaxSpacingMm),
        atMost: true,
        verdict: seismic.horizontalSpacingOk == null
            ? CheckVerdict.notComputed
            : (seismic.horizontalSpacingOk!
                  ? CheckVerdict.pass
                  : CheckVerdict.fail),
        source: const SourceRef.code('6-8-3-3-2 (ب)', page: '6-91'),
        noteAr: 'سقف ٢٠٠ مم على تباعد الأسياخ الأفقية.',
        noteEn: 'A 200 mm ceiling on the horizontal spacing.',
      ),
    );
    rows.add(
      VerificationCheck(
        id: 'seismic_ties',
        nameAr: 'كانات ربط التسليح الرأسي والأفقي',
        nameEn: 'Ties linking the vertical and horizontal steel',
        value: seismic.tieApplies
            ? _mm(seismic.tieMinMm)
            : pickText('مش منطبق', 'not applicable'),
        limit: seismic.tieApplies ? _mm(8) : '',
        verdict: seismic.tieApplies
            ? CheckVerdict.review
            : CheckVerdict.notApplicable,
        qualitative: seismic.tieApplies,
        source: const SourceRef.code('6-8-3-3-2 (ج)', page: '6-91'),
        noteAr: seismic.tieApplies
            ? 'التسليح الرأسي الموزع ${seismic.verticalProvidedMm2.toStringAsFixed(0)} '
                  'مم² تعدّى ١٪ من القطاع '
                  '(${seismic.tieTriggerMm2.toStringAsFixed(0)} مم²)، فالبند '
                  'بيطلب كانتات مغلقة قطرها ٨ مم أو ٠٫٢٥ من قطر السيخ الرأسي '
                  'أيهما أكبر — والقطر المطلوب ${seismic.tieMinMm.toStringAsFixed(0)} '
                  'مم${seismic.tieFromBar ? ' (من نسبة القطر)' : ' (الـ٨ مم)'} — '
                  'بعدد ${seismic.tiePointsPerM2} نقطة في المتر المسطح على '
                  'الأقل. والحالة مراجعة لأن المحرك مابيعدّش الكانات المنفذة.'
            : 'التسليح الرأسي الموزع ${seismic.verticalProvidedMm2.toStringAsFixed(0)} '
                  'مم² ماعدّاش ١٪ من القطاع '
                  '(${seismic.tieTriggerMm2.toStringAsFixed(0)} مم²)، فالبند '
                  'مابيطلبش كانتات ربط هنا.',
        noteEn: seismic.tieApplies
            ? 'The vertical distributed steel '
                  '${seismic.verticalProvidedMm2.toStringAsFixed(0)} mm² is over '
                  '1 % of the section '
                  '(${seismic.tieTriggerMm2.toStringAsFixed(0)} mm²), so the '
                  'clause asks for closed ties of 8 mm or 0.25 of the vertical '
                  'bar, whichever is larger - '
                  '${seismic.tieMinMm.toStringAsFixed(0)} mm here'
                  '${seismic.tieFromBar ? ' (from the bar)' : ' (the 8 mm)'} - '
                  'at not fewer than ${seismic.tiePointsPerM2} points per square '
                  'metre. The state is a review because the engine does not '
                  'count the ties placed.'
            : 'The vertical distributed steel '
                  '${seismic.verticalProvidedMm2.toStringAsFixed(0)} mm² is not '
                  'over 1 % of the section '
                  '(${seismic.tieTriggerMm2.toStringAsFixed(0)} mm²), so the '
                  'clause asks for no ties here.',
      ),
    );
  }

  // 6-5-1 item 3, read on p.6-58 on 26 Dec 2026: a wall counts as laterally
  // restrained when the building is laterally restrained as the clause defines it
  // (it refers to another clause for that definition, which is not read here, so
  // its number is not written) AND the
  // walls are designed to carry 2.5 % of the building's total vertical loads as
  // horizontal loads. The app takes the restraint as his own input on the wall
  // and never applies the 2.5 %, so the row says the engine does not check it
  // rather than leaving the restraint looking certified.
  rows.add(
    VerificationCheck(
      id: 'lateral_restraint_2_5',
      nameAr:
          'شرط التقييد الجانبي: ٢٫٥٪ من إجمالي الأحمال الرأسية كأحمال أفقية',
      nameEn: 'The 2.5 % that lets the wall count as restrained',
      verdict: CheckVerdict.notChecked,
      source: const SourceRef.code('6-5-1 item 3', page: '6-58'),
      noteAr:
          'البند بيقول إن الحائط يتحسب مقيّد جانبياً لو المبنى مقيّد طبقاً '
          'للشرط اللي البند بيحيل عليه (ومقراتش، فمش مكتوب رقمه)، وتكون الحوائط مصممة لتحمل ٢٫٥٪ من إجمالي الأحمال '
          'الرأسية للمبنى كأحمال أفقية. والتطبيق بياخد التقييد من خانة '
          'التدعيم على الحائط، ومابيطبقش الـ٢٫٥٪ خالص — لا كقوة أفقية ولا '
          'كفحص. فالصف بيقول «المحرك مابيفحصه» بدل ما التقييد يبان متحقق. '
          'ولما يتطبق، هيفحص حمل أفقي قدره ٢٫٥٪ من إجمالي الأحمال الرأسية '
          'مقابل مقاومة الحوائط، ويقول إن المبنى مش مقيّد لو الحوائط مش شايلاه.',
      noteEn:
          'The clause says a wall counts as laterally restrained when the '
          'building is laterally restrained on the condition the clause refers to - '
          'not read here, so its number is not written - and the walls are '
          'designed to carry 2.5 % of the building\'s total vertical loads as '
          'horizontal loads. The app takes the restraint from the bracing field '
          'on the wall and never applies the 2.5 % at all - not as a horizontal '
          'force and not as a check. So this row says the engine does not check '
          'it, instead of letting the restraint read as certified. Once it is '
          'applied, the row will compare a horizontal load of 2.5 % of the '
          'total vertical load against what the walls carry, and say the '
          'building is not restrained when they do not.',
    ),
  );

  return ElementVerification(
    elementId: 'walls',
    checks: rows,
    siteTests: siteTestsFor('walls'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

// ---- stairs --------------------------------------------------------------

/// One stair flight's checks, taken from the list the stair engine already made
/// for its own screen - the same rows, the same detail line, the same rule -
/// plus the clause, the page where it has one, and the proof word.
///
/// The 2025 print has no stair design clause, so most of these rows are the
/// one-way slab rules applied to a stair, or the reference's own practice. The
/// engine tags each row CODE-VERIFIED or ARITHMETIC ONLY and that tag decides
/// the proof word here: a rule nobody read does not become the code's because
/// it is printed on the same screen.
ElementVerification stairVerification(StairResult r, StairDetail detail) {
  final rows = <VerificationCheck>[];
  for (var i = 0; i < detail.checks.length; i++) {
    final c = detail.checks[i];
    rows.add(
      VerificationCheck(
        id: 'stair_$i',
        nameAr: tr(c.name),
        nameEn: c.name,
        value: c.value,
        limit: c.limit,
        atMost: c.atMost,
        qualitative: c.qualitative,
        // A check the stair does not have is not a check that passed, and a
        // check waiting on an input the project has not given is not a failure:
        // the two states are named here, in that order.
        verdict: c.notApplicable
            ? CheckVerdict.notApplicable
            : c.unverified
            ? CheckVerdict.notComputed
            : (c.passes ? CheckVerdict.pass : CheckVerdict.fail),
        source: c.tag == StairTag.codeVerified
            ? SourceRef.code(c.source)
            : SourceRef.method(c.source),
        noteAr: c.detail,
        noteEn: c.detail,
      ),
    );
  }
  // The waist against its own minimum, which the engine holds as numbers and
  // the check list does not repeat.
  rows.insert(
    0,
    VerificationCheck(
      id: 'waist',
      nameAr: 'سماكة الرحلة مقابل الحد الأدنى',
      nameEn: 'Waist thickness against the minimum',
      value: _mm(r.thicknessMm),
      limit: _mm(r.minThicknessMm),
      verdict: r.minThicknessMm <= 0
          ? CheckVerdict.notComputed
          : (r.thicknessMm >= r.minThicknessMm
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: SourceRef.method(
        'the one-way slab rule applied to a stair: the 2025 print has no stair '
        'design clause',
        note: r.minThicknessBasis,
      ),
      noteAr: r.minThicknessBasis,
      noteEn: r.minThicknessBasis,
    ),
  );
  rows.add(
    VerificationCheck(
      id: 'steel_min',
      nameAr: 'الحد الأدنى لتسليح القلبة',
      nameEn: 'Minimum steel in the flight',
      value: '${r.asProvided.toStringAsFixed(0)} mm²/m',
      limit: '${r.asMinPerMetreMm2.toStringAsFixed(0)} mm²/m',
      verdict: r.asMinPerMetreMm2 <= 0
          ? CheckVerdict.notComputed
          : (r.asProvided >= r.asMinPerMetreMm2 - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('6-2-1-2-3', page: '6-6'),
      noteAr:
          'مفيش بند للسلالم في الفصل السادس — فهرس الفصل ما فيهوش عنوان سلم. '
          'اللي بيحكم بند البلاطة ذات الاتجاه الواحد 6-2-1-2-3: نسبة '
          '0.6/f_y و٠٫٢٥٪ للصلب الطري و٠٫١٥٪/٠٫١٨٪ للمششر على القطاع الفعلي.',
      noteEn:
          'There is no stair clause in chapter 6 - the chapter index carries no '
          'stair heading. What applies is the one-way slab clause 6-2-1-2-3 on '
          'p.6-6: 0.6/f_y, 0.25 % mild and 0.15 % / 0.18 % high-bond, on the '
          'actual section.',
    ),
  );

  return ElementVerification(
    elementId: 'stairs',
    checks: rows,
    siteTests: siteTestsFor('stairs'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

// ---- ribbed and waffle ---------------------------------------------------

/// One ribbed (hollow block) or waffle panel's checks.
///
/// The engine states three things that are verdicts: the dimensional limits of
/// 6-2-2-1 / 6-2-3, the bearing of 6-2-2-4, and whether the rib section can
/// carry its moment at all. Those are the rows.
///
/// WHY THERE IS NO ROW FOR THE TOPPING AND THE TRANSVERSE RIBS, and do not add
/// one to fill the space: [RibbedPanelDesign.topping] and
/// [RibbedPanelDesign.transverse] are computed and printed, and the engine gives
/// neither of them a pass or a fail - it returns a moment, an area and a count,
/// and no limit to compare them with. A row here would have to invent the
/// comparison, and an invented comparison is worse than a missing row: it would
/// read as something the program verified. When the engine grows a verdict for
/// them, they get rows; until then the note under the list says so.
ElementVerification ribbedVerification(RibbedPanelDesign d) {
  final isWaffle = d.dimensions.kind == RibbedKind.waffle;
  // The clause and the page each figure is printed on. For a waffle the three
  // are split: the 1.5 m and the e/12 topping are 6-2-3 on p.6-15, and the
  // quarter of the thickness is 6-2-3's third paragraph on p.6-16.
  final dims = SourceRef.code(
    isWaffle ? '6-2-3 on p.6-15 and p.6-16' : '6-2-2-1 on p.6-14',
  );
  final rows = <VerificationCheck>[];

  if (d.refused) {
    rows.add(
      VerificationCheck(
        id: 'refused',
        nameAr: 'اللوح مش متصمم',
        nameEn: 'The panel is not designed',
        verdict: CheckVerdict.notComputed,
        source: SourceRef.method(
          pickText(
            'المحرك رفض البلاطة دي، والسبب في الملاحظة',
            'the engine refused this panel; the reason is in the note',
          ),
        ),
        noteAr: d.refusalReason,
        noteEn: d.refusalReason,
      ),
    );
  }

  if (d.limitFailures.isEmpty) {
    rows.add(
      VerificationCheck(
        id: 'dimensions',
        nameAr: 'الحدود البعدية للعصب والبلاطة',
        nameEn: 'Dimensional limits of the ribs and the topping',
        // The spacing is printed the way the clause measures it: the clear
        // space e for a ribbed slab, the distance between rib axes b + e for a
        // waffle. Comparing a waffle's clear space with the 1.5 m that clause
        // puts on its CENTRES let a panel through with its centres 120 mm over.
        value:
            '${d.dimensions.spacingMeasuredMm.toStringAsFixed(0)} mm · '
            '${d.dimensions.ribWidthMm.toStringAsFixed(0)} mm · '
            '${d.dimensions.toppingMm.toStringAsFixed(0)} mm',
        // Three dimensions against three limits, in one row: the cells hold
        // them in the same order, so the row is a comparison in words rather
        // than a pass with nothing beside it.
        limit:
            '≤ ${d.dimensions.spacingLimitMm.toStringAsFixed(0)} · '
            '≥ ${d.dimensions.widthFloorMm.toStringAsFixed(0)} · '
            '≥ ${d.dimensions.toppingFloorMm.toStringAsFixed(0)} mm',
        qualitative: true,
        verdict: CheckVerdict.pass,
        source: dims,
        noteAr: isWaffle
            ? 'التلاتة مقابل نص البند، وكل رقم بصفحته: «يمكن زيادة المسافة بين '
                  'محاور الأعصاب (b + e) حتى ١٫٥ متر» على ص.٦-١٥، فالمقارنة على '
                  'المحاور — يعني e + b = ${d.dimensions.spacingMeasuredMm.toStringAsFixed(0)} مم — '
                  'مش على المسافة الخالصة. و«الحد الأدنى لعرض العصب b لا يقل عن '
                  'ربع سمك البلاطة (t) أو ١٠٠ مم أيهما أكبر» على ص.٦-١٦، والـt '
                  'هنا سمك البلاطة كله. وسمك الطبقية «e/12 أو ٥٠ مم أيهما أكبر» '
                  'على ص.٦-١٥.'
            : 'التلاتة مقابل نص البند على ص.٦-١٤: «لا تزيد المسافة الخالصة بين '
                  'الأعصاب (e) على ٧٠٠ مم» — يعني e = '
                  '${d.dimensions.spacingMeasuredMm.toStringAsFixed(0)} مم، مش '
                  'المحاور؛ و«لا يقل عرض الأعصاب b عن ١٠٠ مم أو ثلث العمق أيهما '
                  'أكبر»؛ و«لا يقل سمك بلاطة الضغط t عن ٥٠ مم أو عشر المسافة e '
                  'أيهما أكبر».',
        noteEn: isWaffle
            ? 'The three against the clause, each on its own page: «the distance '
                  'between rib axes (b + e) may rise to 1.5 m» on p.6-15, so the '
                  'comparison is on the CENTRES - e + b = '
                  '${d.dimensions.spacingMeasuredMm.toStringAsFixed(0)} mm - not '
                  'on the clear space; «the rib width b is not less than a '
                  'quarter of the slab thickness (t) or 100 mm, whichever is '
                  'greater» on p.6-16, where t is the whole thickness; and the '
                  'topping «e/12 or 50 mm, whichever is greater» on p.6-15.'
            : 'The three against the clause on p.6-14: «the clear space between '
                  'ribs (e) does not exceed 700 mm» - so e = '
                  '${d.dimensions.spacingMeasuredMm.toStringAsFixed(0)} mm, not '
                  'the centres; «the rib width b is not less than 100 mm or a '
                  'third of the depth, whichever is greater»; and «the '
                  'compression-slab thickness t is not less than 50 mm or a '
                  'tenth of the spacing e, whichever is greater».',
      ),
    );
  } else {
    for (var i = 0; i < d.limitFailures.length; i++) {
      final f = d.limitFailures[i];
      rows.add(
        VerificationCheck(
          id: 'dimension_$i',
          nameAr: f.what,
          nameEn: f.what,
          value: '${f.given.toStringAsFixed(0)} ${f.unit}',
          limit: f.required,
          verdict: CheckVerdict.fail,
          source: SourceRef.code(f.clause),
          noteAr: 'البند بيطلب ${f.required}.',
          noteEn: 'The clause asks for ${f.required}.',
        ),
      );
    }
  }

  if (d.bearingMm == null) {
    rows.add(
      VerificationCheck(
        id: 'bearing',
        nameAr: 'طول الارتكاز',
        nameEn: 'Bearing length',
        verdict: CheckVerdict.notComputed,
        source: SourceRef.code('6-2-2-4 on p.6-15'),
        noteAr:
            'طول الارتكاز مش مُدخل، فالفحص مش متعمل.'
            '${_withGap('', isWaffle ? 'waffle' : 'ribbed', 'bearing', arabic: true)}',
        noteEn:
            'The bearing length is not entered, so the check was not made.'
            '${_withGap('', isWaffle ? 'waffle' : 'ribbed', 'bearing', arabic: false)}',
      ),
    );
  } else {
    rows.add(
      VerificationCheck(
        id: 'bearing',
        nameAr: 'طول الارتكاز على حائط طوب أو حجر',
        nameEn: 'Bearing length on a brick or stone wall',
        value: _mm(d.bearingMm!),
        limit: _mm(kRibbedBearingMm),
        verdict: d.bearingMm! >= kRibbedBearingMm
            ? CheckVerdict.pass
            : CheckVerdict.fail,
        source: const SourceRef.code('6-2-2-4 on p.6-15'),
        noteAr:
            '٦-٢-٢-٤ على ص.٦-١٥: «يكون أقل عرض للارتكاز فوق حوائط الطوب أو '
            'الحجر ٢٠٠ مم». يعني البند ده بيحكم الارتكاز على طوب أو حجر — ولو '
            'الارتكاز على خرسانة، مفيش بند اتقرأ بيحكمه، والـ٢٠٠ مم حد التطبيق '
            'في الحالة دي.',
        noteEn:
            '6-2-2-4 on p.6-15: «the least bearing width over brick or stone '
            'walls is 200 mm». The clause governs a bearing on masonry or '
            'stone; on a concrete support no clause has been read, and the '
            '200 mm there is the app\'s floor.',
      ),
    );
  }

  final rib = d.rib;
  rows.add(
    VerificationCheck(
      id: 'rib_flexure',
      nameAr: 'عزم العصب ومقاومته',
      nameEn: 'The rib moment and what the section can carry',
      value: rib == null
          ? ''
          : '${rib.momentPerRibKNm.toStringAsFixed(1)} kN·m',
      limit: rib == null ? '' : '${rib.momentLimitKNm.toStringAsFixed(1)} kN·m',
      atMost: true,
      verdict: rib == null
          ? CheckVerdict.notComputed
          : (rib.overStressed ? CheckVerdict.fail : CheckVerdict.pass),
      source: const SourceRef.code('Eq 4-1 on p.4-4'),
      noteAr: rib == null
          ? 'العصب مش متصمم.'
          : 'As المطلوبة ${rib.asRequiredMm2.toStringAsFixed(0)} مم²'
                '${rib.governedByMinimum ? ' (الحد الأدنى هو الحاكم)' : ''}. '
                '${rib.basis}',
      noteEn: rib == null
          ? 'The rib was not designed.'
          : 'Required As ${rib.asRequiredMm2.toStringAsFixed(0)} mm²'
                '${rib.governedByMinimum ? ' (the minimum governs)' : ''}. '
                '${rib.basis}',
    ),
  );

  if (d.rib != null) {
    rows.add(
      VerificationCheck(
        id: 'steel_min',
        nameAr: 'الحد الأدنى لتسليح العصب',
        nameEn: 'Minimum rib steel',
        value: '${d.rib!.asRequiredMm2.toStringAsFixed(0)} mm²',
        limit: '${d.rib!.asMinMm2.toStringAsFixed(0)} mm²',
        verdict: d.rib!.asMinMm2 <= 0
            ? CheckVerdict.notComputed
            : (d.rib!.asRequiredMm2 >= d.rib!.asMinMm2 - 1e-9
                  ? CheckVerdict.pass
                  : CheckVerdict.fail),
        source: const SourceRef.code(
          '6-2-1-2-3 on p.6-6, note 1 of 4-2-1-2-ح on p.4-10',
          page: '6-6, 4-10',
        ),
        noteAr:
            'النسب من 6-2-1-2-3 على القطاع الفعلي، والقطاع T أو L بياخد '
            'حده على عرض الجذع بملاحظة ١ في ح-٢-١-٢-٤ ص.٤-١٠ — والمحرك بيحسب على '
            'عرض العصب، وده اللي البند بيطلبه. وخد بالك: «الجذع» و«الجناح» '
            'بيتشابهوا في المسح المنخفض الدقة، والقراءة اتصححت على ٦٠٠ dpi في '
            'docs/references/ecp203-readings.md — والكلمتين دول بيفرقوا بين عصب '
            'متحسب على جذعه وعصب متحسب على جناحه.',
        noteEn:
            'The ratios come from 6-2-1-2-3 on p.6-6, on the actual section, and '
            'a T or L section takes its minimum at the web width, note 1 of '
            '4-2-1-2-ح on p.4-10 - which is what the engine computes on. The '
            'words for web and flange are near-identical in a low-resolution '
            'scan; the reading was corrected at 600 dpi in '
            'docs/references/ecp203-readings.md, and the two words are the '
            'difference between a rib designed on its web and on its flange.',
      ),
    );
  }

  return ElementVerification(
    elementId: isWaffle ? 'waffle' : 'ribbed',
    checks: rows,
    checksNoteAr:
        'الطبقية والعصبان العرضيان محسوبين ومطبوعين، والمحرك مابيديهمش حكم — '
        'مفيش حد يتقارنوا بيه، فمفيش صف ليهم هنا. الصف بيتحط لما المحرك يطلع '
        'حكم، مش عشان التاب يبان كامل.',
    checksNoteEn:
        'The topping and the transverse ribs are computed and printed, and the '
        'engine gives neither of them a verdict: there is no limit to compare '
        'them with, so there is no row for them here. A row arrives when the '
        'engine produces a verdict, not to make the tab look complete.',
    siteTests: siteTestsFor(isWaffle ? 'waffle' : 'ribbed'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

// ---- panelled beams (الكمرات المتقاطعة) -----------------------------------

/// One panelled grid: the beam spanning the short direction (b1) and the beam
/// spanning the long direction (b2), each designed on the share of the panel
/// load it takes.
///
/// The engine gives two things a verdict: the shear stress against the
/// concrete's own q_cu, and the same stress against the ceiling of Eq 4-27.
/// Those are the rows, per direction. The stirrup spacing and the steel area
/// are computed and printed and carry no limit of their own, so they get no
/// row - and the note says why, so nobody adds one to fill the space.
ElementVerification panelledVerification(
  PanelledBeamDesign? b1,
  PanelledBeamDesign? b2,
) {
  final rows = <VerificationCheck>[];

  void addDirection(
    String id,
    String labelAr,
    String labelEn,
    PanelledBeamDesign? b,
  ) {
    if (b == null) {
      rows.add(
        VerificationCheck(
          id: '${id}_shear',
          nameAr: '$labelAr — القص',
          nameEn: '$labelEn - shear',
          verdict: CheckVerdict.notComputed,
          source: const SourceRef.code('Eq 4-29 on p.4-19'),
          noteAr:
              'مدخل ناقص: المحرك مرجّعش كمرة، فالحالة «مش اتحسبت» — مش '
              '«نجحت» ومش «فشلت».',
          noteEn:
              'An input is missing: the engine returned no beam, so this is '
              '"not evaluated" - neither a pass nor a failure.',
        ),
      );
      return;
    }
    if (b.refused) {
      rows.add(
        VerificationCheck(
          id: '${id}_refused',
          nameAr: '$labelAr — مش متصممة',
          nameEn: '$labelEn - not designed',
          verdict: CheckVerdict.notComputed,
          source: SourceRef.method(
            pickText(
              'المحرك رفض الكمرة دي، والسبب في الملاحظة',
              'the engine refused this beam; the reason is in the note',
            ),
          ),
          noteAr: b.refusal ?? '',
          noteEn: b.refusal ?? '',
        ),
      );
      return;
    }
    rows.add(
      VerificationCheck(
        id: '${id}_ceiling',
        nameAr: '$labelAr — سقف إجهاد القص',
        nameEn: '$labelEn - shear stress ceiling',
        value: _mpa(b.qUmax),
        limit: _mpa(b.qU),
        verdict: b.qUmax <= 0
            ? CheckVerdict.notComputed
            : (b.qU <= b.qUmax ? CheckVerdict.pass : CheckVerdict.fail),
        source: const SourceRef.code('Eq 4-27 on p.4-18'),
        noteAr:
            'فوق السقف ده الخرسانة نفسها هي الانهيار. وq_cu = '
            '${b.qCu.toStringAsFixed(2)} MPa، واللي فوقه الكانات شايلة الزيادة '
            '(التباعد ${b.stirrupSpacingMm.toStringAsFixed(0)} مم) — فتجاوزه '
            'مش فشل، وتجاوز السقف هو الفشل.',
        noteEn:
            'Above this ceiling the concrete itself is the failure. q_cu = '
            '${b.qCu.toStringAsFixed(2)} MPa, and above it the stirrups carry '
            'the excess (at ${b.stirrupSpacingMm.toStringAsFixed(0)} mm), so '
            'passing q_cu is not a failure - passing the ceiling is.',
      ),
    );
    // The panelled beam carries no minimum-steel floor at all: asMm2 comes
    // straight out of flexureAs with nothing compared against mu_min. The
    // clause exists - 4-2-1-2-ح on p.4-10 - so this is the engine being silent
    // where the code is not, and the row says that instead of showing a pass.
    rows.add(
      VerificationCheck(
        id: '${id}_steel_min',
        nameAr: '$labelAr — الحد الأدنى لتسليح الشد',
        nameEn: '$labelEn - minimum tensile steel',
        verdict: CheckVerdict.notChecked,
        source: const SourceRef.code('4-2-1-2-ح', page: '4-10'),
        noteAr:
            'البند موجود — ح-٢-١-٢-٤ ص.٤-١٠ — والمحرك مابيطبقهوش: مساحة '
            'التسليح بتيجي من العزم بس، ومفيش مقارنة بـ μ_min. يعني ده نقص في '
            'التطبيق مش سكوت في الكود، والحالة «المحرك مابيفحصه» مش «نجح».',
        noteEn:
            'The clause exists - 4-2-1-2-ح on p.4-10 - and the engine does not '
            'apply it: the area comes from flexure alone, with nothing '
            'compared against mu_min. That is a gap in the app, not a silence '
            'in the code, and the state says so instead of reading as a pass.',
      ),
    );
  }

  addDirection('b1', 'B1 الاتجاه القصير', 'B1, short direction', b1);
  addDirection('b2', 'B2 الاتجاه الطويل', 'B2, long direction', b2);

  return ElementVerification(
    elementId: 'panelled',
    checks: rows,
    checksNoteAr:
        'توزيع الحمل بين الاتجاهين طريقة محاضرة (Grashoff)، مش بند من الكود: '
        '٦-٢-٤ ص.٦-١٦ بيطلب تحليل خطوط كسر ومابيطبعش معاملات توزيع. '
        'ومفيش صف لتباعد الكانات ولا لمساحة التسليح لأن المحرك مابيديهمش حكم.',
    checksNoteEn:
        'The load share between the two directions is the lecture method '
        '(Grashoff), not a clause: 6-2-4 p.6-16 asks for a yield-line analysis '
        'and prints no distribution coefficients. There is no row for the '
        'stirrup spacing or the steel area because the engine gives them no '
        'verdict.',
    siteTests: siteTestsFor('panelled'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

// ---- punching ------------------------------------------------------------

/// One punching design: the concrete's resistance against the stress, the
/// printed cap on that resistance, and the two moment-transfer routes.
///
/// The clause is read: 4-2-2-3 item 4 on printed p.4-27 states the condition
/// Eq [4-45], and the resistances Eq [4-46-a] to [4-46-c] are on p.4-28, with
/// the printed ceiling of 1.70 N/mm2. The two moment-transfer routes are the
/// app's own equations (Eq 6-25 and the exact method of 6-2-5-6) and their
/// printed pages are not read, so those rows say so instead of carrying a page
/// they do not have.
ElementVerification punchingVerification(PunchDesign? d) {
  final rows = <VerificationCheck>[];

  if (d == null) {
    for (final spec in const [
      (
        'punch_stress',
        'إجهاد الثقب مقابل مقاومة الخرسانة',
        'Punching stress against the concrete resistance',
      ),
      ('punch_cap', 'سقف مقاومة الثقب', 'The ceiling on the resistance'),
      (
        'punch_moment_transfer',
        'نقل العزم — الطريقة المبسطة، Eq 6-25',
        'Moment transfer - simplified, Eq 6-25',
      ),
      ('punch_exact', 'الطريقة الدقيقة، 6-2-5-6', 'The exact method, 6-2-5-6'),
    ]) {
      rows.add(
        VerificationCheck(
          id: spec.$1,
          nameAr: spec.$2,
          nameEn: spec.$3,
          verdict: CheckVerdict.notComputed,
          source: const SourceRef.code(
            '4-2-2-3 item 4 on p.4-27, Eq 4-46 on p.4-28',
          ),
          noteAr:
              'الرتبة مش مدخلة، والمقاومة بتتوقف على f_cu، فمفيش رقم يتحسب.',
          noteEn:
              'The grade is not entered and the resistance depends on f_cu, so '
              'there is no number to compare.',
        ),
      );
    }
    return ElementVerification(
      elementId: 'punching',
      checks: rows,
      siteTests: siteTestsFor('punching'),
      siteTestsNoteAr: kSiteTestsScopeAr,
      siteTestsNoteEn: kSiteTestsScopeEn,
      pendingClauses: kChapter8Pending,
    );
  }

  rows.add(
    VerificationCheck(
      id: 'punch_stress',
      nameAr: 'إجهاد الثقب مقابل مقاومة الخرسانة',
      nameEn: 'Punching stress against the concrete resistance',
      value: _mpa(d.qcupUsed),
      limit: _mpa(d.qupConcentric),
      verdict: d.qcupUsed <= 0
          ? CheckVerdict.notComputed
          : (d.qupConcentric <= d.qcupUsed + 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code(
        '4-2-2-3 item 4 on p.4-27, Eq 4-45 and Eq 4-46 on pp.4-27 to 4-28',
      ),
      noteAr:
          'q_up = Q_up/(b_o·d) مقابل q_cup، والمحيط الحرج b_o = '
          '${d.boMm.toStringAsFixed(0)} مم والقدرة '
          '${d.capacityKn.toStringAsFixed(1)} kN. النسبة '
          '${d.ratioConcentric.toStringAsFixed(3)}.',
      noteEn:
          'q_up = Q_up/(b_o d) against q_cup, with a critical perimeter of '
          '${d.boMm.toStringAsFixed(0)} mm and a capacity of '
          '${d.capacityKn.toStringAsFixed(1)} kN. The ratio is '
          '${d.ratioConcentric.toStringAsFixed(3)}.',
    ),
  );
  rows.add(
    VerificationCheck(
      id: 'punch_cap',
      nameAr: 'سقف مقاومة الثقب',
      nameEn: 'The ceiling on the resistance',
      value: _mpa(d.qcupUsed),
      limit: '1.70 MPa',
      verdict: d.qcupUsed <= 1.70 + 1e-9
          ? CheckVerdict.pass
          : CheckVerdict.fail,
      source: const SourceRef.code('Eq 4-46-c on p.4-28'),
      noteAr:
          'الصفحة بتحط سقف ١٫٧٠ ن/مم² على مقاومة الثقب، وأعلى مقاومة محسوبة '
          'q_cup = ${d.qcupUsed.toStringAsFixed(3)} ن/مم².',
      noteEn:
          'The page caps the punching resistance at 1.70 N/mm2; the highest of '
          'the computed resistances is ${d.qcupUsed.toStringAsFixed(3)} N/mm2.',
      atMost: true,
    ),
  );
  rows.add(
    VerificationCheck(
      id: 'punch_moment_transfer',
      nameAr: 'نقل العزم — الطريقة المبسطة، Eq 6-25',
      nameEn: 'Moment transfer - simplified, Eq 6-25',
      value: d.qSimplified == null ? '' : _mpa(d.qSimplified!),
      limit: _mpa(d.qcupUsed),
      verdict: d.qSimplified == null
          ? CheckVerdict.notComputed
          : CheckVerdict.review,
      source: SourceRef.unaccounted(
        pickText(
          'Eq 6-25 لنقل العزم: المعادلة موجودة في التطبيق، وصفحتها المطبوعة '
              'لسه ما اتقريتش، فمفيش صفحة بتتكتب هنا.',
          'Eq 6-25 (moment transfer). The equation is in the app; its printed '
              'page has not been read, so no page is cited here.',
        ),
      ),
      noteAr: d.qSimplified == null
          ? 'مفيش Q وM مدخلين، فالطريقة المبسطة مش متحسبة.'
                '${_withGap('', 'punching', 'punch_moment_transfer', arabic: true)}'
          : 'الطريقة المبسطة بتقارن q = Q·β/(b_o·d) بـ q_cup، وβ = '
                '${d.beta.toStringAsFixed(2)}. والحالة مراجعة لأن قران '
                'Eq 6-25 بمقاومة Eq 4-46 هو مراجعة على صفحته هو، مش نجاح هنا.'
                '${_withGap('', 'punching', 'punch_moment_transfer', arabic: true)}',
      noteEn: d.qSimplified == null
          ? 'No Q and M are entered, so the simplified route is not computed.'
          : 'The simplified route compares q = Q beta/(b_o d) with q_cup, at '
                'beta = ${d.beta.toStringAsFixed(2)}. The state is a review: '
                'pairing Eq 6-25 with the Eq 4-46 capacity is a review on his '
                'own page, not a pass here.'
                '${_withGap('', 'punching', 'punch_moment_transfer', arabic: false)}',
    ),
  );
  rows.add(
    VerificationCheck(
      id: 'punch_exact',
      nameAr: 'الطريقة الدقيقة، 6-2-5-6',
      nameEn: 'The exact method, 6-2-5-6',
      value: _mpa(d.qcupUsed),
      limit: d.qExact == null ? '' : _mpa(d.qExact!),
      verdict: !d.exactActive
          ? CheckVerdict.notApplicable
          : (d.qExact == null
                ? CheckVerdict.notComputed
                : (d.qExact! <= d.qcupUsed + 1e-9
                      ? CheckVerdict.pass
                      : CheckVerdict.fail)),
      source: SourceRef.unaccounted(
        pickText(
          '6-2-5-6 الطريقة الدقيقة: البند مذكور على الشاشة، وصفحته المطبوعة '
              'لسه ما اتقريتش، فمفيش صفحة بتتكتب هنا.',
          '6-2-5-6 (the exact method). The clause is named on the screen; its '
              'printed page has not been read, so no page is cited here.',
        ),
      ),
      noteAr: !d.exactActive
          ? 'الطريقة الدقيقة للعمود الداخلي بس، والعمود هنا مش داخلي.'
          : 'المعادلة بتقارن q exact بمقاومة الثقب نفسها، والحاكم على العمود '
                'الداخلي هو الطريقة دي.'
                '${_withGap('', 'punching', 'punch_exact', arabic: true)}',
      noteEn: !d.exactActive
          ? 'The exact method applies to an interior column only, and this '
                'column is not interior.'
          : 'The equation compares the exact stress with the same punching '
                'resistance, and on an interior column this is the route that '
                'decides.'
                '${_withGap('', 'punching', 'punch_exact', arabic: false)}',
    ),
  );

  return ElementVerification(
    elementId: 'punching',
    checks: rows,
    siteTests: siteTestsFor('punching'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}

// ---- the rigid frame -----------------------------------------------------

/// One standalone rigid frame: the joint's own clause rows, the joint shear of
/// Eq [6-58], and the column read against its interaction diagram.
///
/// The joint rows are the ones the engine already made for the screen, each
/// with its own clause and printed page - 6-8-2-3-2 on p.6-87 for an adequate
/// frame and 6-8-2-2-3 on p.6-84 for a limited one. Nothing is recomputed and
/// no row is added that the engine did not state.
/// A joint row's title: the quantity it measures, in the reader's language.
/// Keyed by the check's own key, so a renamed check loses its title loudly.
const Map<String, ({String ar, String en})> _jointNames = {
  'a1': (ar: 'أقل بعد في مقطع العمود', en: 'Least side of the column section'),
  'a2': (
    ar: 'نسبة أقل بعد إلى أكبر بعد في العمود',
    en: 'Ratio of the least side to the greatest',
  ),
  'b': (
    ar: 'بعد العمود في اتجاه الكمرة مقابل عشرين قطر سيخ',
    en: 'Column depth along the beam against twenty bar diameters',
  ),
  'c': (
    ar: 'مجموع مقاومة الأعمدة مقابل ١٫٢ مجموع مقاومة الكمرات',
    en: 'Sum of the column capacities against 1.2 times the beams\'',
  ),
};

/// A joint row's note, with the two halves the tab owes a reader when the row
/// has no numbers: which input is missing, and what the row will check once it
/// is there. The engine's sentence stays first - it is the clause's own words -
/// and the second half is added only where the row is not computed.
String _jointNote(FrameJointCheck c, {required bool arabic}) {
  final base = arabic ? c.note : (c.noteEn ?? c.note);
  if (c.state != FrameJointCheckState.notComputed) return base;
  final tail = arabic
      ? ' ومش محسوب لإن المدخل الناقص هو اللي مكتوب فوق. ولما يتوفر، الصف '
            'هيفحص ΣM_c مقابل ١٫٢ × ΣM_g عند العقدة، بـ Eq 6-62 على ص.٦-٨٧، '
            'ويقارن الرقمين بنفس الطريقة اللي كل صف بيمشي بيها.'
      : ' Not computed, for the missing input named above. Once it is there, '
            'this row will check ΣM_c against 1.2 × ΣM_g at the joint, by Eq '
            '6-62 on p.6-87, and compare the two numbers the way every row '
            'does.';
  return base.isEmpty ? tail.trim() : '$base$tail';
}

ElementVerification frameVerification(PortalFrameDesign d) {
  final rows = <VerificationCheck>[];

  for (final c in d.jointChecks) {
    final verdict = switch (c.state) {
      FrameJointCheckState.passed => CheckVerdict.pass,
      FrameJointCheckState.failed => CheckVerdict.fail,
      FrameJointCheckState.advisory => CheckVerdict.review,
      FrameJointCheckState.notAsked => CheckVerdict.notApplicable,
      FrameJointCheckState.notComputed => CheckVerdict.notComputed,
    };
    // The row's title is the quantity, not the clause's sentence: a title that
    // reads «The least side of the column section is not less than 300 mm»
    // states the answer in the heading and leaves the row below it to repeat
    // it. The clause's own words stay in the note, where they belong.
    final name = _jointNames[c.key];
    rows.add(
      VerificationCheck(
        id: 'joint_${c.key}',
        nameAr: name == null
            ? '(${c.item}) ${c.text}'
            : '(${c.item}) ${name.ar}',
        nameEn: name == null
            ? '(${c.item}) ${c.textEn ?? c.text}'
            : '(${c.item}) ${name.en}',
        value: c.value == null
            ? ''
            : '${c.value!.toStringAsFixed(c.decimals)} ${c.unit}'.trim(),
        limit: c.limit == null
            ? ''
            : '${c.limit!.toStringAsFixed(c.decimals)} ${c.unit}'.trim(),
        verdict: verdict,
        source: SourceRef.code(c.clause, page: c.page.replaceAll('p.', '')),
        noteAr: _jointNote(c, arabic: true),
        noteEn: _jointNote(c, arabic: false),
      ),
    );
  }

  rows.add(
    VerificationCheck(
      id: 'joint_shear',
      nameAr: 'قص العقدة، Eq 6-58',
      nameEn: 'Joint shear, Eq 6-58',
      value: '${d.joint.qUjmaxKN.toStringAsFixed(1)} kN',
      limit: '${d.joint.qUjhKN.toStringAsFixed(1)} kN',
      verdict: d.joint.qUjmaxKN <= 0
          ? CheckVerdict.notComputed
          : (d.joint.qUjhKN <= d.joint.qUjmaxKN + 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('Eq 6-58 on p.6-66'),
      noteAr:
          'Q_ujh مقابل Q_ujmax، وb_j = ${d.joint.bjMm.toStringAsFixed(0)} مم '
          'وA_j = ${d.joint.ajMm2.toStringAsFixed(0)} مم² وk_j = '
          '${d.joint.kj.toStringAsFixed(2)}. النسبة '
          '${(d.joint.utilisation * 100).toStringAsFixed(0)}٪.',
      noteEn:
          'Q_ujh against Q_ujmax, with b_j = ${d.joint.bjMm.toStringAsFixed(0)} '
          'mm, A_j = ${d.joint.ajMm2.toStringAsFixed(0)} mm2 and k_j = '
          '${d.joint.kj.toStringAsFixed(2)}. The ratio is '
          '${(d.joint.utilisation * 100).toStringAsFixed(0)} %.',
    ),
  );

  rows.add(
    VerificationCheck(
      id: 'column_utilisation',
      nameAr: 'العمود على مخطط التفاعل',
      nameEn: 'The column on its interaction diagram',
      value: '${(d.columnDemand.utilisation * 100).toStringAsFixed(0)} %',
      limit: '100 %',
      verdict: d.columnDemand.utilisation <= 1.0 + 1e-9
          ? CheckVerdict.pass
          : CheckVerdict.fail,
      source: SourceRef.method(
        pickText(
          'مخطط التفاعل بتاع التطبيق (توافق الانفعالات)، مطبوع على شاشة الإطار',
          'the app\'s own strain-compatibility interaction diagram, printed on '
              'the frame sheet',
        ),
      ),
      atMost: true,
      noteAr:
          'الطلب على القدرة عند العزم المحسوب، والنسبة '
          '${(d.columnUtilisation * 100).toStringAsFixed(0)}٪. الحساب من محرك '
          'التفاعل بتاع التطبيق، مش من بند مقروء — فالكلمة «حساب».',
      noteEn:
          'Demand over capacity at the computed moment, at '
          '${(d.columnUtilisation * 100).toStringAsFixed(0)} %. The numbers come '
          'from the app\'s own interaction engine, not from a clause read off '
          'the print, so the evidence word is CALCULATION.',
    ),
  );

  return ElementVerification(
    elementId: 'portal_frame',
    checks: rows,
    siteTests: siteTestsFor('portal_frame'),
    siteTestsNoteAr: kSiteTestsScopeAr,
    siteTestsNoteEn: kSiteTestsScopeEn,
    pendingClauses: kChapter8Pending,
  );
}
