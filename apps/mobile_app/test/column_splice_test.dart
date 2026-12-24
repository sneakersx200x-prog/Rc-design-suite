// The column splice is the code's, and it moves with the bar.
//
// The sheet carries one 1040 mm in column J of every row. That is 1.3 L_d at
// φ16 and nothing at any other size: at φ12 the code asks 780 mm, at φ20 it
// asks 1300. A schedule that prints 1040 for every column has copied the
// sheet's defect, so this holds the splice to the diameter.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedules.dart';

void main() {
  test('the splice is not one number: it moves with the bar', () {
    final s12 = columnSpliceMm(12, fcu: 30, fy: 400)!;
    final s16 = columnSpliceMm(16, fcu: 30, fy: 400)!;
    final s20 = columnSpliceMm(20, fcu: 30, fy: 400)!;
    // ignore: avoid_print
    print(
      'φ12 ${s12.toStringAsFixed(0)} mm, φ16 ${s16.toStringAsFixed(0)} mm, '
      'φ20 ${s20.toStringAsFixed(0)} mm',
    );
    expect(s12, lessThan(s16));
    expect(s16, lessThan(s20));
    // Not a small difference: a fixed value would show as equal here.
    expect(s20 - s12, greaterThan(400));
    // The sheet's 1040 mm clears the code at φ16 and is short at φ20.
    expect(s16, lessThanOrEqualTo(1040));
    expect(s20, greaterThan(1040));
  });
}
