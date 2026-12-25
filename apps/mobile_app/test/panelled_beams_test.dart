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
}
