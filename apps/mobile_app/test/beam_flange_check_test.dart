import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

// Two flange widths, and they must not swap places.
//
// The design width is his AQ8 rule and it is what the steel is computed with. b_e
// from cl 6-3-1-8 is a check his workbook defines and does not read. If the design
// width ever comes out larger than b_e, then either the app is designing on the
// wrong cell or his own rule has gone past the clause, and either way a person
// needs to see it rather than have it resolved quietly. This test is that alarm.

void main() {
  test('the design flange never exceeds b_e, on every line of the model', () {
    final model = BuildingModel();
    expect(model.beamLines, isNotEmpty);
    for (final line in model.beamLines) {
      final f = flangeWidthsFor(model, line);
      expect(
        f.beMm,
        greaterThan(0),
        reason: '${line.name}: b_e was not computed',
      );
      expect(
        f.designMm,
        lessThanOrEqualTo(f.beMm + 1e-9),
        reason: '${line.name}: design ${f.designMm} exceeds b_e ${f.beMm}',
      );
      // And the design width is the AQ8 rule, not b_e: on his grid the two are
      // different numbers, and a build that made them equal would pass the line
      // above by accident.
      expect(f.designMm, closeTo(flangeWidthMmFor(model, line), 1e-9));
    }
  });

  test('on his grid the two now meet, edge and interior, and the clause says '
      'which shape it is', () {
    final model = BuildingModel();
    final x1 = model.beamLines.firstWhere((l) => l.name == 'X1');
    final f = flangeWidthsFor(model, x1);
    // His own row prints 650 for the design width.
    expect(f.designMm, closeTo(650, 1));
    // This test used to expect b_e to be LARGER than the design width. It was,
    // because the check applied the T section's limits to every line and took
    // L2 as the full span: on this line that gave 250 + 5000/5 = 1250 against a
    // design width of 650, so the check could never fire. With the L section's
    // own clause (6 ts and L2/10) and L2 = 0.80 L for a span continuous at one
    // end, b_e is 250 + 4000/10 = 650, which is the design width exactly. His
    // AQ8 rule halves the added width on an edge line, and that halving is the
    // L clause in other words. The number below is the clause's, not his.
    expect(f.beMm, closeTo(650, 1));
    expect(f.clause, contains('6-3-1-9'));

    // An interior line carries slab both sides: T section, 16 ts and L2/5.
    final x2 = model.beamLines.firstWhere((l) => l.name == 'X2');
    final g = flangeWidthsFor(model, x2);
    expect(g.designMm, closeTo(1050, 1));
    expect(g.beMm, closeTo(1050, 1));
    expect(g.clause, contains('6-3-1-8'));
  });
}
