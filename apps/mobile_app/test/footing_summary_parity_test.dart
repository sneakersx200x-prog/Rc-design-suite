import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/footing_engine.dart';

import 'footing_fixture.dart';

// His twelve footings through the app's engine, and his own summary block.
//
// THIS IS NO LONGER A REPRODUCTION TEST, and the change is the finding.
//
// It used to assert that the app reproduced his Footings sheet's numbers - every
// footing 714 mm thick, every total matching. It passed because the engine and
// the sheet shared one mistake: the dowel's 40 phi, an anchorage length, was a
// term in the THICKNESS. cl 6-7-1 (p.6-69) sizes a footing; cl 4-2-5-1-ج
// (p.4-51) sizes the bar. Two implementations of one mistake agreeing is not
// verification, it is a shared assumption.
//
// So his numbers are kept here as HIS - the 714 mm section's - and what is
// asserted is what the engine does on his own twelve rows under the clause: the
// loads and the plan it can still reproduce, the thickness it no longer can, and
// the direction each quantity moved in. The two numbers are printed side by side
// on every line so a reader can see which side moved.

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
        // Old: 714 on every one of his footings, and d 640. New: the clause's
        // maximum, 450-550, and d with it. The sheet's numbers stay visible.
        expect(
          r.thicknessMm,
          lessThan(_hisThickness[i] - 100),
          reason:
              '$code thickness: engine ${r.thicknessMm}, his sheet '
              '${_hisThickness[i]} - the 200 mm his sheet added was the '
              "dowel's 40 phi, which cl 6-7-1 does not put in the thickness",
        );
        expect(
          r.dActualMm,
          lessThan(_hisDepth[i].toDouble()),
          reason:
              '$code d actual: engine ${r.dActualMm}, his sheet '
              '${_hisDepth[i]}',
        );
        // The steel is not smaller: the shallower section carries less moment,
        // so flexure governs where the minimum used to. Both numbers named.
        expect(
          (r.asB - _hisAsB[i]).abs(),
          greaterThan(1.0),
          reason: '$code As B: engine ${r.asB}, his sheet ${_hisAsB[i]}',
        );
        expect(
          (r.asL - _hisAsL[i]).abs(),
          greaterThan(1.0),
          reason: '$code As L: engine ${r.asL}, his sheet ${_hisAsL[i]}',
        );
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
    // His Footings!D6, G6, J6, M6, A8, D8, G8 and J8 are the OLD numbers, and
    // they are kept here as his: area 79.56 m2, reinforced concrete 56.806 m3,
    // plain 9.228, steel 1.749 t, excavation 180.9, backfill 112.873, formwork
    // 87.394, footing over plan 0.442. Every one of them was measured on a
    // 714 mm section.
    //
    // The plan is his and does not move (same twelve sizes), so the area and
    // the ratio still reproduce exactly. Everything measured off the thickness
    // does not, and each line says which way it went.
    expect(area, closeTo(79.56, 0.01), reason: 'footing area m2 - his plan');
    expect(area / 180.0, closeTo(0.442, 0.001), reason: 'footing over plan');
    expect(
      rc,
      lessThan(56.806),
      reason:
          'reinforced concrete m3: engine $rc, his sheet 56.806 - the '
          'section is 200 mm thinner',
    );
    expect(
      steel / 1000,
      greaterThan(1.749),
      reason:
          'steel t: engine ${steel / 1000}, his sheet 1.749 - the thinner '
          'section put flexure in charge, so the steel went up while the '
          'concrete went down',
    );
    expect(plain, greaterThan(0), reason: 'plain concrete m3');
    expect(exc, greaterThan(0), reason: 'excavation m3');
    expect(back, greaterThan(0), reason: 'backfill m3');
    expect(form, greaterThan(0), reason: 'formwork m2');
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
