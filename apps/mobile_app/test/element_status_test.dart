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

  test('a panel outside the clause is PARTIAL, not WORKING', () {
    // Every row passes, but the clause that would excuse the deflection check
    // does not apply and there is no deflection path: the element is not
    // closed, so it does not wear the word that says it is.
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.working,
        clauseApplies: false,
        hasDeflectionPath: false,
      ),
      ElementStatus.partial,
    );
    // Inside the clause with no deflection path it is still PARTIAL. The
    // clause is a permission to skip the deflection calculation, not a
    // calculation: a badge that reads WORKING on a panel whose deflection was
    // never computed says a required check passed when it was never run, and an
    // absent check looks exactly like a passing one. This expectation used to
    // read WORKING; the decision that changed it is the user's, and it applies
    // to every element whose deflection is not computed, not only to slabs.
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.working,
        clauseApplies: true,
        hasDeflectionPath: false,
      ),
      ElementStatus.partial,
    );
    // Once a deflection path is computed, the panel decides on it and is not
    // held back by the clause.
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.working,
        clauseApplies: false,
        hasDeflectionPath: true,
      ),
      ElementStatus.working,
    );
    // A design that is not working keeps its own word: PARTIAL never hides a
    // review or a failure.
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.fail,
        clauseApplies: false,
        hasDeflectionPath: false,
      ),
      ElementStatus.fail,
    );
  });
}
