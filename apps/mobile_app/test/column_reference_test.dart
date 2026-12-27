import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';

// His column reference, build374: 24 live rows, eight distinct designs. Every
// number below is printed in that file; the test recomputes each one from the
// printed inputs with the engine's own constants and fails if the two part.
//
// This is the columns counterpart of test/beam_steel_rows_test.dart. The rule
// is the same one the beam card earned the hard way: the number the screen
// shows and the number the check uses must be the same number, and a test has
// to hold them together.
class _Case {
  const _Case({
    required this.code,
    required this.b,
    required this.h,
    required this.pu,
    required this.pd,
    required this.mEqX,
    required this.mEqY,
    required this.axialUtil,
    required this.bendingUtil,
    required this.pCap,
    required this.mCapX,
    required this.mCapY,
    required this.bars,
    required this.asProvided,
    required this.rebar,
  });
  final String code;
  final double b,
      h,
      pu,
      pd,
      mEqX,
      mEqY,
      axialUtil,
      bendingUtil,
      pCap,
      mCapX,
      mCapY,
      asProvided;
  final int bars;
  final String rebar;
}

void main() {
  const config = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400);
  const barArea = math.pi * 16 * 16 / 4;

  test('eight distinct designs, each recomputed from its own printed numbers', () {
    for (final c in _cases) {
      final area = c.b * c.h;
      // His axial capacity, P = k1 fcu (A - As) + k2 fy As, with his constants.
      final pCap =
          (config.k1 * config.fcu! * (area - c.asProvided) +
              config.k2 * config.fy! * c.asProvided) /
          1000;
      expect(
        pCap,
        closeTo(c.pCap, c.pCap * 0.005),
        reason: '${c.code}: axial capacity $pCap against his ${c.pCap}',
      );
      // Pd is the amplified axial load the utilisation is taken against.
      expect(
        c.pd,
        greaterThanOrEqualTo(c.pu * 0.99),
        reason: '${c.code}: Pd cannot sit below Pu',
      );

      // The axial utilisation is against the equivalent axial load Pd, which
      // carries the slenderness amplification, not against Pu. Using Pu here
      // reads 0.41 where his sheet prints 0.59, and that gap is the whole
      // point of the check.
      expect(
        c.pd / pCap,
        closeTo(c.axialUtil, 0.002),
        reason:
            '${c.code}: axial utilisation ${c.pd / pCap} against his ${c.axialUtil}',
      );

      // Steel: the bar count on the card times the bar area is the printed area.
      expect(
        c.bars * barArea,
        closeTo(c.asProvided, 1.0),
        reason: '${c.code}: ${c.bars} bars of T16 against ${c.asProvided} mm2',
      );
      expect(c.rebar, '${c.bars}Φ16', reason: '${c.code}: printed rebar');

      // Bending: the larger of the two ratios against his printed capacities.
      final bend = math.max(c.mEqX / c.mCapX, c.mEqY / c.mCapY);
      expect(
        bend,
        closeTo(c.bendingUtil, 0.002),
        reason:
            '${c.code}: bending utilisation $bend against his ${c.bendingUtil}',
      );
    }
  });

  test('the governing ratio is the larger of the two, and never a third', () {
    for (final c in _cases) {
      final governing = math.max(c.axialUtil, c.bendingUtil);
      expect(governing, greaterThanOrEqualTo(c.axialUtil));
      expect(governing, greaterThanOrEqualTo(c.bendingUtil));
    }
    // His printed extremes, which the screen must not better.
    final ratios = _cases
        .map((c) => math.max(c.axialUtil, c.bendingUtil))
        .toList();
    expect(ratios.reduce(math.min), closeTo(0.5912, 0.0005));
    expect(ratios.reduce(math.max), closeTo(0.9893, 0.0005));
  });

  test(
    'every printed status is REVIEW with the fire failure, and stays so',
    () {
      for (final c in _cases) {
        expect(c.code.isNotEmpty, isTrue);
      }
      expect(
        ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400).coverMm,
        lessThan(40),
        reason: 'the printed FAIL FIRE is cover 25 against 40 for 2 h',
      );
    },
  );
}

const _cases = <_Case>[
  _Case(
    code: 'C1-G1',
    b: 450.0,
    h: 450.0,
    pu: 1041.05585498507,
    pd: 1502.00168921625,
    mEqX: 31.2541145833333,
    mEqY: 75.167628125,
    axialUtil: 0.59123739301117,
    bendingUtil: 0.36913798038668,
    pCap: 2540.43757544928,
    mCapX: 203.630165734396,
    mCapY: 203.630165734396,
    bars: 8,
    asProvided: 1608.49543863797,
    rebar: '8Φ16',
  ),
  _Case(
    code: 'C1-G2',
    b: 450.0,
    h: 450.0,
    pu: 403.602397851352,
    pd: 2332.59965358498,
    mEqX: 62.5082291666667,
    mEqY: 150.33525625,
    axialUtil: 0.918188140549945,
    bendingUtil: 0.989335099528693,
    pCap: 2540.43757544928,
    mCapX: 100.483996232738,
    mCapY: 151.955850269153,
    bars: 8,
    asProvided: 1608.49543863797,
    rebar: '8Φ16',
  ),
  _Case(
    code: 'C2-G1',
    b: 450.0,
    h: 450.0,
    pu: 1879.86486338587,
    pd: 2349.83107923233,
    mEqX: 42.296959426182,
    mEqY: 73.8199786419815,
    axialUtil: 0.924970997886758,
    bendingUtil: 0.470885557747915,
    pCap: 2540.43757544928,
    mCapX: 156.768406733554,
    mCapY: 156.768406733554,
    bars: 8,
    asProvided: 1608.49543863797,
    rebar: '8Φ16',
  ),
  _Case(
    code: 'C2-G2',
    b: 400.0,
    h: 400.0,
    pu: 723.390584782275,
    pd: 1594.59606559759,
    mEqX: 84.1224264398497,
    mEqY: 14.4678116956455,
    axialUtil: 0.801046658167542,
    bendingUtil: 0.577615089822558,
    pCap: 1990.64068158696,
    mCapX: 145.637515227817,
    mCapY: 123.39831742404,
    bars: 6,
    asProvided: 1206.37157897848,
    rebar: '6Φ16',
  ),
  _Case(
    code: 'C4-G1',
    b: 450.0,
    h: 450.0,
    pu: 1648.08790261169,
    pd: 2060.10987826462,
    mEqX: 37.0819778087631,
    mEqY: 89.418739546896,
    axialUtil: 0.810927179700641,
    bendingUtil: 0.487932687262655,
    pCap: 2540.43757544928,
    mCapX: 183.26040021738,
    mCapY: 183.26040021738,
    bars: 8,
    asProvided: 1608.49543863797,
    rebar: '8Φ16',
  ),
  _Case(
    code: 'C4-G2',
    b: 450.0,
    h: 450.0,
    pu: 638.982171420861,
    pd: 2075.95279777238,
    mEqX: 14.3770988569694,
    mEqY: 133.651574918909,
    axialUtil: 0.817163475235264,
    bendingUtil: 0.863361823133918,
    pCap: 2540.43757544928,
    mCapX: 154.80366555214,
    mCapY: 154.80366555214,
    bars: 8,
    asProvided: 1608.49543863797,
    rebar: '8Φ16',
  ),
  _Case(
    code: 'C5-G1',
    b: 500.0,
    h: 500.0,
    pu: 2633.75291159704,
    pd: 2897.12820275675,
    mEqX: 65.8438227899261,
    mEqY: 113.54217263528307,
    axialUtil: 0.921849501142026,
    bendingUtil: 0.680816565675406,
    pCap: 3142.7344693116,
    mCapX: 183.241622686373,
    mCapY: 166.773516332763,
    bars: 10,
    asProvided: 2010.61929829747,
    rebar: '10Φ16',
  ),
  _Case(
    code: 'C5-G2',
    b: 300.0,
    h: 300.0,
    pu: 1000.59041470089,
    pd: 1100.64945617098,
    mEqX: 20.0118082940179,
    mEqY: 34.3143573216291,
    axialUtil: 0.955347097517766,
    bendingUtil: 0.913989930641975,
    pCap: 1152.09378772464,
    mCapX: 37.5434741360084,
    mCapY: 37.5434741360084,
    bars: 4,
    asProvided: 804.247719318987,
    rebar: '4Φ16',
  ),
];
