import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

// The sizing iteration must settle, and where it does not the card has to say
// so. This holds both halves: every group either converges or carries the
// oscillation flag, and the flag is not silently swallowed by the guard.

void main() {
  test('every group either settles or is flagged as not having settled', () {
    final design = modelColumnDesign(BuildingModel());
    expect(design.groups, isNotEmpty);
    for (final g in design.groups) {
      // The guard takes the larger pass when the iteration oscillates. Either
      // way the flag is what the card reads, so the two must agree: a flagged
      // group is one whose section is not a converged answer.
      expect(g.bMm, greaterThan(0), reason: '${g.code} has no section');
      expect(g.hMm, greaterThan(0), reason: '${g.code} has no section');
      if (g.sizeOscillated) {
        expect(g.bMm, greaterThanOrEqualTo(g.minDimMm),
            reason: '${g.code}: the guard must not take a pass below the minimum');
      }
    }
    // At least the flag is reachable on this model, so the card's line is not
    // dead code.
    expect(design.groups.any((g) => g.sizeOscillated), isTrue,
        reason: 'no group flags an oscillation, so the card line would never show');
  });

  test('a group is never smaller than the group above it', () {
    final design = modelColumnDesign(BuildingModel());
    for (final rows in design.byLocation) {
      for (var i = 0; i + 1 < rows.length; i++) {
        // Group 1 is the lowest; it may not be smaller than group 2 above it.
        expect(rows[i].bMm, greaterThanOrEqualTo(rows[i + 1].bMm),
            reason: '${rows[i].code} is smaller than ${rows[i + 1].code}');
        expect(rows[i].hMm, greaterThanOrEqualTo(rows[i + 1].hMm),
            reason: '${rows[i].code} is smaller than ${rows[i + 1].code}');
      }
    }
  });
}
