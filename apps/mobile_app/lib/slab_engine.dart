// ---------------------------------------------------------------------------
// One-way solid slab: per-panel design, transcribed from Slabs rows 24..59.
//
// Coefficients, all from جداول Tables:
//   oc_p0/1/2 = 8/10/12   positive moment denominator by end continuity
//   oc_n1/n2  = 10/12     negative moment denominator
//   oc_ne     = 24        free (non-continuous) edge
//   sl_kpos   = 1.25, sl_red = 0.75   two-way only, not used here
//   K_lim     = 0.223232  Loads!C17, = ad_lim*(1-ad_lim/2)
// Flexure follows AG24: x = d - sqrt(d^2 - 2*M*1e6/(fcd*b)), As = fcd*b*x/fyd.
// Shear follows AN/AO/AW: q = Q*1000/(b*d), q_cu = 0.16*sqrt(fcu/gamma_c),
// halved to 0.12*sqrt(fcu/gamma_c) when q already exceeds it.

const List<double> kOcPos = [8, 10, 12];
const List<double> kOcNeg = [0, 10, 12];
const double kOcNe = 24;

/// K_lim, from the workbook's own chain rather than one frozen number.
///
/// Loads!C15 is a grade table (Table 4-1 with no redistribution, Table 4-2
/// with it), Loads!C16 = k_a x C15 with k_a = 0.8, and Loads!C17 =
/// ad_lim*(1 - ad_lim/2). At fy 400 with redistribution that is 0.8 x 0.32 =
/// 0.256 and 0.256 x 0.872 = 0.223232, the number this file used to hard-code;
/// at 420 it is 0.21725, at 600 0.19267, at 700 0.18000. The app has no
/// redistribution switch of its own, so it follows the sheet's live state,
/// which is redistribution on.
double kKlimFor(double fy, {bool redistribution = true}) {
  const grades = [240.0, 350.0, 400.0, 420.0, 500.0, 600.0, 700.0];
  const withRedistribution = [0.40, 0.35, 0.32, 0.31, 0.29, 0.27, 0.25];
  const without = [0.50, 0.45, 0.42, 0.41, 0.39, 0.36, 0.33];
  final table = redistribution ? withRedistribution : without;
  final f = fy.clamp(grades.first, grades.last);
  var cMaxOverD = table.last;
  for (var i = 0; i < grades.length - 1; i++) {
    if (f <= grades[i + 1]) {
      cMaxOverD =
          table[i] +
          (f - grades[i]) *
              (table[i + 1] - table[i]) /
              (grades[i + 1] - grades[i]);
      break;
    }
  }
  final d = 0.8 * cMaxOverD;
  return d * (1 - d / 2);
}

class PanelResult {
  const PanelResult({
    required this.spanM,
    required this.ratio,
    required this.applicable,
    required this.note,
    required this.mPos,
    required this.mNeg,
    required this.asPos,
    required this.asNeg,
    required this.muLim,
    required this.q,
    required this.qcu,
  });
  final double spanM;
  final double ratio;
  final bool applicable;
  final String note;
  final double mPos;
  final double mNeg;
  final double asPos;
  final double asNeg;
  final double muLim;
  final double q;
  final double qcu;

  bool get flexureOk => mPos <= muLim;
  bool get shearOk => q <= qcu;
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
}) {
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  final d = thickness - cover - barDiameter / 2;
  final asMin = maxOf4(
    0.6 * 1000 * (d - barDiameter) / fy,
    0.0015 * 1000 * thickness,
    0.6 * 1000 * (d - barDiameter) / fy,
    _rhoS(fy, fcu) * 1000 * thickness,
  );
  final ratio = otherSpanM <= 0
      ? 0.0
      : (otherSpanM > spanM ? otherSpanM / spanM : spanM / otherSpanM);
  if (ratio < 2) {
    return PanelResult(
      spanM: spanM,
      ratio: ratio,
      applicable: false,
      note: 'لوح اتجاهين | two-way panel (L/S < 2): outside this module',
      mPos: 0,
      mNeg: 0,
      asPos: 0,
      asNeg: 0,
      muLim: 0,
      q: 0,
      qcu: 0,
    );
  }
  final c = continuity.clamp(0, 2);
  final mPos = wu * spanM * spanM / kOcPos[c];
  final mNeg = c == 0 ? 0.0 : wu * spanM * spanM / kOcNeg[c];
  final asPos = maxOf2(flexureAs(mPos, d, fcd, fyd), asMin);
  final asNeg = mNeg <= 0 ? 0.0 : maxOf2(flexureAs(mNeg, d, fcd, fyd), asMin);
  final muLim = kKlimFor(fy) * fcd * 1000 * d * d / 1e6;
  final q = wu * spanM / 2 * (c >= 1 ? 1.15 : 1.0);
  final qNmm = q * 1000 / (1000 * d);
  final sqFc = sqrtOf(fcu / 1.5);
  final qcu = qNmm > 0.16 * sqFc ? 0.12 * sqFc : 0.16 * sqFc;
  return PanelResult(
    spanM: spanM,
    ratio: ratio,
    applicable: true,
    note: '',
    mPos: mPos,
    mNeg: mNeg,
    asPos: asPos,
    asNeg: asNeg,
    muLim: muLim,
    q: qNmm,
    qcu: qcu,
  );
}

double _rhoS(double fy, double fcu) {
  final base = 0.6 / fy;
  if (fy <= 280) return base;
  final v = 0.0015 + 0.003 * ((fcu - 30).clamp(0.0, 10.0));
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
  int get _fireBand {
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
        return 0;
    }
  }

  /// Required cover for the fire period, mm (Inputs!C1886).
  /// Returns null when the chain cannot resolve, which the screen shows as
  /// REVIEW rather than as a pass.
  double? get requiredCover {
    const type1Aggregate1 = [20.0, 25.0, 30.0, 40.0, 50.0];
    const type1Aggregate2 = [20.0, 20.0, 25.0, 30.0, 40.0];
    final band = _fireBand;
    if (band == 0) return null;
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
    final variable = slPh + 0.003 * ((fcu - 30).clamp(0.0, 10.0));
    return base > variable ? base : variable;
  }

  double? get asMin {
    final rho = rhoS;
    if (rho == null) return null;
    const slK = 0.6;
    final terms = <double>[
      0.6 * 1000 * d1 / fy,
      0.0015 * 1000 * thickness,
      slK * 1000 * d1 / fy,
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
    final as = asMin;
    return [
      Computed(
        'العمق الفعّال | Effective depth d',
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
        'MAX(0.6·1000·d1/fy, 0.0015·1000·t, sl_k·1000·d1/fy, rho_s·1000·t)',
        // The clause is cited, and the row stays REVIEW: two points of the rule
        // are not applied as written. Saying CODE-VERIFIED here would claim a
        // rule the app does not follow.
        as == null ? Verification.review : Verification.review,
        as == null
            ? 'فرع fy ≤ 280 غير منقول | the fy ≤ 280 branch of rho_s is not transcribed'
            : 'Slabs!I19; sl_k = Tables!C22, rho_s = Loads!C19; '
                  'cl 6-2-1-2-3 item 1, pp 6-6 to 6-7. REVIEW: the 0.6/fy term is applied to the effective '
                  'depth here, where the clause applies it to the concrete area Ac, and the steel class is '
                  'taken from fy rather than from the steel type. Both are open until the workbook fix lands.',
      ),
      Computed(
        'الغطاء المطلوب لفترة الحريق | Required cover, ${firePeriodHours.toStringAsFixed(firePeriodHours == firePeriodHours.roundToDouble() ? 0 : 1)} h',
        covReq == null ? '—' : covReq.toStringAsFixed(0),
        'mm',
        'CHOOSE(fire band, 20,25,30,40,50)',
        covReq == null ? Verification.review : Verification.codeVerified,
        covReq == null
            ? 'السلسلة لم تُحل | the cover chain did not resolve'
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
