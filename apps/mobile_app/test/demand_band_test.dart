// The band either side of the line is the one that decides whether a man walks
// away from a column with nothing left over. The screen used to say INSIDE in
// green at 0.99 and OUTSIDE flat at 1.02; these tests hold the four words in
// place, so a later change cannot quietly make the middle of the range silent
// again.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/column_interaction.dart';

void main() {
  test('the four bands, and where the edges sit', () {
    expect(DemandBand.of(0.60), DemandBand.inside);
    expect(DemandBand.of(0.949), DemandBand.inside);
    // The band the screen used to call a green pass.
    expect(DemandBand.of(0.95), DemandBand.nearLimit);
    expect(DemandBand.of(0.99), DemandBand.nearLimit);
    expect(DemandBand.of(0.999), DemandBand.nearLimit);
    // The band the screen used to call a flat failure.
    expect(DemandBand.of(1.0), DemandBand.justOutside);
    expect(DemandBand.of(1.02), DemandBand.justOutside);
    expect(DemandBand.of(1.05), DemandBand.justOutside);
    expect(DemandBand.of(1.051), DemandBand.outside);
    expect(DemandBand.of(double.infinity), DemandBand.outside);
  });

  test('the middle bands are marked as edges, the outer ones are not', () {
    expect(DemandBand.inside.isEdge, isFalse);
    expect(DemandBand.nearLimit.isEdge, isTrue);
    expect(DemandBand.justOutside.isEdge, isTrue);
    expect(DemandBand.outside.isEdge, isFalse);
    expect(DemandBand.nearLimit.carries, isTrue);
    expect(DemandBand.justOutside.carries, isFalse);
  });

  test('0.99 is not the word INSIDE any more, and the margin is printed', () {
    final read = DemandReadout(
      inside: true,
      measured: DemandMeasure.moment,
      utilisation: 0.99,
      overPct: 0,
    );
    final words = demandWords(read, utilisation: 0.99);
    expect(words, contains('NEAR THE LIMIT'));
    expect(words, isNot(contains('INSIDE ·')));
    // The number that matters at 0.99 is the 1% left, not the ratio.
    expect(words, contains('1.0%'));
  });

  test('1.02 says OUTSIDE, MARGINALLY, not the same word as 1.4', () {
    DemandReadout over(double u) => DemandReadout(
      inside: false,
      measured: DemandMeasure.moment,
      utilisation: u,
      overPct: (u - 1) * 100,
    );
    expect(
      demandWords(over(1.02), utilisation: 1.02),
      contains('OUTSIDE, MARGINALLY'),
    );
    expect(demandWords(over(1.4), utilisation: 1.4), contains('OUTSIDE ·'));
    expect(
      demandWords(over(1.4), utilisation: 1.4),
      isNot(contains('MARGINALLY')),
    );
  });

  test('a comfortable pass keeps the plain word', () {
    final read = DemandReadout(
      inside: true,
      measured: DemandMeasure.moment,
      utilisation: 0.62,
      overPct: 0,
    );
    final words = demandWords(read, utilisation: 0.62);
    expect(words, contains('INSIDE'));
    expect(words, isNot(contains('NEAR THE LIMIT')));
  });
}
