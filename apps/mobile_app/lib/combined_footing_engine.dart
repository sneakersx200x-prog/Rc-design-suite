// The combined footing of two columns, and the strap beam when he asks for one.
//
// The chain is his Combined Footing sheet's: geometry and centroid (cl 6-7-1-1),
// the bearing pressure (6-7-2), the rigidity gate that decides whether a linear
// pressure may be used at all (6-7-3-2, Eq [6-60-a] and [6-60-b]), then the
// ultimate pressure and the section table. This file carries the first three
// blocks; the section table, shear, punching and flexure follow.
//
// Every input is his (cells C7 to C35 of that sheet) and every output is checked
// against the cell he prints beside it, so the engine is a port of his sheet and
// not a second method.

import 'dart:math' as math;

class CombinedFootingInput {
  const CombinedFootingInput({
    this.p1Kn = 1500,
    this.p2Kn = 1500,
    this.spacingMm = 5000,
    this.c1xMm = 500,
    this.c1yMm = 500,
    this.c2xMm = 500,
    this.c2yMm = 500,
    this.gammaF = 1.4,
    this.qAllKnm2 = 200,
    this.eSoilKnm2 = 20000,
    this.kSoilKnm3 = 20000,
    this.fcu = 30,
    this.fy = 400,
    this.thicknessMm = 800,
    this.widthMm = 2000,
    this.coverMm = 75,
    this.bottomBarMm = 16,
    this.topBarMm = 12,
    this.strap = false,
    this.strapWidthMm = 400,
    this.strapDepthMm = 900,
    this.minThicknessMm = 300,
    this.concreteDensity = 25,
    this.ecKnm2 = 24100,
    this.a1MaxMm = 9000,
  });

  final double p1Kn, p2Kn, spacingMm;
  final double c1xMm, c1yMm, c2xMm, c2yMm;
  final double gammaF;
  final double qAllKnm2, eSoilKnm2, kSoilKnm3;
  final double fcu, fy;
  final double thicknessMm, widthMm, coverMm, bottomBarMm, topBarMm;
  final bool strap;
  final double strapWidthMm, strapDepthMm, minThicknessMm;
  final double concreteDensity, ecKnm2, a1MaxMm;
}

class CombinedFootingDesign {
  CombinedFootingDesign(this.i) {
    _run();
  }

  final CombinedFootingInput i;

  // Geometry and centroid.
  late final double sumServiceKn;
  late final double resultantFromC1Mm;
  late final double requiredAreaM2;
  late final double requiredLengthMm;
  late final double lengthMm;
  late final double selfWeightKn;
  late final double totalServiceKn;
  late final double a1RequiredMm;
  late final double a1Mm;
  late final double a2Mm;
  late final double centroidFromC1Mm;
  late final double eccentricityMm;
  late final double qAvgKnm2;
  late final double qMaxKnm2;
  late final double qMinKnm2;
  late final double utilisation;
  late final double effectiveDepthMm;

  // Rigidity gate, cl 6-7-3-2.
  late final double inertiaPerM;
  late final double relativeStiffnessKr;
  late final double betaPerM;
  late final double spanLimitMm;
  late final double adjacentSpacingMm;
  late final bool rigid;

  // Ultimate pressure.
  late final double totalUltimateKn;
  late final double quMaxKnm2;
  late final double quMinKnm2;

  /// The width the sheet's own B column carries, in m, for the pressure sums.
  double get widthM => i.widthMm / 1000;
  double get lengthM => lengthMm / 1000;

  void _run() {
    sumServiceKn = i.p1Kn + i.p2Kn;
    // The resultant sits where the two loads put it, measured from column 1.
    resultantFromC1Mm = sumServiceKn == 0
        ? 0
        : (i.p1Kn * 0 + i.p2Kn * i.spacingMm) / sumServiceKn;

    final netAllowable = i.qAllKnm2 - i.concreteDensity * i.thicknessMm / 1000;
    requiredAreaM2 = netAllowable <= 0 ? 0 : sumServiceKn / netAllowable;
    requiredLengthMm = requiredAreaM2 / widthM * 1000;
    lengthMm = (requiredLengthMm / 50).ceilToDouble() * 50;

    selfWeightKn =
        widthM * lengthM * (i.thicknessMm / 1000) * i.concreteDensity;
    totalServiceKn = sumServiceKn + selfWeightKn;

    // To put the base centroid under the loads' resultant, column 1 has to stand
    // a1 from the left edge, with the base symmetric about that resultant.
    a1RequiredMm = lengthMm / 2 - resultantFromC1Mm;
    a1Mm = math.min(a1RequiredMm, i.a1MaxMm);
    a2Mm = lengthMm - a1Mm - i.spacingMm;
    centroidFromC1Mm = lengthMm / 2 - a1Mm;
    eccentricityMm = centroidFromC1Mm - resultantFromC1Mm;

    qAvgKnm2 = totalServiceKn / (widthM * lengthM);
    final e = eccentricityMm / 1000;
    final l = lengthM;
    qMaxKnm2 = qAvgKnm2 * (1 + 6 * e.abs() / l);
    qMinKnm2 = qAvgKnm2 * (1 - 6 * e.abs() / l);
    utilisation = qMaxKnm2 / i.qAllKnm2;
    effectiveDepthMm = i.thicknessMm - i.coverMm - i.bottomBarMm;

    // Rigidity: a strip one metre long, its own I per metre, against the soil.
    final tM = i.thicknessMm / 1000;
    inertiaPerM = tM * tM * tM / 12;
    final bM = widthM;
    relativeStiffnessKr =
        (i.ecKnm2 * 1000) * inertiaPerM / (i.eSoilKnm2 * bM * bM * bM);
    betaPerM = math
        .pow(i.kSoilKnm3 * bM / (4 * i.ecKnm2 * 1000 * inertiaPerM), 0.25)
        .toDouble();
    spanLimitMm = betaPerM == 0 ? 0 : 1.75 / betaPerM * 1000;
    adjacentSpacingMm = i.spacingMm;
    rigid = relativeStiffnessKr >= 0.050 && adjacentSpacingMm < spanLimitMm;

    totalUltimateKn = i.gammaF * totalServiceKn;
    quMaxKnm2 = i.gammaF * qMaxKnm2;
    quMinKnm2 = i.gammaF * qMinKnm2;
  }
}
