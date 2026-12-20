// Pile cap engine, ported from the "كاب خوازيق Pile Cap" sheet of build311
// (sha256 28718e2cb740cd227f16c52ce693b3411db707fed2100665847ada485a4337fa).
//
// Every formula below is the sheet's own, cell by cell, and the test file holds
// the sheet's cached results as constants. Where the sheet does not compute
// something, this returns REVIEW with the reason instead of a number: the
// strut-and-tie stress limit has no clause in this print (cl 4-2-7-2 is absent,
// cl 6-7-4-4 sets no limit), so that block stays REVIEW and never passes.
//
// The steel is sized by the larger of the flexure and crack requirements
// (cl 4-3-2-2, Table 4-12, exposure class 2 gives w_max 0.2 mm). On the sample
// cap crack governs at 1.65 times the flexure steel, which is why 75 phi20 is
// the design and not the 46 flexure alone would ask for.

import 'dart:math' as math;

const double _es = 200000.0;

class PileCapInput {
  const PileCapInput({
    required this.b,
    required this.l,
    required this.t,
    required this.cover,
    required this.fcu,
    required this.fy,
    required this.gammaC,
    required this.gammaS,
    required this.colB,
    required this.colH,
    required this.colX,
    required this.colY,
    required this.pu,
    required this.mx,
    required this.my,
    required this.pileDia,
    required this.qAll,
    required this.pileCount,
    required this.pileX,
    required this.pileY,
    required this.barDia,
    required this.topDia,
    required this.exposureClass,
    required this.maxAggregate,
  });

  final double b, l, t, cover, fcu, fy, gammaC, gammaS;
  final double colB, colH, colX, colY, pu, mx, my;
  final double pileDia, qAll;
  final int pileCount;
  final List<double> pileX, pileY;
  final double barDia, topDia;
  final int exposureClass;
  final double maxAggregate;

  /// The sample cap in the sheet: 5.2 m square, 1.5 m thick, nine phi600 piles
  /// on a 9-grid, column 600 square at (1500, 1500).
  static PileCapInput sample() {
    const xs = [780.0, 2600.0, 4420.0, 780.0, 2600.0, 4420.0, 780.0, 2600.0, 4420.0];
    const ys = [780.0, 780.0, 780.0, 2600.0, 2600.0, 2600.0, 4420.0, 4420.0, 4420.0];
    return const PileCapInput(
      b: 5200,
      l: 5200,
      t: 1500,
      cover: 75,
      fcu: 30,
      fy: 400,
      gammaC: 1.5,
      gammaS: 1.15,
      colB: 600,
      colH: 600,
      colX: 1500,
      colY: 1500,
      pu: 6000,
      mx: 0,
      my: 0,
      pileDia: 600,
      qAll: 1500,
      pileCount: 9,
      pileX: xs,
      pileY: ys,
      barDia: 20,
      topDia: 16,
      exposureClass: 2,
      maxAggregate: 20,
    );
  }
}

/// A check's verdict. PASS is only reachable when the sheet's own arithmetic
/// says so and nothing was left uncomputed; the sheet itself cannot say PASS,
/// because its status cell is IF(any over, FAIL, REVIEW).
enum CapVerdict { withinLimit, overLimit, notComputed, notApplicable }

class CapCheck {
  const CapCheck(this.name, this.demand, this.capacity, this.verdict,
      {this.unit = '-', this.note});
  final String name;
  final double? demand;
  final double? capacity;
  final CapVerdict verdict;
  final String unit;
  final String? note;

  double? get ratio =>
      (demand == null || capacity == null || capacity == 0) ? null : demand! / capacity!;
}

class PileCapResult {
  PileCapResult({
    required this.centroidX,
    required this.centroidY,
    required this.sumX2,
    required this.sumY2,
    required this.pileLoads,
    required this.qMax,
    required this.qMin,
    required this.sumQ,
    required this.dPunch,
    required this.boColumn,
    required this.pilesDeducted,
    required this.qUpColumn,
    required this.lambdaS,
    required this.qCupColumn,
    required this.qUpPile,
    required this.boPile,
    required this.qCupPile,
    required this.shearSectionX,
    required this.shearSectionY,
    required this.vX,
    required this.vY,
    required this.qUx,
    required this.qUy,
    required this.qCu,
    required this.mX,
    required this.mY,
    required this.dFlex,
    required this.asFlexure,
    required this.muMax,
    required this.asCrack,
    required this.asMin,
    required this.asTop,
    required this.barCount,
    required this.barSpacing,
    required this.asProvidedPerM,
    required this.clearSpacing,
    required this.sRm,
    required this.fs,
    required this.wk,
    required this.wMax,
    required this.wkFlexureOnly,
    required this.bearingCapacity,
    required this.ld,
    required this.ldAvailable,
    required this.strutArm,
    required this.strutTan,
    required this.strutTension,
    required this.minEdge,
    required this.minSpacing,
    required this.checks,
  });

  final double centroidX, centroidY, sumX2, sumY2;
  final List<double> pileLoads;
  final double qMax, qMin, sumQ;
  final double dPunch, boColumn, pilesDeducted, qUpColumn, lambdaS, qCupColumn;
  final double qUpPile, boPile, qCupPile;
  final double shearSectionX, shearSectionY, vX, vY, qUx, qUy, qCu;
  final double mX, mY, dFlex, asFlexure, muMax;
  final double asCrack, asMin, asTop;
  final int barCount;
  final double barSpacing, asProvidedPerM, clearSpacing;
  final double sRm, fs, wk, wMax, wkFlexureOnly;
  final double bearingCapacity, ld, ldAvailable;
  final double strutArm, strutTan, strutTension;
  final double minEdge, minSpacing;
  final List<CapCheck> checks;

  int get overLimit => checks.where((c) => c.verdict == CapVerdict.overLimit).length;
  int get notComputed => checks.where((c) => c.verdict == CapVerdict.notComputed).length;

  /// Overall state. PASS needs every check computed and none over its limit.
  String get overall {
    if (overLimit > 0) return 'FAIL: $overLimit check(s) over limit';
    if (notComputed > 0) return 'REVIEW: $notComputed check(s) not computed';
    return 'PASS: every check computed and within limit';
  }
}

CapVerdict _verdict(double? demand, double? capacity) {
  if (demand == null || capacity == null) return CapVerdict.notComputed;
  return demand <= capacity ? CapVerdict.withinLimit : CapVerdict.overLimit;
}

double _clamp(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);

PileCapResult designPileCap(PileCapInput i) {
  // 1. Rigid pile reactions. Q = Pu/n + Mx(y-ybar)/sum(y-ybar)^2 + My(x-xbar)/sum(x-xbar)^2
  final n = i.pileCount;
  final cx = i.pileX.take(n).reduce((a, b) => a + b) / n;
  final cy = i.pileY.take(n).reduce((a, b) => a + b) / n;
  var sx2 = 0.0, sy2 = 0.0;
  for (var k = 0; k < n; k++) {
    sx2 += math.pow(i.pileX[k] - cx, 2).toDouble();
    sy2 += math.pow(i.pileY[k] - cy, 2).toDouble();
  }
  final loads = <double>[
    for (var k = 0; k < n; k++)
      i.pu / n +
          i.mx * 1000 * (i.pileY[k] - cy) / sy2 +
          i.my * 1000 * (i.pileX[k] - cx) / sx2
  ];
  final qMax = loads.reduce(math.max);
  final qMin = loads.reduce(math.min);
  final sumQ = loads.reduce((a, b) => a + b);

  // 2. Punching at the column (cl 4-2-2-3), critical perimeter 2(b+h)+4d.
  final dPunch = i.t - i.cover - i.barDia;
  final boColumn = 2 * (i.colB + i.colH) + 4 * dPunch;
  var deducted = 0.0;
  var deductedLoad = 0.0;
  for (var k = 0; k < n; k++) {
    final dx = (i.pileX[k] - i.colX).abs() - i.colB / 2;
    final dy = (i.pileY[k] - i.colY).abs() - i.colH / 2;
    final reach = (dx > 0 && dy > 0) ? math.sqrt(dx * dx + dy * dy) : math.max(dx, dy);
    final share = _clamp((i.pileDia / 2 - (reach - dPunch / 2)) / i.pileDia, 0, 1);
    deducted += share;
    deductedLoad += loads[k] * share;
  }
  final qUpColumn = i.pu - deductedLoad;
  final qUpColumnStress = qUpColumn * 1000 / (boColumn * dPunch);
  final lambdaS = math.min<double>(1, math.pow(1000 / dPunch, 0.25).toDouble());
  final fcuFrac = math.sqrt(i.fcu / i.gammaC);
  final aMin = math.min(i.colB, i.colH);
  final aMax = math.max(i.colB, i.colH);
  final qCupColumn = [
    0.8 * lambdaS * (4 * dPunch / boColumn + 0.2) * fcuFrac,
    0.316 * lambdaS * (0.5 + aMin / aMax) * fcuFrac,
    math.min(0.316 * lambdaS * fcuFrac, 1.7),
  ].reduce(math.min);

  // 3. Punching at a pile, perimeter pi(phi + d).
  final boPile = math.pi * (i.pileDia + dPunch);
  final qUpPile = qMax * 1000 / (boPile * dPunch);
  final qCupPile = [
    0.8 * lambdaS * (4 * dPunch / boPile + 0.2) * fcuFrac,
    0.316 * lambdaS * (0.5 + 1) * fcuFrac,
    math.min(0.316 * lambdaS * fcuFrac, 1.7),
  ].reduce(math.min);

  // 4. One-way shear at d from the column face, pile load ramped over phi/2.
  final secX = i.colX + i.colB / 2 + dPunch;
  final secXneg = i.colX - i.colB / 2 - dPunch;
  final secY = i.colY + i.colH / 2 + dPunch;
  final secYneg = i.colY - i.colH / 2 - dPunch;
  var vX = 0.0, vXneg = 0.0, vY = 0.0, vYneg = 0.0;
  for (var k = 0; k < n; k++) {
    vX += loads[k] * _clamp((i.pileX[k] - secX) / i.pileDia + 0.5, 0, 1);
    vXneg += loads[k] * _clamp((secXneg - i.pileX[k]) / i.pileDia + 0.5, 0, 1);
    vY += loads[k] * _clamp((i.pileY[k] - secY) / i.pileDia + 0.5, 0, 1);
    vYneg += loads[k] * _clamp((secYneg - i.pileY[k]) / i.pileDia + 0.5, 0, 1);
  }
  final vuX = math.max(vX, vXneg);
  final vuY = math.max(vY, vYneg);
  final qUx = vuX * 1000 / (i.l * dPunch);
  final qUy = vuY * 1000 / (i.l * dPunch);
  final qCu = 0.16 * fcuFrac;

  // 5. Flexure at the column faces.
  var mX = 0.0, mXneg = 0.0, mY = 0.0, mYneg = 0.0;
  for (var k = 0; k < n; k++) {
    mX += math.max(0, loads[k] * (i.pileX[k] - (i.colX + i.colB / 2))) / 1000;
    mXneg += math.max(0, loads[k] * ((i.colX - i.colB / 2) - i.pileX[k])) / 1000;
    mY += math.max(0, loads[k] * (i.pileY[k] - (i.colY + i.colH / 2))) / 1000;
    mYneg += math.max(0, loads[k] * ((i.colY - i.colH / 2) - i.pileY[k])) / 1000;
  }
  final mDesignX = math.max(mX, mXneg);
  final mDesignY = math.max(mY, mYneg);
  final dFlex = i.t - i.cover - i.barDia / 2;
  final kBlock = 0.67 * i.fcu / i.gammaC;
  final rMax = switch (i.fy) {
    <= 240 => 0.214,
    <= 350 => 0.196,
    <= 400 => 0.189,
    <= 420 => 0.186,
    <= 500 => 0.176,
    <= 600 => 0.165,
    _ => 0.155,
  };
  final muMax = rMax * i.fcu * i.l * dFlex * dFlex / i.gammaC / 1000000;
  double asRequired(double m) {
    final root = 1 - 2 * m * 1000000 / (kBlock * i.l * dFlex * dFlex);
    if (root <= 0) return double.nan;
    return (kBlock * i.l * dFlex / (i.fy / i.gammaS)) * (1 - math.sqrt(root));
  }

  final asFlexure = asRequired(mDesignX);
  final barArea = math.pi / 4 * i.barDia * i.barDia;

  // 6. Crack width, cl 4-3-2-2 / Eq 4-83, 4-84, Table 4-12.
  final wMax = switch (i.exposureClass) { 1 => 0.3, 2 => 0.2, 3 => 0.15, _ => 0.1 };
  final aCefPerM = 1000 * math.min(2.5 * (i.t - dFlex), (i.t - i.cover) / 3);
  final mService = mDesignX / 1.4; // the sheet's stated assumption
  // Closed form for the steel the crack limit requires (cell C265).
  final crackFactor = 1.7 * mService * 1000000 / (_es * 0.9 * dFlex);
  final asCrack = (50 * crackFactor +
          math.sqrt(2500 * crackFactor * crackFactor +
              4 * wMax * crackFactor * (0.1 * i.barDia * aCefPerM * i.l / 1000))) /
      (2 * wMax);
  final barCount = math.max(1, (math.max(asFlexure, asCrack) / barArea).ceil());
  final barSpacing = (i.l - 2 * i.cover) / (barCount - 1);
  final asProvidedPerM = barCount * barArea / i.l * 1000;
  final rho = asProvidedPerM / aCefPerM;
  final sRm = 50 + 0.25 * 0.8 * 0.5 * i.barDia / rho;
  final fs = mService * 1000000 / (barCount * barArea * 0.9 * dFlex);
  final wk = 1.7 * sRm * (fs / _es);
  // The same check with the steel flexure alone would ask for: the sheet's
  // justification cell C271, and the reason crack governs this cap.
  final flexBars = (asFlexure / barArea).ceil();
  final flexAsPerM = flexBars * barArea / i.l * 1000;
  final flexSrm = 50 + 0.25 * 0.8 * 0.5 * i.barDia / (flexAsPerM / aCefPerM);
  final flexFs = mService * 1000000 / (flexBars * barArea * 0.9 * dFlex);
  final wkFlexureOnly = 1.7 * flexSrm * (flexFs / _es);

  // 7. Minimum steel, cl 6-7-1-2, and top shrinkage steel, cl 6-7-1-3.
  final asMin = math.max<double>(0.0015 * 1000 * i.t, 5 * math.pi / 4 * 12 * 12);
  final asTop = math.max<double>(0.001 * 1000 * i.t, 0.02 * barCount * barArea / (i.l / 1000));

  // 8. Bearing, cl 4-2-4-1.
  final a1 = i.colB * i.colH;
  final bearingFactor = math.min<double>(2, math.min(i.b / i.colB, i.l / i.colH));
  final bearingCapacity = 0.67 * a1 * i.fcu / i.gammaC * bearingFactor / 1000;

  // 9. Anchorage, cl 4-2-4-2.
  final fbu = 0.3 * fcuFrac;
  final ld = 1 * 0.75 * 1 * (i.fy / i.gammaS) / (4 * fbu) * i.barDia;
  final ldUsed = math.max<double>(ld, math.max(40 * i.barDia, 300));
  final ldAvailable =
      math.min(i.colX - i.colB / 2, i.b - (i.colX + i.colB / 2)) - i.cover;

  // 10. Strut and tie geometry, cl 6-7-4. Stress limits stay REVIEW.
  final armX = math.max(
      i.pileX.take(n).reduce(math.max) - i.colX - i.colB / 2,
      i.colX - i.colB / 2 - i.pileX.take(n).reduce(math.min));
  final armY = math.max(
      i.pileY.take(n).reduce(math.max) - i.colY - i.colH / 2,
      i.colY - i.colH / 2 - i.pileY.take(n).reduce(math.min));
  final arm = math.max(armX, armY);
  final tanTheta = dFlex / arm;

  // 11. Geometry checks.
  final minEdge = [
    i.pileX.take(n).reduce(math.min),
    i.pileY.take(n).reduce(math.min),
    i.b - i.pileX.take(n).reduce(math.max),
    i.l - i.pileY.take(n).reduce(math.max),
  ].reduce(math.min);
  var minSpacing = double.infinity;
  for (var a = 0; a < n; a++) {
    for (var b2 = a + 1; b2 < n; b2++) {
      final d = math.sqrt(math.pow(i.pileX[a] - i.pileX[b2], 2) +
          math.pow(i.pileY[a] - i.pileY[b2], 2));
      if (d < minSpacing) minSpacing = d;
    }
  }

  final clearSpacing = barSpacing - i.barDia;

  final checks = <CapCheck>[
    CapCheck('قدرة الخازوق | Pile capacity', qMax, i.qAll, _verdict(qMax, i.qAll),
        unit: 'kN'),
    CapCheck('ثقب عند العمود | Punching at column', qUpColumnStress, qCupColumn,
        _verdict(qUpColumnStress, qCupColumn),
        unit: 'N/mm2', note: 'b_o = 2(b+h)+4d = ${boColumn.toStringAsFixed(0)} mm'),
    CapCheck('ثقب عند الخازوق | Punching at pile', qUpPile, qCupPile,
        _verdict(qUpPile, qCupPile),
        unit: 'N/mm2', note: 'b_o = pi(phi+d) = ${boPile.toStringAsFixed(0)} mm'),
    CapCheck('قص اتجاه x | One-way shear X', qUx, qCu, _verdict(qUx, qCu),
        unit: 'N/mm2', note: 'cl 4-2-2-1, q_cu = 0.16 sqrt(fcu/gamma_c)'),
    CapCheck('قص اتجاه y | One-way shear Y', qUy, qCu, _verdict(qUy, qCu), unit: 'N/mm2'),
    CapCheck('انحناء اتجاه x | Flexure X', mDesignX, muMax,
        _verdict(mDesignX, muMax), unit: 'kNm'),
    CapCheck('انحناء اتجاه y | Flexure Y', mDesignY, muMax,
        _verdict(mDesignY, muMax), unit: 'kNm'),
    CapCheck('شرخ | Crack width', wk, wMax, _verdict(wk, wMax),
        unit: 'mm',
        note: 'cl 4-3-2-2, Table 4-12 class ${i.exposureClass}: w_max ${wMax.toStringAsFixed(2)} mm. '
            'Steel sized on crack: ${asCrack.toStringAsFixed(0)} mm2 against flexure '
            '${asFlexure.toStringAsFixed(0)} mm2. Margin: '
            '${((1 - wk / wMax) * 100).toStringAsFixed(1)} percent of w_max, one bar fewer fails it.'),
    CapCheck('تحمل تحت العمود | Bearing', i.pu, bearingCapacity,
        _verdict(i.pu, bearingCapacity), unit: 'kN'),
    CapCheck('ربط وتثبيت | Anchorage', ldUsed, ldAvailable,
        _verdict(ldUsed, ldAvailable), unit: 'mm'),
    CapCheck('الحد الأدنى للتسليح | Minimum steel', asMin, asProvidedPerM,
        _verdict(asMin, asProvidedPerM), unit: 'mm2/m', note: 'cl 6-7-1-2'),
    CapCheck('تباعد الخوازيق | Pile spacing', 3 * i.pileDia, minSpacing,
        _verdict(3 * i.pileDia, minSpacing), unit: 'mm', note: 'cl 6-7-4-2'),
    const CapCheck('إجهاد الشديلة والعقدة | Strut and node stress', null, null,
        CapVerdict.notComputed,
        note: 'cl 4-2-7-2 is absent from this print and cl 6-7-4-4 sets no stress '
            'limit, so no number is written from memory. Geometry only.'),
  ];

  return PileCapResult(
    centroidX: cx,
    centroidY: cy,
    sumX2: sx2,
    sumY2: sy2,
    pileLoads: loads,
    qMax: qMax,
    qMin: qMin,
    sumQ: sumQ,
    dPunch: dPunch,
    boColumn: boColumn,
    pilesDeducted: deducted,
    qUpColumn: qUpColumnStress,
    lambdaS: lambdaS,
    qCupColumn: qCupColumn,
    qUpPile: qUpPile,
    boPile: boPile,
    qCupPile: qCupPile,
    shearSectionX: secX,
    shearSectionY: secY,
    vX: vuX,
    vY: vuY,
    qUx: qUx,
    qUy: qUy,
    qCu: qCu,
    mX: mDesignX,
    mY: mDesignY,
    dFlex: dFlex,
    asFlexure: asFlexure,
    muMax: muMax,
    asCrack: asCrack,
    asMin: asMin,
    asTop: asTop,
    barCount: barCount,
    barSpacing: barSpacing,
    asProvidedPerM: asProvidedPerM,
    clearSpacing: clearSpacing,
    sRm: sRm,
    fs: fs,
    wk: wk,
    wMax: wMax,
    wkFlexureOnly: wkFlexureOnly,
    bearingCapacity: bearingCapacity,
    ld: ldUsed,
    ldAvailable: ldAvailable,
    strutArm: arm,
    strutTan: tanTheta,
    strutTension: qMax / tanTheta,
    minEdge: minEdge,
    minSpacing: minSpacing,
    checks: checks,
  );
}

/// The clear-spacing rule of cl 7-3-7-1: at least max(bar, 1.5 x aggregate),
/// with no code maximum for pile-cap bars.
bool clearSpacingOk(PileCapResult r, PileCapInput i) =>
    r.clearSpacing >= math.max<double>(i.barDia, 1.5 * i.maxAggregate);
