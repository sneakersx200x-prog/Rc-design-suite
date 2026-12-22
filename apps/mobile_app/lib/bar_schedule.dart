// Reinforcement as real bars: a mark, a count, a diameter, a length and a
// weight, chosen from the area the design requires. The area comes from the
// beam engine; nothing here re-derives it.
//
// Deliberately absent, and named on screen rather than guessed: anchorage and
// lap lengths are not added to these lengths yet, because his Ld table is not
// transcribed. A bar length that quietly carried a guessed Ld would be worse
// than a bar length that says it stops at the support.

class BarChoice {
  const BarChoice({
    required this.mark,
    required this.count,
    required this.diameterMm,
    required this.areaMm2,
    required this.requiredMm2,
    required this.lengthM,
    required this.weightKg,
    required this.position,
  });

  final String mark;
  final int count;
  final double diameterMm;
  final double areaMm2;
  final double requiredMm2;
  final double lengthM;
  final double weightKg;
  final String position;

  String get label => '$count T${diameterMm.toStringAsFixed(0)}';
}

/// The diameters a family may design with, from his own Inputs sheet. His sheet
/// fixes one diameter per position and lets the count move; a diameter he never
/// listed is not ours to introduce, so a family's list is what it designs with.
/// Slab main 10 (Inputs C37), slab secondary 8 (C38), rib bottom 12 (C39),
/// beam bottom 16 (C40), beam top continuous 12 (C41), beam extra top 16 (C42),
/// beam stirrup 8 (C43), column bar 16 (C44), column tie 8 (C45), footing 16
/// (C46).
const hisBeamBottomMm = <double>[16];
const hisBeamTopMm = <double>[12];
const hisBeamExtraTopMm = <double>[16];
const hisBeamStirrupMm = 8.0;
const hisColumnBarMm = 16.0;
const hisColumnTieMm = 8.0;
const hisSlabMainMm = 10.0;
const hisSlabSecondaryMm = 8.0;
const hisFootingBarMm = 16.0;

/// Every diameter his Inputs list carries, for a caller that has no family.
const barDiameters = <double>[10, 12, 16, 19, 22, 25, 28, 32];

/// The unit weight of a bar, kg/m, from its diameter: d^2/162.2 as his
/// workbook's own weight formula uses.
double barKgPerM(double d) => d * d / 162.2;

/// The fewest bars of one diameter that carry [requiredMm2], preferring the
/// smallest diameter that needs no more than [maxBars] bars, and never fewer
/// than two in a bottom or top layer.
BarChoice chooseBars({
  required double requiredMm2,
  required double lengthM,
  required String position,
  required String mark,
  int minBars = 2,
  int maxBars = 8,
  List<double> allowedMm = barDiameters,
}) {
  var bestCount = 0;
  var bestD = 0.0;
  var bestArea = 0.0;
  for (final d in allowedMm) {
    final one = 3.141592653589793 * d * d / 4;
    var n = (requiredMm2 / one).ceil();
    if (n < minBars) n = minBars;
    if (n > maxBars) continue;
    final area = n * one;
    if (bestD == 0 || area < bestArea) {
      bestD = d;
      bestCount = n;
      bestArea = area;
    }
  }
  if (bestD == 0) {
    // Nothing fits inside the bar count: say so with a zero-length, zero-count
    // entry rather than an invented layout.
    return BarChoice(
      mark: mark,
      count: 0,
      diameterMm: 0,
      areaMm2: 0,
      requiredMm2: requiredMm2,
      lengthM: 0,
      weightKg: 0,
      position: position,
    );
  }
  return BarChoice(
    mark: mark,
    count: bestCount,
    diameterMm: bestD,
    areaMm2: bestArea,
    requiredMm2: requiredMm2,
    lengthM: lengthM,
    weightKg: bestCount * lengthM * barKgPerM(bestD),
    position: position,
  );
}
