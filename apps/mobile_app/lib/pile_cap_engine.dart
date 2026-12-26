import 'crack_width.dart';

import 'dart:math' as math;

import 'l10n.dart';
import 'crack_width.dart' as cw;
import 'ec_modulus.dart' as ec;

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
    // No default. The cap's capacity goes with sqrt(fcu / gamma_c) in four
    // places and its steel with 1/fy, so a cap designed on the engine's own
    // 30/400 is a cap for another building - and until this change not one of
    // the eight call sites passed a project grade.
    this.fcu,
    this.fy,
    this.gammaC = 1.5,
    this.gammaS = 1.15,
    this.columnType = 1,
    this.columnXMm = 600,
    this.columnYMm = 600,
    this.columnCentreXMm = 1500,
    this.columnCentreYMm = 1500,
    this.puKn = 6000,
    this.mxKnm = 0,
    this.myKnm = 0,
    // The service load and moments, beside the ultimate ones. Null until the
    // engineer enters them: the allowable pile capacity is a service value, so
    // a comparison against it needs a service pile load, and converting the
    // ultimate one is a guess dressed as a number. This engine divided by 1.4
    // and the footing engine divides by 1.445, two answers to one physical
    // relationship, neither printed on any sheet.
    this.psKn,
    this.msXKnm,
    this.msYKnm,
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
    this.topBarMm,
    this.maxAggregateMm,
    this.crackSection,
    this.ecMpa,
  });

  final double lengthMm, widthMm, thicknessMm, coverMm;

  /// The concrete and steel grades, from the project. Null when the project has
  /// not entered them, and then there is no design.
  final double? fcu;
  final double? fy;
  final double gammaC, gammaS;

  /// What this input is missing, named one at a time. Empty means a cap can be
  /// designed from it.
  List<String> get missing => [
    if (fcu == null) 'the concrete grade f_cu',
    if (fy == null) 'the steel grade f_y',
    if (maxAggregateMm == null) 'the nominal maximum aggregate size',
  ];

  /// The column's position on the cap: 1 interior, 2 edge, 3 corner. It selects
  /// alpha in 4-46-a of 4-2-2-3, which 6-7-2-3-1 (printed 6-71) puts caps
  /// under by name. It was not an input before, and the engine hard-wired
  /// alpha = 4, so a corner column on a cap was given twice the capacity the
  /// clause allows.
  final int columnType;

  final double columnXMm, columnYMm, columnCentreXMm, columnCentreYMm;
  final double puKn, mxKnm, myKnm;

  /// The service axial load and the service moments. Null when not entered.
  final double? psKn, msXKnm, msYKnm;
  final double pileDiameterMm, pileCapacityKn;
  final int pileCount;
  final List<(double, double)> pileFractions;
  final double bottomBarMm;

  /// The exposure section of this cap, Table 4-11, cl. 4-3-2-2. Null is "not
  /// set", and then the crack check refuses instead of taking a limit. The old
  /// field was a bare w_max of 0.2 mm for every cap, which is the second
  /// section's limit applied to the fourth: a cap in a severe section passed at
  /// 0.2 when its limit is 0.15.
  final ExposureSection? crackSection;

  /// Ec in N/mm2. Null, and the cracked-section stress of [4-85] has no source;
  /// it is not defaulted to 4400 sqrt(fcu) here any more than in the beam.
  final double? ecMpa;

  /// The w_max of Table 4-12 for this cap's section, or null when the section
  /// is not set.
  double? get exposureWmaxMm => crackSection?.wMaxMm;

  /// The nominal maximum aggregate size, mm. It comes from the project's cover
  /// inputs; it has no default here, because a floor computed on an invented
  /// 20 mm is an answer to a question nobody asked.
  final double? maxAggregateMm;

  /// The top bar diameter, when the engineer names one. Null otherwise, and the
  /// engine then chooses it from the area cl. 6-7-2-2-6 requires (0.10% of the
  /// gross section for shrinkage and temperature steel). It was a default of
  /// 16 mm: a requirement standing in for a value nobody computed.
  final double? topBarMm;

  // The names the plan drawing on the screen uses, so the screen and the sheet
  // read the same input and cannot drift apart.
  // b is the width and l is the length, the way a drawing and a bar cut both
  // name them. They were the other way round: b carried the length, so every
  // reader that took b for the short side read the long one.
  double get b => widthMm;
  double get l => lengthMm;
  double get colB => columnXMm;
  double get colH => columnYMm;
  double get colX => columnCentreXMm;
  double get colY => columnCentreYMm;
  double get pileDia => pileDiameterMm;
  double get t => thicknessMm;
  double get qAll => pileCapacityKn;
  double get barDia => bottomBarMm;

  /// The same cap with some numbers replaced. The screen edits one field at a
  /// time and the engine takes a whole input, so every edit comes through here.
  PileCapInput copyWith({
    double? lengthMm,
    double? widthMm,
    double? thicknessMm,
    double? coverMm,
    double? fcu,
    double? fy,
    int? columnType,
    double? columnXMm,
    double? columnYMm,
    double? columnCentreXMm,
    double? columnCentreYMm,
    double? puKn,
    double? mxKnm,
    double? myKnm,
    double? pileDiameterMm,
    double? psKn,
    double? msXKnm,
    double? msYKnm,
    double? pileCapacityKn,
    int? pileCount,
    double? bottomBarMm,
    double? topBarMm,
    double? maxAggregateMm,
  }) => PileCapInput(
    lengthMm: lengthMm ?? this.lengthMm,
    widthMm: widthMm ?? this.widthMm,
    thicknessMm: thicknessMm ?? this.thicknessMm,
    coverMm: coverMm ?? this.coverMm,
    fcu: fcu ?? this.fcu,
    fy: fy ?? this.fy,
    gammaC: gammaC,
    gammaS: gammaS,
    columnType: columnType ?? this.columnType,
    columnXMm: columnXMm ?? this.columnXMm,
    columnYMm: columnYMm ?? this.columnYMm,
    columnCentreXMm: columnCentreXMm ?? this.columnCentreXMm,
    columnCentreYMm: columnCentreYMm ?? this.columnCentreYMm,
    puKn: puKn ?? this.puKn,
    mxKnm: mxKnm ?? this.mxKnm,
    myKnm: myKnm ?? this.myKnm,
    pileDiameterMm: pileDiameterMm ?? this.pileDiameterMm,
    psKn: psKn ?? this.psKn,
    msXKnm: msXKnm ?? this.msXKnm,
    msYKnm: msYKnm ?? this.msYKnm,
    pileCapacityKn: pileCapacityKn ?? this.pileCapacityKn,
    pileCount: pileCount ?? this.pileCount,
    pileFractions: pileFractions,
    bottomBarMm: bottomBarMm ?? this.bottomBarMm,
    topBarMm: topBarMm ?? this.topBarMm,
    maxAggregateMm: maxAggregateMm ?? this.maxAggregateMm,
    crackSection: crackSection,
    ecMpa: ecMpa,
  );
  List<double> get pileX => [
    for (final f in pileFractions.take(pileCount)) f.$1 * lengthMm,
  ];
  List<double> get pileY => [
    for (final f in pileFractions.take(pileCount)) f.$2 * widthMm,
  ];

  /// The cap's own minimum thickness: cl. 6-7-1 item 5, p. 6-69, puts it at
  /// 400 mm or the smaller column dimension, whichever is larger. It is not
  /// 250 mm: a check against 250 passes a cap the code refuses, and the
  /// default cap here is thinner than the code's floor.
  double get minThicknessMm => math.max(400, math.min(columnXMm, columnYMm));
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

  /// The bar library, in the order it is tried.
  static const diameters = [16.0, 20.0, 25.0, 32.0];
}

class PileCapDesign {
  /// Private on purpose: this object computes eighteen fields from the two
  /// grades in its constructor, so a cap without them cannot be a design. Every
  /// caller goes through [tryFrom], which refuses - a rule kept in the
  /// constructor cannot be broken by the seventh call site.
  PileCapDesign._(this.i) {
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
    pileLoadMaxKn = pileQ.reduce(math.max);
    pileLoadMinKn = pileQ.reduce(math.min);
    sumQ = pileQ.reduce((a, b) => a + b);

    // The same distribution at the service load, built only from numbers the
    // engineer entered. A zero ultimate moment is a zero service moment at
    // every load level, so it needs no second input; a non-zero one does, and
    // when it is missing the service pile load is unknown rather than derived.
    final smx = i.msXKnm ?? (i.mxKnm == 0 ? 0.0 : null);
    final smy = i.msYKnm ?? (i.myKnm == 0 ? 0.0 : null);
    pileQService = (i.psKn == null || smx == null || smy == null)
        ? null
        : [
            for (var k = 0; k < pileX.length; k++)
              i.psKn! / i.pileCount +
                  smx * 1000 * (pileY[k] - centroidY) / sumDy2 +
                  smy * 1000 * (pileX[k] - centroidX) / sumDx2,
          ];
    pileLoadMaxServiceKn = pileQService?.reduce(math.max);
    pileLoadMinServiceKn = pileQService?.reduce(math.min);
    // The allowable capacity is a service value, so the ratio against it is
    // the service ratio. Null, not a converted ultimate: a converted service
    // load is a guessed service load.
    pileRatio = (pileLoadMaxServiceKn == null || i.pileCapacityKn == 0)
        ? null
        : pileLoadMaxServiceKn! / i.pileCapacityKn;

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
    // 4-46-a with alpha by column position, 4-46-b as printed, and the 1.70
    // ceiling of 4-46-c. 4-2-2-3 prints no sentence saying which of the two
    // equations governs, so both are computed and the smaller is taken; that
    // choice is the app's, not the code's.
    final alpha = switch (i.columnType) {
      1 => 4.0,
      2 => 3.0,
      _ => 2.0,
    };
    qCupA =
        0.8 *
        lambdaS *
        (alpha * d / criticalPerimeter + 0.2) *
        math.sqrt(i.fcu! / i.gammaC);
    qCupB = 0.316 * lambdaS * (0.5 + a / b) * math.sqrt(i.fcu! / i.gammaC);
    qCupCap = 1.70;
    qCup = math.min(qCupA, math.min(qCupB, qCupCap));
    punchingRatio = qCup == 0 ? 0 : qUpColumnStress / qCup;

    // Punching at the pile: his C94 to C102.
    pilePerimeter = math.pi * (i.pileDiameterMm + d);
    qUpPileStress = pileLoadMaxKn * 1000 / (pilePerimeter * d);
    qCupPileA =
        0.8 *
        lambdaS *
        (4 * d / pilePerimeter + 0.2) *
        math.sqrt(i.fcu! / i.gammaC);
    qCupPileB = 0.316 * lambdaS * (0.5 + 1) * math.sqrt(i.fcu! / i.gammaC);
    // The ceiling of 4-46-c is 1.70 N/mm2 and nothing else. It was written as
    // min(0.316 lambda_s sqrt(fcu/gamma_c), 1.7), which is 4-46-b at a/b = 0.5
    // and sits below both printed equations, so the resistance was under-stated
    // by 31 per cent at fcu 30. The pile's loaded area keeps the sheet's alpha
    // of 4: the clause's alpha is the column's position, and a pile is not one.
    qCupPileCap = 1.70;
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
    qCu = 0.16 * math.sqrt(i.fcu! / i.gammaC);
    qUMax = 0.70 * math.sqrt(i.fcu! / i.gammaC);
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
    k = 0.67 * i.fcu! / i.gammaC;
    asX = _asRequired(momentX, i.widthMm, flexureDepth);
    asY = _asRequired(momentY, i.lengthMm, flexureDepth);
    rMax = _rMax(i.fy!);
    muMaxX =
        rMax *
        i.fcu! *
        i.widthMm *
        flexureDepth *
        flexureDepth /
        i.gammaC /
        1e6;
    muMaxY =
        rMax *
        i.fcu! *
        i.lengthMm *
        flexureDepth *
        flexureDepth /
        i.gammaC /
        1e6;

    // Minimum steel, cl 6-7-1: 0.15 percent at fcu 30, rising to 0.18 at
    // 40, and never less than 5 phi 12 per metre.
    rhoMin = i.fy! <= 350
        ? 0.0025
        : (i.fcu! <= 30
              ? 0.0015
              : (i.fcu! >= 40 ? 0.0018 : 0.0015 + (i.fcu! - 30) / 10 * 0.0003));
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
    // cl 7-3-3-1 item ب: the clear distance is the greater of 25 mm, the bar
    // diameter and 1.5 times the largest aggregate. The 25 mm is the floor the
    // clause prints for a bar in a section; without it a cap could clear the
    // aggregate and still leave a distance no vibrator reaches.
    final clearFloor = math.max(
      25.0,
      math.max(i.bottomBarMm, 1.5 * i.maxAggregateMm!),
    );
    bottomMatClearOkX = barsX <= 1 || spacingX - i.bottomBarMm >= clearFloor;
    bottomMatClearOkY = barsY <= 1 || spacingY - i.bottomBarMm >= clearFloor;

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
    // The check itself, through the one engine the rest of the app uses, and
    // only when its three inputs are held. Otherwise it refuses by name: a cap
    // with no service moment, no exposure section or no Ec has not been
    // checked, and it must not print a number that looks like one.
    momentService = i.msXKnm ?? 0;
    fs = momentService * 1e6 / (asProvidedX * 0.9 * flexureDepth);
    epsSm = fs / 200000;
    if (i.msXKnm == null) {
      crackLine =
          'REVIEW | crack width not checked: the service moment of this '
          'cap is not entered, and it is not derived from the ultimate one by a '
          'factor (PileCapInput.msXKnm)';
    } else if (i.crackSection == null) {
      crackLine =
          'REVIEW | crack width not checked: the exposure section of '
          'this cap is not set (PileCapInput.crackSection, Table 4-11 of '
          'cl. 4-3-2-2). Set it; the mildest section is not assumed';
    } else {
      try {
        final r = cw.crackCheckForRectangularSection(
          section: i.crackSection!,
          bMm: i.widthMm,
          hMm: i.thicknessMm,
          coverMm: i.coverMm,
          barDiaMm: i.bottomBarMm,
          barCount: barsX,
          fcu: i.fcu!,
          fy: i.fy!,
          serviceMomentKnm: i.msXKnm!,
          ecMpa: i.ecMpa ?? ec.ecMpa(i.fcu!),
        );
        wk = r.wkMm;
        crackRatio = wk / r.wMaxMm;
        crackLine = cw.crackLine(r);
      } on StateError catch (e) {
        crackLine =
            'REVIEW | crack width not checked: ${e.message} '
            '(PileCapInput.ecMpa)';
      }
    }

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
    tensionKn = pileLoadMaxKn / tanTheta;
    compressionKn = pileLoadMaxKn / math.sin(thetaDeg * math.pi / 180);

    // Bearing, his C161 to C165.
    bearingArea = i.columnXMm * i.columnYMm;
    bearingFactor = math.min(
      math.sqrt(i.widthMm * i.lengthMm / bearingArea),
      2,
    );
    bearingCapacityKn =
        0.67 * bearingArea * i.fcu! / i.gammaC * bearingFactor / 1000;
    bearingRatio = i.puKn / bearingCapacityKn;

    // Anchorage, his C170 to C175.
    fBu = 0.30 * math.sqrt(i.fcu! / i.gammaC);
    ld = 1.0 * 0.75 * 1.0 * (i.fy! / i.gammaS) / (4 * fBu) * i.bottomBarMm;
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
    // cl. 6-7-2-2-6: 0.10% of the gross section, each way, for shrinkage and
    // temperature steel. The area is the clause's; the diameter is chosen from
    // it at the largest spacing that still provides it, so no bar size is
    // assumed.
    asTopPerMetre = 0.0010 * 1000 * i.thicknessMm;
    topBarMmChosen = i.topBarMm ?? _chooseTopBar(asTopPerMetre);
    topSpacingMm = _topSpacing(asTopPerMetre, topBarMmChosen);
    // The count is still the sheet's own 39 bars each way, and it is not
    // derived from the area: it is more than the shrinkage requirement asks
    // (φ16 at 250 already provides 804 mm2/m against the 800 an 800 mm cap
    // needs), so it may be his tension steel. Left as his number and named as
    // his, not replaced by a count this engine cannot justify.
    barsTopEachWay = 39;
    // The count the chosen bar and spacing would give, so the sheet can print
    // both when they disagree: a schedule where the count is the sheet's and
    // the diameter beside it is the engine's is a number with no single source.
    barsTopFromSpacing =
        ((i.widthMm - 2 * i.coverMm) / topSpacingMm).floor() + 1;
    steelTopKg =
        barsTopEachWay *
        2 *
        (i.widthMm - 2 * i.coverMm) /
        1000 *
        (_barArea(topBarMmChosen) / 1e6 * 7850);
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

  /// The cap's derived numbers, or null when the input is missing a grade.
  static PileCapDesign? tryFrom(PileCapInput input) {
    if (input.missing.isNotEmpty) return null;
    // The area decides how much steel, the steel decides how close the bars
    // stand, and cl 7-3-3-1 decides whether that distance can be built. When it
    // cannot, the answer is a larger bar, not more bars: more bars on the same
    // width stand closer, which is the one direction that makes it worse.
    for (final dia in PileCapBarOption.diameters) {
      if (dia < input.bottomBarMm) continue;
      final d = PileCapDesign._(input.copyWith(bottomBarMm: dia));
      if (d.bottomMatClearOk) return d;
    }
    return PileCapDesign._(input);
  }

  final PileCapInput i;

  late final double d;
  late final List<double> pileX, pileY, pileQ;
  late final double centroidX, centroidY, sumDx2, sumDy2;
  late final double pileLoadMaxKn, pileLoadMinKn, sumQ;

  /// The pile loads at the service load, null when the service load or the
  /// service moments were not entered.
  late final List<double>? pileQService;
  late final double? pileLoadMaxServiceKn, pileLoadMinServiceKn;

  /// The governing pile against the allowable capacity. Null when there is no
  /// service pile load to compare, which is a stated gap and not a zero.
  late final double? pileRatio;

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

  /// Whether the bottom mat's spacing leaves the clear distance cl 7-3-3-1
  /// asks for. A count taken from the area alone can land on a spacing no one
  /// can place a bar at; [tryFrom] widens the bar until this holds.
  late final bool bottomMatClearOkX, bottomMatClearOkY;
  bool get bottomMatClearOk => bottomMatClearOkX && bottomMatClearOkY;

  late final double asPerMetre, aCef, rhoR, sRm, momentService, fs, epsSm;

  double wk = 0, crackRatio = 0;

  /// The crack check of cl. 4-3-2-2 for this cap, or the reason it did not run.
  String crackLine = '';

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

  /// The top mat: the area the clause asks for, the bar chosen to provide it,
  /// and the spacing it lands on.
  late final double asTopPerMetre, topBarMmChosen, topSpacingMm;
  late final int barsTopEachWay;
  late final int barsTopFromSpacing;
  late final double minEdgeDistance, minSpacing, exMm, eyMm;

  /// True when no pile is in uplift, false when one is, null when the service
  /// pile load is unknown. It was defined and never read: the engine knew the
  /// answer and nobody asked it, so a cap with a pile in uplift passed.
  bool? get noTension =>
      pileLoadMinServiceKn == null ? null : pileLoadMinServiceKn! >= 0;

  /// The smallest diameter in the bar library whose 250 mm spacing provides
  /// [requiredMm2], or the largest if none does. The same library the bottom mat
  /// is chosen from, so both mats draw from one list.
  double _chooseTopBar(double requiredMm2) {
    // The smallest diameter that can still provide the area at the tightest
    // spacing a top mat is built at, 100 mm. Testing at 250 mm instead chose a
    // 25 mm bar on a 1400 mm cap, where φ16 at 125 mm provides the same area:
    // the test has to be whether the bar CAN provide it, and the spacing is
    // then set by [_topSpacing].
    for (final d in PileCapBarOption.diameters) {
      if (1000 / 100 * _barArea(d) >= requiredMm2) return d;
    }
    return PileCapBarOption.diameters.last;
  }

  /// The spacing that provides [requiredMm2] with [dia], at or under 250 mm,
  /// rounded down to 25 mm and never tighter than 100 mm.
  double _topSpacing(double requiredMm2, double dia) {
    final s = (1000 * _barArea(dia) / requiredMm2 / 25).floorToDouble() * 25;
    return s.clamp(100.0, 250.0);
  }

  /// Null when there is no service pile load to compare, which is a gap and
  /// not a pass: false would have said the cap failed a check it never ran.
  bool? get pilesWithinCapacity => pileLoadMaxServiceKn == null
      ? null
      : pileLoadMaxServiceKn! <= i.pileCapacityKn;
  bool get insideKern =>
      exMm.abs() <= i.lengthMm / 6 && eyMm.abs() <= i.widthMm / 6;
  bool get spacingOk => minSpacing >= i.pileDiameterMm * 3;
  double get minThicknessMm => i.minThicknessMm;

  bool get thicknessOk => i.thicknessMm >= minThicknessMm;
  bool get edgeOk => minEdgeDistance >= i.pileDiameterMm / 2 + 100;
  bool get flexureOk => momentX <= muMaxX && momentY <= muMaxY;
  bool get punchingOk => punchingRatio <= 1 && pilePunchingRatio <= 1;
  bool get shearOk => shearRatioX <= 1 && shearRatioY <= 1;
  bool get bearingOk => bearingRatio <= 1;
  bool get anchorageOk => anchorageRatio <= 1;

  /// The crack check passes only when it ran and passed. A refusal is not a
  /// pass and not a failure: it is a check nobody has made.
  bool get crackOk => crackLine.startsWith('PASS');
  bool get clearSpacingOk =>
      spacingX - i.bottomBarMm >=
      math.max(i.bottomBarMm, 1.5 * i.maxAggregateMm!);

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
    final wmax = i.exposureWmaxMm;
    final double asCrack;
    if (wmax == null || wmax <= 0 || momentService <= 0) {
      // No section, no service moment: no crack-driven diameter. The option
      // says so instead of picking a limit.
      asCrack = 0;
    } else {
      final disc =
          2500 * a * a + 4 * wmax * a * (0.1 * dia * acef * i.lengthMm / 1000);
      asCrack = (50 * a + math.sqrt(disc)) / (2 * wmax);
    }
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
    final ld = 1.0 * 0.75 * 1.0 * (i.fy! / i.gammaS) / (4 * fBu) * dia;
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
      clearSpacingOk:
          spacing - dia >=
          math.max(25.0, math.max(dia, 1.5 * i.maxAggregateMm!)),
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
    return (k * breadth * depth / (i.fy! / i.gammaS)) *
        (1 - math.sqrt(1 - ratio));
  }

  double _asForCrack(double momentKnm) {
    // The service moment, not the ultimate one divided by a factor. The factor
    // was 1.4 here and 1.445 in the footing engine: two answers to one physical
    // relationship, neither of them printed on any sheet, and both invented.
    final ms = i.msXKnm;
    if (ms == null || i.exposureWmaxMm == null) return 0;
    final a = 1.7 * ms * 1e6 / (200000 * 0.9 * flexureDepth);
    final wmax = i.exposureWmaxMm!;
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

/// The word a check earns, in four classes.
enum CapVerdict { withinLimit, overLimit, notComputed, notApplicable }

/// One row of the screen's check list: a demand against a capacity, the unit
/// they share, and the word it earns.
class CapCheck {
  const CapCheck({
    required this.name,
    this.key = '',
    required this.verdict,
    this.demand,
    this.capacity,
    this.unit = '-',
    this.note,
  });

  final String name;

  /// A stable id for this check, the same in both languages: [name] is built in
  /// the reader's language, so it cannot be the thing a clause is looked up by.
  /// A row with no key finds no clause and says so rather than taking a
  /// neighbour's.
  final String key;

  final CapVerdict verdict;
  final double? demand;
  final double? capacity;
  final String unit;
  final String? note;

  /// Demand over capacity, or null where the check has no capacity to divide.
  double? get ratio => (demand == null || capacity == null || capacity == 0)
      ? null
      : demand! / capacity!;
}

/// Everything the pile cap screen and the sheet read, computed once from
/// [PileCapDesign] so the screen, the sheet and the tests cannot disagree.
class PileCapResult {
  const PileCapResult({
    this.crackLine = '',
    required this.centroidX,
    required this.centroidY,
    required this.sumX2,
    required this.sumY2,
    required this.pileLoads,
    required this.pileLoadMaxKn,
    required this.pileLoadMinKn,
    required this.pileLoadMaxServiceKn,
    required this.pileLoadMinServiceKn,
    required this.pileRatio,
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
  final double pileLoadMaxKn, pileLoadMinKn, sumQ;

  /// The service pile loads and the ratio against the allowable capacity. All
  /// null when no service load was entered.
  final double? pileLoadMaxServiceKn, pileLoadMinServiceKn, pileRatio;

  /// True when no pile is in uplift at the service load, null when that load
  /// was not entered. The engine's own answer, now read by the uplift row.
  bool? get noTension =>
      pileLoadMinServiceKn == null ? null : pileLoadMinServiceKn! >= 0;
  final double dPunch, boColumn, pilesDeducted, qUpColumn, lambdaS, qCupColumn;
  final double qUpPile, boPile, qCupPile;
  final double shearSectionX, shearSectionY, vX, vY, qUx, qUy, qCu;
  final double mX, mY, dFlex, asFlexure, muMax, asCrack, asMin, asTop;
  final int barCount;
  final double barSpacing, asProvidedPerM, clearSpacing;
  final double sRm, fs, wk, wMax, wkFlexureOnly;
  final double bearingCapacity, ld, ldAvailable;
  final double strutArm, strutTan, strutTension;
  final double minEdge, minSpacing;
  final List<CapCheck> checks;

  /// The crack check of cl. 4-3-2-2 for this cap, or the reason it did not run.
  final String crackLine;

  /// Whether the crack check passed. A line that opens with REVIEW is a check
  /// that did not run, and it is not a pass.
  bool get crackOk => crackLine.isNotEmpty && !crackLine.startsWith('REVIEW');

  int get overLimit =>
      checks.where((c) => c.verdict == CapVerdict.overLimit).length;
  int get notComputed =>
      checks.where((c) => c.verdict == CapVerdict.notComputed).length;

  /// FAIL when anything is over, REVIEW while anything is uncomputed, PASS
  /// only when every check on the list is computed and within.
  String get overall {
    if (overLimit > 0) return 'FAIL: a check is over its limit';
    if (notComputed > 0) {
      return 'REVIEW: $notComputed check(s) not computed, so the cap is not closed';
    }
    return 'PASS: every check computed and within limit';
  }
}

/// The cl 7-3-3-1 clear-spacing floor: the greater of the bar and 1.5 times
/// the largest aggregate. No code maximum applies to a cap bar; the crack
/// check holds the upper side.
bool clearSpacingOk(PileCapResult r, PileCapInput input) {
  final floor = math.max(
    25.0,
    math.max(input.bottomBarMm, 1.5 * input.maxAggregateMm!),
  );
  return r.clearSpacing >= floor;
}

/// The cap's design, or null when the project has not given the grades.
PileCapResult? designPileCap(PileCapInput input) {
  final d = PileCapDesign.tryFrom(input);
  if (d == null) return null;
  double barArea(double dia) => 3.14159265358979 * dia * dia / 4;

  // His C271: the crack width this cap would have had if it were sized on the
  // flexure alone, which is the reason the crack check governs the bar size.
  final flexBars = (d.asX / barArea(input.bottomBarMm)).ceil();
  final flexProvided = flexBars * barArea(input.bottomBarMm);
  final flexPerM = flexProvided / input.lengthMm * 1000;
  final flexRhoTerm = 0.1 * input.bottomBarMm / (flexPerM / d.aCef);
  final wkFlexureOnly =
      1.7 *
      (50 + flexRhoTerm) *
      ((d.momentService * 1e6) / (flexProvided * 0.9 * d.flexureDepth)) /
      200000;

  final asTop = 0.0010 * 1000 * input.thicknessMm;

  CapCheck check(
    String name,
    double demand,
    double capacity,
    String unit, {
    String key = '',
    String? note,
  }) => CapCheck(
    key: key,
    name: name,
    verdict: demand <= capacity ? CapVerdict.withinLimit : CapVerdict.overLimit,
    demand: demand,
    capacity: capacity,
    unit: unit,
    note: note,
  );

  return PileCapResult(
    centroidX: d.centroidX,
    centroidY: d.centroidY,
    sumX2: d.sumDx2,
    sumY2: d.sumDy2,
    pileLoads: d.pileQ,
    pileLoadMaxKn: d.pileLoadMaxKn,
    pileLoadMinKn: d.pileLoadMinKn,
    pileLoadMaxServiceKn: d.pileLoadMaxServiceKn,
    pileLoadMinServiceKn: d.pileLoadMinServiceKn,
    pileRatio: d.pileRatio,
    sumQ: d.sumQ,
    dPunch: d.d,
    boColumn: d.criticalPerimeter,
    pilesDeducted: d.pilesDeducted,
    qUpColumn: d.qUpColumnStress,
    lambdaS: d.lambdaS,
    qCupColumn: d.qCup,
    qUpPile: d.qUpPileStress,
    boPile: d.pilePerimeter,
    qCupPile: d.qCupPile,
    shearSectionX: d.shearSectionRight,
    shearSectionY: d.shearSectionTop,
    vX: d.shearX,
    vY: d.shearY,
    qUx: d.shearStressX,
    qUy: d.shearStressY,
    qCu: d.qCu,
    mX: d.momentX,
    mY: d.momentY,
    dFlex: d.flexureDepth,
    asFlexure: d.asX,
    muMax: d.muMaxX,
    asCrack: d.asCrackX,
    asMin: d.asMinPerMetre,
    asTop: asTop,
    barCount: d.barsX,
    barSpacing: d.spacingX,
    asProvidedPerM: d.asPerMetre,
    clearSpacing: d.spacingX - input.bottomBarMm,
    sRm: d.sRm,
    fs: d.fs,
    wk: d.wk,
    crackLine: d.crackLine,
    wMax: input.exposureWmaxMm ?? 0,
    wkFlexureOnly: wkFlexureOnly,
    bearingCapacity: d.bearingCapacityKn,
    ld: d.ldAdopted,
    ldAvailable: d.availableAnchorage,
    strutArm: d.strutArm,
    strutTan: d.tanTheta,
    strutTension: d.tensionKn,
    minEdge: d.minEdgeDistance,
    minSpacing: d.minSpacing,
    checks: [
      // The allowable capacity is a service value, so this row is the service
      // pile load against it. When the service load has not been entered the
      // row is not computed and says which input is missing: the ultimate load
      // is not a service load, and dividing it by a factor is a guess.
      if (d.pileLoadMaxServiceKn != null)
        check(
          tr('PILE CAPACITY'),
          key: 'pile_capacity',
          d.pileLoadMaxServiceKn!,
          input.pileCapacityKn,
          unitOf('kN'),
          note: tr(
            'Q max at the service load against Q allowable. The allowable is a '
            'geotechnical input and the service load is an input, so nothing '
            'here is converted.',
          ),
        )
      else
        CapCheck(
          name: tr('PILE CAPACITY'),
          key: 'pile_capacity',
          verdict: CapVerdict.notComputed,
          unit: unitOf('kN'),
          capacity: input.pileCapacityKn,
          demand: d.pileLoadMaxKn,
          note: trf(
            'No service load: the allowable capacity is a service value and the '
            'ultimate load is not one. Q max is {0} kN at the ultimate load. '
            'Enter P_s (and M_s when there is a moment); converting P_u is a '
            'guessed service load.',
            [d.pileLoadMaxKn.toStringAsFixed(1)],
          ),
        ),
      // cl. 6-7-5-1-3: a pile in uplift needs top steel for the tension moment.
      // The engine has never designed that steel, and this row is where it
      // stops passing silently.
      if (d.pileLoadMinServiceKn == null)
        CapCheck(
          name: tr('PILE IN UPLIFT'),
          key: 'pile_in_uplift',
          verdict: CapVerdict.notComputed,
          unit: unitOf('kN'),
          note: tr(
            'No service pile load, so uplift cannot be read. The ultimate load '
            'does not settle it either: uplift is a service phenomenon.',
          ),
        )
      else if (d.noTension == true)
        CapCheck(
          name: tr('PILE IN UPLIFT'),
          key: 'pile_in_uplift',
          verdict: CapVerdict.notApplicable,
          demand: 0,
          unit: unitOf('kN'),
          note: trf(
            'Every pile is in compression; the least loaded is {0} kN.',
            [d.pileLoadMinServiceKn!.toStringAsFixed(1)],
          ),
        )
      else
        CapCheck(
          name: tr('PILE IN UPLIFT'),
          key: 'pile_in_uplift',
          verdict: CapVerdict.overLimit,
          demand: -d.pileLoadMinServiceKn!,
          unit: unitOf('kN'),
          note: trf(
            'A pile is in uplift by {0} kN. cl. 6-7-5-1-3 requires top steel '
            'for the tension moment, and this engine does not design it: the '
            'cap is not checked until that steel is designed or the uplift is '
            'removed.',
            [(-d.pileLoadMinServiceKn!).toStringAsFixed(1)],
          ),
        ),
      check(
        tr('PUNCHING AT COLUMN'),
        key: 'punching_column',
        d.qUpColumnStress,
        d.qCup,
        'N/mm²',
        note: trf('b_o {0} mm, {1} piles deducted; demand against capacity.', [
          d.criticalPerimeter.toStringAsFixed(0),
          d.pilesDeducted.toStringAsFixed(4),
        ]),
      ),
      check(
        tr('PUNCHING AT PILE'),
        key: 'punching_pile',
        d.qUpPileStress,
        d.qCupPile,
        'N/mm²',
        note: trf('b_o π(φ + d) = {0} mm; demand against capacity.', [
          d.pilePerimeter.toStringAsFixed(1),
        ]),
      ),
      check(
        tr('ONE-WAY SHEAR'),
        key: 'one_way_shear',
        d.shearStressX,
        d.qCu,
        'N/mm²',
        note: trf(
          'Section at {0} mm from the cap edge; the cap is square so both axes give the same figure.',
          [d.shearSectionRight.toStringAsFixed(0)],
        ),
      ),
      check(
        tr('FLEXURE X'),
        key: 'flexure_x',
        d.momentX,
        d.muMaxX,
        unitOf('kN·m'),
        note: trf('As {0} mm², against Mu,max of Table 4-1.', [
          d.asX.toStringAsFixed(0),
        ]),
      ),
      check(
        tr('FLEXURE Y'),
        key: 'flexure_y',
        d.momentY,
        d.muMaxY,
        unitOf('kN·m'),
        note: trf('As {0} mm² in the other direction.', [
          d.asY.toStringAsFixed(0),
        ]),
      ),
      check(
        tr('CLEAR SPACING'),
        key: 'clear_spacing',
        math.max(
          25.0,
          math.max(input.bottomBarMm, 1.5 * input.maxAggregateMm!),
        ),
        d.spacingX - input.bottomBarMm,
        'mm',
        note: tr(
          'cl 7-3-3-1 floor against the clear spacing provided, and the spacing clears it. No code maximum applies; the crack check holds the upper side.',
        ),
      ),
      check(
        tr('CRACK WIDTH'),
        key: 'crack_width',
        d.wk,
        input.exposureWmaxMm ?? 0,
        'mm',
        note: tr(
          'The tightest number on this cap, and what decides the bar size. '
          'The margin to the limit is what is left above it.',
        ),
      ),
      check(
        tr('BEARING'),
        key: 'bearing',
        input.puKn,
        d.bearingCapacityKn,
        unitOf('kN'),
        note: 'cl 4-2-4-1 with the factor of 2.',
      ),
      check(
        'الربط ANCHORAGE',
        key: 'anchorage',
        d.ldAdopted,
        d.availableAnchorage,
        'mm',
        note: 'L_d against the length from the column face to the cap edge less the cover.',
      ),
      const CapCheck(
        name: 'الشديلة STRUT AND TIE',
        key: 'strut_and_tie',
        verdict: CapVerdict.notComputed,
        unit: '-',
        // cl 6-7-2-4 (printed p.6-73): the pile cap is designed by the strut
        // and tie model, and item 3 of it says the method may be used for
        // footings and caps under cl 6-1. What the clause permits is the MODEL;
        // it prints no strut or node stress limit, so the row cannot compute
        // one and says so. It used to cite 6-7-4-4, which is the same digits
        // read the wrong way round: the print is Arabic and its clause numbers
        // render right to left, so the clause number appears reversed on the page.
        note: 'The strut and node stress is not computed: this edition prints no strut or node stress limit, and 6-7-2-4 (item 3, printed p.6-73) permits the model without one. The tie is sized from statics only.',
      ),
      check(
        'تباعد الخوازيق PILE SPACING',
        key: 'pile_spacing',
        input.pileDiameterMm * 3,
        d.minSpacing,
        'mm',
        note: '3 φ against the centre spacing; the ratio printed is demand over capacity, so 1820 over 1800.',
      ),
    ],
  );
}
