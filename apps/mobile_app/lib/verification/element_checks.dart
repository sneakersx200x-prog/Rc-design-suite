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
import '../panelled_beams.dart';
import '../ribbed_slab.dart';
import '../slab_engine.dart';
import '../stair_detailing.dart';
import '../stair_engine.dart';
import '../wall_engine.dart';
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

// ---- beams ---------------------------------------------------------------

/// One beam line's checks, read off the design the line was drawn from.
ElementVerification beamVerification(BeamDesign d) {
  final rows = <VerificationCheck>[
    VerificationCheck(
      id: 'flexure_sagging',
      nameAr: 'الانحناء — العزم الموجب عند البحر',
      nameEn: 'Flexure — sagging moment at midspan',
      value: _knm(d.saggingKNm),
      limit: _knm(d.muLimKNm),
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
      nameAr: 'الانحناء — العزم السالب عند الركيزة',
      nameEn: 'Flexure — hogging moment at the support',
      value: _knm(d.hoggingKNm),
      limit: _knm(d.muLimHogKNm),
      verdict: d.muLimHogKNm <= 0
          ? CheckVerdict.notComputed
          : (d.hoggingKNm <= d.muLimHogKNm
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('Eq 4-1', page: '4-4'),
      noteAr: 'الحد عند الوجه العلوي، وعمق التسليح العلوي أقصر من السفلي.',
      noteEn:
          'The limit at the top face, whose effective depth is shorter than the '
          'bottom face\'s.',
    ),
    VerificationCheck(
      id: 'shear_stress',
      nameAr: 'إجهاد القص مقابل سقف القطاع',
      nameEn: 'Shear stress against the section ceiling',
      value: _mpa(d.qMPa),
      limit: _mpa(d.qUmaxMPa),
      verdict: d.qUmaxMPa <= 0
          ? CheckVerdict.notComputed
          : (d.qMPa <= d.qUmaxMPa ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code('Eq 4-27 on p.4-18'),
      noteAr:
          'الحد هو سقف القطاع من Eq 4-27. وq_cu من معادلتي 4-29/4-30 هو '
          '${_mpa(d.qcuMPa)}، واللي فوقه الكانات هي اللي شايلة الزيادة '
          '(التباعد ${_mm(d.stirrupSpacingMm)}) — فتجاوزه مش فشل، وتجاوز السقف '
          'هو الفشل.',
      noteEn:
          'The limit is the section ceiling of Eq 4-27. q_cu from Eq 4-29/4-30 '
          'is ${_mpa(d.qcuMPa)}; above it the stirrups carry the excess (at '
          '${_mm(d.stirrupSpacingMm)}), so passing q_cu is not a failure - '
          'passing the ceiling is.',
    ),
    VerificationCheck(
      id: 'stirrup_buildable',
      nameAr: 'تباعد الكانات القابل للتنفيذ',
      nameEn: 'Stirrup spacing a site can build',
      value: _mm(d.stirrupSpacingMm),
      limit: _mm(75),
      verdict: d.stirrupSpacingMm >= 75
          ? CheckVerdict.pass
          : CheckVerdict.review,
      source: const SourceRef.office(
        'the app\'s buildability floor, not a clause of the code',
      ),
      noteAr: '٧٥ مم حد تنفيذي اختاره التطبيق، مش رقم من الكود — ولذلك حالته مراجعة مش فشل.',
      noteEn:
          '75 mm is a buildability floor the app chose, not a code value, so its '
          'state is a review and not a failure.',
    ),
    VerificationCheck(
      id: 'lateral',
      nameAr: 'الاستقرار الجانبي للكمرة',
      nameEn: 'Lateral restraint of the beam',
      verdict: d.lateralOk ? CheckVerdict.pass : CheckVerdict.review,
      source: const SourceRef.code('6-3-1-7', page: '6-38'),
      noteAr: d.lateralLine,
      noteEn: d.lateralLine,
    ),
    VerificationCheck(
      id: 'bearing',
      nameAr: 'الارتكاز على الركيزة',
      nameEn: 'Bearing on the support',
      verdict: d.bearingOk ? CheckVerdict.pass : CheckVerdict.review,
      source: const SourceRef.code('4-2-4-1', page: '4-49'),
      noteAr: d.bearingLine,
      noteEn: d.bearingLine,
    ),
    VerificationCheck(
      id: 'fire_cover',
      nameAr: 'الغطاء الخرساني لفترة الحريق',
      nameEn: 'Concrete cover for the fire period',
      verdict: CheckVerdict.review,
      source: const SourceRef.code('2-4-4-3-2-2, Table 2-26', page: '2-37'),
      noteAr: d.fireLine,
      noteEn: d.fireLine,
    ),
  ];
  rows.add(
    VerificationCheck(
      id: 'steel_min',
      nameAr: 'الحد الأدنى لتسليح الشد',
      nameEn: 'Minimum tensile steel',
      value: '${d.asPosMm2.toStringAsFixed(0)} mm²',
      limit: '${d.asMinMm2.toStringAsFixed(0)} mm²',
      verdict: d.asMinMm2 <= 0
          ? CheckVerdict.notComputed
          : (d.asPosMm2 >= d.asMinMm2 - 1e-9
                ? CheckVerdict.pass
                : CheckVerdict.fail),
      source: const SourceRef.code('4-2-1-2-ح', page: '4-10'),
      noteAr:
          'التسليح السفلي مقابل الحد الأدنى، والبند ح-٢-١-٢-٤ ص.٤-١٠ له تلات '
          'أجزاء: μ_min = 0.225√f_cu/f_y وبحد أدنى 1.1/f_y مضروبة في b·d، '
          'وزيادة ٣٠٪ نسبية على النسبة المحسوبة لما تكون تحت μ_min، ونسب ٠٫٢٥٪ '
          'للصلب الطري و٠٫١٥٪/٠٫١٨٪ للمششر على القطاع الفعلي. المحرك بياخد '
          'زيادة ٠٫٣٠ نقطة مئوية بدل الـ٣٠٪ النسبية، والزيادة المطلقة أكبر هنا '
          'فالحد المحسوب أعلى من حد الصفحة، والفرق مسجل عند مالك المحرك.',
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
      value: _kn(g.puKN),
      limit: _kn(g.pCapKN),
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
      value: _knm(g.mEqXKNm),
      limit: _knm(g.mCapXKNm),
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
      value: _knm(g.mEqYKNm),
      limit: _knm(g.mCapYKNm),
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
  'crack_width': (clause: '4-2-3-4 on p.4-70', page: ''),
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
        ? const SourceRef.unaccounted(
            'this check carries no id this tab knows, so its clause is not '
            'known',
          )
        : SourceRef.code(src.clause, page: src.page);
    rows.add(
      VerificationCheck(
        id: c.key.isEmpty ? 'cap_$i' : c.key,
        // The engine builds these names in the reader's language already, so
        // the same word is the row's word in either language.
        nameAr: c.name,
        nameEn: c.name,
        value: c.demand == null ? '' : '${_n(c.demand!)} ${c.unit}',
        limit: c.capacity == null ? '' : '${_n(c.capacity!)} ${c.unit}',
        verdict: switch (c.verdict) {
          CapVerdict.withinLimit => CheckVerdict.pass,
          CapVerdict.overLimit => CheckVerdict.fail,
          CapVerdict.notComputed => CheckVerdict.notComputed,
          CapVerdict.notApplicable => CheckVerdict.notApplicable,
        },
        source: source,
        noteAr: c.note ?? '',
        noteEn: c.note ?? '',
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
      value: '${f.maxPressure.toStringAsFixed(1)} kN/m²',
      limit: '${f.netAllowable.toStringAsFixed(1)} kN/m²',
      verdict: f.netAllowable <= 0
          ? CheckVerdict.notComputed
          : (f.pressureWithinAllowable ? CheckVerdict.pass : CheckVerdict.fail),
      source: const SourceRef.code('6-7-1 item 1', page: '6-69'),
      noteAr: 'الأحمال على مساحة القاعدة مقابل الإجهاد الصافي المسموح.',
      noteEn:
          'The loads over the footing area against the net allowable pressure.',
    ),
    VerificationCheck(
      id: 'full_contact',
      nameAr: 'تلامس كامل بين القاعدة والتربة',
      nameEn: 'Full contact between the footing and the soil',
      verdict: f.fullContact ? CheckVerdict.pass : CheckVerdict.fail,
      source: const SourceRef.method(
        'statics: a tension face is a footing that has lifted off the soil',
      ),
      noteAr: 'اللامركزية مقابل نواة المقطع؛ فوقها فيه وش شد ومش تلامس كامل.',
      noteEn:
          'The eccentricity against the section kern: past it there is a tension '
          'face and the contact is not full.',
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
      noteAr: f.anchorageRoute,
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
          '(As,L = ${f.asL.toStringAsFixed(0)} مم²). البند 6-7-1 ص.6-69 بيحط '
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
      value: '${d.qMaxKnm2.toStringAsFixed(1)} kN/m²',
      limit: allow == null ? '' : '${allow.toStringAsFixed(1)} kN/m²',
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
      verdict: d.rigid ? CheckVerdict.pass : CheckVerdict.review,
      source: const SourceRef.code('6-7-3', page: '6-73'),
      noteAr:
          'K_r مقابل ٠٫٥٠، ومعيار التباعد المجاور '
          '${d.adjacentSpacingMm.toStringAsFixed(0)} مم.',
      noteEn:
          'K_r against 0.50, with the adjacent-spacing criterion at '
          '${d.adjacentSpacingMm.toStringAsFixed(0)} mm.',
    ),
    VerificationCheck(
      id: 'shear_longitudinal',
      nameAr: 'القص في الاتجاه الطويل',
      nameEn: 'Shear in the longitudinal direction',
      value: d.quLongitudinalNmm2.toStringAsFixed(2),
      limit: d.qcuNmm2.toStringAsFixed(2),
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
      value: d.quTransverseNmm2.toStringAsFixed(2),
      limit: d.qcuNmm2.toStringAsFixed(2),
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
      value: d.qupNmm2.toStringAsFixed(2),
      limit: d.qcupUsedNmm2.toStringAsFixed(2),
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

  void add(
    String id,
    String nameAr,
    String nameEn,
    String match,
    SourceRef source,
  ) {
    for (final c in i.results) {
      if (!c.label.contains(match)) continue;
      rows.add(
        VerificationCheck(
          id: id,
          nameAr: nameAr,
          nameEn: nameEn,
          value: c.value,
          limit: '',
          verdict: switch (c.state) {
            Verification.codeVerified => CheckVerdict.pass,
            Verification.arithmeticOnly => CheckVerdict.review,
            Verification.review => CheckVerdict.review,
            Verification.invalid => CheckVerdict.notComputed,
            Verification.definition => CheckVerdict.pass,
          },
          source: source,
          noteAr: c.note,
          noteEn: c.note,
        ),
      );
      return;
    }
  }

  add(
    'min_steel',
    'الحد الأدنى لتسليح البلاطة',
    'Minimum slab steel',
    'Minimum steel',
    const SourceRef.code('6-2-1-2-3 item 1', page: '6-6'),
  );
  add(
    'fire_cover',
    'الغطاء المطلوب لفترة الحريق',
    'Required cover for the fire period',
    'Required cover, ',
    const SourceRef.code('2-4-4-3-2-1, Table 2-25', page: '2-38, 2-39'),
  );
  add(
    'durability_cover',
    'الغطاء المطلوب للدوام',
    'Required cover for durability',
    'Required cover, durability',
    const SourceRef.code('Tables 2-1 to 2-3', page: '2-1 to 2-5'),
  );
  add(
    'cover_verdict',
    'حكم الغطاء: المطلوب مقابل المُنفَّذ',
    'Cover verdict: required against provided',
    'Cover verdict',
    const SourceRef.code('2-4-4-3-2-1, Table 2-25', page: '2-38, 2-39'),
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
      value: w.input.puKn == null ? '' : _kn(w.input.puKn!),
      limit: w.capacityKn == null ? '' : _kn(w.capacityKn!),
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
    ),
    VerificationCheck(
      id: 'bar_spacing',
      nameAr: 'ترتيب الأسياخ والتباعد',
      nameEn: 'Bar arrangement and spacing',
      value: w.barSpacingMm == null
          ? ''
          : 'Ø${w.barDiaMm?.toStringAsFixed(0) ?? '?'} @ '
                '${w.barSpacingMm!.toStringAsFixed(0)} mm',
      verdict: verdictFromSentence(w.steelSpacingCheck),
      source: const SourceRef.method(
        'the app\'s own arrangement rules, printed on the wall sheet',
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
        verdict: c.unverified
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
          'اللي بيحكم بند البلاطة ذات الاتجاه الواحد 6-2-1-2-3 ص.6-6: نسبة '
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
  final dims = SourceRef.code(
    isWaffle ? '6-2-3 on p.6-15' : '6-2-2-1 on p.6-14',
  );
  final rows = <VerificationCheck>[];

  if (d.refused) {
    rows.add(
      VerificationCheck(
        id: 'refused',
        nameAr: 'اللوح مش متصمم',
        nameEn: 'The panel is not designed',
        verdict: CheckVerdict.notComputed,
        source: const SourceRef.method(
          'the engine refused this panel; the reason is in the note',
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
        value:
            '${d.dimensions.ribSpacingMm.toStringAsFixed(0)} mm · '
            '${d.dimensions.ribWidthMm.toStringAsFixed(0)} mm · '
            '${d.dimensions.toppingMm.toStringAsFixed(0)} mm',
        verdict: CheckVerdict.pass,
        source: dims,
        noteAr: 'التباعد والسمك والعرض كلهم داخل حدود البند.',
        noteEn: 'Spacing, width and topping are all inside the clause limits.',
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
      const VerificationCheck(
        id: 'bearing',
        nameAr: 'طول الارتكاز',
        nameEn: 'Bearing length',
        verdict: CheckVerdict.notComputed,
        source: SourceRef.code('6-2-2-4 on p.6-15'),
        noteAr: 'طول الارتكاز مش مُدخل، فالفحص مش متعمل.',
        noteEn: 'The bearing length is not entered, so the check was not made.',
      ),
    );
  } else {
    rows.add(
      VerificationCheck(
        id: 'bearing',
        nameAr: 'طول الارتكاز',
        nameEn: 'Bearing length',
        value: _mm(d.bearingMm!),
        limit: _mm(kRibbedBearingMm),
        verdict: d.bearingMm! >= kRibbedBearingMm
            ? CheckVerdict.pass
            : CheckVerdict.fail,
        source: const SourceRef.code('6-2-2-4 on p.6-15'),
        noteAr: 'البند بيطلب ٢٠٠ مم على الأقل.',
        noteEn: 'The clause asks for at least 200 mm.',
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
            'النسب من 6-2-1-2-3 ص.6-6 على القطاع الفعلي، والقطاع T أو L بياخد '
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
          source: const SourceRef.method(
            'the engine refused this beam; the reason is in the note',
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
        value: _mpa(b.qU),
        limit: _mpa(b.qUmax),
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
