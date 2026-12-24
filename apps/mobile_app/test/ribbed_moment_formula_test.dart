import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

// Eq [6-7a/b/c] p.6-8: M1 = alpha * w * a^2 / 8 and M2 = beta * w * b^2 / 8,
// `a` the short span and `b` the long one. alpha and beta are moment
// coefficients for their own direction, not shares of the load, so the two
// moments are not one number split in two and the coefficients do not add up to
// one by design.
void main() {
  RibbedTwoWayMoments moments({
    required double shortM,
    required double longM,
  }) => ribbedTwoWayMoments(
    shortSpanM: shortM,
    longSpanM: longM,
    wuKnm2: 12.85,
    liveLoadKnm2: 3,
    flangeComplete: true,
    momentCase: SlabMomentCase.simplySupported,
  )!;

  test('each direction takes its own span squared', () {
    const a = 5.0;
    const b = 7.0;
    final m = moments(shortM: a, longM: b);
    final byAlpha = m.alpha * 12.85 * a * a / 8;
    final byBeta = m.beta * 12.85 * b * b / 8;
    expect(m.mShortKNmPerM, closeTo(byAlpha, 1e-9));
    expect(m.mLongKNmPerM, closeTo(byBeta, 1e-9));
    // The long direction's moment is not beta applied to the short span.
    expect(m.mLongKNmPerM, isNot(closeTo(m.beta * 12.85 * a * a / 8, 1e-3)));
    // And the ratio is the coefficients' ratio times the spans' ratio squared.
    expect(
      m.mLongKNmPerM / m.mShortKNmPerM,
      closeTo((m.beta / m.alpha) * (b / a) * (b / a), 1e-9),
    );
  });

  test(
    'a ratio outside the printed 1.0 to 2.0 is refused, not extrapolated',
    () {
      expect(
        ribbedTwoWayAlphaBeta(r: 2.2, liveLoadKnm2: 3, flangeComplete: true),
        isNull,
      );
      expect(
        ribbedTwoWayAlphaBeta(r: 0.9, liveLoadKnm2: 3, flangeComplete: true),
        isNull,
      );
      expect(
        ribbedTwoWayAlphaBeta(r: 1.4, liveLoadKnm2: 3, flangeComplete: true),
        isNotNull,
      );
    },
  );

  test('no caveat claims the tables leave part of the load unaccounted', () {
    // The sentence that said the remainder goes to the beams and walls was
    // wrong: there is no remainder, because the coefficients are not a split.
    final panel = ribbedPanelDesign(
      dimensions: const RibbedDimensions(
        kind: RibbedKind.ribbed,
        ribSpacingMm: 500,
        ribWidthMm: 120,
        toppingMm: 70,
        depthMm: 300,
      ),
      shortSpanM: 5,
      longSpanM: 7,
      wuKnm2: 12.85,
      liveLoadKnm2: 3,
      flangeComplete: true,
      toppingMm: 70,
      coverMm: 25,
      barMm: 12,
      fcu: 30,
      fy: 400,
      oneWay: false,
    );
    for (final c in panel.caveats) {
      expect(c.toLowerCase(), isNot(contains('remainder')));
      expect(c.toLowerCase(), isNot(contains('per cent of the load')));
    }
  });

  test('the reopened complete-flange path reads table 6-2-a as it did', () {
    // Held open on 24 Dec 2026 while two readings of p.6-9 disagreed, then
    // confirmed: the page prints (أ-٢-٦), which reads 6-2-a in the print's
    // mirror numbering, and the title names ribbed slabs with a complete
    // flange. The coefficients come back as the interpolation they always were.
    // The spans the screen designs on: the effective span of a 5.00 m clear
    // span (5300) and of a 7.00 m clear span capped at 7.40 centre to centre
    // (7350), which is the panel the 0.653 came from.
    final m = moments(shortM: 5.3, longM: 7.35);
    expect(m.basis, 'Table 6-2-a, p.6-9');
    expect(m.interpolated, isTrue);
    final r = 7.35 / 5.3;
    final t = (r - 1.3) / 0.1;
    // ignore: avoid_print
    print(
      'REOPENED r=${r.toStringAsFixed(4)} '
      'alpha=${m.alpha.toStringAsFixed(3)} '
      'beta=${m.beta.toStringAsFixed(3)}',
    );
    expect(m.alpha, closeTo(0.653, 0.001));
    expect(m.alpha, closeTo(0.606 + (0.660 - 0.606) * t, 1e-9));
    expect(m.beta, closeTo(0.212 + (0.172 - 0.212) * t, 1e-9));
  });
}
