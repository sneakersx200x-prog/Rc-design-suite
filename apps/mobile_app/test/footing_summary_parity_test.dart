import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/footing_engine.dart';

// His twelve footings through the app's engine, and his own summary block.
//
// This is the acceptance test for the foundation module: the numbers are the
// ones his Footings sheet prints in row 6 to 9 of build b432, and the app has to
// reproduce them from his twelve rows. It is a stronger check than any verdict
// cell, because it exercises every step of the chain at once: the plan size from
// the net allowable pressure, the thickness from punching, one-way shear and
// flexure, the steel from bending and the minimum, and the quantities that come
// off all of them.

// The fixture is the engine's own: hisFootings() carries his twelve rows, and it
// is what the foundation sheet in the set prints. This test and that page are
// therefore the same object, not two copies of the same twelve rows.

const _hisSizeB = [
  2.15,
  2.70,
  2.15,
  2.55,
  3.20,
  2.55,
  2.55,
  3.20,
  2.55,
  2.15,
  2.70,
  2.15,
];
const _hisSizeL = [
  2.15,
  2.70,
  2.15,
  2.55,
  3.20,
  2.55,
  2.55,
  3.20,
  2.55,
  2.15,
  2.70,
  2.15,
];
const _hisThickness = [
  714,
  714,
  714,
  714,
  714,
  714,
  714,
  714,
  714,
  714,
  714,
  714,
];
const _hisDepth = [640, 640, 640, 640, 640, 640, 640, 640, 640, 640, 640, 640];
const _hisAsB = [
  1071,
  1071,
  1071,
  1071,
  1289.869,
  1071,
  1071,
  1286.236,
  1071,
  1071,
  1071,
  1071,
];
const _hisAsL = [
  1071,
  1071,
  1071,
  1071,
  1289.869,
  1071,
  1071,
  1286.236,
  1071,
  1071,
  1071,
  1071,
];
const _hisCodes = [
  'F1',
  'F2',
  'F3',
  'F4',
  'F5',
  'F6',
  'F7',
  'F8',
  'F9',
  'F10',
  'F11',
  'F12',
];

void main() {
  test(
    'every footing reproduces his plan size, thickness, depth and steel',
    () {
      final design = hisFootings();
      expect(design.results.length, 12);
      for (var i = 0; i < design.results.length; i++) {
        final r = design.results[i];
        final code = _hisCodes[i];
        expect(r.code, code);
        expect(r.sizeBM, closeTo(_hisSizeB[i], 0.005), reason: '$code B');
        expect(r.sizeLM, closeTo(_hisSizeL[i], 0.005), reason: '$code L');
        expect(
          r.thicknessMm,
          closeTo(_hisThickness[i].toDouble(), 0.5),
          reason: '$code thickness',
        );
        expect(
          r.dActualMm,
          closeTo(_hisDepth[i].toDouble(), 0.5),
          reason: '$code d actual',
        );
        expect(r.asB, closeTo(_hisAsB[i], 1.0), reason: '$code As B');
        expect(r.asL, closeTo(_hisAsL[i], 1.0), reason: '$code As L');
      }
    },
  );

  sumOfRows();

  test('the summary block reproduces his own eight numbers', () {
    final d = hisFootings();
    var area = 0.0,
        rc = 0.0,
        plain = 0.0,
        steel = 0.0,
        exc = 0.0,
        back = 0.0,
        form = 0.0;
    for (final r in d.results) {
      area += r.sizeBM * r.sizeLM;
      rc += r.concreteM3;
      plain += r.leanM3;
      steel += r.kgTotal;
      exc += r.excavationM3;
      back += r.backfillM3;
      form += r.formworkM2;
    }
    // His Footings!D6, G6, J6, M6, A8, D8, G8 and J8.
    expect(area, closeTo(79.56, 0.01), reason: 'footing area m2');
    expect(rc, closeTo(56.806, 0.001), reason: 'reinforced concrete m3');
    expect(plain, closeTo(9.228, 0.001), reason: 'plain concrete m3');
    expect(steel / 1000, closeTo(1.749, 0.001), reason: 'steel t');
    expect(exc, closeTo(180.9, 0.05), reason: 'excavation m3');
    expect(back, closeTo(112.873, 0.001), reason: 'backfill m3');
    expect(form, closeTo(87.394, 0.001), reason: 'formwork m2');
    // J8: footing area over the plan area, 79.56 over 180.
    expect(area / 180.0, closeTo(0.442, 0.001), reason: 'footing over plan');
  });
}

// The page and the test are one object: the sheet prints hisFootings(), and the
// rows it prints sum to the summary it prints. A reader who adds the column up
// gets the number under it, and this is the check that keeps that true.
void sumOfRows() {
  test('the rows on the page sum to the summary under them', () {
    final d = hisFootings();
    var area = 0.0;
    for (final r in d.results) {
      area += r.sizeBM * r.sizeLM;
    }
    expect(area, closeTo(79.56, 0.005));
    // And the same figure the page prints: four at 2.15, two at 2.70, four at
    // 2.55 and two at 3.20.
    final tally = <String, int>{};
    for (final r in d.results) {
      final k = r.sizeBM.toStringAsFixed(2);
      tally[k] = (tally[k] ?? 0) + 1;
    }
    expect(tally, {'2.15': 4, '2.70': 2, '2.55': 4, '3.20': 2});
    final byHand =
        4 * 2.15 * 2.15 + 2 * 2.70 * 2.70 + 4 * 2.55 * 2.55 + 2 * 3.20 * 3.20;
    expect(byHand, closeTo(area, 0.005));
  });
}
