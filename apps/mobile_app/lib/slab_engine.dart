import 'k_limits.dart';
import 'slab_thickness_path.dart'
    show
        kMinThicknessDynamicMm,
        kMinThicknessStaticMm,
        kOneWaySpanDepthDivisor,
        kSpanDepthDivisor;
import 'slab_deflection_verdict.dart';
import 'slab_thickness_verdict.dart';
// The deflection waiver of Table 4-10, so the two paths read one function.
import 'layout_engine.dart' show deflectionWaiver;

// One-way solid slab: per-panel design, transcribed from Slabs rows 24..59.
//
// Coefficients, all from جداول Tables:
//   oc_p0/1/2 = 8/10/12   positive moment denominator by end continuity
//   oc_n1/n2  = 10/12     negative moment denominator
//   oc_ne     = 24        free (non-continuous) edge
//   sl_kpos   = 1.25, sl_red = 0.75   two-way only, not used here
//   K_lim     = 0.223232  Loads!C17, = ad_lim*(1-ad_lim/2)
// Flexure follows AG24: x = d - sqrt(d^2 - 2*M*1e6/(fcd*b)), As = fcd*b*x/fyd.
// Shear follows AN/AO/AW: q = Q*1000/(b*d), q_cu = 0.16*sqrt(fcu/gamma_c).
// The limit printed is the limit the check used, in the failing case too: a
// section that exceeds 0.16 used to be reported against 0.12, which made the
// comparison on the page worse than the clause's own limit.

const List<double> kOcPos = [8, 10, 12];
const List<double> kOcNeg = [0, 10, 12];
const double kOcNe = 24;

/// The minimum thickness of a solid slab, from the two clauses that set one.
///
/// One-way, cl. 6-2-1-2-1 item 2, p. 6-4: L/30 simply supported, L/35 continuous one
/// end, L/40 continuous both ends, on the effective span L, and never under the
/// absolute minimum of that clause - 80 mm for a slab cast in place under
/// static loads, 120 mm under dynamic or moving loads.
///
/// Two-way, cl. 6-2-1-3-2, pp. 6-7 and 6-8: a/35, a/40, a/45 by end continuity
/// on the effective short span a, required «بأية حال» - in any case. The clause
/// gives no second floor of its own, so the absolute minimum above stands in as
/// the floor for a two-way panel too, and [floorIsFromOneWayClause] says so
/// rather than letting a reader believe the two-way page stated it.
class SlabMinThickness {
  const SlabMinThickness({
    required this.requiredMm,
    required this.ratioMm,
    required this.absoluteMm,
    required this.twoWay,
    required this.continuity,
  });

  /// The governing value: the span/depth ratio, or the absolute minimum when
  /// that is larger.
  final double requiredMm;

  /// The span/depth value alone, before the absolute minimum is applied.
  final double ratioMm;

  /// The absolute minimum applied: 80 mm static, 120 mm dynamic.
  final double absoluteMm;

  final bool twoWay;

  /// 0 simply supported, 1 one end continuous, 2 both ends continuous.
  final int continuity;

  bool get floorGoverns => absoluteMm >= ratioMm - 1e-9;

  /// True when the floor came from cl. 6-2-1-2-1 on a two-way panel, i.e. the
  /// two-way page gave no floor and another clause's number is standing in.
  bool get floorIsFromOneWayClause => twoWay;

  String get clause => twoWay ? '6-2-1-3-2' : '6-2-1-2-1 item 2';
  String get page => twoWay ? '6-7, 6-8' : '6-4';

  /// The divisor behind the ratio, printed so the number can be checked.
  double get divisor => twoWay
      ? kSpanDepthDivisor[continuity.clamp(0, 2)]
      : kOneWaySpanDepthDivisor[continuity.clamp(0, 2)];

  bool passes(double thicknessMm) => thicknessMm + 1e-9 >= requiredMm;

  /// The verdict line, in the same shape the other checks print: PASS or FAIL,
  /// the thickness against the required one, then where the requirement came
  /// from. A failing row names the required thickness, never only the fact of
  /// the failure.
  String verdict(double thicknessMm) {
    final t = thicknessMm.toStringAsFixed(0);
    final req = requiredMm.toStringAsFixed(0);
    final head = passes(thicknessMm)
        ? 'PASS  t = $t ≥ $req mm'
        : 'FAIL  t = $t < $req mm required';
    final basis = floorGoverns
        ? 'the absolute minimum of cl. $clause, p $page'
        : '${twoWay ? 'a' : 'L'}/${divisor.toStringAsFixed(0)}, cl. $clause, p $page';
    return '$head  ($basis)'.trimRight();
  }
}

/// The minimum thickness of a solid slab panel: [spanMm] is the effective span
/// for a one-way panel and the effective short span for a two-way one.
///
/// Solid slabs only. A ribbed slab's rib is cl. 6-2-1-3-1, with its own depth
/// (L/10) and its own topping limits: a rib is a different element, and neither
/// clause is a substitute for the other. Nothing here returns span/10.
SlabMinThickness slabMinThickness({
  required double spanMm,
  required int continuity,
  bool twoWay = false,
  bool dynamicLoads = false,
}) {
  final c = continuity.clamp(0, 2);
  final absolute = dynamicLoads
      ? kMinThicknessDynamicMm
      : kMinThicknessStaticMm;
  if (spanMm <= 0) {
    return SlabMinThickness(
      requiredMm: absolute,
      ratioMm: 0,
      absoluteMm: absolute,
      twoWay: twoWay,
      continuity: c,
    );
  }
  final ratioMm = twoWay
      ? spanMm / kSpanDepthDivisor[c]
      : spanMm / kOneWaySpanDepthDivisor[c];
  return SlabMinThickness(
    requiredMm: ratioMm < absolute ? absolute : ratioMm,
    ratioMm: ratioMm,
    absoluteMm: absolute,
    twoWay: twoWay,
    continuity: c,
  );
}

class PanelResult {
  const PanelResult({
    required this.fcu,
    required this.spanM,
    required this.ratio,
    required this.applicable,
    required this.note,
    required this.mPos,
    required this.mNeg,
    required this.asPos,
    required this.asNeg,
    required this.asMinPerMetreMm2,
    required this.muLim,
    required this.q,
    required this.qcu,
    required this.minThickness,
    required this.thickness,
    this.waiverApplies = false,
    this.waiverRequiredMm = 0,
    this.waiverReason = '',
  });

  /// The grade this panel was designed on, so the schedule that turns it into
  /// bars cuts them on the grade the design used. It used to be a parameter of
  /// the schedule with a 30 default, and a panel on 25 was scheduled on 30.
  final double fcu;
  final double spanM;
  final double ratio;
  final bool applicable;
  final String note;
  final double mPos;
  final double mNeg;
  final double asPos;
  final double asNeg;

  /// The minimum steel the floor asks for, per metre, so a test can assert the
  /// floor itself rather than reading it off a panel whose flexure steel
  /// happens to be larger.
  final double asMinPerMetreMm2;
  final double muLim;
  final double q;
  final double qcu;

  /// The minimum thickness this panel's span and continuity require, whether or
  /// not the panel is one this engine designs. A two-way panel is refused a
  /// design, not a thickness check: a 60 mm slab is under the code's minimum in
  /// either direction, and saying so costs nothing.
  final SlabMinThickness minThickness;

  /// The thickness that was entered.
  final double thickness;

  bool get flexureOk => mPos <= muLim;
  bool get shearOk => q <= qcu;

  /// False when the entered thickness is under the minimum. The panel used to
  /// pass this without a check: a 60 mm slab came back with its moments, its
  /// steel and no word about the section being under the code's floor.
  bool get thicknessOk => slabThicknessVerdict(
    thicknessMm: thickness,
    requiredMm: minThickness.requiredMm,
    clause: 'cl. 6-2-1-2-1 and the span/depth rule that set it',
  ).meets;

  /// The thickness verdict, naming the required thickness when it fails.
  /// Why the Table 4-10 waiver does not apply, in the words the waiver itself
  /// gave, so the deflection line names the condition instead of saying "no".
  final String waiverReason;

  /// Is this panel's deflection controlled? The waiver holding is not the same
  /// question: a panel outside it needs the calculation, and until that runs
  /// the panel is PARTIAL with the failing condition named. The rule is in
  /// slab_deflection_verdict.dart, one place for every element.
  SlabDeflectionVerdict get deflectionVerdict => slabDeflectionVerdict(
    thicknessMm: thickness,
    requiredMm: minThickness.requiredMm,
    requiredBasis: 'cl. ${minThickness.clause}, p ${minThickness.page}',
    exemptionApplies: waiverApplies,
    // The reason is the waiver's own words, which name the condition that did
    // not hold (the span, the live load, fy, the element's use). Only when the
    // waiver covered the panel and the thickness fell short is there nothing to
    // quote, and then the line names the two numbers instead of a general
    // sentence.
    exemptionReason: waiverApplies
        ? 'the thickness ${thickness.toStringAsFixed(0)} mm is under the '
              '${waiverRequiredMm.toStringAsFixed(0)} mm the Table 4-10 '
              'exemption requires'
        : (waiverReason.isEmpty
              ? 'the Table 4-10 exemption does not cover this panel, and no '
                    'condition was named'
              : waiverReason),
  );

  bool get deflectionOk => deflectionVerdict.ok;

  String get deflectionLine => deflectionVerdict.line;

  /// Table 4-10's waiver, computed by the same function the layout engine
  /// uses: true when the slab is thick enough to skip the deflection
  /// calculation, and the thickness that would earn it.
  final bool waiverApplies;
  final double waiverRequiredMm;

  String get thicknessVerdict {
    final base = minThickness.verdict(thickness);
    if (waiverApplies) {
      return '$base  ·  Table 4-10 lets the deflection calculation be skipped at '
          '${waiverRequiredMm.toStringAsFixed(0)} mm';
    }
    return '$base  ·  the deflection calculation is not waived: Table 4-10 '
        'would need ${waiverRequiredMm.toStringAsFixed(0)} mm';
  }
}

double flexureAs(
  double momentKnm,
  double d,
  double fcd,
  double fyd, {
  double b = 1000,
}) {
  if (momentKnm <= 0) return 0;
  final disc = d * d - 2 * momentKnm * 1e6 / (fcd * b);
  if (disc <= 0) return double.infinity;
  final x = d - sqrtOf(disc);
  return fcd * b * x / fyd;
}

double sqrtOf(double v) {
  if (v <= 0) return 0;
  var g = v > 1 ? v / 2 : 1.0;
  for (var i = 0; i < 60; i++) {
    final n = 0.5 * (g + v / g);
    if ((n - g).abs() < 1e-12) return n;
    g = n;
  }
  return g;
}

/// Designs one panel. [continuity] is 0 simply supported, 1 one end
/// continuous, 2 both ends continuous, matching the sheet's R column.
///
/// The minimum thickness of the panel's span and continuity is computed for
/// every panel, one-way or two-way, and carried on the result. A panel under
/// that minimum is a failing verdict, not a design with a small note beside it:
/// the section is under the code's floor whatever its steel works out to.
PanelResult designOneWayPanel({
  required double spanM,
  required double otherSpanM,
  required double wu,
  required double fcu,
  required double fy,
  required double thickness,
  required double cover,
  required double barDiameter,
  required int continuity,
  bool dynamicLoads = false,
}) {
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  final d = thickness - cover - barDiameter / 2;
  // The minimum-steel floor is a ratio of the gross concrete section, 1000 t
  // for a metre strip, not of d1: clause 6-2-1-2-3 names Ac. Both terms that
  // carry a ratio use the gross section; only the flexure steel uses d.
  final asMinPerMetreMm2 = maxOf4(
    0.6 * 1000 * thickness / fy,
    0.0015 * 1000 * thickness,
    0.6 * 1000 * thickness / fy,
    _rhoS(fy, fcu) * 1000 * thickness,
  );
  final ratio = otherSpanM <= 0
      ? 0.0
      : (otherSpanM > spanM ? otherSpanM / spanM : spanM / otherSpanM);
  final twoWay = ratio < 2;
  final minThickness = slabMinThickness(
    spanMm: spanM * 1000,
    continuity: continuity,
    twoWay: twoWay,
    dynamicLoads: dynamicLoads,
  );
  // cl. 6-2-1-2-1 item 1: the deflection calculation may be skipped when the
  // slab is at least as thick as Table 4-10 says. The layout engine has had
  // this since the table was read; this path had nothing, so the same slab got
  // a verdict from one engine that the other never computed. One function now,
  // called from both.
  final waiver = deflectionWaiver(
    shortSpanM: spanM,
    fyMpa: fy,
    shortContinuity: continuity,
  );
  if (twoWay) {
    return PanelResult(
      fcu: fcu,
      spanM: spanM,
      ratio: ratio,
      applicable: false,
      note:
          'لوح اتجاهين | two-way panel (L/S < 2): outside this module. '
          'Thickness checked against a/${minThickness.divisor.toStringAsFixed(0)} '
          '(cl. ${minThickness.clause}, p ${minThickness.page}); '
          'the load distribution and the moments are not designed here.',
      mPos: 0,
      mNeg: 0,
      asPos: 0,
      asNeg: 0,
      asMinPerMetreMm2: 0,
      muLim: 0,
      q: 0,
      qcu: 0,
      minThickness: minThickness,
      waiverApplies: waiver.applies,
      waiverRequiredMm: waiver.requiredMm,
      waiverReason: waiver.reason,
      thickness: thickness,
    );
  }
  final c = continuity.clamp(0, 2);
  final mPos = wu * spanM * spanM / kOcPos[c];
  final mNeg = c == 0 ? 0.0 : wu * spanM * spanM / kOcNeg[c];
  final asPos = maxOf2(flexureAs(mPos, d, fcd, fyd), asMinPerMetreMm2);
  final asNeg = mNeg <= 0
      ? 0.0
      : maxOf2(flexureAs(mNeg, d, fcd, fyd), asMinPerMetreMm2);
  final muLim = kKlimFor(fy) * fcd * 1000 * d * d / 1e6;
  final q = wu * spanM / 2 * (c >= 1 ? 1.15 : 1.0);
  final qNmm = q * 1000 / (1000 * d);
  final sqFc = sqrtOf(fcu / 1.5);
  // 0.16 sqrt(fcu/gamma_c) is the limit, whether or not the demand passes it.
  // 0.12 is the beam value in this code and does not belong on a solid slab.
  final qcu = 0.16 * sqFc;
  return PanelResult(
    fcu: fcu,
    spanM: spanM,
    ratio: ratio,
    applicable: true,
    note: '',
    mPos: mPos,
    mNeg: mNeg,
    asPos: asPos,
    asNeg: asNeg,
    asMinPerMetreMm2: asMinPerMetreMm2,
    muLim: muLim,
    q: qNmm,
    qcu: qcu,
    minThickness: minThickness,
    // `applies` from the waiver means the table covers this slab, not that
    // this slab is thick enough for it: the comparison is here, once.
    waiverApplies: waiver.applies && thickness + 1e-9 >= waiver.requiredMm,
    waiverRequiredMm: waiver.requiredMm,
    waiverReason: waiver.reason,
    thickness: thickness,
  );
}

/// The steel ratio of 6-2-1-2-3, as this engine reads it. Public so another
/// element (a rib) takes the same minimum instead of a second copy of the
/// formula: two copies drift, and the one that drifts is the one nobody reads.
double rhoSFor(double fy, double fcu) => _rhoS(fy, fcu);

double _rhoS(double fy, double fcu) {
  final base = 0.6 / fy;
  if (fy <= 280) return base;
  final v = 0.0015 + 0.00003 * ((fcu - 30).clamp(0.0, 10.0));
  return base > v ? base : v;
}

double maxOf2(double a, double b) => a > b ? a : b;
double minOf2(double a, double b) => a < b ? a : b;
double minOf4(double a, double b, double c, double d) {
  var m = a;
  for (final v in [b, c, d]) {
    if (v < m) m = v;
  }
  return m;
}

double maxOf4(double a, double b, double c, double d) {
  var m = a;
  for (final v in [b, c, d]) {
    if (v > m) m = v;
  }
  return m;
}

enum Verification {
  codeVerified('CODE-VERIFIED'),

  /// A definition, not a check: effective depth is h - cover - bar/2 by
  /// definition, so calling it verified or unverified would be noise. It
  /// neither raises nor lowers a verdict.
  definition('DEFINITION'),
  arithmeticOnly('ARITHMETIC ONLY'),
  review('REVIEW'),
  invalid('INVALID INPUT');

  const Verification(this.label);
  final String label;
}

class Computed {
  const Computed(
    this.label,
    this.value,
    this.unit,
    this.formula,
    this.state,
    this.note,
  );
  final String label;
  final String value;
  final String unit;
  final String formula;
  final Verification state;
  final String note;
}

class SlabInputs {
  const SlabInputs({
    required this.fcu,
    required this.fy,
    required this.cover,
    required this.barDiameter,
    required this.thickness,
    this.durabilityCoverMm,
  });
  final double fcu;
  final double fy;
  final double cover;
  final double barDiameter;
  final double thickness;

  /// The durability cover from the project's cover card (Tables 2-1 to 2-3 for
  /// its exposure class). Null when the project has not set one, which is not
  /// the same as zero: the workbook's cov_s is MAX(durability, fire), and a MAX
  /// with a missing leg cannot be taken. The sheet says so instead of pretending
  /// the fire value is the answer.
  final double? durabilityCoverMm;

  /// Fire period carried from the workbook (Inputs!C1877 = 2 h). Not an input
  /// on this screen yet, and stated on screen rather than hidden.
  static const double firePeriodHours = 2.0;

  /// Slab type 1 and aggregate 2, the workbook's current selection
  /// (Inputs!D1877 = 1, E1877 = 2).
  static const int slabType = 1;
  static const int aggregateType = 2;

  bool get isValid =>
      fcu > 0 && fy > 0 && cover >= 0 && barDiameter > 0 && thickness > 0;

  /// Effective depth, mm.
  double get d => thickness - cover - barDiameter / 2;

  /// The sheet's d_u1: effective depth less one bar diameter, mm.
  double get d1 => d - barDiameter;

  /// Fire band index used by the cover table: 1, 1.5, 2, 3, 4 -> 1..5.
  ///
  /// Null, not 0, for a fire period the table does not carry: 0 is not a band,
  /// and a band of 0 would have read the first row of the table - a 20 mm cover
  /// - for a fire period nobody looked up. The caller refuses on null.
  int? get _fireBand {
    switch (firePeriodHours) {
      case 1:
        return 1;
      case 1.5:
        return 2;
      case 2:
        return 3;
      case 3:
        return 4;
      case 4:
        return 5;
      default:
        return null;
    }
  }

  /// Required cover for the fire period, mm (Inputs!C1886).
  /// Returns null when the chain cannot resolve, which the screen shows as
  /// REVIEW rather than as a pass.
  double? get requiredCover {
    const type1Aggregate1 = [20.0, 25.0, 30.0, 40.0, 50.0];
    const type1Aggregate2 = [20.0, 20.0, 25.0, 30.0, 40.0];
    final band = _fireBand;
    if (band == null) return null;
    if (slabType == 1 && aggregateType == 2) return type1Aggregate2[band - 1];
    if (slabType == 1 && aggregateType == 1) return type1Aggregate1[band - 1];
    return null; // slab type 2 table not transcribed yet
  }

  /// The cover the sheet must be built to: the greater of the durability value
  /// and the fire value, as the workbook's cov_s = MAX(durability, fire) does.
  /// Null when either leg is unknown, because the greater of a number and an
  /// unknown is not a number.
  double? get governingCover {
    final fire = requiredCover;
    final durab = durabilityCoverMm;
    if (fire == null || durab == null || durab <= 0) return null;
    return fire > durab ? fire : durab;
  }

  /// The sheet's rho_s (Loads!C19), the fourth term of the minimum-steel MAX.
  /// The fy <= 280 branch uses sl_pm, which is not transcribed, so that branch
  /// returns null and the screen says REVIEW.
  double? get rhoS {
    const slPh = 0.0015;
    final base = 0.6 / fy;
    if (fy <= 280) return null;
    final variable = slPh + 0.00003 * ((fcu - 30).clamp(0.0, 10.0));
    return base > variable ? base : variable;
  }

  double? get asMinPerMetreMm2 {
    final rho = rhoS;
    if (rho == null) return null;
    const slK = 0.6;
    // Gross section, not d1: 6-2-1-2-3 states the ratios against Ac.
    final terms = <double>[
      0.6 * 1000 * thickness / fy,
      0.0015 * 1000 * thickness,
      slK * 1000 * thickness / fy,
      rho * 1000 * thickness,
    ];
    return terms.reduce((a, b) => a > b ? a : b);
  }

  List<Computed> get results {
    if (!isValid) {
      return const [
        Computed(
          'Inputs',
          '',
          '',
          '',
          Verification.invalid,
          'كل القيم لازم تكون أكبر من صفر | every value must be greater than zero',
        ),
      ];
    }
    final covReq = requiredCover;
    final as = asMinPerMetreMm2;
    return [
      Computed(
        'العمق الفعال | Effective depth d',
        d.toStringAsFixed(1),
        'mm',
        'd = t - cover - db/2',
        Verification.definition,
        'Slabs!I17',
      ),
      Computed(
        'العمق d1 لمعادلة الحد الأدنى | d1 for minimum steel',
        d1.toStringAsFixed(1),
        'mm',
        'd1 = d - db',
        Verification.definition,
        'Slabs!I18',
      ),
      Computed(
        'الحد الأدنى للتسليح | Minimum steel As,min',
        as == null ? '—' : as.toStringAsFixed(1),
        'mm²/m',
        'MAX(0.6·1000·t/fy, 0.0015·1000·t, sl_k·1000·t, rho_s·1000·t)',
        // The clause is cited, and the row stays REVIEW: two points of the rule
        // are not applied as written. Saying CODE-VERIFIED here would claim a
        // rule the app does not follow.
        as == null ? Verification.review : Verification.review,
        as == null
            ? 'فرع fy ≤ 280 غير منقول | the fy ≤ 280 branch of rho_s is not transcribed'
            : 'Slabs!I19; sl_k = Tables!C22, rho_s = Loads!C19; '
                  'cl 6-2-1-2-3 item 1, pp 6-6 to 6-7. REVIEW: the steel class is taken from fy rather '
                  'than from the steel type, which is open until the steel-type read lands. The area is '
                  'the actual concrete section Ac - 1000 t for a metre strip - as the clause states it.',
      ),
      Computed(
        'الغطاء المطلوب لفترة الحريق | Required cover, ${firePeriodHours.toStringAsFixed(firePeriodHours == firePeriodHours.roundToDouble() ? 0 : 1)} h',
        covReq == null ? '—' : covReq.toStringAsFixed(0),
        'mm',
        'CHOOSE(fire band, 20,25,30,40,50)',
        covReq == null ? Verification.review : Verification.codeVerified,
        covReq == null
            ? 'السلسلة لم تحل | the cover chain did not resolve'
            : 'Inputs!C1886; cl 2-4-4-3-2-1, Table 2-25, pp 2-38 and 2-39. The prose on 2-38 says 30 mm '
                  'gives two hours while the table gives 25 mm for carbonate aggregate at 2 h; the table is '
                  'the operative one.',
      ),
      Computed(
        'الغطاء المطلوب للدوام | Required cover, durability',
        durabilityCoverMm == null || durabilityCoverMm! <= 0
            ? '—'
            : durabilityCoverMm!.toStringAsFixed(0),
        'mm',
        durabilityCoverMm == null || durabilityCoverMm! <= 0
            ? 'not set in this project'
            : 'Tables 2-1 to 2-3 for the exposure class; the cover card holds it',
        durabilityCoverMm == null || durabilityCoverMm! <= 0
            ? Verification.review
            : Verification.codeVerified,
        durabilityCoverMm == null || durabilityCoverMm! <= 0
            ? 'الغطاء للدوام غير محدد في المشروع، فمقارنة الغطاء بالحد الأكبر بين الدوام والحريق مش ممكنة | the durability cover is not set in this project, so the cover cannot be compared against the greater of durability and fire'
            : 'cov_s = MAX(durability, fire), cl 2-4-4-3-2-1',
      ),
      Computed(
        'حكم الغطاء | Cover verdict',
        governingCover == null
            ? 'REVIEW'
            : (cover >= governingCover!
                  ? 'PASS'
                  : 'FAIL  $cover < ${governingCover!.toStringAsFixed(0)}'),
        '',
        governingCover == null
            ? 'cover ≥ MAX(durability, fire), one leg unknown'
            : 'cover ≥ MAX(durability, fire)',
        governingCover == null
            ? Verification.review
            : Verification.codeVerified,
        governingCover == null
            ? 'حكم الغطاء موقوف: الغطاء للدوام غير محدد | the cover verdict is held open because the durability cover is not set'
            : 'Slabs!M13; the comparison is cover against the greater of Tables 2-1 to 2-3 and Table 2-25, cl 2-4-4-3-2-1',
      ),
    ];
  }
}
