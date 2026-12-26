// The guard: an element whose deflection was never computed cannot read as a
// pass.
//
// The slabs screen said OK on twelve panels whose deflection no code had
// computed, and the panel badges and the screen chip disagreed about it. The
// rule is one rule and it lives in ElementStatus.forPanel: while no deflection
// path exists, a design that passed everything else is PARTIAL, whatever the
// thickness clause permits. A clause that lets a designer skip the calculation
// is not a calculation.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/element_status.dart';

void main() {
  test('a pass with no deflection path is PARTIAL, not WORKING', () {
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.working,
        clauseApplies: true,
        hasDeflectionPath: false,
      ),
      ElementStatus.partial,
    );
  });

  test('the thickness exemption does not stand in for the calculation', () {
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.working,
        clauseApplies: false,
        hasDeflectionPath: false,
      ),
      ElementStatus.partial,
    );
  });

  test('with the calculation run, the design decides', () {
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.working,
        clauseApplies: true,
        hasDeflectionPath: true,
      ),
      ElementStatus.working,
    );
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.review,
        clauseApplies: true,
        hasDeflectionPath: true,
      ),
      ElementStatus.review,
    );
  });
}
