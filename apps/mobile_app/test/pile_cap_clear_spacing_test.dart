import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/pile_cap_engine.dart';

// The cap's bottom mat used to take its bar count from the area and let the
// spacing fall where it may. On a 6.0 x 2.4 m cap at 5000 kN that came out as
// 76 T20 at 30 mm: 10 mm clear between bars, which no one can place and no
// inspector can pass. The clause that decides it is 7-3-3-1 item ب - the clear
// distance is the greater of the bar diameter and 1.5 times the largest
// aggregate - and it is the same clause the beam and column sections use; the
// code has no separate spacing clause for a cap, so the general one governs.
//
// What this does not check:
//  * the case where no bar in the library can leave the clause's clear
//    distance at the area required: the design still stands there with its
//    clear distance below the floor, and only the sheet's REVIEW says so;
//  * that the number printed on the plan drawing matches the engine - that is
//    an eye check on the image, not this test;
//  * aggregate sizes the project has not entered: maxAggregateMm still carries
//    a default of 20 mm, so the floor is computed from a value nobody gave.
void main() {
  const cap = PileCapInput(
    fcu: 30,
    fy: 400,
    lengthMm: 6000,
    widthMm: 2400,
    thicknessMm: 1400,
    pileCount: 4,
    puKn: 5000,
    pileFractions: [(0.2, 0.25), (0.8, 0.25), (0.2, 0.75), (0.8, 0.75)],
    maxAggregateMm: 20,
  );

  test('b is the width and l is the length, the way a drawing names them', () {
    expect(cap.b, cap.widthMm);
    expect(cap.l, cap.lengthMm);
  });

  test('the count that would leave 10 mm clear is not the design', () {
    final d = PileCapDesign.tryFrom(cap)!;
    final clear = d.spacingX - d.i.bottomBarMm;
    final floor = math.max(
      25.0,
      math.max(d.i.bottomBarMm, 1.5 * d.i.maxAggregateMm!),
    );

    // Before the fix this was 76 bars of T20 at 30.0 mm, clear 10.0 mm.
    expect(d.barsX, lessThan(76));
    expect(d.i.bottomBarMm, greaterThan(cap.bottomBarMm));
    expect(
      clear,
      greaterThanOrEqualTo(floor),
      reason: 'the spacing has to leave cl 7-3-3-1 clear: $clear mm against '
          '$floor mm at ${d.i.bottomBarMm} mm bars',
    );
    // The area the section needs is still provided: a wider bar, not less steel.
    expect(d.asProvidedX, greaterThanOrEqualTo(d.asRequiredX));
  });

  test('a cap that already clears keeps the diameter the project asked for', () {
    const small = PileCapInput(
      fcu: 30,
      fy: 400,
      lengthMm: 5200,
      widthMm: 5200,
      thicknessMm: 1400,
      pileCount: 4,
      puKn: 500,
      maxAggregateMm: 20,
      pileFractions: [(0.2, 0.25), (0.8, 0.25), (0.2, 0.75), (0.8, 0.75)],
    );
    final d = PileCapDesign.tryFrom(small)!;
    expect(d.i.bottomBarMm, small.bottomBarMm);
    expect(d.bottomMatClearOk, isTrue);
  });

  test('a second layer is tried before the cap is called impossible', () {
    // 4000 kN on the same 6.0 x 2.4 m cap: one layer of the library's bars
    // cannot leave the floor, so the design is built in two and the effective
    // depth pays for it.
    const heavy = PileCapInput(
      fcu: 30,
      fy: 400,
      lengthMm: 6000,
      widthMm: 2400,
      thicknessMm: 1400,
      pileCount: 4,
      puKn: 7500,
      pileFractions: [(0.2, 0.25), (0.8, 0.25), (0.2, 0.75), (0.8, 0.75)],
      maxAggregateMm: 20,
    );
    final d = PileCapDesign.tryFrom(heavy)!;
    expect(d.bottomLayers, 2);
    expect(d.bottomMatClearOk, isTrue);
    expect(
      d.barsPerLayerX * 2,
      greaterThanOrEqualTo(d.barsX),
      reason: 'the count is shared between the layers, not repeated',
    );
    // The depth is the one a two-layer mat leaves, and the checks read it.
    expect(
      d.d,
      closeTo(
        heavy.thicknessMm - heavy.coverMm - d.i.bottomBarMm - d.i.bottomBarMm / 2,
        0.01,
      ),
    );
  });

  test('when one and two layers both fail the row says FAIL and why', () {
    const impossible = PileCapInput(
      fcu: 30,
      fy: 400,
      lengthMm: 6000,
      widthMm: 2400,
      thicknessMm: 1400,
      pileCount: 4,
      puKn: 15000,
      pileFractions: [(0.2, 0.25), (0.8, 0.25), (0.2, 0.75), (0.8, 0.75)],
      maxAggregateMm: 20,
    );
    final d = PileCapDesign.tryFrom(impossible)!;
    expect(d.bottomLayers, 2);
    expect(d.bottomMatClearOk, isFalse);
    final r = designPileCap(impossible)!;
    final row = r.checks.firstWhere((c) => c.name.contains('CLEAR SPACING'));
    expect(row.verdict, CapVerdict.overLimit);
    expect(row.note ?? '', contains('FAIL: no bar size satisfies'));
  });
}
