// Pinned against the workbook's own two-way panel: البلاطات Slabs row 24
// (5 x 6 m, ratio 1.2, case 4, both continuity codes 1, wu 12.853, fy 400,
// fcu 25). Every expected value below is the workbook's cell, not a rounded
// restatement of it.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/slab_two_way.dart';

void main() {
  final d = designTwoWaySolid(
    shortSpan: 5,
    longSpan: 6,
    wuKnm2: 12.853,
    wDeadKnm2: 6.895,
    wLiveKnm2: 2.0,
    fcu: 25,
    fy: 400,
    coverMm: 20,
    barMm: 10,
    shortContinuity: 1,
    longContinuity: 1,
    thicknessOverrideMm: 140,
  )!;

  test('beta_p by Eq 4-82 is the workbook 0.5', () {
    expect(d.betaP, closeTo(0.5, 1e-9)); // Slabs!BM24
  });

  test('the case number from the two continuity codes is 4', () {
    expect(d.caseNumber, 4); // Slabs!P24
  });

  test('the code route reproduces Eq 6-8 moments to the digit', () {
    expect(d.alpha, closeTo(0.45, 1e-9)); // Slabs!BW24
    expect(d.beta, closeTo(0.243055555555556, 1e-9)); // Slabs!BX24
    expect(d.mPosShortCode, closeTo(14.459625, 1e-5)); // Slabs!BY24
    expect(d.mPosLongCode, closeTo(11.246375, 1e-5)); // Slabs!BZ24
  });

  test('the design takes the larger of the two routes in each direction', () {
    // Table 16.63 against code 14.46 short, so the table governs sagging here.
    expect(d.mPosShort, closeTo(16.62856875, 1e-5));
    expect(d.mPosShortTable, closeTo(16.62856875, 1e-5));
    expect(d.mPosShort, greaterThanOrEqualTo(d.mPosShortCode));
    expect(d.mPosLong, greaterThanOrEqualTo(d.mPosLongCode));
    // The numbers are the review's values now, not pasted into its sentence.
    expect(d.reviews.first.values, contains('16.63'));
    expect(d.reviews.first.values, contains('14.46'));
  });

  test('the plate route reproduces the four design moments', () {
    expect(d.mPosShort, closeTo(16.62856875, 1e-5)); // Slabs!AB24
    expect(d.mNegShort, closeTo(20.605, 5e-3)); // Slabs!AC24
    expect(d.mPosLong, closeTo(12.089853125, 1e-5)); // Slabs!AE24
    expect(d.mNegLong, closeTo(17.689, 5e-3)); // Slabs!AF24
  });

  test('a panel exactly 6.00 m long is outside Eq 4-82 and takes span/depth', () {
    // Slabs!U24 = 134.529: the sheet applied Eq 4-82 to this panel, which is
    // exactly 6.00 m on the long side. The clause (4-3-1-3-2, p. 4-66) covers
    // «بحور أقل من ٦ متر» - less than six metres - so 6.00 m is not inside it
    // and the app does not take the equation here. The sheet's number stays on
    // record; the app's requirement is the span/depth one.
    // The ratio is on the short span: 5000/40 = 125 mm. Eq 4-82's 134.69 is
    // the skip-deflection permission, and a 6.00 m span is outside it, so it
    // does not size this panel: 125 mm governs and the deflection calculation
    // is what closes it, which the screen shows as PARTIAL until it exists.
    expect(d.thicknessRequired, closeTo(125, 0.6));
    expect(d.thicknessPath.skipDeflectionAvailable, isFalse);
    expect(d.thickness, 140);
    expect(d.thicknessOk, isTrue);
  });

  test('his steel weight expression is the provided areas, top at 0.4', () {
    // Slabs!AU24 for the solid slab: ((BH + BJ) + 0.4*(BI + BK)) * 0.00785 with
    // his provided areas 448.799, 560.999, 392.699, 523.599 = 10.011 kg/m².
    final w = TwoWayDesign.steelWeightFromProvided(
      shortSagging: 448.798950512828,
      shortHogging: 560.998688141035,
      longSagging: 392.699081698724,
      longHogging: 523.598775598299,
    );
    expect(w, closeTo(10.011, 0.002));
  });

  test(
    'the bars chosen provide at least the required area and stay in limits',
    () {
      final b = d.bars;
      expect(b[0].providedMm2, greaterThanOrEqualTo(d.asPosShort));
      expect(b[1].providedMm2, greaterThanOrEqualTo(d.asNegShort));
      expect(b[2].providedMm2, greaterThanOrEqualTo(d.asPosLong));
      expect(b[3].providedMm2, greaterThanOrEqualTo(d.asNegLong));
      for (final line in b) {
        expect(line.spacingMm, inInclusiveRange(75, 250));
        expect(kSlabBars, contains(line.diameter));
      }
      expect(d.steelKgPerM2Provided, greaterThan(d.steelKgPerM2));
    },
  );

  test(
    'anchorage follows his ladder: 50 diameters at fcu 30, 1.3 for a top bar',
    () {
      // أشكال الحديد Bars L39 / L40 with d_bb = 10 and fcu 30.
      expect(anchorageLengthMm(barMm: 10, fcu: 30), closeTo(500, 1e-9));
      expect(
        anchorageLengthMm(barMm: 10, fcu: 30, top: true),
        closeTo(650, 1e-9),
      );
      expect(anchorageLengthMm(barMm: 10, fcu: 20), closeTo(600, 1e-9));
      // The 300 mm floor holds for a small bar in strong concrete.
      expect(anchorageLengthMm(barMm: 6, fcu: 45), closeTo(300, 1e-9));
    },
  );

  test('a panel of ratio 1.2 is two-way and both directions are designed', () {
    expect(d.twoWay, isTrue);
    expect(d.asPosShort, greaterThan(d.asMinPerMetreMm2 - 1e-9));
    expect(d.asPosLong, greaterThan(d.asMinPerMetreMm2 - 1e-9));
    expect(d.flexureOk, isTrue);
    expect(d.shearOk, isTrue);
  });

  test('beta_p is the continuous edge over the perimeter, not one minus it', () {
    // Hand-computed from Eq 4-82 (cl. 4-3-1-5-2, p. 4-66), not from the engine:
    //   t = a (0.85 + fy/1600) / (15 + 25/(b/a) + 10 beta_p), a = short span.
    // For a 4.00 by 5.00 panel: a = 4000, b/a = 1.25, fy 400, so
    //   the numerator is 4000 * 1.1 = 4400 and the first two terms are 35.
    TwoWayDesign at(int shortC, int longC) => designTwoWaySolid(
      shortSpan: 4,
      longSpan: 5,
      wuKnm2: 10,
      wDeadKnm2: 6,
      wLiveKnm2: 2,
      fcu: 25,
      fy: 400,
      coverMm: 20,
      barMm: 10,
      shortContinuity: shortC,
      longContinuity: longC,
    )!;

    // No continuous edge at all: beta_p is 0 and the equation gives
    // 4400 / 35 = 125.7 mm. It used to give 100 mm here, because beta_p was
    // inverted to 1 and the panel was sized as a fully continuous one.
    final free = at(0, 0);
    expect(free.betaP, closeTo(0, 1e-9));
    expect(free.thicknessRequired, closeTo(125.71, 0.05));

    // Both directions continuous: beta_p 1, 4400 / 45 = 97.8 mm, and the
    // 100 mm floor is what a slab is never thinner than.
    final held = at(2, 2);
    expect(held.betaP, closeTo(1, 1e-9));
    expect(held.thicknessRequired, closeTo(100, 1e-9));

    // Continuous on one long edge only: 5 m of the 18 m perimeter, 0.278.
    expect(at(1, 0).betaP, closeTo(5 / 18, 1e-9));
  });
}
