// One vocabulary for an element's state, and one order of precedence.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/element_status.dart';
import 'package:astruct/slab_engine.dart';

Computed _row(String value, Verification state) =>
    Computed('row', value, '', '', state, '');

void main() {
  test('the worst row decides the element', () {
    expect(
      ElementStatus.fromRows([
        _row('12.5', Verification.codeVerified),
        _row(
          'REVIEW: the stiffness conditions are unread',
          Verification.review,
        ),
      ]),
      ElementStatus.review,
    );
    // A failing check outranks a review: a finding beats a question.
    expect(
      ElementStatus.fromRows([
        _row('REVIEW: something', Verification.review),
        _row('FAIL: cover 20 under 25', Verification.arithmeticOnly),
      ]),
      ElementStatus.fail,
    );
    // An invalid input outranks both, because nothing under it was computed.
    expect(
      ElementStatus.fromRows([
        _row('FAIL: cover 20 under 25', Verification.arithmeticOnly),
        _row('', Verification.invalid),
      ]),
      ElementStatus.invalid,
    );
    // Nothing wrong anywhere is a working element, not a pass word of its own.
    expect(
      ElementStatus.fromRows([_row('12.5', Verification.codeVerified)]),
      ElementStatus.working,
    );
    // A definition neither raises nor lowers the verdict.
    expect(
      ElementStatus.fromRows([_row('140 mm', Verification.definition)]),
      ElementStatus.working,
    );
  });

  test('the words are the same words on every screen', () {
    expect(ElementStatus.working.en, 'WORKING');
    expect(ElementStatus.partial.en, 'PARTIAL');
    expect(ElementStatus.review.en, 'REVIEW');
    expect(ElementStatus.fail.en, 'FAIL');
    expect(ElementStatus.invalid.en, 'INVALID INPUT');
    // Each has an Arabic word, so a screen in Arabic does not fall back to the
    // English one.
    for (final s in ElementStatus.values) {
      expect(s.ar.trim(), isNotEmpty);
    }
  });
}
