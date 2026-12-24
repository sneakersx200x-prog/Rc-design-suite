// The wall's bar and spacing, chosen from the area the design already holds.
//
// The engine computed As/face and never said which bar provides it, so the
// drawing could only print an area. The rules are the wall's own: the spacing
// may not exceed min(3t, 300), may not be tighter than the bar, and the steel it
// provides may not be under the area required.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';

import 'wall_fixture.dart';

void main() {
  test('a demo wall gets a bar, a spacing, and at least the area required', () {
    final designs = designWalls(demoWalls, demoWallConfig);
    final withSteel = designs.where(
      (d) => d.asPerFace != null && d.asPerFace! > 0,
    );
    expect(withSteel, isNotEmpty, reason: 'no wall in the demo set has steel');
    for (final d in withSteel) {
      final t = d.input.t!;
      final cap = t * 3 < 300 ? t * 3 : 300.0;
      expect(
        d.barDiaMm,
        isNotNull,
        reason: '${d.input.id}: no bar chosen for ${d.asPerFace} mm2 per face',
      );
      expect(d.barSpacingMm!, lessThanOrEqualTo(cap + 1e-6));
      expect(d.barSpacingMm!, greaterThan(d.barDiaMm!));
      expect(
        d.asProvidedPerFaceMm2!,
        greaterThanOrEqualTo(d.asPerFace! - 1e-6),
        reason: '${d.input.id} is detailed under its own area',
      );
      expect(d.steelSpacingCheck, startsWith('OK'));
    }
  });

  test('a wall with no steel says so instead of inventing a bar', () {
    final design = designWall(
      const WallInput(id: 'W0', t: 200, length: 3000, height: 3000, lf: 3000),
      demoWallConfig,
    );
    expect(design.asPerFace, isNull);
    expect(design.barDiaMm, isNull);
    expect(design.steelSpacingCheck, contains('rho'));
  });

  test('the spacing rule follows the wall, not a fixed 300', () {
    // A 100 mm wall: min(3t, 300) is 300, so the cap is the same. A 60 mm wall
    // would cap at 180, and the engine takes the smaller of the two.
    final thin = designWall(
      const WallInput(
        id: 'W1',
        t: 60,
        length: 2000,
        height: 2400,
        lf: 2000,
        rhoPct: 0.6,
      ),
      demoWallConfig,
    );
    if (thin.barSpacingMm != null) {
      expect(thin.barSpacingMm!, lessThanOrEqualTo(180 + 1e-6));
    }
  });
}
