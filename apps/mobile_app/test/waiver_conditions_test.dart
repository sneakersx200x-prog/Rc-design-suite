import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/l10n.dart';
import 'package:astruct/layout_engine.dart';

// Table (4-10) of cl. 4-3-1-3 carries conditions, and a condition that is only
// stated is not checked. Each one here is fed a case that fails it and a case
// that sits inside it.

void main() {
  final inside = deflectionWaiver(
    shortSpanM: 5,
    fyMpa: 420,
    shortContinuity: 2,
  );

  test('a panel inside every condition gets the table', () {
    expect(inside.applies, isTrue);
    expect(inside.ratio, closeTo(31, 1e-9));
    expect(inside.requiredMm, closeTo(5000 / 31, 1e-6));
  });

  test('a span over 6 m is outside the table', () {
    final over = deflectionWaiver(
      shortSpanM: 6.5,
      fyMpa: 420,
      shortContinuity: 2,
    );
    expect(over.applies, isFalse);
    expect(over.reason, contains('over 6 m'));
  });

  test(
    'a cantilever over 2 m is outside the table, though it is under 6 m',
    () {
      // The case the span check alone would pass: 5 m on a cantilever.
      final long = deflectionWaiver(
        shortSpanM: 5,
        fyMpa: 420,
        shortContinuity: 2,
        cantilever: true,
      );
      expect(long.applies, isFalse, reason: '2 m is the cantilever limit');
      expect(long.reason, contains('cantilever is over 2 m'));
      final short = deflectionWaiver(
        shortSpanM: 1.8,
        fyMpa: 420,
        shortContinuity: 2,
        cantilever: true,
      );
      expect(short.applies, isTrue);
    },
  );

  test('fy over 500 MPa puts the table out of its licence', () {
    final high = deflectionWaiver(
      shortSpanM: 5,
      fyMpa: 550,
      shortContinuity: 2,
    );
    expect(high.applies, isFalse);
    expect(high.reason, contains('over 500'));
  });

  test('a live load over 5 kN/m2 is outside the table', () {
    final heavy = deflectionWaiver(
      shortSpanM: 5,
      fyMpa: 420,
      shortContinuity: 2,
      liveKnm2: 6,
    );
    expect(heavy.applies, isFalse);
    expect(heavy.reason, contains('over 5'));
  });

  test('the fy correction is Eq [4-81] and it is flagged when it bites', () {
    // At 420 the table stands as printed; at 500 the page divides by
    // 0.40 + 500/700 = 1.1142857, so the ratio shrinks and the slab is thicker.
    expect(inside.fyCorrectionPending, isFalse);
    final at500 = deflectionWaiver(
      shortSpanM: 5,
      fyMpa: 500,
      shortContinuity: 2,
    );
    expect(at500.fyCorrectionPending, isTrue);
    // Divided, not multiplied: 31 / 1.1142857 = 27.82, against 34.54 the
    // multiplication gave. The smaller ratio is the thicker slab.
    expect(at500.ratio, closeTo(31 / (0.40 + 500 / 700), 1e-9));
    expect(at500.ratio, lessThan(31));
  });

  test('a T section carries its factor, and a solid slab carries 1.00', () {
    final solid = deflectionWaiver(
      shortSpanM: 5,
      fyMpa: 420,
      shortContinuity: 2,
    );
    final tee = deflectionWaiver(
      shortSpanM: 5,
      fyMpa: 420,
      shortContinuity: 2,
      teeFactor: 0.8,
    );
    expect(solid.ratio, closeTo(31, 1e-9));
    expect(tee.ratio, closeTo(31 * 0.8, 1e-9));
  });

  test(
    'the line beside the table says divided, because the engine divides',
    () {
      // cl 4-3-1-3-1 (ب) on printed p.4-65 divides the table's values by Eq
      // [4-81]. The screen line said "multiplied" until 2026-12-24 - a sentence
      // that contradicted lib/layout_engine.dart, which divides. The screen now
      // reads kWaiverFyCorrectionNote, so this test fails if the wording goes
      // back to multiplied or the arithmetic goes back to multiplying.
      expect(kWaiverFyCorrectionNote, contains('divided by'));
      expect(kWaiverFyCorrectionNote, isNot(contains('multiplied')));

      final line = trf(kWaiverFyCorrectionNote, ['400', '0.971']);
      expect(line, contains('0.40 + fy/700 = 0.971'));
      expect(line, isNot(contains('multiplied')));

      // The number the line prints is the divisor the engine used: 31 at f_y =
      // 420 becomes 31 / (0.40 + 400/700) at f_y = 400.
      final at400 = deflectionWaiver(
        shortSpanM: 5,
        fyMpa: 400,
        shortContinuity: 2,
      );
      expect(at400.ratio, closeTo(31 / (0.40 + 400 / 700), 1e-9));
    },
  );
}
