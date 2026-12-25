import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_span_moments.dart';

void main() {
  test('the four shared cases agree with SlabMomentCase exactly', () {
    expect(spanMomentCrossCheck(), isEmpty);
  });

  test('every shared case is compared, four of them', () {
    expect(kSharedSpanMomentCases.length, 4);
  });

  test('the printed coefficients', () {
    double f(RibbedSpanMomentCase c) => ribbedSpanMomentFactor(c).factor;
    expect(f(RibbedSpanMomentCase.singleSpan), 1 / 8);
    expect(f(RibbedSpanMomentCase.endSupportOnWallHogging), -1 / 16);
    expect(f(RibbedSpanMomentCase.partlyFixedEndHogging), -1 / 24);
    expect(f(RibbedSpanMomentCase.continuousSaggingMinimum), 1 / 16);
    expect(f(RibbedSpanMomentCase.twoSpanSagging), 1 / 10);
    expect(f(RibbedSpanMomentCase.twoSpanSupportHogging), -1 / 8);
    expect(f(RibbedSpanMomentCase.multiSpanEndSupportHogging), -1 / 24);
    expect(f(RibbedSpanMomentCase.multiSpanEndSpanSagging), 1 / 10);
    expect(f(RibbedSpanMomentCase.multiSpanFirstSupportHogging), -1 / 10);
    expect(f(RibbedSpanMomentCase.multiSpanInteriorSagging), 1 / 12);
    expect(f(RibbedSpanMomentCase.multiSpanInteriorSupportHogging), -1 / 12);
  });

  test('the two-span support is 1/8, not the lecture 1/10', () {
    final m = ribbedSpanMoment(
      momentCase: RibbedSpanMomentCase.twoSpanSupportHogging,
      wKnm2: 10,
      spanM: 4,
    );
    expect(m, closeTo(-20.0, 1e-9));
    expect(
      ribbedSpanMomentFactor(RibbedSpanMomentCase.twoSpanSupportHogging).clause,
      contains('6-4-c'),
    );
  });

  test('every case names a page', () {
    for (final c in RibbedSpanMomentCase.values) {
      expect(ribbedSpanMomentFactor(c).clause, contains('p.6-'));
    }
  });
}
