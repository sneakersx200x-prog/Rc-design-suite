import 'slab_engine.dart';
import 'k_limits.dart';
import 'stirrup_detail.dart';
import 'torsion_engine.dart';

// ---- beam flexure and shear, rectangular section (Beams rows 8..93) --------
// Transcribed: AN8 d = t - cov_b - d_bs - d_bb/2;
// AS8 As,min = MAX(bm_k1*sqrt(fcu)/fy, bm_k2/fy)*b*d  (bm_k1 0.225, bm_k2 1.1,
// Tables!C17/C18); AZ8 Mu,lim = K_lim*fcd*b*d_top^2/1e6;
// BL8 Q = MAX(Qu left, Qu right); BM8 qu = Q*1000/(b*d).
// Torsion is designed here now, not deferred: the block in lib/torsion_engine.dart
// carries the stress, the two limits, the closed stirrups and the extra
// longitudinal steel, each number with its source. A beam with no torsion takes
// exactly the path it took before, so no shear number moves.
//
// Boundaries, stated rather than approximated: the T-section flange branch of
// AT8 needs the effective flange width and is not migrated.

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
    this.linkBarLength,
    this.stirrupKg,
    this.qUmax,
    this.tie,
    this.legs, [
    this.torsion,
  ]);
  final double dBottom, dTop, asMin, asPos, asNegLeft, asNegRight;
  final double muLimTop, q, qcu;
  final String qBoundary, asBoundary;
  final double sSupport, sCalc, sMax, asv, asvReq, count, stirrupKg;

  /// The developed length of ONE stirrup bar: the perimeter of the link plus
  /// its two hooks, in metres. It is not a development length and it has no
  /// anchorage meaning; it is only ever multiplied by the count and the bar
  /// weight. Named for what it is so nothing downstream can read it as Ld.
  final double linkBarLength;

  /// Eq 4-27: the ceiling on the shear stress a section may carry at all,
  /// MIN(0.70 sqrt(fcu/gamma_c), 4.4) N/mm2. Above it the concrete itself is
  /// the failure and no stirrup spacing saves the section, so the design stops
  /// instead of printing an s under a green tick.
  final double qUmax;

  /// The closed tie as a detail: the same object the column screen draws, and
  /// the same one [linkBarLength] and [stirrupKg] are read off, so the drawing
  /// and the weight cannot disagree.
  final StirrupDetail tie;

  /// How many legs the tie has. The closed tie is the outer two; a four-legged
  /// tie has inner legs whose steel CF8 does not carry, and the detail says so
  /// rather than adding a weight his sheet does not have.
  final double legs;

  /// The torsion design for this section, when the beam carries torsion. Null
  /// for a beam with none, and then every number above is the shear-only one.
  final TorsionDesign? torsion;

  bool get shearOk => q <= qcu;
  bool get sectionOk => q <= qUmax;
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
  TorsionType? torsionType,
  double torsionStirrupBar = 0,
  double torsionLongBarMm = 16,
  double hollowWallMm = 0,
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
  // Eq 4-27, p.4-21, and the same cell the sheet uses: Inputs!C185 =
  // MIN(0.7*SQRT(fcu/gam_c),4.4), gam_c = 1.5, which gives 3.130 at fcu 30.
  final qUmax = minOf2(0.70 * sqrtOf(fcu / 1.5), 4.4);
  if (q > qUmax) {
    // The section is too small in shear. Everything downstream of this point
    // assumes the concrete can carry what is left of the stress, so none of it
    // is computed: no s, no count, no weight, no PASS.
    return BeamResult(
      dB,
      dT,
      asMin,
      asPosFlex > asMin ? asPosFlex : asMin,
      flexureAs(muNegLeft, dT, fcd, fyd, b: width),
      flexureAs(muNegRight, dT, fcd, fyd, b: width),
      kKlimFor(fy) * fcd * width * dT * dT / 1e6,
      q,
      qcu,
      'FAIL | qu ${q.toStringAsFixed(2)} > q_umax ${qUmax.toStringAsFixed(2)} N/mm2 '
          '(ratio ${(q / qUmax).toStringAsFixed(2)}, Eq 4-27): the section is too small in shear',
      'no s: stirrups cannot carry a stress over q_umax, so no spacing is given',
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      qUmax,
      // No tie is cut for a section that cannot be designed: the count is zero
      // and the drawing has nothing to show. The legs are still carried.
      StirrupDetail.of(
        bMm: width,
        hMm: depth,
        coverMm: cover,
        diaMm: stirrupBar,
        barDiaMm: bottomBar,
        spacingMidMm: 0,
        spacingEndMm: 0,
        count: 0,
        innerTieCount: 0,
      ),
      stirrupLegs,
    );
  }
  final asv = stirrupLegs * 3.141592653589793 * stirrupBar * stirrupBar / 4;
  final fyds = fys / 1.15;
  // BO8, long-span branch: the denominator is MAX(0.001, 0.4/MIN(fys,420),
  // stir_min/MIN(fys,420)); the third term cannot govern for any stir_min the
  // workbook carries, so it is named here and left out of the arithmetic.
  final den = maxOf2(0.001, 0.4 / (fys < 420 ? fys : 420));
  // The sheet's BO8 is MIN(200, s_max, IF(DH>0,DB/8,9999), n_leg*BN/(T*...)),
  // where s_max is the named range جداول Tables!C32 = 200. The two 200s are
  // the clause limit and the table value, not a copy-paste: named here so they
  // cannot drift apart the way two bare 200s would.
  const sMaxClause = 200.0;
  const sMaxTable = 200.0; // جداول Tables!C32, s_max
  final sMax = minOf4(sMaxClause, sMaxTable, asv / (width * den), 9999);
  final sReq = q > qcu ? asv * fyds / ((q - qcu) * width) : 9999.0;
  final shearSpacing = maxOf2(50, sReq < sMax ? sReq : sMax);
  // Torsion, when the beam has any. The type is the caller's: an unnamed type
  // comes back as a refusal, never as a default.
  final torsion = torsionKnm > 0 || torsionType != null
      ? designTorsion(
          TorsionInputs(
            widthMm: width,
            depthMm: depth,
            effectiveDepthMm: dB,
            coverMm: cover,
            stirrupMm: stirrup,
            fcu: fcu,
            fy: fy,
            fys: fys,
            torsionKNm: torsionKnm,
            shearStressMpa: q,
            shearConcreteMpa: qcu,
            type: torsionType,
            hollowWallThicknessMm: hollowWallMm,
            longBarMm: torsionLongBarMm,
            stirrupBarMm: torsionStirrupBar > 0
                ? torsionStirrupBar
                : stirrupBar,
            // The torsion steel is counted over the span the row was given, so
            // the row carries a count and a weight, not only an area.
            regionLengthM: clearSpanM,
          ),
        )
      : null;
  // The stirrup spacing has to satisfy the shear and the torsion together, so
  // it is the closer of the two, and the number printed is that one.
  final torsionSpacing = torsion?.steel?.spacingMm ?? double.infinity;
  final sSupport = torsionKnm > 0
      ? (torsion?.steel == null
            ? 0.0
            : maxOf2(
                50,
                shearSpacing < torsionSpacing ? shearSpacing : torsionSpacing,
              ))
      : shearSpacing;
  final asvReq = sSupport > 0 ? (q - qcu) * width * sSupport / fyds : 0.0;
  // BU8/BV8/CF8: count, link bar length, weight. BT8's shear-driven term needs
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
  final linkBarLength = tie.cutLengthM;
  final stirrupKg = tie.outerKg;
  return BeamResult(
    dB,
    dT,
    asMin,
    asPosFlex > asMin ? asPosFlex : asMin,
    flexureAs(muNegLeft, dT, fcd, fyd, b: width),
    flexureAs(muNegRight, dT, fcd, fyd, b: width),
    kKlimFor(fy) * fcd * width * dT * dT / 1e6,
    q,
    qcu,
    q <= qcu ? 'PASS | qu ≤ q_cu (Eq 4-29)' : 'FAIL | qu > q_cu (Eq 4-29)',
    torsionKnm > 0
        ? '${torsion!.verdict} | torsion ${torsion.torsionAppliedKNm.toStringAsFixed(2)} kN.m: '
              '${torsion.reason}'
        : 's عند الركيزة | s at support ${sSupport.toStringAsFixed(0)} mm, '
              'max ${sMax.toStringAsFixed(0)} mm, shear only (DH = 0, no torsion)',
    sSupport,
    sReq,
    sMax,
    asv,
    asvReq,
    count,
    linkBarLength,
    stirrupKg,
    qUmax,
    tie,
    stirrupLegs,
    torsion,
  );
}
