import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

// The sizing iteration must settle, and the size it publishes must carry its
// own demand. It used to stop after three passes and take the larger of the
// last two, which is a guard, not an answer: the size depended on the pass
// count being odd and on the MAX, not on the load.

void main() {
  test('every group settles, and the size it settles on carries its own demand', () {
    final design = modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    expect(design.groups, isNotEmpty);
    for (final g in design.groups) {
      expect(g.bMm, greaterThan(0), reason: '${g.code} has no section');
      expect(g.hMm, greaterThan(0), reason: '${g.code} has no section');
      // The damped step is bounded: a few steps, never a fixed count of passes.
      expect(
        g.sizeSteps,
        lessThanOrEqualTo(6),
        reason: '${g.code} did not settle',
      );
      // What is published is what the demand asks for at the published size.
      expect(
        g.requiredBAtSizeMm,
        lessThanOrEqualTo(g.bMm + 1e-9),
        reason: '${g.code}: the published b does not carry its own demand',
      );
      expect(
        g.requiredHAtSizeMm,
        lessThanOrEqualTo(g.hMm + 1e-9),
        reason: '${g.code}: the published h does not carry its own demand',
      );
      expect(g.publishedCarriesDemand, isTrue, reason: g.code);
    }
    // The carry step is reachable on this model, so the card line is not dead
    // code.
    expect(
      design.groups.any((g) => g.sizeCarriedByStep),
      isTrue,
      reason:
          'no group needed the carry step, so the card line would never show',
    );
  });

  test('a group is never smaller than the group above it', () {
    final design = modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    for (final rows in design.byLocation) {
      for (var i = 0; i + 1 < rows.length; i++) {
        // Group 1 is the lowest; it may not be smaller than group 2 above it.
        expect(
          rows[i].bMm,
          greaterThanOrEqualTo(rows[i + 1].bMm),
          reason: '${rows[i].code} is smaller than ${rows[i + 1].code}',
        );
        expect(
          rows[i].hMm,
          greaterThanOrEqualTo(rows[i + 1].hMm),
          reason: '${rows[i].code} is smaller than ${rows[i + 1].code}',
        );
      }
    }
  });
}
