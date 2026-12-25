import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/panelled_beams.dart';

/// The lecture's first worked example, 10.5 x 12.0 m, ts = 100 mm, fcu 25,
/// fy 360, wAverage 13.87 kN/m2, B1 at 4.00 m with t = 700 and b = 250.
PanelledBeamDesign b1(PanelledShares s) => panelledBeamFor(
  wAverageKnm2: 13.87,
  share: s.alpha,
  spacingM: 4.0,
  spanM: 10.5,
  otherSpacingM: 3.5,
  slabThicknessMm: 100,
  beamWidthMm: 250,
  beamDepthMm: 700,
  coverMm: 50,
  barMm: 22,
  fcu: 25,
  fy: 360,
)!;

PanelledBeamDesign b2(PanelledShares s) => panelledBeamFor(
  wAverageKnm2: 13.87,
  share: s.beta,
  spacingM: 3.5,
  spanM: 12.0,
  otherSpacingM: 4.0,
  slabThicknessMm: 100,
  beamWidthMm: 250,
  beamDepthMm: 700,
  coverMm: 70,
  barMm: 22,
  fcu: 25,
  fy: 360,
)!;

void main() {
  final shares = panelledShares(longSpanM: 12.0, shortSpanM: 10.5)!;

  test('the shares are Grashoff at g = 1.143, as the lecture prints', () {
    expect(shares.spanRatio, closeTo(1.1429, 0.0001));
    expect(shares.alpha, closeTo(0.63, 0.005));
    expect(shares.beta, closeTo(0.37, 0.005));
    expect(shares.alpha + shares.beta, closeTo(1.0, 1e-12));
    expect(shares.basis, contains('PRACTICE'));
    expect(shares.basis, contains('6-2-4'));
  });

  test('B1: the lecture numbers, line load to bars', () {
    final d = b1(shares);
    expect(d.lineLoadKNm, closeTo(34.95, 0.06));
    expect(d.momentKNm, closeTo(481.6, 1.0));
    expect(d.angleDeg, closeTo(60.0, 0.1));
    expect(d.reduction, closeTo(0.866, 0.001));
    expect(d.designMomentKNm, closeTo(417.0, 1.0));
    expect(d.flangeWidthMm, closeTo(1850, 1));
    // Two layers of phi 22 move the steel's centroid down: d is measured to
    // the centroid, not to the bar's surface, and the lecture's 650 assumes the
    // surface. The engine starts at 639 for one layer and settles at 616 for
    // the two layers the bars actually need.
    expect(d.effectiveDepthMm, closeTo(616, 2));
    expect(d.layers, 2);
    expect(d.asMm2, closeTo(2228, 40));
    expect(d.bars, '6 phi 22 in 2 layers');
    expect(d.refused, isFalse);
  });

  test('B1: the shear is the code cracked value, not the lecture 0.24', () {
    final d = b1(shares);
    expect(d.shearKN, closeTo(183.6, 1.0));
    expect(d.qU, closeTo(1.19, 0.02));
    expect(d.qCuCracked, closeTo(0.49, 0.01));
    expect(d.qCu, closeTo(0.65, 0.01));
    expect(d.qSu, closeTo(0.70, 0.02));
    // 191 mm if d were the lecture's 650; the printed q_cu and the two layers
    // bring it to 179.
    expect(d.stirrupSpacingMm, closeTo(179, 4));
    expect(d.qUmax, closeTo(2.86, 0.02));
  });

  test('B2: the long direction takes the smaller share', () {
    final d = b2(shares);
    expect(d.lineLoadKNm, closeTo(17.96, 0.06));
    // The lecture prints M2 = 201.1 kN.m here. Its own numbers do not give it:
    // w2 = 17.96, L = 12.0 and theta = 60 give 280.0, which is what this
    // engine computes. The printed 201.1 is recorded as an inconsistency in the
    // worked example, not copied.
    expect(d.designMomentKNm, closeTo(280.0, 2.0));
    expect(d.layers, 2);
    expect(d.bars, '4 phi 25 in 2 layers');
  });

  test('a section over the shear ceiling refuses with the page', () {
    final d = panelledBeamFor(
      wAverageKnm2: 40,
      share: 0.6,
      spacingM: 4.0,
      spanM: 10.0,
      otherSpacingM: 4.0,
      slabThicknessMm: 100,
      beamWidthMm: 250,
      beamDepthMm: 400,
      coverMm: 50,
      barMm: 22,
      fcu: 25,
      fy: 360,
    )!;
    expect(d.refused, isTrue);
    expect(d.refusal, contains('4-27'));
  });

  test('no bar size is invented when the steel is not a number', () {
    expect(barDiameterFor(double.nan, widthMm: 250, coverMm: 50), isNull);
    expect(barDiameterFor(-5, widthMm: 250, coverMm: 50), isNull);
    expect(
      panelledBeamFor(
        wAverageKnm2: double.nan,
        share: 0.6,
        spacingM: 4,
        spanM: 10,
        otherSpacingM: 4,
        slabThicknessMm: 100,
        beamWidthMm: 250,
        beamDepthMm: 700,
        coverMm: 50,
        barMm: 22,
        fcu: 25,
        fy: 360,
      ),
      isNull,
    );
  });

  test('nothing is designed from a missing span', () {
    expect(panelledShares(longSpanM: 0, shortSpanM: 10), isNull);
    expect(
      panelledBeamFor(
        wAverageKnm2: 13.87,
        share: 0.63,
        spacingM: 0,
        spanM: 10.5,
        otherSpacingM: 3.5,
        slabThicknessMm: 100,
        beamWidthMm: 250,
        beamDepthMm: 700,
        coverMm: 50,
        barMm: 22,
        fcu: 25,
        fy: 360,
      ),
      isNull,
    );
  });
  _perimeterAndHangers();
  _secondExample();
  _shakerTable();
}

void _perimeterAndHangers() {
  group('perimeter beams B3/B4', () {
    // Lecture 2 slide 30: b = 300, t = 700, (o.w.)u = 1.4 * 0.3 * 0.7 * 25 =
    // 7.35 kN/m, and w3 = 7.35 + 2.625 * 13.87 = 43.75 kN/m.
    final b3 = perimeterBeamFor(
      wAverageKnm2: 13.87,
      areaFactorM: 2.625,
      spanM: 10.5,
      beamWidthMm: 300,
      beamDepthMm: 700,
      coverMm: 50,
      barMm: 16,
      fcu: 25,
      fy: 360,
    )!;

    test('own weight and line load match the lecture', () {
      expect(b3.selfWeightKNm, closeTo(7.35, 0.005));
      expect(b3.lineLoadKNm, closeTo(43.75, 0.02));
    });

    test('the interior coefficient is the larger of the two', () {
      expect(b3.momentInteriorKNm / b3.momentEdgeKNm, closeTo(11 / 9, 1e-9));
      expect(b3.designMomentKNm, b3.momentInteriorKNm);
    });

    test('the basis says PRACTICE and names the clause that is silent', () {
      expect(b3.basis, contains('PRACTICE'));
      expect(b3.basis, contains('6-2-4 p.6-16'));
    });

    test('a zero factor is refused rather than guessed', () {
      expect(
        perimeterBeamFor(
          wAverageKnm2: 13.87,
          areaFactorM: 0,
          spanM: 10.5,
          beamWidthMm: 300,
          beamDepthMm: 700,
          coverMm: 50,
          barMm: 16,
          fcu: 25,
          fy: 360,
        ),
        isNull,
      );
    });
  });

  group('hangers', () {
    test('the lecture band is 0.1 to 0.2 of the crossing steel', () {
      final h = hangerSteelFor(2228);
      expect(h.low, closeTo(222.8, 0.05));
      expect(h.high, closeTo(445.6, 0.05));
      expect(h.basis, contains('PRACTICE'));
    });
  });

  group('the lecture second example 12.0 x 10.0', () {
    // Slide 45 uses Dr Shaker's table for r = 1.20: alpha 0.45, beta 0.25.
    // Grashoff on the same ratio gives 0.6747 / 0.3253. The two are different
    // methods and the engine follows Grashoff (slide 7), so the test records
    // both numbers instead of forcing the engine onto the table's.
    test('Grashoff shares of r = 1.2 sum to one and favour the short span', () {
      final s = panelledShares(longSpanM: 12.0, shortSpanM: 10.0)!;
      expect(s.alpha + s.beta, closeTo(1.0, 1e-9));
      expect(s.alpha, closeTo(0.6747, 5e-4));
      expect(s.beta, closeTo(0.3253, 5e-4));
    });
  });
}

void _secondExample() {
  group('the lecture second example 12.0 x 10.0, the whole chain', () {
    // Slides 36 to 39 design this panel with Dr Shaker's table (p.178):
    // r = 1.20 gives alpha 0.45 and beta 0.25, B1 takes 0.79 t/m' and
    // M = 20.87 t.m on a 10.0 m span. The engine follows the Grashoff shares
    // (slide 7), so its load and moment are not those numbers; what the test
    // checks is that the chain is whole - shares, load, moment, flange, depth,
    // steel, shear, stirrups - and that nothing is refused on a panel that the
    // lecture designs by hand.
    final shares = panelledShares(longSpanM: 12.0, shortSpanM: 10.0)!;
    final b1 = panelledBeamFor(
      wAverageKnm2: 13.87,
      share: shares.alpha,
      spacingM: 4.0,
      spanM: 10.0,
      otherSpacingM: 3.5,
      slabThicknessMm: 100,
      beamWidthMm: 250,
      beamDepthMm: 700,
      coverMm: 50,
      barMm: 22,
      fcu: 25,
      fy: 360,
    )!;

    test('the shares are Grashoff and add to one', () {
      expect(shares.alpha + shares.beta, closeTo(1.0, 1e-9));
      expect(shares.spanRatio, closeTo(1.2, 1e-9));
    });

    test('the moment is the line load over L squared over eight', () {
      expect(b1.momentKNm, closeTo(b1.lineLoadKNm * 10.0 * 10.0 / 8, 1e-6));
    });

    test('nothing is refused and every number is a number', () {
      expect(b1.refusal, isNull);
      expect(b1.flangeWidthMm, closeTo(1850, 1e-6));
      expect(b1.effectiveDepthMm, greaterThan(0));
      expect(b1.asMm2, greaterThan(0));
      expect(b1.qU, greaterThan(0));
      expect(b1.qU, lessThan(b1.qUmax));
      expect(b1.stirrupSpacingMm.isFinite, isTrue);
    });

    test('the depth is computed for the bar the sheet names', () {
      // Two layers of phi 22: 700 - 50 - 22 - 12.5 = 615.5 mm. A phi 25 would
      // move it, which is why the diameter is part of the depth.
      expect(b1.barMm, 22);
      expect(b1.effectiveDepthMm, closeTo(615.5, 0.01));
    });

    test('the panelled beam gets the clause minimum, and says which governs', () {
      // cl 4-2-1-2-ح p.4-10. Before this the steel was the flexure alone and
      // the minimum was never compared: a beam the moment barely loaded came
      // out at one bar.
      //
      // B1: 250 x 700 with a 1850 flange and a 100 slab, A_c = 335000 mm2. The
      // mild 0.25 per cent of A_c is 837.5 mm2, the moment's steel is 2227.6,
      // so the moment governs here and the row says so.
      expect(b1.asFlexMm2, closeTo(2227.6, 1.0));
      expect(b1.asMinMm2, closeTo(837.5, 1.0));
      expect(b1.governedByMinimum, isFalse);
      expect(b1.asMm2, closeTo(2227.6, 1.0));
      expect(b1.minNote, contains('4-2-1-2-ح'));
    });

    test('a lightly loaded panelled beam is set by the minimum', () {
      // 3 kN/m2 on a 4 x 4 m panel, 250 x 600 with a 120 slab: the moment asks
      // for 60.9 mm2, which is one bar. The clause's floor is 615.0 mm2 - the
      // percentage of A_c, 246000 mm2 at the mild 0.25 per cent - and that is
      // what the beam is built with.
      final light = panelledBeamFor(
        wAverageKnm2: 3.0,
        share: 0.5,
        spacingM: 4.0,
        spanM: 4.0,
        otherSpacingM: 4.0,
        slabThicknessMm: 120,
        beamWidthMm: 250,
        beamDepthMm: 600,
        coverMm: 25,
        barMm: 16,
        fcu: 30,
        fy: 400,
      )!;
      expect(light.asFlexMm2, closeTo(60.9, 0.5));
      expect(light.asMinMm2, closeTo(615.0, 1.0));
      expect(light.governedByMinimum, isTrue);
      expect(light.asMm2, closeTo(615.0, 1.0));
      expect(light.bars, '4 phi 16');
    });
  });
}

void _shakerTable() {
  group('the shares by the table', () {
    test('a printed row is used as printed', () {
      final t = panelledSharesTable(longSpanM: 12.0, shortSpanM: 10.0);
      expect(t.refusal, isNull);
      expect(t.shares!.alpha, closeTo(0.45, 1e-9));
      expect(t.shares!.beta, closeTo(0.25, 1e-9));
      expect(t.shares!.basis, contains('p.178'));
      expect(t.shares!.basis, contains('do not add to one'));
    });

    test('between two rows the value is interpolated and the line says so', () {
      // r = 12.0 / 10.5 = 1.1429, between 1.05 and 1.20: t = 0.619
      final t = panelledSharesTable(longSpanM: 12.0, shortSpanM: 10.5);
      expect(t.refusal, isNull);
      expect(t.shares!.alpha, closeTo(0.4119, 1e-3));
      expect(t.shares!.beta, closeTo(0.2881, 1e-3));
      expect(t.shares!.basis, contains('Interpolated linearly'));
    });

    test('outside the printed rows the call is refused, not extrapolated', () {
      final low = panelledSharesTable(longSpanM: 10.0, shortSpanM: 10.0);
      expect(low.shares, isNull);
      expect(low.refusal, contains('1.05'));
      final high = panelledSharesTable(longSpanM: 15.0, shortSpanM: 10.0);
      expect(high.shares, isNull);
      expect(high.refusal, contains('1.37'));
    });
  });
}
