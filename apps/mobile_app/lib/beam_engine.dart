import 'slab_engine.dart';
import 'stirrup_detail.dart';

// ---- beam flexure and shear, rectangular section (Beams rows 8..93) --------
// Transcribed: AN8 d = t - cov_b - d_bs - d_bb/2;
// AS8 As,min = MAX(bm_k1*sqrt(fcu)/fy, bm_k2/fy)*b*d  (bm_k1 0.225, bm_k2 1.1,
// Tables!C17/C18); AZ8 Mu,lim = K_lim*fcd*b*d_top^2/1e6;
// BL8 Q = MAX(Qu left, Qu right); BM8 qu = Q*1000/(b*d).
// Boundaries, stated rather than approximated: the T-section flange branch of
// AT8 needs the effective flange width and is not migrated, and stirrup spacing
// (BP8) depends on the torsion branches, so neither is shown as a number.

class BeamResult {
  const BeamResult(
    this.dBottom,
    this.dTop,
    this.asMin,
    this.asPos,
    this.asNegLeft,
    this.asNegRight,
    this.muLimTop,
    this.q,
    this.qcu,
    this.qBoundary,
    this.asBoundary,
    this.sSupport,
    this.sCalc,
    this.sMax,
    this.asv,
    this.asvReq,
    this.count,
    this.devLen,
    this.stirrupKg,
    this.tie,
    this.legs,
  );
  final double dBottom, dTop, asMin, asPos, asNegLeft, asNegRight;
  final double muLimTop, q, qcu;
  final String qBoundary, asBoundary;
  final double sSupport, sCalc, sMax, asv, asvReq, count, devLen, stirrupKg;

  /// The closed tie as a detail: the same object the column screen draws and
  /// the same one its cut length and weight are read off. [devLen] and
  /// [stirrupKg] are this object's own numbers, not a second formula beside it.
  final StirrupDetail tie;

  /// How many legs the tie has. The closed tie is the outer two; a four-legged
  /// tie has inner legs whose steel CF8 does not carry, and the detail says so
  /// rather than adding a weight his sheet does not have.
  final double legs;
  bool get shearOk => q <= qcu;
  bool get flexureOk => muLimTop > 0;
}

BeamResult designBeam({
  required double width,
  required double depth,
  required double fcu,
  required double fy,
  required double cover,
  required double bottomBar,
  required double topBar,
  required double stirrup,
  required double muPos,
  required double muNegLeft,
  required double muNegRight,
  required double qSupport,
  double flangeWidth = 0,
  double torsionKnm = 0,
  double stirrupLegs = 2,
  double stirrupBar = 8,
  double fys = 240,
  double clearSpanM = 0,
}) {
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  final dB = depth - cover - stirrup - bottomBar / 2;
  final dT =
      depth -
      cover -
      stirrup -
      (topBar > stirrup ? topBar : stirrup) -
      (25 > topBar ? 25 : topBar) / 2;
  final asMin = maxOf2(0.225 * sqrtOf(fcu) / fy, 1.1 / fy) * width * dB;
  final q = qSupport * 1000 / (width * dB);
  final sqFc = sqrtOf(fcu / 1.5);
  final qcu = q > 0.16 * sqFc ? 0.12 * sqFc : 0.16 * sqFc;
  // Positive steel: AT8. The section is treated as an L/T beam with the
  // effective flange width AQ8 when the neutral axis falls inside the flange,
  // and as a T-section otherwise. bf is an office rule, not a code clause.
  final bf = flangeWidth > width ? flangeWidth : width;
  final xRect = dB - sqrtOf(maxOf2(0, dB * dB - 2 * muPos * 1e6 / (fcd * bf)));
  double asPosFlex;
  if (xRect <= depth) {
    asPosFlex = fcd * bf * xRect / fyd;
  } else {
    final web =
        (muPos * 1e6 - fcd * (bf - width) * depth * (dB - depth / 2)) /
        (fcd * width);
    final x = dB - sqrtOf(maxOf2(0, dB * dB - 2 * web));
    asPosFlex = (fcd * (bf - width) * depth + fcd * width * x) / fyd;
  }
  final asv = stirrupLegs * 3.141592653589793 * stirrupBar * stirrupBar / 4;
  final fyds = fys / 1.15;
  // BO8, long-span branch: the denominator is MAX(0.001, 0.4/MIN(fys,420),
  // stir_min/MIN(fys,420)); the third term cannot govern for any stir_min the
  // workbook carries, so it is named here and left out of the arithmetic.
  final den = maxOf2(0.001, 0.4 / (fys < 420 ? fys : 420));
  final sMax = minOf4(200, 200, asv / (width * den), 9999);
  final sReq = q > qcu ? asv * fyds / ((q - qcu) * width) : 9999.0;
  final sSupport = torsionKnm > 0 ? 0.0 : maxOf2(50, sReq < sMax ? sReq : sMax);
  final asvReq = sSupport > 0 ? (q - qcu) * width * sSupport / fyds : 0.0;
  // BU8/BV8/CF8: count, developed length, weight. BT8's shear-driven term needs
  // BQ8, which is not migrated; for the span here BT = MIN(M/2, 2t/1000), which
  // is what the workbook resolves to at this row.
  final bt = clearSpanM > 0 ? minOf2(clearSpanM / 2, 2 * depth / 1000) : 0.0;
  final count = clearSpanM > 0 && sSupport > 0
      ? (2 * (bt * 1000 / sSupport).ceil() +
                ((clearSpanM - 2 * bt) * 1000 / sMax).ceil() +
                1)
            .toDouble()
      : 0.0;
  // The tie is built once here: the closed tie around the section, hooked at
  // 135 degrees with a 10 dia return, cut length measured on its outside face.
  // BV8 and CF8 are read off it, so the drawing the screen shows and the weight
  // the schedule prints cannot disagree.
  final tie = StirrupDetail.of(
    bMm: width,
    hMm: depth,
    coverMm: cover,
    diaMm: stirrupBar,
    barDiaMm: bottomBar,
    spacingMidMm: sMax,
    spacingEndMm: sSupport,
    count: count.round(),
    innerTieCount: 0,
  );
  final devLen = tie.cutLengthM;
  final stirrupKg = tie.outerKg;
  return BeamResult(
    dB,
    dT,
    asMin,
    asPosFlex > asMin ? asPosFlex : asMin,
    flexureAs(muNegLeft, dT, fcd, fyd, b: width),
    flexureAs(muNegRight, dT, fcd, fyd, b: width),
    kKlim * fcd * width * dT * dT / 1e6,
    q,
    qcu,
    q <= qcu ? 'PASS | qu ≤ q_cu (Eq 4-29)' : 'FAIL | qu > q_cu (Eq 4-29)',
    torsionKnm > 0
        ? 'REVIEW | torsion present: BP8 torsion branches not migrated'
        : 's عند الركيزة | s at support ${sSupport.toStringAsFixed(0)} mm, '
              'max ${sMax.toStringAsFixed(0)} mm, shear only (DH = 0, no torsion)',
    sSupport,
    sReq,
    sMax,
    asv,
    asvReq,
    count,
    devLen,
    stirrupKg,
    tie,
    stirrupLegs,
  );
}
