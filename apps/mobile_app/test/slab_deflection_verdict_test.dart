import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/slab_deflection_verdict.dart';
import 'package:astruct/slab_two_way.dart';

// The deflection verdict is not the thickness verdict with another name.
//
// The defect: TwoWayDesign.deflectionOk was `thicknessOk`, so a panel whose
// thickness passed was reported as having its deflection controlled - whether
// the exemption of cl. 4-3-1-3-2 held or not, and whether or not anything was
// calculated. The five conditions were computed by slab_thickness() and thrown
// away at the last line.
//
// These cases hold the rule at the seam where it was broken: a panel outside
// the exemption, with a thickness that passes, must come back PARTIAL and name
// the condition that sent it there.

void main() {
  test('the exemption holds and the thickness meets it: exempt', () {
    final v = slabDeflectionVerdict(
      thicknessMm: 180,
      requiredMm: 160,
      requiredBasis: 'Eq 4-82, cl. 4-3-1-3-2, p. 4-66',
      exemptionApplies: true,
      exemptionReason: '',
    );
    expect(v.state, SlabDeflectionState.exempt);
    expect(v.ok, isTrue);
    expect(v.tag, 'CODE-VERIFIED');
    expect(v.reason, contains('4-3-1-3-2'));
  });

  test('the exemption does not hold and nothing was calculated: PARTIAL', () {
    final v = slabDeflectionVerdict(
      thicknessMm: 180,
      requiredMm: 160,
      requiredBasis: 'a/40, cl. 6-2-1-3-2, p. 6-7',
      exemptionApplies: false,
      exemptionReason: 'the live load is over 5 kN/m2, so the table does not apply',
    );
    expect(v.state, SlabDeflectionState.notCalculated);
    expect(v.ok, isFalse);
    expect(v.tag, 'PARTIAL');
    expect(v.reason, contains('live load is over 5'));
    expect(
      v.reason,
      contains('not calculated'),
      reason: 'the line has to say the calculation did not run',
    );
  });

  test('thick enough for the floor but outside the exemption is still PARTIAL', () {
    // A thickness that meets the span/depth floor does not buy the exemption:
    // the floor holds بأية حال and the exemption is a separate permission.
    final v = slabDeflectionVerdict(
      thicknessMm: 200,
      requiredMm: 160,
      requiredBasis: 'a/40, cl. 6-2-1-3-2, p. 6-7',
      exemptionApplies: false,
      exemptionReason: 'the panel is not an ordinary one',
    );
    expect(v.state, SlabDeflectionState.notCalculated);
    expect(v.tag, 'PARTIAL');
  });

  test('calculated and inside its limit: controlled; over it: FAIL', () {
    final inside = slabDeflectionVerdict(
      thicknessMm: 140,
      requiredMm: 160,
      requiredBasis: 'Eq 4-82, cl. 4-3-1-3-2, p. 4-66',
      exemptionApplies: false,
      exemptionReason: 'the span is over 6 m',
      deflectionMm: 12.0,
      limitMm: 16.0,
    );
    expect(inside.state, SlabDeflectionState.calculated);
    expect(inside.ok, isTrue);

    final over = slabDeflectionVerdict(
      thicknessMm: 140,
      requiredMm: 160,
      requiredBasis: 'Eq 4-82, cl. 4-3-1-3-2, p. 4-66',
      exemptionApplies: false,
      exemptionReason: 'the span is over 6 m',
      deflectionMm: 21.5,
      limitMm: 16.0,
    );
    expect(over.state, SlabDeflectionState.fails);
    expect(over.tag, 'FAIL');
    expect(over.reason, contains('21.5'));
  });

  test('a two-way panel outside the exemption does not pass on its thickness', () {
    // Live load 6 kN/m2: over the clause's 5. The design still sizes the panel
    // and its thickness passes its own requirement, which is exactly the case
    // that used to read CODE-VERIFIED with no deflection anywhere.
    final d = designTwoWaySolid(
      shortSpan: 4.0,
      longSpan: 5.0,
      wuKnm2: 15.0,
      wDeadKnm2: 8.0,
      wLiveKnm2: 6.0,
      fcu: 30,
      fy: 420,
      coverMm: 20,
      barMm: 12,
      shortContinuity: 2,
      longContinuity: 2,
    );
    expect(d, isNotNull);
    expect(d!.thicknessOk, isTrue, reason: 'the thickness meets its requirement');
    expect(
      d.deflectionOk,
      isFalse,
      reason:
          'the exemption does not hold at 6 kN/m2 of live load, and the '
          'deflection has not been calculated',
    );
    expect(d.deflectionLine, startsWith('PARTIAL'));
    expect(
      d.deflectionLine,
      contains('5'),
      reason: 'the line names the live load condition that failed',
    );
  });

  test('a panel inside every condition is exempt, and says so', () {
    final d = designTwoWaySolid(
      shortSpan: 4.0,
      longSpan: 5.0,
      wuKnm2: 12.0,
      wDeadKnm2: 7.0,
      wLiveKnm2: 2.0,
      fcu: 30,
      fy: 420,
      coverMm: 20,
      barMm: 12,
      shortContinuity: 2,
      longContinuity: 2,
    );
    expect(d, isNotNull);
    expect(d!.thicknessOk, isTrue);
    expect(
      d.deflectionOk,
      isTrue,
      reason: 'the exemption holds and the thickness meets it',
    );
    expect(d.deflectionLine, startsWith('CODE-VERIFIED'));
  });
}
