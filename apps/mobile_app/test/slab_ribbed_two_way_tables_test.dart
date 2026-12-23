import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/slab_ribbed_two_way_tables.dart';

void main() {
  test('table 6-2-b puts 100% of the load on the two directions', () {
    for (final r in kAlphaBetaIncompleteFlange.keys) {
      final row = twoWayAlphaBeta(r, flange: CompressionFlange.incomplete)!;
      expect(row.sum, closeTo(1.0, 1e-9), reason: 'r=$r');
      expect(row.interpolated, isFalse);
      expect(row.basis, 'Table 6-2-b, p.6-15');
    }
  });

  test('table 6-2-a does not: α+β < 1 on every printed row', () {
    for (final r in kAlphaBetaCompleteFlange.keys) {
      final row = twoWayAlphaBeta(r, flange: CompressionFlange.complete)!;
      expect(row.sum, lessThan(1.0), reason: 'r=$r');
    }
    expect(
      twoWayAlphaBeta(1.0, flange: CompressionFlange.complete)!.sum,
      closeTo(0.792, 1e-9),
    );
    expect(
      twoWayAlphaBeta(2.0, flange: CompressionFlange.complete)!.sum,
      closeTo(0.902, 1e-9),
    );
  });

  test('the printed values are the printed values, both tables', () {
    expect(
      twoWayAlphaBeta(1.4, flange: CompressionFlange.complete)!.alpha,
      closeTo(0.660, 1e-9),
    );
    expect(
      twoWayAlphaBeta(1.4, flange: CompressionFlange.complete)!.beta,
      closeTo(0.172, 1e-9),
    );
    expect(
      twoWayAlphaBeta(1.4, flange: CompressionFlange.incomplete)!.alpha,
      closeTo(0.797, 1e-9),
    );
    expect(
      twoWayAlphaBeta(1.4, flange: CompressionFlange.incomplete)!.beta,
      closeTo(0.203, 1e-9),
    );
  });

  test('a value between two printed rows is interpolated, and says so', () {
    final row = twoWayAlphaBeta(1.45, flange: CompressionFlange.incomplete)!;
    expect(row.interpolated, isTrue);
    expect(row.alpha, closeTo((0.797 + 0.834) / 2, 1e-9));
    expect(row.beta, closeTo((0.203 + 0.166) / 2, 1e-9));
  });

  test('r outside the printed range is refused, not clamped', () {
    expect(twoWayAlphaBeta(0.9, flange: CompressionFlange.complete), isNull);
    expect(twoWayAlphaBeta(2.1, flange: CompressionFlange.complete), isNull);
    expect(
      twoWayAlphaBeta(double.nan, flange: CompressionFlange.complete),
      isNull,
    );
  });

  test('the two tables disagree, which is the whole point of keeping both', () {
    for (final r in kAlphaBetaCompleteFlange.keys) {
      final a = twoWayAlphaBeta(r, flange: CompressionFlange.complete)!;
      final b = twoWayAlphaBeta(r, flange: CompressionFlange.incomplete)!;
      expect(b.alpha, greaterThan(a.alpha), reason: 'r=$r');
    }
  });
}
