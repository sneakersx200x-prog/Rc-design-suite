// D9: the punching block is computed in a concrete, and the concrete is the
// project's.
//
// Capacity goes with sqrt(fcu / gamma_c), so the block's number is a property
// of the grade as much as of the column. f_cu was a literal 30 in the config and
// no caller ever set it, so every block in the app was a C30 block. A design
// that could not be computed is null, not a design of zeroes: a zero-filled
// design prints, sorts and exports, and it is wrong in every field.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/punching_engine.dart';

const PunchInput interior = PunchInput(
  columnType: 1,
  aMm: 400,
  bMm: 400,
  dMm: 250,
  qupKn: 600,
);

void main() {
  group('the grade is the project\'s, or there is no design', () {
    test('the config has no grade of its own', () {
      expect(const PunchConfig().fcu, isNull);
      expect(const PunchConfig().missing, contains('the concrete grade f_cu'));
      // And there is no demo constant left in lib to mistake for a default: a
      // grade reaches the block from the project or not at all.
      expect(const PunchConfig(fcu: 30).missing, isEmpty);
    });

    test('no grade is no design, not a design of zeroes', () {
      expect(interior.design(const PunchConfig()), isNull);
    });

    test('the grade the block is given is the grade it computes in', () {
      final at30 = interior.design(const PunchConfig(fcu: 30));
      final at40 = interior.design(const PunchConfig(fcu: 40));
      expect(at30, isNotNull);
      expect(at40, isNotNull);
      // q_cup ~ sqrt(fcu): 40 against 30 is sqrt(4/3) on every capacity term.
      expect(at40!.capacityKn / at30!.capacityKn, closeTo(1.1547, 0.01));
    });

    test('the betas stay the code\'s', () {
      // A project grade does not move a clause factor.
      expect(const PunchConfig(fcu: 40).betaInterior, 1.15);
      expect(const PunchConfig(fcu: 40).betaEdge, 1.30);
      expect(const PunchConfig(fcu: 40).betaCorner, 1.50);
      expect(const PunchConfig(fcu: 40).gammaC, 1.5);
    });
  });
}
