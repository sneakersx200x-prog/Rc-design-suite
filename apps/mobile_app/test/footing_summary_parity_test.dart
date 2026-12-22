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

class _Row {
  const _Row(
    this.code,
    this.type,
    this.pu,
    this.b,
    this.h,
    this.mx,
    this.my,
    this.sizeB,
    this.sizeL,
    this.t,
    this.dAct,
    this.asB,
    this.asL,
    this.dowels,
  );
  final String code;
  final int type;
  final double pu, b, h, mx, my;
  final double sizeB, sizeL, t, dAct, asB, asL;
  final int dowels;
}

// Rows 11 to 34 of the Footings sheet, the twelve active footings.
const _his = <_Row>[
  _Row(
    'F1',
    3,
    949.7414,
    500,
    500,
    54.2347,
    80.3542,
    2.15,
    2.15,
    714,
    640,
    1071,
    1071,
    8,
  ),
  _Row(
    'F2',
    2,
    1997.8182,
    450,
    450,
    63.1329,
    44.9509,
    2.70,
    2.70,
    714,
    640,
    1071,
    1071,
    8,
  ),
  _Row(
    'F3',
    3,
    949.7414,
    500,
    500,
    53.8278,
    80.3542,
    2.15,
    2.15,
    714,
    640,
    1071,
    1071,
    8,
  ),
  _Row(
    'F4',
    2,
    1632.8653,
    500,
    500,
    40.8216,
    100.683,
    2.55,
    2.55,
    714,
    640,
    1071,
    1071,
    8,
  ),
  _Row(
    'F5',
    1,
    2872.9026,
    500,
    500,
    71.8226,
    71.8226,
    3.20,
    3.20,
    714,
    640,
    1289.869,
    1289.869,
    12,
  ),
  _Row(
    'F6',
    2,
    1632.8653,
    500,
    500,
    40.8216,
    100.683,
    2.55,
    2.55,
    714,
    640,
    1071,
    1071,
    8,
  ),
  _Row(
    'F7',
    2,
    1632.8653,
    500,
    500,
    40.8216,
    100.496,
    2.55,
    2.55,
    714,
    640,
    1071,
    1071,
    8,
  ),
  _Row(
    'F8',
    1,
    2865.0276,
    500,
    500,
    71.6257,
    71.6257,
    3.20,
    3.20,
    714,
    640,
    1286.236,
    1286.236,
    12,
  ),
  _Row(
    'F9',
    2,
    1632.8653,
    500,
    500,
    40.8216,
    100.496,
    2.55,
    2.55,
    714,
    640,
    1071,
    1071,
    8,
  ),
  _Row(
    'F10',
    3,
    949.7414,
    500,
    500,
    54.2347,
    80.3274,
    2.15,
    2.15,
    714,
    640,
    1071,
    1071,
    8,
  ),
  _Row(
    'F11',
    2,
    1988.8932,
    450,
    450,
    64.0633,
    44.7501,
    2.70,
    2.70,
    714,
    640,
    1071,
    1071,
    8,
  ),
  _Row(
    'F12',
    3,
    949.7414,
    500,
    500,
    53.8278,
    80.3274,
    2.15,
    2.15,
    714,
    640,
    1071,
    1071,
    8,
  ),
];

FootingsDesign _design() => FootingsDesign(const FootingsConfig(), [
  for (var i = 0; i < _his.length; i++)
    FootingInput(
      code: _his[i].code,
      type: FootingType.of(_his[i].type),
      puKN: _his[i].pu,
      columnBMm: _his[i].b,
      columnHMm: _his[i].h,
      mxKNm: _his[i].mx,
      myKNm: _his[i].my,
      // The dowels continue the column's own bars; the count is his own
      // dowel column, which follows the column design.
      dowelCount: _his[i].dowels,
    ),
]);

void main() {
  test(
    'every footing reproduces his plan size, thickness, depth and steel',
    () {
      final design = _design();
      for (var i = 0; i < _his.length; i++) {
        final r = design.results[i];
        final h = _his[i];
        expect(r.sizeBM, closeTo(h.sizeB, 0.005), reason: '${h.code} B');
        expect(r.sizeLM, closeTo(h.sizeL, 0.005), reason: '${h.code} L');
        expect(r.thicknessMm, closeTo(h.t, 0.5), reason: '${h.code} thickness');
        expect(r.dActualMm, closeTo(h.dAct, 0.5), reason: '${h.code} d actual');
        expect(r.asB, closeTo(h.asB, 1.0), reason: '${h.code} As B');
        expect(r.asL, closeTo(h.asL, 1.0), reason: '${h.code} As L');
      }
    },
  );

  test('the summary block reproduces his own eight numbers', () {
    final d = _design();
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
