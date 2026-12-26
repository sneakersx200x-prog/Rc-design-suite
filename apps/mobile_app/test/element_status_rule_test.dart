import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_verdict.dart';
import 'package:astruct/design/element_status.dart';

// The rule: an element whose checks pass but whose deflection was never
// computed is PARTIAL, never WORKING. An absent check looks exactly like a
// passing one, so the badge must not say pass.
//
// These are the cases that trip it, on every mapper the app has.

void main() {
  test('a beam that passes with no deflection computed is PARTIAL', () {
    expect(
      beamElementStatus(BeamVerdict.pass, deflectionComputed: false),
      ElementStatus.partial,
    );
    expect(
      beamElementStatus(BeamVerdict.pass, deflectionComputed: true),
      ElementStatus.working,
    );
  });

  test('a failing beam is a FAIL whatever the deflection says', () {
    expect(beamElementStatus(BeamVerdict.fail, deflectionComputed: false),
        ElementStatus.fail);
    expect(beamElementStatus(BeamVerdict.fail, deflectionComputed: true),
        ElementStatus.fail);
  });

  test('a slab panel with no deflection path is PARTIAL, clause or no clause',
      () {
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.working,
        clauseApplies: true,
        hasDeflectionPath: false,
      ),
      ElementStatus.partial,
      reason: 'the exemption clause is not a deflection calculation',
    );
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.working,
        clauseApplies: false,
        hasDeflectionPath: false,
      ),
      ElementStatus.partial,
    );
    expect(
      ElementStatus.forPanel(
        design: ElementStatus.working,
        clauseApplies: true,
        hasDeflectionPath: true,
      ),
      ElementStatus.working,
    );
  });

  test('a design that is not working passes through untouched', () {
    for (final s in [
      ElementStatus.fail,
      ElementStatus.review,
      ElementStatus.invalid,
      ElementStatus.partial,
    ]) {
      expect(
        ElementStatus.forPanel(
          design: s,
          clauseApplies: true,
          hasDeflectionPath: false,
        ),
        s,
      );
    }
  });
}
