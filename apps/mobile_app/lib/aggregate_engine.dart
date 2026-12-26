// Aggregate: the nominal maximum size, the aggregate type, and every limit the
// 2025 print puts on the size.
//
// What the code does not have: a list of nominal sizes. The aggregate clause
// (heading «اشتراطات استخدام الركام», p.2-3) hands grading to the Egyptian
// standard م.ق.م ١١٠٩ and to tables ٢-١ to ٢-٤-ب, and none of those tables
// prints a size grade. The chapter was swept page by page (aggregate ٢-٣ to
// ٢-٧, mix design ٢-٤٢ to ٢-٤٦) and the annexes hold no size table either. So
// the size is a value the user types, and this engine never invents a smallest
// or a default grade: it only enforces the limits the print does carry.
//
// The limits, all from that one page:
//   <= 38 mm reinforced concrete, <= 25 mm prestressed concrete
//   <= 1/5 the smallest dimension of the section's formwork
//   <= 1/3 the slab thickness
//   <= 3/4 the clear spacing between bars
// The print reads "3/4 (two-thirds)"; 3/4 is used, and the parenthetical
// word is a misprint in the print, not a different requirement.
//
// Separately, clause 7-3-3-1 (printed p.7-6; PDF 206-207 as reported - the
// printed page is the reference, and our chapter-7 offset would put it at
// 311, so the PDF range is written as reported and not as settled) asks the
// clear spacing between single bars
// to be at least «مرة ونصف» the largest aggregate size - the print says it in
// words, not as 1.5 - and at least the largest bar diameter. Figures 7-2-أ/ب
// (p.7-7) put that dimension at b for single bars; a is the gap between bundles
// only, so a bundle is left REVIEW here rather than given a's rule.
//
// The fire tables are the only place the aggregate type changes a requirement,
// and they do not change it the same way for every member:
//   جدول 2-25 (slabs, p.2-39) prints two rows, siliceous against carbonate or
//     medium weight. Only the carbonate row is transcribed in this app, so a
//     siliceous slab is REVIEW, not a borrowed number.
//   جدول 2-26 (beams, p.2-39) does not separate the aggregate at all.
//   جدول 2-28 (columns, p.2-41) prints three rows, and siliceous raises the
//     least dimension to 300 mm at two hours against 250 for the other two.

import 'dart:math' as math;

import 'cover_inputs.dart' show AggregateType;

/// The member the concrete is poured into. The formwork limit and the slab
/// limit are separate sentences in the same clause, so the member decides which
/// of them apply.
enum AggregateMember { slab, beam, column, footing, pileCap, wall }

extension AggregateMemberText on AggregateMember {
  String get labelAr => switch (this) {
    AggregateMember.slab => 'بلاطة',
    AggregateMember.beam => 'كمرة',
    AggregateMember.column => 'عمود',
    AggregateMember.footing => 'قاعدة',
    AggregateMember.pileCap => 'كاب خوازيق',
    AggregateMember.wall => 'حيطة',
  };
}

/// What a buyer asks for at the quarry or the plant. The code's fire tables do
/// not use these names, so the market name never reaches a table directly: it
/// suggests one of the three code types and the engineer confirms it.
enum MarketAggregate { gravel, crushedStone, manufactured }

extension MarketAggregateText on MarketAggregate {
  String get labelAr => switch (this) {
    MarketAggregate.gravel => 'زلط',
    MarketAggregate.crushedStone => 'حجر مكسر',
    MarketAggregate.manufactured => 'ركام صناعي',
  };

  /// The suggestion is a starting point, not a conversion: the same market name
  /// comes out of more than one rock, and only the quarry's own test report
  /// settles carbonate against siliceous.
  String get noteAr => switch (this) {
    MarketAggregate.gravel =>
      'غالبا سيليسي أو متوسط الوزن — يتأكد من تقرير المحجر',
    MarketAggregate.crushedStone => 'غالبا سيليسي؛ ولو المحجر جيري أو دولوميت يبقى كربوناتي — يتأكد من التقرير',
    MarketAggregate.manufactured =>
      'غالبا متوسط الوزن (طفلة ممددة أو خبث) — يتأكد من التقرير',
  };

  AggregateType get suggested => switch (this) {
    MarketAggregate.gravel => AggregateType.siliceous,
    MarketAggregate.crushedStone => AggregateType.siliceous,
    MarketAggregate.manufactured => AggregateType.mediumWeight,
  };
}

enum CheckState { pass, fail, review }

/// One limit, the number it allows, and the sentence that says so. [actualMm]
/// is always the thing being limited: the aggregate size for the size limits,
/// the clear spacing for the spacing rule.
class AggregateCheck {
  const AggregateCheck({
    required this.id,
    required this.title,
    required this.actualMm,
    required this.limitMm,
    required this.clause,
    required this.page,
    required this.state,
    required this.reason,
    this.missingInput = false,
  });

  final String id;
  final String title;
  final double actualMm;

  /// Null when the limit cannot be computed because an input is missing.
  final double? limitMm;
  final String clause;
  final String page;
  final CheckState state;
  final String reason;

  /// True where the check is a REVIEW because an input it needs has not been
  /// entered, rather than because the print has not been read. The two are not
  /// the same sentence to the reader: one says «مدخلات ناقصة» and asks him for a
  /// number, the other says «مش منفّذ» and asks the app for a page. A screen that
  /// prints one word for both sends him to fill in a form that is already full.
  final bool missingInput;

  /// Room left under the limit, in mm. Negative on a failure.
  double? get marginMm => limitMm == null ? null : limitMm! - actualMm;

  /// The state of this one check, in the app's words.
  String get stateWordAr => switch (state) {
    CheckState.pass => 'مطابق',
    CheckState.fail => 'مرفوض',
    CheckState.review => missingInput ? 'مدخل ناقص' : 'مش منفّذ',
  };
}

class AggregateInputs {
  const AggregateInputs({
    required this.nominalMaxMm,
    required this.kind,
    required this.member,
    this.prestressed = false,
    this.smallestFormworkMm = 0,
    this.slabThicknessMm = 0,
    this.clearSpacingMm = 0,
    this.largestBarMm = 0,
    this.bundle = false,
    this.bundleEquivalentMm = 0,
  });

  /// The user's own value. The app ships no default grade, because the code
  /// prints none.
  final double nominalMaxMm;
  final AggregateType kind;
  final AggregateMember member;
  final bool prestressed;

  /// The smallest dimension between the sides of the section's formwork.
  final double smallestFormworkMm;
  final double slabThicknessMm;

  /// The clear spacing the design actually leaves between the bars.
  final double clearSpacingMm;
  final double largestBarMm;
  final bool bundle;

  /// The equivalent diameter of a bundle. Zero where the bundle's own
  /// equivalent diameter has not been read, and then the bundle is REVIEW.
  final double bundleEquivalentMm;
}

/// What the aggregate type does to the fire tables for this member.
class AggregateFireEffect {
  const AggregateFireEffect({
    required this.table,
    required this.page,
    required this.variesWithAggregate,
    required this.text,
    this.columnMinLeastDimensionMm = 0,
    this.state = CheckState.pass,
    this.applies = true,
  });

  final String table;
  final String page;
  final bool variesWithAggregate;
  final String text;

  /// The least column dimension the table allows for this type at two hours.
  /// Zero where no column row applies.
  final double columnMinLeastDimensionMm;
  final CheckState state;

  /// False where no fire table applies to this member at all, which is not the
  /// same as passing: a pass claims a check was made.
  final bool applies;
}

class AggregateResult {
  const AggregateResult({
    required this.checks,
    required this.fire,
    required this.nominalMaxMm,
    required this.kind,
    required this.member,
  });

  final List<AggregateCheck> checks;
  final AggregateFireEffect fire;
  final double nominalMaxMm;
  final AggregateType kind;
  final AggregateMember member;

  CheckState get state {
    if (checks.any((c) => c.state == CheckState.fail)) return CheckState.fail;
    if (checks.any((c) => c.state == CheckState.review)) {
      return CheckState.review;
    }
    return CheckState.pass;
  }

  /// The tightest limit that could be computed: the largest size this member
  /// would accept with the spacing and formwork it has. Null when nothing could
  /// be computed.
  double? get governingLimitMm {
    final values = checks
        .where((c) => c.id != 'spacing')
        .map((c) => c.limitMm)
        .whereType<double>()
        .toList();
    if (values.isEmpty) return null;
    return values.reduce(math.min);
  }

  /// The check with the least room left, for the line that says what governs.
  AggregateCheck? get governingCheck {
    AggregateCheck? worst;
    for (final c in checks) {
      final m = c.marginMm;
      if (m == null) continue;
      if (worst == null || m < worst.marginMm!) worst = c;
    }
    return worst;
  }

  List<AggregateCheck> get failures =>
      checks.where((c) => c.state == CheckState.fail).toList();

  /// The limits that are waiting for a number from the engineer.
  List<AggregateCheck> get missingInputChecks =>
      checks.where((c) => c.missingInput).toList();

  /// The limits that are waiting for a page of the print, or for a rule the
  /// app has not built: a different sentence, and a different ask.
  List<AggregateCheck> get unimplementedChecks => checks
      .where((c) => c.state == CheckState.review && !c.missingInput)
      .toList();

  String get stateWordAr => switch (state) {
    CheckState.pass => 'مطابق',
    CheckState.fail => 'مرفوض',
    CheckState.review =>
      missingInputChecks.isNotEmpty ? 'مدخلات ناقصة' : 'مش منفّذ',
  };
}

/// Floor to 0.1 mm. Every limit here is an upper bound, so rounding goes down:
/// a limit rounded up would pass a size the print does not allow.
double _floorLimit(double mm) => (mm * 10).floorToDouble() / 10;

const String kAggregateClause = 'بند الركام — اشتراطات استخدام الركام';
const String kAggregatePage = 'p.2-3';

/// The spacing clause and its page, in one place: the page is still being
/// confirmed against the copy's own footer, and when it changes it changes here.
const String kSpacingClause = SpacingRequirement.clause;
const String kSpacingPage = SpacingRequirement.page;

AggregateResult computeAggregate(AggregateInputs i) {
  final checks = <AggregateCheck>[];

  // 1. The absolute cap, by concrete type.
  final cap = i.prestressed ? 25.0 : 38.0;
  checks.add(
    AggregateCheck(
      id: 'cap',
      title: i.prestressed
          ? 'الحد الأقصى في الخرسانة سابقة الإجهاد'
          : 'الحد الأقصى في الخرسانة المسلحة',
      actualMm: i.nominalMaxMm,
      limitMm: cap,
      clause: kAggregateClause,
      page: kAggregatePage,
      state: i.nominalMaxMm <= cap ? CheckState.pass : CheckState.fail,
      reason: i.nominalMaxMm <= cap
          ? 'المقاس ${_mm(i.nominalMaxMm)} لا يزيد على ${_mm(cap)} المطبوع للخرسانة '
                '${i.prestressed ? 'سابقة الإجهاد' : 'المسلحة'}'
          : 'المقاس ${_mm(i.nominalMaxMm)} أكبر من الحد الأقصى ${_mm(cap)} المطبوع للخرسانة '
                '${i.prestressed ? 'سابقة الإجهاد' : 'المسلحة'}',
    ),
  );

  // 2. One fifth of the smallest formwork dimension.
  if (i.smallestFormworkMm > 0) {
    final limit = _floorLimit(i.smallestFormworkMm / 5);
    checks.add(
      AggregateCheck(
        id: 'formwork',
        title: 'خُمس أصغر بُعد في الشدة',
        actualMm: i.nominalMaxMm,
        limitMm: limit,
        clause: kAggregateClause,
        page: kAggregatePage,
        state: i.nominalMaxMm <= limit ? CheckState.pass : CheckState.fail,
        reason: i.nominalMaxMm <= limit
            ? 'أصغر بُعد في الشدة ${_mm(i.smallestFormworkMm)} يسمح بـ ${_mm(limit)}'
            : 'أصغر بُعد في الشدة ${_mm(i.smallestFormworkMm)} يسمح بـ ${_mm(limit)} فقط، '
                  'والمقاس ${_mm(i.nominalMaxMm)} أكبر',
      ),
    );
  } else {
    checks.add(
      const AggregateCheck(
        id: 'formwork',
        title: 'خُمس أصغر بُعد في الشدة',
        actualMm: 0,
        limitMm: null,
        clause: kAggregateClause,
        page: kAggregatePage,
        state: CheckState.review,
        missingInput: true,
        reason: 'أصغر بُعد في الشدة غير مُدخل، فالحد مش محسوب',
      ),
    );
  }

  // 3. One third of the slab thickness, slabs only.
  if (i.member == AggregateMember.slab) {
    if (i.slabThicknessMm > 0) {
      final limit = _floorLimit(i.slabThicknessMm / 3);
      checks.add(
        AggregateCheck(
          id: 'slab',
          title: 'ثُلث سمك البلاطة',
          actualMm: i.nominalMaxMm,
          limitMm: limit,
          clause: kAggregateClause,
          page: kAggregatePage,
          state: i.nominalMaxMm <= limit ? CheckState.pass : CheckState.fail,
          reason: i.nominalMaxMm <= limit
              ? 'سمك البلاطة ${_mm(i.slabThicknessMm)} يسمح بـ ${_mm(limit)}'
              : 'سمك البلاطة ${_mm(i.slabThicknessMm)} يسمح بـ ${_mm(limit)} فقط، '
                    'والمقاس ${_mm(i.nominalMaxMm)} أكبر',
        ),
      );
    } else {
      checks.add(
        const AggregateCheck(
          id: 'slab',
          title: 'ثُلث سمك البلاطة',
          actualMm: 0,
          limitMm: null,
          clause: kAggregateClause,
          page: kAggregatePage,
          state: CheckState.review,
          missingInput: true,
          reason: 'سمك البلاطة غير مُدخل، فالحد مش محسوب',
        ),
      );
    }
  }

  // 4. Three quarters of the clear spacing the design leaves.
  if (i.clearSpacingMm > 0) {
    final limit = _floorLimit(0.75 * i.clearSpacingMm);
    checks.add(
      AggregateCheck(
        id: 'clear',
        title: 'ثلاثة أرباع المسافة الصافية',
        actualMm: i.nominalMaxMm,
        limitMm: limit,
        clause: kAggregateClause,
        page: kAggregatePage,
        state: i.nominalMaxMm <= limit ? CheckState.pass : CheckState.fail,
        reason: i.nominalMaxMm <= limit
            ? 'المسافة الصافية ${_mm(i.clearSpacingMm)} تسمح بـ ${_mm(limit)}، والمقاس '
                  '${_mm(i.nominalMaxMm)} يدخل'
            : 'المسافة الصافية ${_mm(i.clearSpacingMm)} تسمح بـ ${_mm(limit)} فقط: الركام '
                  '${_mm(i.nominalMaxMm)} هيعشّش بين الأسياخ',
      ),
    );
  } else {
    checks.add(
      const AggregateCheck(
        id: 'clear',
        title: 'ثلاثة أرباع المسافة الصافية',
        actualMm: 0,
        limitMm: null,
        clause: kAggregateClause,
        page: kAggregatePage,
        state: CheckState.review,
        missingInput: true,
        reason: 'المسافة الصافية بين الأسياخ غير مُدخلة، فالحد مش محسوب',
      ),
    );
  }

  // 5. The spacing rule itself, clause 7-3-3-1 on printed p.7-6: for single
  // bars the gap is b = max(phi, 1.5 D); for a bundle the gap ALONG the row is
  // a = max(phi-e, 1.5 D, D + 15) and the gap BETWEEN rows is b. The +15 mm is
  // on the nominal maximum aggregate, never on a bar diameter.
  final req = spacingRequirement(
    barDiaMm: i.largestBarMm,
    nominalMaxAggMm: i.nominalMaxMm,
    bundle: i.bundle,
    bundleEquivalentMm: i.bundleEquivalentMm,
  );
  if (i.largestBarMm <= 0) {
    checks.add(
      const AggregateCheck(
        id: 'spacing',
        title: 'أقل مسافة صافية بين الأسياخ',
        actualMm: 0,
        limitMm: null,
        clause: kSpacingClause,
        page: kSpacingPage,
        state: CheckState.review,
        missingInput: true,
        reason: 'أكبر قطر سيخ غير مُدخل، فالحد مش محسوب',
      ),
    );
  } else {
    final actual = i.clearSpacingMm;
    final state = actual <= 0
        ? CheckState.review
        : req.review
        ? CheckState.review
        : (actual >= req.requiredMm ? CheckState.pass : CheckState.fail);
    checks.add(
      AggregateCheck(
        id: 'spacing',
        missingInput: actual <= 0,
        title: i.bundle
            ? 'أقل مسافة صافية بين الحزم (a)'
            : 'أقل مسافة صافية بين الأسياخ (b)',
        actualMm: actual,
        limitMm: req.requiredMm,
        clause: kSpacingClause,
        page: kSpacingPage,
        state: state,
        reason: actual <= 0
            ? 'المسافة الصافية غير مُدخلة؛ المطلوب ${_mm(req.requiredMm)} — ${req.note}'
            : actual >= req.requiredMm
            ? 'المسافة الصافية ${_mm(actual)} لا تقل عن ${_mm(req.requiredMm)} — ${req.note}'
            : 'المسافة الصافية ${_mm(actual)} أقل من ${_mm(req.requiredMm)} المطلوبة — ${req.note}',
      ),
    );
  }

  return AggregateResult(
    checks: checks,
    fire: fireEffectOf(i.kind, i.member),
    nominalMaxMm: i.nominalMaxMm,
    kind: i.kind,
    member: i.member,
  );
}

/// A requirement is a lower bound, so it rounds up: a requirement rounded down
/// would pass a spacing the print does not allow.
double _ceilRequirement(double mm) => (mm * 10).ceilToDouble() / 10;

String _mm(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

AggregateFireEffect fireEffectOf(AggregateType kind, AggregateMember member) {
  final siliceous = kind == AggregateType.siliceous;
  switch (member) {
    case AggregateMember.slab:
      return AggregateFireEffect(
        table: 'جدول 2-25',
        page: 'p.2-39',
        variesWithAggregate: true,
        state: siliceous ? CheckState.review : CheckState.pass,
        text: siliceous
            ? 'الجدول يفصل صفين: سيليسي، وكربوناتي أو متوسط الوزن. صف السليسي مش مقروء في '
                  'نسختنا، فالبلاطة السليسي بترجع مراجعة بدل ما تاخد رقم الصف التاني'
            : 'الجدول يفصل صفين، والكربوناتي ومتوسط الوزن في صف واحد؛ صفهم هو المقروء',
      );
    case AggregateMember.beam:
      return const AggregateFireEffect(
        table: 'جدول 2-26',
        page: 'p.2-39',
        variesWithAggregate: false,
        text: 'الجدول مش بيفرّق بين أنواع الركام خالص؛ الكمرة بتتأثر بالعرض والاستمرارية مش بالنوع',
      );
    case AggregateMember.column:
      return AggregateFireEffect(
        table: 'جدول 2-28',
        page: 'p.2-41',
        variesWithAggregate: true,
        // Read whole on p.2-41 (PDF 69, footer «٤١-٢»). The medium-weight row
        // prints 200, 200, 250, 250, 300, 400 — identical to the carbonate row
        // cell for cell. Carrying 250 for it is safe because the page prints
        // the same row twice, not because the two rows are assumed to agree.
        columnMinLeastDimensionMm: siliceous ? 300 : 250,
        state: CheckState.pass,
        text: siliceous
            ? 'الجدول بيفصل تلات صفوف، والسيليسي بيرفع أقل بُعد للعمود لـ ٣٠٠ مم عند ساعتين'
            : kind == AggregateType.mediumWeight
            ? 'الجدول بيفصل تلات صفوف، وصف متوسط الوزن مطبوع مطابق لصف الكربوناتي '
                  'بالخانة: ٢٥٠ مم عند ساعتين (p.2-41)'
            : 'الجدول بيفصل تلات صفوف؛ صف الكربوناتي أقل بُعد ٢٥٠ مم عند ساعتين',
      );
    case AggregateMember.wall:
      return const AggregateFireEffect(
        table: 'جدول 2-29',
        page: '—',
        variesWithAggregate: false,
        state: CheckState.review,
        text:
            'للحوائط جدولها الخاص (2-29)، وصفوفه مش مقروءة في نسختنا — فمفيش حكم '
            'بدل ما نستعير صف عنصر تاني',
      );
    case AggregateMember.footing:
    case AggregateMember.pileCap:
      return AggregateFireEffect(
        table: 'لا جدول حريق',
        page: 'بند 2-3-4-4',
        variesWithAggregate: false,
        applies: false,
        text:
            'البند 2-3-4-4 له خمسة فروع ومفيش فيهم ${member.labelAr}، فمفيش اشتراط '
            'حريق بيخصها والنوع مش بيغيّر حاجة هنا',
      );
  }
}

// ---------------------------------------------------------------------------
// The clear spacing every element's design has to leave, and the cover the code
// asks for. Both live here so that no element can grow its own version.
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// The defaults the app opens on, and the cover that governs.
// ---------------------------------------------------------------------------

/// The size the screen opens on: 20 mm, the common size for ordinary reinforced
/// concrete in Egypt and the conservative one for the spacing check, since a
/// smaller aggregate asks for less clear space. It is a default, not an entry:
/// the screen says so, and nothing here claims the user chose it.
const double kDefaultNominalMaxMm = 20;

/// The type the screen opens on: crushed carbonate, which is what most Egyptian
/// crushed aggregate is, and which the fire table separates from siliceous.
const AggregateType kDefaultKind = AggregateType.carbonate;

// ---------------------------------------------------------------------------
// The exposure condition and the cover it asks for.
//
// The condition is a row of جدول 2-21: what the element is exposed to, in words.
// The cover each row prints lives here once, so that a correction is one number
// in one place and not a hunt through screens.
// ---------------------------------------------------------------------------

/// Cover for a dry interior, جدول 2-21.
const double kDryCoverMm = 25;

/// Cover for moderate humidity, ٥٠–٧٠٪, جدول 2-21: 35 mm, read off p.2-32
/// at 600 dpi. This is the row a residential building lands on. The (٤٠) in
/// the table is for prestressed work only, not an alternative.
const double kModerateHumidityCoverMm = 35;

/// One row of جدول 2-21: the condition in words, and the cover it asks for.
class ExposureCondition {
  const ExposureCondition({
    required this.id,
    required this.labelAr,
    required this.coverMm,
    required this.descriptionAr,
  });

  final String id;
  final String labelAr;
  final double coverMm;

  /// The row's own description, so the user picks by what the element is, not
  /// by a number they would have to already know.
  final String descriptionAr;

  static const dry = ExposureCondition(
    id: 'dry',
    labelAr: 'جفاف ٢٠–٥٠٪',
    coverMm: kDryCoverMm,
    descriptionAr: 'عناصر خرسانية داخلية في جو جاف، رطوبة نسبية ٢٠–٥٠٪',
  );

  static const moderateHumidity = ExposureCondition(
    id: 'moderate',
    labelAr: 'رطوبة معتدلة ٥٠–٧٠٪',
    coverMm: kModerateHumidityCoverMm,
    descriptionAr: 'عناصر خرسانية داخل المبنى معرضة لرطوبة معتدلة أو مرتفعة، والعناصر الخارجية المحمية من الأمطار',
  );

  /// Only the rows read off the table are here. A row that is not in this list
  /// is not claimed: no condition is invented to fill it.
  static const all = <ExposureCondition>[dry, moderateHumidity];

  static const String table = 'جدول 2-21';

  /// The page is not transcribed yet, so the app says so rather than print a
  /// number it does not have.
  static const String page = 'p.2-32';

  static ExposureCondition? byId(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// The condition the screen opens on: moderate humidity, which is what a
/// residential building is. It is a default, not the engineer's choice, and the
/// screen says so until they touch it.
const ExposureCondition kDefaultExposureCondition =
    ExposureCondition.moderateHumidity;

/// True: the ٣٥ and the ٢٥ are read off جدول 2-21 p.2-32 at 600 dpi.
const bool kExposureCoverConfirmed = true;

/// One contributor to the cover: how much it asks for, and what it is.
class CoverContributor {
  const CoverContributor({
    required this.mm,
    required this.what,
    required this.source,
  });

  final double mm;
  final String what;
  final String source;
}

/// The cover that governs: the largest of the contributors, never their sum.
///
/// Three things set a cover and the code takes the greatest of them - fire,
/// corrosion, and an absolute minimum - plus the bar diameter, which no cover
/// may fall below. The aggregate does not enter this: it enters the clear
/// spacing and the weight, not the cover.
class GoverningCover {
  const GoverningCover({
    required this.requiredMm,
    required this.contributors,
    required this.governing,
  });

  final double requiredMm;
  final List<CoverContributor> contributors;

  /// Which contributor set the number.
  final String governing;

  String get line =>
      'الغطاء الحاكم ${requiredMm.toStringAsFixed(0)} مم — من $governing. '
      'الباقي: ${contributors.where((c) => c.what != governing).map((c) => '${c.what} ${c.mm.toStringAsFixed(0)}').join(' · ')}';
}

GoverningCover coverGoverns({
  required double fireMm,
  required double durabilityMm,
  required double absoluteMinMm,
  required double largestBarMm,
}) {
  final list = <CoverContributor>[
    if (fireMm > 0)
      CoverContributor(
        mm: fireMm,
        what: 'الحريق',
        source: 'جدول 2-25 / 2-26 / 2-28',
      ),
    if (durabilityMm > 0)
      CoverContributor(
        mm: durabilityMm,
        what: 'الغطاء البيئي',
        source: '${ExposureCondition.table} — وصف التعرض',
      ),
    if (absoluteMinMm > 0)
      CoverContributor(
        mm: absoluteMinMm,
        what: 'التماسك',
        source: 'جدول 4-13 — حسب fcu',
      ),
    if (largestBarMm > 0)
      CoverContributor(
        mm: largestBarMm,
        what: 'قطر أكبر سيخ',
        source: 'جدول 4-13',
      ),
  ];
  if (list.isEmpty) {
    return const GoverningCover(
      requiredMm: 0,
      contributors: [],
      governing: 'مفيش مدخل',
    );
  }
  var best = list.first;
  for (final c in list) {
    if (c.mm > best.mm) best = c;
  }
  return GoverningCover(
    requiredMm: best.mm,
    contributors: list,
    governing: best.what,
  );
}

/// The clear spacing a section must leave, from clause 7-3-3-1.
///
/// Single bars, figure 7-2-أ, dimension b:
///   b >= max(phi max, 1.5 x the nominal maximum aggregate size)
/// A bundle, figure 7-2-ب, dimension a:
///   a >= max(phi e, 1.5 x D, D + 15 mm)
/// The code prints «مرة ونصف» in words, not as 1.5, and there is no flat 25 mm
/// in the clause.
class SpacingRequirement {
  const SpacingRequirement({
    required this.requiredMm,
    required this.byBarMm,
    required this.byAggregateMm,
    required this.byBundleMm,
    required this.betweenRowsMm,
    required this.governing,
    required this.review,
    required this.note,
  });

  final double requiredMm;
  final double byBarMm;
  final double byAggregateMm;
  final double byBundleMm;

  /// The gap between one row of bundles and the next - b of the same figure.
  /// Zero for single bars, where there is no row of bundles to measure to.
  final double betweenRowsMm;

  /// Which term governs: the bar, the aggregate, or the bundle's own term.
  final String governing;

  /// True where a term could not be computed, so the answer is not a verdict.
  final bool review;
  final String note;

  static const String clause = '7-3-3-1';

  /// The printed page is the reference; the PDF page goes beside it.
  static const String page = 'p.7-6';
}

SpacingRequirement spacingRequirement({
  required double barDiaMm,
  required double nominalMaxAggMm,
  bool bundle = false,
  double bundleEquivalentMm = 0,
}) {
  final byBar = barDiaMm;
  final byAgg = 1.5 * nominalMaxAggMm;
  // A bundle has TWO printed gaps, not one, and the direction is what tells
  // them apart: figure (7-2) under cl. 7-3-3-1, printed p.7-6, puts a between
  // two bundles along the row and b between one row of bundles and the next.
  //   a = the greater of the bundle's equivalent diameter phi-e, 1.5 x the
  //       nominal maximum aggregate, and the nominal maximum aggregate + 15 mm.
  //       phi-e is defined in cl. 4-2-5-1 item و, printed p.4-50 «طول التماسك»;
  //       the page prints that reference's letter last (4-2-5-1-f) while a
  //       clause heading prints it first (1-3-3-7), and both are one rule: the
  //       letter is a level, and where it sits on the line is the page's
  //       typography and not the number.
  //   b = the greater of the largest single bar's diameter, phi-e, and 1.5 x
  //       the nominal maximum aggregate.
  // The +15 mm is on the AGGREGATE, never on a bar diameter, and the bar
  // diameter is not one of a's terms at all - it is b's. This function used to
  // take the largest of both gaps and the bar diameter as one number, which is
  // conservative and is not the rule the page prints: for a bundle of 32 mm
  // bars at a 10 mm aggregate it asked for 32 mm along the row where the page
  // asks for max(phi-e, 15, 25) = 25.
  final byBundle = bundle
      ? math.max(bundleEquivalentMm, nominalMaxAggMm + 15)
      : 0.0;
  final betweenRows = bundle
      ? math.max(byBar, math.max(bundleEquivalentMm, byAgg))
      : 0.0;
  // The in-row check is a. b is carried for the row-to-row check and printed
  // with it, because a bundle that passes along the row can still be too tight
  // between rows.
  final terms = bundle ? <double>[byAgg, byBundle] : <double>[byBar, byAgg];
  final required = terms.reduce(math.max);

  final String governing;
  if (bundle && byBundle >= required - 1e-9) {
    governing = bundleEquivalentMm <= 0
        // Zero is "nobody worked the equivalent diameter out", not a small one,
        // and the old line read it as the bundle limit and printed that as the
        // reason - a reason that was never computed.
        ? 'حد الحزمة (المقاس + ١٥ مم) — والقطر المكافئ للحزمة مش محسوب، '
              'فالسبب ده ناقص'
        : bundleEquivalentMm >= required - 1e-9
        ? 'القطر المكافئ للحزمة'
        : 'حد الحزمة (المقاس + ١٥ مم)';
  } else if (byAgg >= required - 1e-9) {
    governing =
        'مقاس الركام (مرة ونصف ${_mm(nominalMaxAggMm)} = ${_mm(byAgg)})';
  } else {
    governing = 'قطر السيخ (${_mm(byBar)})';
  }

  final review = bundle && bundleEquivalentMm <= 0;
  final note = review
      ? 'الحزمة: القطر المكافئ غير مُدخل، فالمطلوب ${_mm(required)} من الشرطين المعلومين '
            'فقط — الحكم مراجعة حتى يتقرأ'
      : bundle
      ? 'الحزمة: أ = أكبر من القطر المكافئ ${_mm(bundleEquivalentMm)} و١٫٥×المقاس '
            '${_mm(byAgg)} والمقاس+١٥ ${_mm(nominalMaxAggMm + 15)}؛ الحاكم $governing'
      : 'السيخ المفرد: ب = أكبر من قطر السيخ ${_mm(byBar)} و١٫٥×المقاس ${_mm(byAgg)}؛ '
            'الحاكم $governing';

  return SpacingRequirement(
    requiredMm: _ceilRequirement(required),
    byBarMm: byBar,
    byAggregateMm: byAgg,
    byBundleMm: byBundle,
    betweenRowsMm: betweenRows,
    governing: governing,
    review: review,
    note: note,
  );
}

/// One way to make a section pour: what to change, the number it lands on, and
/// why that change and not another.
class SpacingFix {
  const SpacingFix({
    required this.action,
    required this.valueMm,
    required this.why,
  });

  final String action;
  final double valueMm;
  final String why;
}

/// What a designer can do when the bars do not fit at the required spacing.
///
/// The width a row of n bars needs is 2 x cover + n x phi + (n - 1) x spacing.
/// The three moves are, in the order a designer tries them: a smaller bar (the
/// same area in more bars, if the spacing then fits), more rows, or a wider
/// section. Each answer carries its own arithmetic, so the screen can print
/// what it did instead of only that it failed.
List<SpacingFix> spacingFixes({
  required double requiredSpacingMm,
  required double widthMm,
  required double coverMm,
  required double barDiaMm,
  required int barCount,
  required double requiredAreaMm2,
  List<double> barLadder = const [10, 12, 16, 20, 25, 32],
}) {
  final fixes = <SpacingFix>[];
  final rowWidth =
      2 * coverMm + barCount * barDiaMm + (barCount - 1) * requiredSpacingMm;

  // 1. A smaller bar, as long as the area it loses is made up in count.
  for (final d in barLadder) {
    if (d >= barDiaMm) continue;
    final area = math.pi * d * d / 4;
    final n = (requiredAreaMm2 / area).ceil();
    final w = 2 * coverMm + n * d + (n - 1) * requiredSpacingMm;
    if (w <= widthMm) {
      fixes.add(
        SpacingFix(
          action: 'قلّل القطر لـ ${_mm(d)} مم في $n سيخ',
          valueMm: w,
          why:
              'العرض المطلوب ${_mm(w)} داخل ${_mm(widthMm)}، والمساحة '
              '${_mm(n * area)} لا تقل عن ${_mm(requiredAreaMm2)} مم²',
        ),
      );
      break;
    }
  }

  // 2. More rows: the same bars, split.
  for (var rows = 2; rows <= 3; rows++) {
    final perRow = (barCount / rows).ceil();
    final w =
        2 * coverMm + perRow * barDiaMm + (perRow - 1) * requiredSpacingMm;
    if (w <= widthMm) {
      fixes.add(
        SpacingFix(
          action: 'وزّع الحديد على $rows صفوف ($perRow في الصف)',
          valueMm: w,
          why:
              'عرض الصف ${_mm(w)} داخل ${_mm(widthMm)}؛ لازم يتأكد عمق القطاع بعد الصفوف',
        ),
      );
      break;
    }
  }

  // 3. A wider section.
  if (rowWidth > widthMm) {
    fixes.add(
      SpacingFix(
        action: 'زوّد عرض القطاع',
        valueMm: rowWidth,
        why:
            'صف واحد بالحد الأدنى للمسافة محتاج ${_mm(rowWidth)} = غطاء ${_mm(coverMm)}×٢ + '
            '$barCount×${_mm(barDiaMm)} + ${barCount - 1}×${_mm(requiredSpacingMm)}',
      ),
    );
  }

  return fixes;
}

// ---------------------------------------------------------------------------
// The audit every element calls before it prints bars: does the steel it chose
// physically fit, at the clear spacing the code asks for?
// ---------------------------------------------------------------------------

/// One element's clear-spacing audit: the requirement, the spacing the section
/// actually leaves, the verdict, and the moves if it does not fit.
class SpacingAudit {
  const SpacingAudit({
    required this.requirement,
    required this.clearMm,
    required this.pass,
    required this.review,
    required this.fixes,
    required this.line,
  });

  final SpacingRequirement requirement;
  final double clearMm;
  final bool pass;
  final bool review;
  final List<SpacingFix> fixes;

  /// One sentence for the screen and the schedule.
  final String line;

  /// True where at least one move makes the section pour.
  bool get hasFix => fixes.isNotEmpty;

  /// What the screen says when nothing fits: no invented fix.
  String get noFixLine =>
      'مفيش حل بالمقاسات المتاحة: مش صفوف ولا قطر أصغر ولا توسيع '
      'بيدخل جوه ${_mm(0)} — القطاع نفسه محتاج مراجعة';
}

// NOT WIRED: nothing in the app calls this yet. It is tested and it is right,
// and until an element's screen calls it, it guards nothing. Listed in
// docs/notes/aggregate-and-piles.md under "what is wired and what is not".
/// The clear spacing a row of bars leaves, and whether that is enough.
///
/// [widthMm] is the dimension the bars are laid across, [barsPerRow] the bars in
/// one row, [rows] how many rows they are split over. A single bar in a row has
/// no neighbour, so its clear spacing is the whole width less the cover and it
/// cannot fail the spacing rule.
SpacingAudit spacingAudit({
  required double widthMm,
  required double coverMm,
  required double barDiaMm,
  required int barsPerRow,
  required int rows,
  required double nominalMaxAggMm,
  required double requiredAreaMm2,
  bool bundle = false,
  double bundleEquivalentMm = 0,
}) {
  final req = spacingRequirement(
    barDiaMm: barDiaMm,
    nominalMaxAggMm: nominalMaxAggMm,
    bundle: bundle,
    bundleEquivalentMm: bundleEquivalentMm,
  );

  final usable = widthMm - 2 * coverMm;
  final clear = barsPerRow <= 1
      ? usable
      : (usable - barsPerRow * barDiaMm) / (barsPerRow - 1);
  final pass = clear >= req.requiredMm;
  final total = barsPerRow * rows;

  final fixes = pass
      ? const <SpacingFix>[]
      : spacingFixes(
          requiredSpacingMm: req.requiredMm,
          widthMm: widthMm,
          coverMm: coverMm,
          barDiaMm: barDiaMm,
          barCount: total,
          requiredAreaMm2: requiredAreaMm2,
        );

  final line = barsPerRow <= 1
      ? 'سيخ واحد في الصف: مفيش مسافة صافية تتحقق'
      : pass
      ? 'المسافة الصافية ${_mm(clear)} لا تقل عن ${_mm(req.requiredMm)} '
            '(${req.governing}) — ${SpacingRequirement.clause}'
      : 'المسافة الصافية ${_mm(clear)} أقل من ${_mm(req.requiredMm)} '
            '(${req.governing}) — الحديد ده مش هيتصب';

  return SpacingAudit(
    requirement: req,
    clearMm: clear,
    pass: pass,
    review: req.review,
    fixes: fixes,
    line: line,
  );
}

/// The cover the code asks for, table 4-13, and in every case not less than the
/// largest bar diameter. The exposure class is the user's, read off جدول 4-11.
class CoverRequirement {
  const CoverRequirement({
    required this.tableMm,
    required this.barMm,
    required this.requiredMm,
    required this.exposure,
    required this.note,
  });

  final double tableMm;
  final double barMm;
  final double requiredMm;
  final int exposure;
  final String note;

  static const String clause = 'جدول 4-13';
  static const String page = 'p.4-72';

  /// True where the bar diameter, not the table, sets the cover.
  bool get barGoverns => barMm > tableMm;
}

/// Exposure class 1 to 4 and fcu give the table's cover: 20/20, 20/25, 25/30,
/// 35/40 for fcu above 25 and at or below 25. The cover is never less than the
/// largest bar.
CoverRequirement codeCover({
  required int exposure,
  required double fcu,
  required double largestBarMm,
}) {
  final e = exposure.clamp(1, 4);
  final above = fcu > 25;
  final table = switch (e) {
    1 => 20.0,
    2 => above ? 20.0 : 25.0,
    3 => above ? 25.0 : 30.0,
    _ => above ? 35.0 : 40.0,
  };
  final required = math.max(table, largestBarMm);
  return CoverRequirement(
    tableMm: table,
    barMm: largestBarMm,
    requiredMm: required,
    exposure: e,
    note:
        'قسم تعرض $e، fcu ${_mm(fcu)} ${above ? 'أكبر من' : 'لا يزيد على'} ٢٥ ← '
        '${_mm(table)} مم من الجدول'
        '${largestBarMm > table ? '، والغطاء رفع لقطر السيخ ${_mm(largestBarMm)}' : ''}',
  );
}

/// The column's least dimension, from جدول 2-28: 250 mm with carbonate or
/// medium-weight aggregate at two hours, 300 with siliceous. This is a check on
/// the section, not on the cover, and it is asked separately because a section
/// that is too small is not fixed by more cover.
class ColumnDimensionCheck {
  const ColumnDimensionCheck({
    required this.leastMm,
    required this.requiredMm,
    required this.pass,
    required this.line,
  });

  final double leastMm;
  final double requiredMm;
  final bool pass;
  final String line;

  static const String table = 'جدول 2-28';
  static const String page = 'p.2-41';
}

ColumnDimensionCheck columnDimensionCheck({
  required double leastMm,
  required AggregateType kind,
  required double? fireHours,
}) {
  // No period in the project, or a period with no row read: both claim
  // nothing, and neither may be fed the app's own two hours.
  if (fireHours == null) {
    return ColumnDimensionCheck(
      leastMm: leastMm,
      requiredMm: 0,
      pass: true,
      line:
          'مفيش مدة حريق متسجلة في المشروع، فمفيش صف من ${ColumnDimensionCheck.table} '
          'بيتقرا، ومفيش حكم على بعد العمود',
    );
  }
  // The whole table, read on p.2-41 (PDF 69, footer «٤١-٢»), 30 min to 4 h.
  // Carbonate 200, 200, 250, 250, 300, 400; siliceous 200, 200, 250, 300, 400,
  // 450; medium weight 200, 200, 250, 250, 300, 400 — the last row printed
  // identical to the first. A period the table does not print claims nothing.
  final required = _columnLeastDimensionByPeriod(kind, fireHours);
  if (required == null) {
    return ColumnDimensionCheck(
      leastMm: leastMm,
      requiredMm: 0,
      pass: true,
      line:
          'مفيش صف لـ $fireHours ساعة في ${ColumnDimensionCheck.table}، '
          'فمفيش حكم على بعد العمود',
    );
  }
  return ColumnDimensionCheck(
    leastMm: leastMm,
    requiredMm: required,
    pass: leastMm >= required,
    line: leastMm >= required
        ? 'أقل بعد ${_mm(leastMm)} مم لا يقل عن ${_mm(required)} المطلوبة عند '
              '${_periodLabel(fireHours)} (${kind.labelAr})'
        : 'أقل بعد ${_mm(leastMm)} مم أقل من ${_mm(required)} المطلوبة عند '
              '${_periodLabel(fireHours)} (${kind.labelAr}) — القطاع نفسه صغير، '
              'مش الغطاء',
  );
}

String _periodLabel(double hours) => hours == hours.roundToDouble()
    ? '${hours.toStringAsFixed(0)} ساعة'
    : '${hours.toStringAsFixed(1)} ساعة';

/// جدول 2-28's column-dimension row, per aggregate and fire period in hours.
/// Null where the table prints no such period.
double? _columnLeastDimensionByPeriod(AggregateType kind, double hours) {
  const periods = <double>[0.5, 1, 1.5, 2, 3, 4];
  final row = switch (kind) {
    AggregateType.carbonate => const <double>[200, 200, 250, 250, 300, 400],
    AggregateType.siliceous => const <double>[200, 200, 250, 300, 400, 450],
    AggregateType.mediumWeight => const <double>[200, 200, 250, 250, 300, 400],
  };
  final i = periods.indexOf(hours);
  return i < 0 ? null : row[i];
}

/// How a grain of each type looks, for the 3D picker. The shape is the type's
/// own: a crushed carbonate is angular and rough, a siliceous gravel is rounded
/// and smooth, and a medium-weight aggregate is porous and rounded.
class GrainShape {
  const GrainShape({
    required this.angularity,
    required this.roundness,
    required this.colorValue,
    required this.noteAr,
  });

  /// 0 is a smooth rounded grain, 1 is a sharp angular one.
  final double angularity;
  final double roundness;
  final int colorValue;
  final String noteAr;
}

GrainShape grainShapeOf(AggregateType kind) => switch (kind) {
  AggregateType.carbonate => const GrainShape(
    angularity: 0.85,
    roundness: 0.15,
    colorValue: 0xFFB9B2A2,
    noteAr: 'مكسر زاوي خشن — حجر جيري/دولوميت',
  ),
  AggregateType.siliceous => const GrainShape(
    angularity: 0.35,
    roundness: 0.65,
    colorValue: 0xFF8E9498,
    noteAr: 'شبه مدور أملس — زلط ورمل سيليسي',
  ),
  AggregateType.mediumWeight => const GrainShape(
    angularity: 0.25,
    roundness: 0.75,
    colorValue: 0xFF9A8574,
    noteAr: 'مدور ومسامي — ركام متوسط الوزن',
  ),
};

/// One grain in the bed: position in mm across the bed, its size, and how far it
/// is turned. Deterministic for a seed so the picture does not jump between
/// builds and a test can hold it.
class GrainParticle {
  const GrainParticle({
    required this.xMm,
    required this.yMm,
    required this.zMm,
    required this.sizeMm,
    required this.rotationDeg,
  });

  final double xMm, yMm, zMm, sizeMm, rotationDeg;
}

/// A bed of grains at the nominal size. Laid on a square grid with a jitter so
/// the grains read as a heap rather than a lattice, and every grain is at most
/// the nominal size, which is what the picker is showing.
List<GrainParticle> grainBed(
  AggregateType kind, {
  required double nominalMaxMm,
  int count = 26,
  int seed = 11,
}) {
  final rnd = math.Random(seed);
  final cells = math.sqrt(count).ceil();
  final bedMm = nominalMaxMm * cells;
  final cellMm = bedMm / cells;
  final jitter = cellMm * 0.22;
  final out = <GrainParticle>[];
  for (var c = 0; c < count; c++) {
    final ix = c % cells;
    final iy = c ~/ cells;
    final x = (ix + 0.5) * cellMm + (rnd.nextDouble() - 0.5) * 2 * jitter;
    final y = (iy + 0.5) * cellMm + (rnd.nextDouble() - 0.5) * 2 * jitter;
    final size = nominalMaxMm * (0.55 + 0.45 * rnd.nextDouble());
    out.add(
      GrainParticle(
        xMm: x,
        yMm: y,
        zMm: size * 0.5,
        sizeMm: size,
        rotationDeg: rnd.nextDouble() * 360,
      ),
    );
  }
  return out;
}

/// The bed's side, in mm, so a painter can scale the whole heap.
double grainBedSideMm({required double nominalMaxMm, int count = 26}) =>
    nominalMaxMm * math.sqrt(count).ceil();
