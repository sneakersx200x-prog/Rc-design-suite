import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/wall_engine.dart';

// 6-5-2-2-1-2, printed p.6-61: the total vertical steel may not exceed 4 % of
// the actual concrete section. The engine computed that maximum, carried it on
// the design and printed it beside the steel — and compared it with nothing, so
// a wall at 6 % read as if it passed. These tests are about the verdict, not
// about the number appearing on a screen.

const config = WallConfig(
  fcu: 30,
  fy: 400,
  fcd: 15,
  dc: 16,
  dcs: 8,
  ka: 0.8,
  cbd: 0.85,
  cover: 25,
);

WallInput wallAt(double rhoPct) => WallInput(
  id: 'W1',
  t: 200,
  length: 3000,
  height: 3000,
  lf: 3000,
  bracing: 1,
  rhoPct: rhoPct,
  puKn: 800,
  m2Knm: 120,
  m1Knm: 60,
  k: 0.8,
);

void main() {
  test('6 % of the section fails the 4 % maximum', () {
    final w = designWall(wallAt(6.0), config);
    // Ac = 200 × 3000 = 600 000 mm², so the ceiling is 24 000 and 6 % is 36 000.
    expect(w.ac, closeTo(600000, 1e-6));
    expect(w.asMax, closeTo(24000, 1e-6));
    expect(w.asProvided, closeTo(36000, 1e-6));
    expect(w.steelMaxCheck.startsWith('FAIL'), isTrue, reason: w.steelMaxCheck);
  });

  test(
    '2 % of the section passes, and the row says how much of the 4 % it is',
    () {
      final w = designWall(wallAt(2.0), config);
      expect(w.asProvided, closeTo(12000, 1e-6));
      expect(w.steelMaxCheck.startsWith('OK'), isTrue, reason: w.steelMaxCheck);
      expect(
        w.steelMaxCheck.contains('2.00 of 4 %'),
        isTrue,
        reason: w.steelMaxCheck,
      );
    },
  );

  test('exactly at the maximum is within it, not over', () {
    final w = designWall(wallAt(4.0), config);
    expect(w.asProvided, closeTo(24000, 1e-6));
    expect(w.steelMaxCheck.startsWith('OK'), isTrue, reason: w.steelMaxCheck);
  });

  test('no steel entered is a refusal, not a pass', () {
    final w = designWall(
      const WallInput(
        id: 'W1',
        t: 200,
        length: 3000,
        height: 3000,
        lf: 3000,
        bracing: 1,
        puKn: 800,
        m2Knm: 120,
        m1Knm: 60,
        k: 0.8,
      ),
      config,
    );
    expect(
      w.steelMaxCheck.startsWith('REVIEW'),
      isTrue,
      reason: w.steelMaxCheck,
    );
  });
}
