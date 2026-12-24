import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';

// Two checks the beam engine did not make at all, and one number it was said to
// get wrong and does not.
//
// 1. cl 6-3-1-7, p.6-3-8: the unbraced lateral length of a beam.
// 2. cl 4-2-4-1, p.4-49: the bearing of the concrete under the support.
// 3. Eq 4-29 / Eq 4-30 already carry gamma_c in beam_engine.dart. A "fix" that
//    divided by it again would make q_cu 22 per cent smaller than the clause,
//    so the value is pinned here rather than left to the next reader.

BeamResult _beam({double unbraced = 0, double supportWidth = 0}) => designBeam(
  mildSteel: false,
  exposureClass: 1,
  width: 250,
  depth: 500,
  fcu: 30,
  fy: 400,
  cover: 25,
  bottomBar: 16,
  topBar: 16,
  stirrup: 8,
  muPos: 100,
  muNegLeft: 80,
  muNegRight: 80,
  qSupport: 100,
  clearSpanM: 5,
  unbracedLengthMm: unbraced,
  supportWidthMm: supportWidth,
);

void main() {
  group('lateral slenderness, cl 6-3-1-7', () {
    test('40 b_c governs a shallow beam', () {
      // min(40 x 250 = 10000, 200 x 250^2 / 459 = 27233) = 10000.
      final r = lateralSlendernessCheck(
        webWidthMm: 250,
        effectiveDepthMm: 459,
        unbracedLengthMm: 5000,
      );
      expect(r.limitMm, closeTo(10000, 1e-9));
      expect(r.term, '40 b_c');
      expect(r.ok, isTrue);
      expect(r.ratio, closeTo(0.5, 1e-12));
    });

    test('200 b_c^2/d governs a deep narrow beam', () {
      // b 200, d 1400: 40 x 200 = 8000 against 200 x 40000 / 1400 = 5714.29.
      final r = lateralSlendernessCheck(
        webWidthMm: 200,
        effectiveDepthMm: 1400,
        unbracedLengthMm: 6000,
      );
      expect(r.limitMm, closeTo(200 * 200 * 200 / 1400, 1e-9));
      expect(r.term, '200 b_c^2/d');
      // 6000 against 5714.29: over the clause limit, and it says so.
      expect(r.ok, isFalse);
    });

    test('a cantilever takes half of each term', () {
      // min(20 x 250 = 5000, 80 x 62500 / 459 = 10893) = 5000.
      final r = lateralSlendernessCheck(
        webWidthMm: 250,
        effectiveDepthMm: 459,
        unbracedLengthMm: 1000,
        cantilever: true,
      );
      expect(r.limitMm, closeTo(5000, 1e-9));
      expect(r.term, '20 b_c');
      expect(r.cantilever, isTrue);
      // The same length that passes a span at 40 b_c is the cantilever's limit
      // only at 20 b_c, so the flag has to reach the number.
      final span = lateralSlendernessCheck(
        webWidthMm: 250,
        effectiveDepthMm: 459,
        unbracedLengthMm: 1000,
      );
      expect(span.limitMm, closeTo(2 * r.limitMm, 1e-9));
    });

    test('the engine carries the verdict, and says when it was not made', () {
      final without = _beam();
      expect(without.lateral, isNull);
      expect(without.lateralLine, contains('not checked'));
      expect(without.lateralLine, contains('6-3-1-7'));

      final withIt = _beam(unbraced: 5000);
      expect(withIt.lateralOk, isTrue);
      expect(withIt.lateralLine, contains('PASS'));
      expect(withIt.lateralLine, contains('5000 mm'));

      // 12 m unbraced against the 10 m limit.
      final over = _beam(unbraced: 12000);
      expect(over.lateralOk, isFalse);
      expect(over.lateralLine, contains('FAIL'));
      expect(over.lateralLine, contains('12000 mm'));
      expect(over.lateralLine, contains('10000 mm'));
    });
  });

  group('bearing at the support, cl 4-2-4-1', () {
    test('capacity is 0.67 A1 f_cu / gamma_c with no area increase', () {
      // A1 = 250 x 500 = 125000 mm2; 0.67 x 125000 x 30 / 1.5 / 1000 = 1675 kN.
      final b = bearingAtSupport(
        reactionKN: 95.607877207133,
        fcu: 30,
        bearingLengthMm: 500,
        beamWidthMm: 250,
      );
      expect(b.loadedAreaMm2, closeTo(125000, 1e-9));
      expect(b.areaFactor, 1.0);
      expect(b.capacityKN, closeTo(1675, 1e-9));
      expect(b.ok, isTrue);
      expect(b.ratio, closeTo(95.607877207133 / 1675, 1e-12));
    });

    test(
      'A2 larger than A1 raises the capacity by sqrt(A2/A1), capped at 2',
      () {
        final b = bearingAtSupport(
          reactionKN: 100,
          fcu: 30,
          bearingLengthMm: 500,
          beamWidthMm: 250,
          // A1 is 125000, so A2 = 250000 is twice it and the factor is sqrt(2).
          resistingAreaMm2: 250000,
        );
        expect(b.areaFactor, closeTo(math.sqrt(2), 1e-12));
        expect(b.capacityKN, closeTo(1675 * math.sqrt(2), 1e-9));

        final capped = bearingAtSupport(
          reactionKN: 100,
          fcu: 30,
          bearingLengthMm: 500,
          beamWidthMm: 250,
          resistingAreaMm2: 1250000,
        );
        expect(capped.areaFactor, 2.0);
        expect(capped.capacityKN, closeTo(3350, 1e-9));
      },
    );

    test(
      'a reaction over the capacity fails, and a small support lowers it',
      () {
        // A 200 mm bearing length: A1 = 50000, capacity 670 kN.
        final ok = bearingAtSupport(
          reactionKN: 600,
          fcu: 30,
          bearingLengthMm: 200,
          beamWidthMm: 250,
        );
        expect(ok.capacityKN, closeTo(670, 1e-9));
        expect(ok.ok, isTrue);
        final over = bearingAtSupport(
          reactionKN: 700,
          fcu: 30,
          bearingLengthMm: 200,
          beamWidthMm: 250,
        );
        expect(over.ok, isFalse);
        expect(over.ratio, greaterThan(1));
      },
    );

    test('the engine carries the verdict, and says when the support is not '
        'held', () {
      final without = _beam();
      expect(without.bearing, isNull);
      expect(without.bearingLine, contains('not checked'));
      expect(without.bearingLine, contains('4-2-4-1'));

      final withIt = _beam(supportWidth: 500);
      expect(withIt.bearingOk, isTrue);
      expect(withIt.bearingLine, contains('PASS'));
      expect(withIt.bearingLine, contains('1675.0 kN'));
      // The reaction the engine checks is the force it was given, and with no
      // A2 held it takes no area increase.
      expect(withIt.bearingLine, contains('no area increase taken'));
    });
  });

  test('q_cu already carries gamma_c: the value is the clause value', () {
    // qu = 100 x 1000 / (250 x 459) = 0.8715 MPa, over 0.16 sqrt(30/1.5) =
    // 0.7155, so the cracked branch 0.12 sqrt(30/1.5) = 0.53666 MPa applies.
    final r = _beam();
    expect(r.q, closeTo(0.871459, 1e-5));
    expect(r.qcu, closeTo(0.12 * math.sqrt(30 / 1.5), 1e-12));
    // The version without gamma_c would be 0.12 sqrt(30) = 0.65727, 22 per cent
    // higher. Nothing in this engine produces it, and nothing may start to.
    expect(r.qcu, isNot(closeTo(0.12 * math.sqrt(30), 1e-3)));
    // The uncracked branch for the same section: 0.16 sqrt(30/1.5) = 0.71554.
    final light = designBeam(
      mildSteel: false,
      exposureClass: 1,
      width: 250,
      depth: 500,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 40,
      muNegLeft: 40,
      muNegRight: 40,
      qSupport: 60,
    );
    expect(light.qcu, closeTo(0.16 * math.sqrt(30 / 1.5), 1e-12));
  });
}
