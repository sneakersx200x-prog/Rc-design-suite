// The clear-spacing check for one finished design, as a check and not as a
// condition.
//
// Each element designs the way it already does: the beam searches depth and
// width, the footing sizes itself from the pressure. Nothing here changes a
// search or a size. It answers one question about the steel that came out - can
// it be poured at the clear spacing clause 7-3-3-1 asks for - and, when it
// cannot, it carries the numbers and the moves.
//
// The rule on changing the user's inputs: a beam's width is his, so a beam that
// does not fit is reported, never widened here. A footing's size is computed,
// not typed, so widening one is the calculation finishing its own job - and
// that widening is done in the footing's own engine, which is a separate step.

import 'dart:math' as math;

import 'aggregate_engine.dart';

// NOT WIRED: nothing in the app calls this yet. It is tested and it is right,
// and until an element's screen calls it, it guards nothing. Listed in
// docs/notes/aggregate-and-piles.md under "what is wired and what is not".
/// Bars needed for an area, at one diameter.
int barsForArea(double asMm2, double barDiaMm) {
  if (barDiaMm <= 0) return 0;
  final area = math.pi * barDiaMm * barDiaMm / 4;
  return (asMm2 / area).ceil();
}

// NOT WIRED: nothing in the app calls this yet. It is tested and it is right,
// and until an element's screen calls it, it guards nothing. Listed in
// docs/notes/aggregate-and-piles.md under "what is wired and what is not".
/// A beam's bottom steel: one row unless the caller says otherwise.
///
/// The count comes from the area the flexure asked for, the clear spacing from
/// the width the section has. Nothing is changed: if it does not fit, the answer
/// says what the section would need to be.
SpacingAudit beamSpacingAudit({
  required double widthMm,
  required double coverMm,
  required double barDiaMm,
  required double asMm2,
  required double nominalMaxAggMm,
  int rows = 1,
  double stirrupMm = 0,
}) {
  final count = barsForArea(asMm2, barDiaMm);
  final perRow = rows <= 1 ? count : (count / rows).ceil();
  return spacingAudit(
    widthMm: widthMm,
    // The cover is to the outside of the link, so the bars sit one link in.
    coverMm: coverMm + stirrupMm,
    barDiaMm: barDiaMm,
    barsPerRow: perRow,
    rows: rows,
    nominalMaxAggMm: nominalMaxAggMm,
    requiredAreaMm2: asMm2,
  );
}

// NOT WIRED: nothing in the app calls this yet. It is tested and it is right,
// and until an element's screen calls it, it guards nothing. Listed in
// docs/notes/aggregate-and-piles.md under "what is wired and what is not".
/// A footing's mesh: the engine already gives the centre-to-centre spacing, so
/// the clear spacing is that less one bar.
SpacingAudit footingSpacingAudit({
  required double widthMm,
  required double coverMm,
  required double barDiaMm,
  required double spacingC2cMm,
  required int bars,
  required double nominalMaxAggMm,
  required double asMm2,
}) {
  final clear = spacingC2cMm - barDiaMm;
  final req = spacingRequirement(
    barDiaMm: barDiaMm,
    nominalMaxAggMm: nominalMaxAggMm,
  );
  final pass = clear >= req.requiredMm;
  final fixes = pass
      ? const <SpacingFix>[]
      : spacingFixes(
          requiredSpacingMm: req.requiredMm,
          widthMm: widthMm,
          coverMm: coverMm,
          barDiaMm: barDiaMm,
          barCount: bars,
          requiredAreaMm2: asMm2,
        );
  return SpacingAudit(
    requirement: req,
    clearMm: clear,
    pass: pass,
    review: req.review,
    fixes: fixes,
    line: pass
        ? 'المسافة الصافية ${clear.toStringAsFixed(0)} لا تقل عن '
              '${req.requiredMm.toStringAsFixed(0)} (${req.governing})'
        : 'المسافة الصافية ${clear.toStringAsFixed(0)} أقل من '
              '${req.requiredMm.toStringAsFixed(0)} (${req.governing}) — الشبكة دي مش هتتصب',
  );
}
