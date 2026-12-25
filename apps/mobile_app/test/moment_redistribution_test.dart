import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/moment_redistribution.dart';

// The acceptance case is line X1 of the reference workbook, «تحليل Calc» rows
// 48 and 14697: three 5.0 m spans, w_D 35.6052667 and w_L 5.3333333 kN/m.
const _supports = [63.9665625, 104.568722222222, 104.568722222222, 63.9665625];
const _spans = [84.5655793996104, 42.644375, 84.5655793996104];

void main() {
  test('the sheet\'s beam comes out at its own numbers', () {
    final r = redistributeMoments(
      supportMoments: _supports,
      spanMoments: _spans,
    )!;
    expect(r.supportMoments[0], closeTo(63.9665625, 1e-9));
    expect(r.supportMoments[1], closeTo(94.11185, 1e-9));
    expect(r.supportMoments[2], closeTo(94.11185, 1e-9));
    expect(r.supportMoments[3], closeTo(63.9665625, 1e-9));
    expect(r.spanMoments[0], closeTo(89.7940155107215, 1e-9));
    expect(r.spanMoments[1], closeTo(53.1012472222222, 1e-9));
    expect(r.spanMoments[2], closeTo(89.7940155107215, 1e-9));
    expect(r.appliedFraction, 0.10);
    expect(r.cappedBySection, isFalse);
  });

  test('the drop is exactly ten percent of each interior support', () {
    final r = redistributeMoments(
      supportMoments: _supports,
      spanMoments: _spans,
    )!;
    expect(
      104.568722222222 - r.supportMoments[1],
      closeTo(10.4568722222222, 1e-9),
    );
  });

  test('the sum over the member does not move', () {
    double sum(List<double> s, List<double> m) =>
        s.fold(0.0, (a, b) => a + b) + m.fold(0.0, (a, b) => a + b);
    final r = redistributeMoments(
      supportMoments: _supports,
      spanMoments: _spans,
    )!;
    expect(
      sum(r.supportMoments, r.spanMoments),
      closeTo(sum(_supports, _spans), 1e-9),
    );
  });

  test('a section that allows less caps the fraction and says so', () {
    final r = redistributeMoments(
      supportMoments: _supports,
      spanMoments: _spans,
      permittedFraction: 0.06,
    )!;
    expect(r.appliedFraction, 0.06);
    expect(r.cappedBySection, isTrue);
    expect(r.note, contains('reduced to it'));
    expect(
      104.568722222222 - r.supportMoments[1],
      closeTo(6.2741233333333, 1e-9),
    );
  });

  test('a section that allows more still stops at the ten percent', () {
    final r = redistributeMoments(
      supportMoments: _supports,
      spanMoments: _spans,
      permittedFraction: 0.20,
    )!;
    expect(r.appliedFraction, 0.10);
    expect(r.cappedBySection, isFalse);
  });

  test('two lists that are not one member are refused', () {
    expect(
      redistributeMoments(supportMoments: [1, 2], spanMoments: [1, 2]),
      isNull,
    );
    expect(
      redistributeMoments(supportMoments: [1, 2], spanMoments: []),
      isNull,
    );
  });
}
