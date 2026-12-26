import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/verdict_order.dart';

// The rule: FAIL first, then REVIEW, then no verdict at all, and PASS only when
// every line is a pass. These cases are the defect they were written against -
// a wall report reduced three check strings with `startsWith` and returned a
// pass for anything that matched nothing, so a check that never ran read as a
// pass.

void main() {
  const pass = 'PASS on both routes';

  test('a check with no word at all is a review, never a pass', () {
    expect(
      worstVerdict(['OK capacity', '', 'OK moment'], passLine: pass),
      startsWith('REVIEW'),
    );
  });

  test('a failure outranks an uncomputed check, wherever it sits', () {
    expect(
      worstVerdict(['', 'REVIEW: enter t', 'FAIL 12 > 10 kN'], passLine: pass),
      startsWith('FAIL'),
    );
    expect(
      worstVerdict(['FAIL 12 > 10 kN', '', 'REVIEW: enter t'], passLine: pass),
      startsWith('FAIL'),
    );
  });

  test('a review outranks an uncomputed check', () {
    expect(
      worstVerdict(['', 'REVIEW: enter t'], passLine: pass),
      startsWith('REVIEW'),
    );
  });

  test('a word that is neither a pass nor a verdict is a review', () {
    // 'AS HIS FILE' and 'LOCAL' are status words the app prints. They are not
    // failures and they are not passes, and the pass line used to take them.
    expect(
      worstVerdict(['OK a', 'AS HIS FILE'], passLine: pass),
      startsWith('REVIEW'),
    );
    expect(
      worstVerdict(['PASS | M+ 80 against 96', 'OK b'], passLine: pass),
      pass,
    );
  });

  test('a pass needs every line to be a pass', () {
    expect(worstVerdict(['OK a', 'OK b'], passLine: pass), pass);
  });

  test('an empty list is a pass only because there is nothing to fail', () {
    expect(worstVerdict(const [], passLine: pass), pass);
  });
}
