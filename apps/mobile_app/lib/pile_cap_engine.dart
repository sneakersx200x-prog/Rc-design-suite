import 'dart:math' as math;

/// Pile cap design, ported from his `كاب خوازيق Pile Cap` sheet, block by
/// block, against ECP 203-2025. Every figure this engine produces is checked
/// in `test/pile_cap_parity_test.dart` against the cell his sheet computes it
/// in. Where his sheet leaves a value NOT COMPUTED, this engine does too.
class PileCapInput {
  const PileCapInput({
    this.lengthMm = 5200,
    this.widthMm = 5200,
    this.thicknessMm = 1500,
    this.coverMm = 75,
    this.fcu = 30,
    this.fy = 400,
    this.gammaC = 1.5,
    this.gammaS = 1.15,
    this.columnXMm = 600,
    this.columnYMm = 600,
    this.columnCentreXMm = 1500,
    this.columnCentreYMm = 1500,
    this.puKn = 6000,
    this.mxKnm = 0,
    this.myKnm = 0,
    this.pileDiameterMm = 600,
    this.pileCapacityKn = 1500,
    this.pileCount = 9,
    this.pileFractions = const [
      (0.15, 0.15),
      (0.5, 0.15),
      (0.85, 0.15),
      (0.15, 0.5),
      (0.5, 0.5),
      (0.85, 0.5),
      (0.15, 0.85),
      (0.5, 0.85),
      (0.85, 0.85),
    ],
    this.bottomBarMm = 20,
    this.topBarMm = 16,
    this.maxAggregateMm = 20,
    this.exposureWmaxMm = 0.2,
  });

  final double lengthMm, widthMm, thicknessMm, coverMm;
  final double fcu, fy, gammaC, gammaS;
  final double columnXMm, columnYMm, columnCentreXMm, columnCentreYMm;
  final double puKn, mxKnm, myKnm;
  final double pileDiameterMm, pileCapacityKn;
  final int pileCount;
  final List<(double, double)> pileFractions;
  final double bottomBarMm, topBarMm, maxAggregateMm, exposureWmaxMm;

  // The names the plan drawing on the screen uses, so the screen and the sheet
  // read the same input and cannot drift apart.
  double get b => lengthMm;
  double get l => widthMm;
  double get colB => columnXMm;
  double get colH => columnYMm;
  double get colX => columnCentreXMm;
  double get colY => columnCentreYMm;
  double get pileDia => pileDiameterMm;
  double get t => thicknessMm;
  double get qAll => pileCapacityKn;
  double get barDia => bottomBarMm;

  /// The sample cap his sheet designs: 5200 square, 1500 thick, nine piles.
  factory PileCapInput.sample() => const PileCapInput();
  List<double> get pileX => [
    for (final f in pileFractions.take(pileCount)) f.$1 * lengthMm,
  ];
  List<double> get pileY => [
    for (final f in pileFractions.take(pileCount)) f.$2 * widthMm,
  ];
}

/// One row of his diameter-selection table, C277 to C280: every diameter in
/// the library, with what the crack check and the flexure check each ask of it.
class PileCapBarOption {
  const PileCapBarOption({
    required this.diaMm,
    required this.depthMm,
    required this.aCefMm2,
    required this.asCrackMm2,
    required this.asGovernMm2,
    required this.bars,
    required this.spacingMm,
    required this.asProvidedMm2,
    required this.wkMm,
    required this.ldMm,
    required this.clearSpacingOk,
    required this.anchorageOk,
  });

  final double diaMm, depthMm, aCefMm2, asCrackMm2, asGovernMm2;
  final int bars;
  final double spacingMm, asProvidedMm2, wkMm, ldMm;
  final bool clearSpacingOk, anchorageOk;

  bool get crackOk => wkMm <= 0.2;

  /// The library his sheet tries, in the order it tries them.
  static const diameters = [16.0, 20.0, 25.0, 32.0];
}

class PileCapDesign {
  PileCapDesign(this.i) {
    d = i.thicknessMm - i.coverMm - i.bottomBarMm;
    pileX = [
      for (final f in i.pileFractions.take(i.pileCount)) f.$1 * i.lengthMm,
    ];
    pileY = [
      for (final f in i.pileFractions.take(i.pileCount)) f.$2 * i.widthMm,
    ];
    centroidX = pileX.reduce((a, b) => a + b) / pileX.length;
    centroidY = pileY.reduce((a, b) => a + b) / pileY.length;
    sumDx2 = pileX.fold<double>(
      0,
      (s, x) => s + (x - centroidX) * (x - centroidX),
    );
    sumDy2 = pileY.fold<double>(
      0,
      (s, y) => s + (y - centroidY) * (y - centroidY),
    );
    pileQ = [
      for (var k = 0; k < pileX.length; k++)
        i.puKn / i.pileCount +
            i.mxKnm * 1000 * (pileY[k] - centroidY) / sumDy2 +
            i.myKnm * 1000 * (pileX[k] - centroidX) / sumDx2,
    ];
    qMax = pileQ.reduce(math.max);
    qMin = pileQ.reduce(math.min);
    sumQ = pileQ.reduce((a, b) => a + b);
    pileRatio = i.pileCapacityKn == 0 ? 0 : qMax / i.pileCapacityKn;

    // Punching at the column: his C77 to C89.
    criticalPerimeter = 2 * (i.columnXMm + i.columnYMm) + 4 * d;
    pileShare = [
      for (var k = 0; k < pileX.length; k++)
        _pileShareInPerimeter(pileX[k], pileY[k]),
    ];
    pilesDeducted = pileShare.reduce((a, b) => a + b);
    // The deduction is the fraction of each pile's own reaction.
    qUpColumn =
        i.puKn -
        List.generate(
          pileX.length,
          (k) => pileShare[k] * pileQ[k],
        ).fold<double>(0, (s, v) => s + v);
    qUpColumnStress = qUpColumn * 1000 / (criticalPerimeter * d);
    lambdaS = math.min(1, math.pow(1000 / d, 0.25).toDouble());
    final a = math.min(i.columnXMm, i.columnYMm);
    final b = math.max(i.columnXMm, i.columnYMm);
    qCupA =
        0.8 *
        lambdaS *
        (4 * d / criticalPerimeter + 0.2) *
        math.sqrt(i.fcu / i.gammaC);
    qCupB = 0.316 * lambdaS * (0.5 + a / b) * math.sqrt(i.fcu / i.gammaC);
    qCupCap = math.min(0.316 * lambdaS * math.sqrt(i.fcu / i.gammaC), 1.7);
    qCup = math.min(qCupA, math.min(qCupB, qCupCap));
    punchingRatio = qCup == 0 ? 0 : qUpColumnStress / qCup;

    // Punching at the pile: his C94 to C102.
    pilePerimeter = math.pi * (i.pileDiameterMm + d);
    qUpPileStress = qMax * 1000 / (pilePerimeter * d);
    qCupPileA =
        0.8 *
        lambdaS *
        (4 * d / pilePerimeter + 0.2) *
        math.sqrt(i.fcu / i.gammaC);
    qCupPileB = 0.316 * lambdaS * (0.5 + 1) * math.sqrt(i.fcu / i.gammaC);
    qCupPileCap = math.min(0.316 * lambdaS * math.sqrt(i.fcu / i.gammaC), 1.7);
    qCupPile = math.min(qCupPileA, math.min(qCupPileB, qCupPileCap));
    pilePunchingRatio = qCupPile == 0 ? 0 : qUpPileStress / qCupPile;

    // One-way shear: his C106 to C125.
    shearSectionRight = i.columnCentreXMm + i.columnXMm / 2 + d;
    shearSectionLeft = i.columnCentreXMm - i.columnXMm / 2 - d;
    shearSectionTop = i.columnCentreYMm + i.columnYMm / 2 + d;
    shearSectionBottom = i.columnCentreYMm - i.columnYMm / 2 - d;
    qRight = _shearAt(pileX, shearSectionRight, 1);
    qLeft = _shearAt(pileX, shearSectionLeft, -1);
    qTop = _shearAt(pileY, shearSectionTop, 1);
    qBottom = _shearAt(pileY, shearSectionBottom, -1);
    shearX = math.max(qRight, qLeft);
    shearY = math.max(qTop, qBottom);
    shearStressX = shearX * 1000 / (i.widthMm * d);
    shearStressY = shearY * 1000 / (i.lengthMm * d);
    qCu = 0.16 * math.sqrt(i.fcu / i.gammaC);
    qUMax = 0.70 * math.sqrt(i.fcu / i.gammaC);
    shearRatioX = qCu == 0 ? 0 : shearStressX / qCu;
    shearRatioY = qCu == 0 ? 0 : shearStressY / qCu;

    // Flexure: his C129 to C145.
    faceRight = i.columnCentreXMm + i.columnXMm / 2;
    faceLeft = i.columnCentreXMm - i.columnXMm / 2;
    faceTop = i.columnCentreYMm + i.columnYMm / 2;
    faceBottom = i.columnCentreYMm - i.columnYMm / 2;
    momentRight = _momentAt(pileX, pileQ, faceRight, 1);
    momentLeft = _momentAt(pileX, pileQ, faceLeft, -1);
    momentTop = _momentAt(pileY, pileQ, faceTop, 1);
    momentBottom = _momentAt(pileY, pileQ, faceBottom, -1);
    momentX = math.max(momentRight, momentLeft);
    momentY = math.max(momentTop, momentBottom);
    flexureDepth = i.thicknessMm - i.coverMm - i.bottomBarMm / 2;
    k = 0.67 * i.fcu / i.gammaC;
    asX = _asRequired(momentX, i.widthMm, flexureDepth);
    asY = _asRequired(momentY, i.lengthMm, flexureDepth);
    rMax = _rMax(i.fy);
    muMaxX =
        rMax * i.fcu * i.widthMm * flexureDepth * flexureDepth / i.gammaC / 1e6;
    muMaxY =
        rMax *
        i.fcu *
        i.lengthMm *
        flexureDepth *
        flexureDepth /
        i.gammaC /
        1e6;

    // Minimum steel, cl 6-7-1-2: 0.15 percent at fcu 30, rising to 0.18 at
    // 40, and never less than 5 phi 12 per metre.
    rhoMin = i.fy <= 350
        ? 0.0025
        : (i.fcu <= 30
              ? 0.0015
              : (i.fcu >= 40 ? 0.0018 : 0.0015 + (i.fcu - 30) / 10 * 0.0003));
    asMinPerM = rhoMin * 1000 * i.thicknessMm;
    stripMinPerM = 5 * 113.1;
    asMinPerMetre = math.max(asMinPerM, stripMinPerM);

    // Crack requirement, his C265 and C267, and the diameter the cap adopts.
    asCrackX = _asForCrack(momentX);
    asCrackY = _asForCrack(momentY);
    asRequiredX = math.max(asX, asCrackX);
    asRequiredY = math.max(asY, asCrackY);
    barsX = (asRequiredX / _barArea(i.bottomBarMm)).ceil();
    barsY = (asRequiredY / _barArea(i.bottomBarMm)).ceil();
    spacingX = barsX <= 1 ? 0 : (i.widthMm - 2 * i.coverMm) / (barsX - 1);
    spacingY = barsY <= 1 ? 0 : (i.lengthMm - 2 * i.coverMm) / (barsY - 1);
    asProvidedX = barsX * _barArea(i.bottomBarMm);
    asProvidedY = barsY * _barArea(i.bottomBarMm);

    // Cracking, his C180 to C189.
    asPerMetre = asProvidedX / (i.widthMm / 1000);
    aCef =
        1000 *
        math.min(
          2.5 * (i.coverMm + i.bottomBarMm / 2),
          (i.thicknessMm - i.coverMm) / 3,
        );
    rhoR = asPerMetre / aCef;
    sRm = 50 + 0.25 * 0.8 * 0.5 * i.bottomBarMm / rhoR;
    momentService = momentX / 1.4;
    fs = momentService * 1e6 / (asProvidedX * 0.9 * flexureDepth);
    epsSm = fs / 200000;
    wk = 1.7 * sRm * epsSm;
    crackRatio = wk / i.exposureWmaxMm;

    // Strut and tie, his C150 to C156: geometry and statics only.
    strutArmX = math.max(
      pileX.reduce(math.max) - i.columnCentreXMm - i.columnXMm / 2,
      i.columnCentreXMm - i.columnXMm / 2 - pileX.reduce(math.min),
    );
    strutArmY = math.max(
      pileY.reduce(math.max) - i.columnCentreYMm - i.columnYMm / 2,
      i.columnCentreYMm - i.columnYMm / 2 - pileY.reduce(math.min),
    );
    strutArm = math.max(strutArmX, strutArmY);
    tanTheta = flexureDepth / strutArm;
    thetaDeg = math.atan(tanTheta) * 180 / math.pi;
    tensionKn = qMax / tanTheta;
    compressionKn = qMax / math.sin(thetaDeg * math.pi / 180);

    // Bearing, his C161 to C165.
    bearingArea = i.columnXMm * i.columnYMm;
    bearingFactor = math.min(
      math.sqrt(i.widthMm * i.lengthMm / bearingArea),
      2,
    );
    bearingCapacityKn =
        0.67 * bearingArea * i.fcu / i.gammaC * bearingFactor / 1000;
    bearingRatio = i.puKn / bearingCapacityKn;

    // Anchorage, his C170 to C175.
    fBu = 0.30 * math.sqrt(i.fcu / i.gammaC);
    ld = 1.0 * 0.75 * 1.0 * (i.fy / i.gammaS) / (4 * fBu) * i.bottomBarMm;
    ldMin = 40 * i.bottomBarMm;
    ldAdopted = math.max(ld, ldMin);
    availableAnchorage = i.columnCentreXMm - i.columnXMm / 2 - i.coverMm;
    anchorageRatio = ldAdopted / availableAnchorage;

    // Quantities, his C287 to C291.
    steelBottomKg =
        barsX *
        2 *
        (i.widthMm - 2 * i.coverMm) /
        1000 *
        (_barArea(i.bottomBarMm) / 1e6 * 7850);
    steelTopKg =
        39 *
        2 *
        (i.widthMm - 2 * i.coverMm) /
        1000 *
        (_barArea(i.topBarMm) / 1e6 * 7850);
    concreteM3 = i.lengthMm * i.widthMm * i.thicknessMm / 1e9;
    formworkM2 = 4 * i.lengthMm * i.thicknessMm / 1e6;

    // Validation block, his C47 to C60.
    minEdgeDistance = math.min(
      math.min(pileX.reduce(math.min), pileY.reduce(math.min)),
      math.min(
        i.lengthMm - pileX.reduce(math.max),
        i.widthMm - pileY.reduce(math.max),
      ),
    );
    minSpacing = _minSpacing();
    exMm = i.puKn == 0 ? 0 : i.myKnm / i.puKn * 1000;
    eyMm = i.puKn == 0 ? 0 : i.mxKnm / i.puKn * 1000;
  }

  final PileCapInput i;

  late final double d;
  late final List<double> pileX, pileY, pileQ;
  late final double centroidX, centroidY, sumDx2, sumDy2;
  late final double qMax, qMin, sumQ, pileRatio;

  late final double criticalPerimeter, pilesDeducted, qUpColumn;
  late final double qUpColumnStress, lambdaS;
  late final double qCupA, qCupB, qCupCap, qCup, punchingRatio;
  late final List<double> pileShare;

  late final double pilePerimeter, qUpPileStress;
  late final double qCupPileA,
      qCupPileB,
      qCupPileCap,
      qCupPile,
      pilePunchingRatio;

  late final double shearSectionRight,
      shearSectionLeft,
      shearSectionTop,
      shearSectionBottom;
  late final double qRight, qLeft, qTop, qBottom, shearX, shearY;
  late final double shearStressX,
      shearStressY,
      qCu,
      qUMax,
      shearRatioX,
      shearRatioY;

  late final double faceRight, faceLeft, faceTop, faceBottom;
  late final double momentRight,
      momentLeft,
      momentTop,
      momentBottom,
      momentX,
      momentY;
  late final double flexureDepth, k, asX, asY, rMax, muMaxX, muMaxY;
  late final double rhoMin, asMinPerM, stripMinPerM, asMinPerMetre;
  late final double asCrackX, asCrackY, asRequiredX, asRequiredY;
  late final int barsX, barsY;
  late final double spacingX, spacingY, asProvidedX, asProvidedY;

  late final double asPerMetre,
      aCef,
      rhoR,
      sRm,
      momentService,
      fs,
      epsSm,
      wk,
      crackRatio;

  late final double strutArmX, strutArmY, strutArm, tanTheta, thetaDeg;
  late final double tensionKn, compressionKn;

  late final double bearingArea, bearingFactor, bearingCapacityKn, bearingRatio;
  late final double fBu,
      ld,
      ldMin,
      ldAdopted,
      availableAnchorage,
      anchorageRatio;
  late final double steelBottomKg, steelTopKg, concreteM3, formworkM2;
  late final double minEdgeDistance, minSpacing, exMm, eyMm;

  bool get pilesWithinCapacity => qMax <= i.pileCapacityKn;
  bool get noTension => qMin >= 0;
  bool get insideKern =>
      exMm.abs() <= i.lengthMm / 6 && eyMm.abs() <= i.widthMm / 6;
  bool get spacingOk => minSpacing >= i.pileDiameterMm * 3;
  bool get thicknessOk => i.thicknessMm >= 250;
  bool get edgeOk => minEdgeDistance >= i.pileDiameterMm / 2 + 100;
  bool get flexureOk => momentX <= muMaxX && momentY <= muMaxY;
  bool get punchingOk => punchingRatio <= 1 && pilePunchingRatio <= 1;
  bool get shearOk => shearRatioX <= 1 && shearRatioY <= 1;
  bool get bearingOk => bearingRatio <= 1;
  bool get anchorageOk => anchorageRatio <= 1;
  bool get crackOk => crackRatio <= 1;
  bool get clearSpacingOk =>
      spacingX - i.bottomBarMm >=
      math.max(i.bottomBarMm, 1.5 * i.maxAggregateMm);

  /// His C277 to C280, recomputed here so the page can print the path to the
  /// adopted diameter and not only its result.
  List<PileCapBarOption> barOptions() => [
    for (final dia in PileCapBarOption.diameters) _barOption(dia),
  ];

  PileCapBarOption _barOption(double dia) {
    final depth = i.thicknessMm - i.coverMm - dia / 2;
    final acef =
        1000.0 *
        math.min<double>(
          2.5 * (i.coverMm + dia / 2),
          (i.thicknessMm - i.coverMm) / 3,
        );
    final a = 1.7 * momentService * 1e6 / (200000 * 0.9 * depth);
    final disc =
        2500 * a * a +
        4 * i.exposureWmaxMm * a * (0.1 * dia * acef * i.lengthMm / 1000);
    final asCrack = (50 * a + math.sqrt(disc)) / (2 * i.exposureWmaxMm);
    final asGovern = math.max(asX, asCrack);
    final bars = (asGovern / _barArea(dia)).ceil();
    final spacing = bars <= 1 ? 0.0 : (i.lengthMm - 2 * i.coverMm) / (bars - 1);
    final provided = bars * _barArea(dia);
    final wk =
        1.7 *
        (50 +
            0.25 * 0.8 * 0.5 * dia / ((provided / i.lengthMm * 1000) / acef)) *
        ((momentService * 1e6) / (provided * 0.9 * depth)) /
        200000;
    final ld = 1.0 * 0.75 * 1.0 * (i.fy / i.gammaS) / (4 * fBu) * dia;
    final ldAdopted = math.max(ld, 40 * dia);
    return PileCapBarOption(
      diaMm: dia,
      depthMm: depth,
      aCefMm2: acef,
      asCrackMm2: asCrack,
      asGovernMm2: asGovern,
      bars: bars,
      spacingMm: spacing,
      asProvidedMm2: provided,
      wkMm: wk,
      ldMm: ld,
      clearSpacingOk: spacing - dia >= math.max(dia, 1.5 * i.maxAggregateMm),
      anchorageOk: ldAdopted <= availableAnchorage,
    );
  }

  double _pileShareInPerimeter(double x, double y) {
    final dx = (x - i.columnCentreXMm).abs() - i.columnXMm / 2;
    final dy = (y - i.columnCentreYMm).abs() - i.columnYMm / 2;
    final dist = (dx > 0 && dy > 0)
        ? math.sqrt(dx * dx + dy * dy)
        : math.max(dx, dy);
    final raw = (i.pileDiameterMm / 2 - (dist - d / 2)) / i.pileDiameterMm;
    return raw.clamp(0.0, 1.0);
  }

  /// [side] is +1 for piles beyond the section in +x (or +y), -1 for -x.
  double _shearAt(List<double> coords, double section, int side) {
    var q = 0.0;
    for (var k = 0; k < coords.length; k++) {
      final f = (side * (coords[k] - section) / i.pileDiameterMm + 0.5).clamp(
        0.0,
        1.0,
      );
      q += f * pileQ[k];
    }
    return q;
  }

  /// Moment at a column face from the piles on the side that face looks to.
  double _momentAt(List<double> coords, List<double> q, double face, int side) {
    var m = 0.0;
    for (var k = 0; k < coords.length; k++) {
      m += math.max(0, side * q[k] * (coords[k] - face)) / 1000;
    }
    return m;
  }

  double _asRequired(double momentKnm, double breadth, double depth) {
    final ratio = 2 * momentKnm * 1e6 / (k * breadth * depth * depth);
    if (ratio >= 1) return double.nan;
    return (k * breadth * depth / (i.fy / i.gammaS)) *
        (1 - math.sqrt(1 - ratio));
  }

  double _asForCrack(double momentKnm) {
    final ms = momentKnm / 1.4;
    final a = 1.7 * ms * 1e6 / (200000 * 0.9 * flexureDepth);
    final wmax = i.exposureWmaxMm;
    final acef =
        1000 *
        math.min(
          2.5 * (i.coverMm + i.bottomBarMm / 2),
          (i.thicknessMm - i.coverMm) / 3,
        );
    final disc =
        2500 * a * a +
        4 * wmax * a * (0.1 * i.bottomBarMm * acef * i.widthMm / 1000);
    return (50 * a + math.sqrt(disc)) / (2 * wmax);
  }

  double _minSpacing() {
    var best = double.infinity;
    for (var a = 0; a < pileX.length; a++) {
      for (var b = a + 1; b < pileX.length; b++) {
        final dist = math.sqrt(
          math.pow(pileX[a] - pileX[b], 2) + math.pow(pileY[a] - pileY[b], 2),
        );
        best = math.min(best, dist.toDouble());
      }
    }
    return best;
  }

  static double _barArea(double diaMm) => math.pi * diaMm * diaMm / 4;

  static double _rMax(double fy) {
    const points = [
      (240.0, 0.214),
      (350.0, 0.196),
      (400.0, 0.189),
      (420.0, 0.186),
      (500.0, 0.176),
      (600.0, 0.165),
      (700.0, 0.155),
    ];
    var value = points.first.$2;
    for (final p in points) {
      if (fy >= p.$1) value = p.$2;
    }
    return value;
  }
}

/// The word a check earns, the same four his sheet uses.
enum CapVerdict { withinLimit, overLimit, notComputed, notApplicable }

/// One row of the screen's check list.
class CapCheck {
  const CapCheck({
    required this.name,
    required this.verdict,
    this.demand,
    this.capacity,
    this.unit = '-',
    this.note,
  });

  final String name;
  final CapVerdict verdict;
  final double? demand;
  final double? capacity;
  final String unit;
  final String? note;
}

/// What the pile cap screen reads. It is a view over [PileCapDesign] so the
/// screen and the sheet cannot disagree: both read the same engine.
class PileCapResult {
  PileCapResult(this.d) {
    checks = [
      CapCheck(
        name: 'Pile capacity',
        verdict: d.pilesWithinCapacity
            ? CapVerdict.withinLimit
            : CapVerdict.overLimit,
        demand: d.qMax,
        capacity: d.i.pileCapacityKn,
        unit: 'kN',
        note: 'Q max against Q allowable, his C71. The allowable is a geotechnical input.',
      ),
      CapCheck(
        name: 'Punching at the column',
        verdict: d.punchingOk ? CapVerdict.withinLimit : CapVerdict.overLimit,
        demand: d.qUpColumnStress,
        capacity: d.qCup,
        unit: 'N/mm2',
        note:
            'b_o ${d.criticalPerimeter.toStringAsFixed(0)} mm, ${d.pilesDeducted.toStringAsFixed(4)} piles deducted, his C81 against C88.',
      ),
      CapCheck(
        name: 'Punching at the pile',
        verdict: d.pilePunchingRatio <= 1
            ? CapVerdict.withinLimit
            : CapVerdict.overLimit,
        demand: d.qUpPileStress,
        capacity: d.qCupPile,
        unit: 'N/mm2',
        note:
            'b_o pi(phi + d) = ${d.pilePerimeter.toStringAsFixed(1)} mm, his C96 against C100.',
      ),
      CapCheck(
        name: 'One-way shear, x',
        verdict: d.shearRatioX <= 1
            ? CapVerdict.withinLimit
            : CapVerdict.overLimit,
        demand: d.shearStressX,
        capacity: d.qCu,
        unit: 'N/mm2',
        note:
            'Section at ${d.shearSectionRight.toStringAsFixed(0)} mm from the cap edge, his C112 against C120.',
      ),
      CapCheck(
        name: 'One-way shear, y',
        verdict: d.shearRatioY <= 1
            ? CapVerdict.withinLimit
            : CapVerdict.overLimit,
        demand: d.shearStressY,
        capacity: d.qCu,
        unit: 'N/mm2',
        note: 'The cap is square, so the two axes give the same figure, his C123.',
      ),
      CapCheck(
        name: 'Flexure, x',
        verdict: d.flexureOk ? CapVerdict.withinLimit : CapVerdict.overLimit,
        demand: d.momentX,
        capacity: d.muMaxX,
        unit: 'kNm',
        note:
            'As ${d.asX.toStringAsFixed(0)} mm2, his C137, against Mu,max of Table 4-1.',
      ),
      CapCheck(
        name: 'Flexure, y',
        verdict: d.flexureOk ? CapVerdict.withinLimit : CapVerdict.overLimit,
        demand: d.momentY,
        capacity: d.muMaxY,
        unit: 'kNm',
        note: 'As ${d.asY.toStringAsFixed(0)} mm2, his C138.',
      ),
      CapCheck(
        name: 'Bearing under the column',
        verdict: d.bearingOk ? CapVerdict.withinLimit : CapVerdict.overLimit,
        demand: d.i.puKn,
        capacity: d.bearingCapacityKn,
        unit: 'kN',
        note: 'cl 4-2-4-1 with the factor of 2, his C163.',
      ),
      CapCheck(
        name: 'Anchorage',
        verdict: d.anchorageOk ? CapVerdict.withinLimit : CapVerdict.overLimit,
        demand: d.ldAdopted,
        capacity: d.availableAnchorage,
        unit: 'mm',
        note: 'L_d against the length from the column face to the cap edge less the cover, his C175.',
      ),
      CapCheck(
        name: 'Crack width',
        verdict: d.crackOk ? CapVerdict.withinLimit : CapVerdict.overLimit,
        demand: d.wk,
        capacity: d.i.exposureWmaxMm,
        unit: 'mm',
        note: 'The tightest number on the sheet, his C189. This is what decides the bar size.',
      ),
      CapCheck(
        name: 'Pile spacing',
        verdict: d.spacingOk ? CapVerdict.withinLimit : CapVerdict.overLimit,
        demand: d.minSpacing,
        capacity: d.i.pileDiameterMm * 3,
        unit: 'mm',
        note: 'Centre to centre against 3 phi, his C54.',
      ),
      CapCheck(
        name: 'Strut and node stress',
        verdict: CapVerdict.notComputed,
        unit: '-',
        note: 'This print of the code sets no strut or node stress limit, so the tie is sized and its stress is not checked.',
      ),
    ];
  }

  final PileCapDesign d;
  late final List<CapCheck> checks;

  int get overLimit =>
      checks.where((c) => c.verdict == CapVerdict.overLimit).length;
  int get notComputed =>
      checks.where((c) => c.verdict == CapVerdict.notComputed).length;

  double get qMax => d.qMax;
  double get qMin => d.qMin;
  double get sumQ => d.sumQ;
  double get qUpColumn => d.qUpColumnStress;
  double get qCupColumn => d.qCup;
  double get qUpPile => d.qUpPileStress;
  double get qCupPile => d.qCupPile;
  double get boColumn => d.criticalPerimeter;
  double get dPunch => d.d;
  double get mX => d.momentX;
  double get mY => d.momentY;
  double get asFlexure => d.asX;
  double get asCrack => d.asCrackX;
  double get asMin => d.asMinPerMetre;
  double get asProvidedPerM => d.asPerMetre;
  int get barCount => d.barsX;
  double get barSpacing => d.spacingX;
  double get clearSpacing => d.spacingX - d.i.bottomBarMm;
  double get fs => d.fs;
  double get wk => d.wk;
  double get wMax => d.i.exposureWmaxMm;
}

PileCapResult designPileCap(PileCapInput input) =>
    PileCapResult(PileCapDesign(input));
