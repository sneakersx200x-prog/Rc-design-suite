// Parity against build311 (sha256 28718e2cb740cd227f16c52ce693b3411db707fed2100665847ada485a4337fa).
// No number this test holds moved between build280 and build311.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';
import 'package:astruct/stirrup_detail.dart';

void main() {
  group('beam flexure and shear (Beams row 8)', () {
    final r = designBeam(
      width: 250,
      depth: 500,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 67.2899271670519,
      muNegLeft: 62.5082291666667,
      muNegRight: 84.1775291666667,
      qSupport: 95.607877207133,
      flangeWidth: 650,
    );

    test('d bottom matches AN8 = 459', () {
      expect(r.dBottom, closeTo(459, 1e-9));
    });

    test('d top matches AO8 = 438.5', () {
      expect(r.dTop, closeTo(438.5, 1e-9));
    });

    test('As,min matches AS8 = 353.537794539663', () {
      expect(r.asMinTotalMm2, closeTo(353.537794539663, 1e-9));
    });

    test('Mu,lim top matches AZ8 = 143.7938966272', () {
      expect(r.muLimTop, closeTo(143.7938966272, 1e-6));
    });

    test('qu matches BM8 = 0.83318411509484', () {
      expect(r.q, closeTo(0.83318411509484, 1e-12));
    });

    test('concrete shear is exceeded and the stirrups carry the excess', () {
      // qu = 0.833 MPa against q_cu = 0.12*sqrt(fcu/1.5) = 0.537 MPa: the
      // concrete alone cannot carry it, which is normal for a 250x500 beam and
      // means shear reinforcement is required.
      //
      // That is not a failure. This test used to assert FAIL here, and the
      // reason it gave was that stirrup design was not migrated. It is: the
      // same result carries the spacing, the area and the count. A section is
      // failed in shear when it is over q_umax, Eq [4-27], where no spacing
      // exists to design - and the row says so instead of a bare word.
      expect(r.shearOk, isTrue);
      expect(r.qBoundary, contains('stirrups carry the excess'));
      expect(r.qBoundary, isNot(contains('FAIL')));
      expect(r.sSupport, greaterThan(0));
    });

    test(
      'AT8 was read off a flange whose thickness the sheet never stated',
      () {
        // The sheet's cell reads 429.503096345677. It was made by counting the
        // 650 mm flange while no flange thickness was entered at all - and
        // cl 6-3-1-9 (4), printed p.6-39, only counts a flange that is at least
        // half the web thick. So the number is recorded here, not demanded: the
        // engine now designs this section as a rectangle of the web width, and
        // the difference is the defect being visible instead of hidden.
        const sheetAt8 = 429.503096345677;
        expect(sheetAt8, closeTo(429.503096345677, 1e-9));
        expect(
          r.asPos,
          closeTo(443.75, 0.5),
          reason:
              'a flange with no thickness is a rectangle: asPos is the web '
              'section, not the T section the sheet used',
        );
      },
    );

    test('stirrups: shear-only spacing, and it names what it excluded', () {
      expect(r.asBoundary, contains('shear only'));
      expect(r.asBoundary, contains('s at support'));
    });

    test('stirrup count, length and weight match BU8, BV8, CF8', () {
      final w = designBeam(
        width: 250,
        depth: 500,
        fcu: 30,
        fy: 400,
        cover: 25,
        bottomBar: 16,
        topBar: 16,
        stirrup: 8,
        muPos: 67.2899271670519,
        muNegLeft: 62.5082291666667,
        muNegRight: 84.1775291666667,
        qSupport: 95.607877207133,
        flangeWidth: 650,
        clearSpanM: 5,
      );
      expect(w.count, 26); // BU8
      expect(w.linkBarLength, closeTo(1.46, 1e-9)); // BV8
      expect(w.stirrupKg, closeTo(14.9780517879162, 1e-6)); // CF8
    });

    test('the tie is the engine\'s object, and its numbers are BV8 and CF8', () {
      final w = designBeam(
        width: 250,
        depth: 500,
        fcu: 30,
        fy: 400,
        cover: 25,
        bottomBar: 16,
        topBar: 16,
        stirrup: 8,
        muPos: 67.2899271670519,
        muNegLeft: 62.5082291666667,
        muNegRight: 84.1775291666667,
        qSupport: 95.607877207133,
        flangeWidth: 650,
        clearSpanM: 5,
      );
      // The same StirrupDetail the columns screen draws. Its length and weight
      // are the numbers BV8 and CF8 hold, so the detail cannot print a length
      // the beam was not quantified with.
      expect(w.tie.bMm, 250);
      expect(w.tie.hMm, 500);
      expect(w.tie.coverMm, 25);
      expect(w.tie.diaMm, 8);
      expect(w.tie.barDiaMm, 16);
      expect(w.tie.count, 26);
      expect(w.tie.cutLengthM, w.linkBarLength);
      expect(w.tie.outerKg, closeTo(w.stirrupKg, 1e-9));
      expect(w.tie.totalKg, closeTo(w.stirrupKg, 1e-9));
      // A closed tie in a beam is hooked at 135 degrees with a 10 dia return,
      // and the bend runs on the corner bar.
      expect(w.tie.hook.angleDeg, 135);
      expect(w.tie.hook.returnMm, 80);
      expect(w.tie.hook.wrapsTheBar, isTrue);
      expect(w.tie.shape, TieShape.rectangle);
      expect(w.legs, 2);
    });

    test('a four-legged tie says four legs and adds no steel of its own', () {
      final four = designBeam(
        width: 250,
        depth: 500,
        fcu: 30,
        fy: 400,
        cover: 25,
        bottomBar: 16,
        topBar: 16,
        stirrup: 8,
        stirrupLegs: 4,
        muPos: 67.2899271670519,
        muNegLeft: 62.5082291666667,
        muNegRight: 84.1775291666667,
        qSupport: 95.607877207133,
        flangeWidth: 650,
      );
      expect(four.legs, 4);
      // CF8 is the closed tie alone. The inner legs' steel is not in his sheet,
      // so it is not added here either: the number stays his, and the leg count
      // is carried beside it rather than folded into a weight nobody wrote.
      expect(four.tie.innerTieCount, 0);
      expect(four.tie.totalKg, closeTo(four.stirrupKg, 1e-9));
    });

    test('torsion present turns the stirrup row into REVIEW, not a number', () {
      final t = designBeam(
        width: 250,
        depth: 500,
        fcu: 30,
        fy: 400,
        cover: 25,
        bottomBar: 16,
        topBar: 16,
        stirrup: 8,
        muPos: 67.2899271670519,
        muNegLeft: 62.5082291666667,
        muNegRight: 84.1775291666667,
        qSupport: 95.607877207133,
        flangeWidth: 650,
        torsionKnm: 12,
      );
      expect(t.asBoundary, contains('REVIEW'));
      expect(t.asBoundary, contains('torsion'));
    });
  });

  // Eq (4-29) p.4-19 is q_cu = 0.16 sqrt(fcu/gamma_c) in N/mm2. At fcu 25 and
  // gamma_c 1.5 that is 0.653 N/mm2, which is 653 kN/m2 - a hundred times what
  // reading the 0.16 as kN/m2 would give. The unit is the whole point of the
  // number: a q_cu in the wrong one passes every shear check.
  test(
    'q_cu is N/mm2: 0.16 sqrt(fcu/1.5) at fcu 25 is 0.653, and 653 kN/m2',
    () {
      final r = designBeam(
        width: 250,
        depth: 500,
        fcu: 25,
        fy: 400,
        cover: 25,
        bottomBar: 16,
        topBar: 16,
        stirrup: 8,
        muPos: 60,
        muNegLeft: 50,
        muNegRight: 50,
        qSupport: 40,
      );
      expect(r.qcu, closeTo(0.16 * math.sqrt(25 / 1.5), 1e-12));
      expect(r.qcu, closeTo(0.653, 0.001));
      expect(r.qcu * 1000, closeTo(653, 1));
    },
  );
}
