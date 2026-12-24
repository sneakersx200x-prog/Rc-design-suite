// The key: what the lines mean, and only what is there.
//
// A dashed line is a beam to an engineer and nothing to somebody drawing his
// first plan, so the sheet carries a key. The key is built from the drawing, so
// it cannot list a hole the building does not have.

import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/l10n.dart' show tr;
import 'package:astruct/plan_editor/plan_legend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('an empty sheet has no key', () {
    expect(planLegend(PlanDoc.empty), isEmpty);
  });

  test('the key holds exactly the kinds the drawing holds', () {
    final walls = PlanDoc.empty.addWall(
      Offset.zero,
      const Offset(6, 0),
      thicknessM: 0.25,
    );
    expect(planLegend(walls).map((e) => e.symbol), [PlanLegendSymbol.wall]);

    final withBeam = walls.addBeam(
      const Offset(0, 3),
      const Offset(6, 3),
      widthM: 0.3,
    );
    expect(planLegend(withBeam).map((e) => e.symbol), [
      PlanLegendSymbol.wall,
      PlanLegendSymbol.beam,
    ]);

    final withColumn = withBeam.addColumn(const Offset(0, 0), sizeM: 0.5);
    expect(planLegend(withColumn).map((e) => e.symbol), [
      PlanLegendSymbol.wall,
      PlanLegendSymbol.column,
      PlanLegendSymbol.beam,
    ]);

    // A hole appears when one is drawn, and goes when it is erased: the key
    // follows the drawing, it is not a fixed list.
    final withHole = withColumn.addOpening(
      const Offset(1, 1),
      const Offset(2, 2),
    );
    expect(
      planLegend(withHole).map((e) => e.symbol).last,
      PlanLegendSymbol.opening,
    );
    final erased = withHole.remove(withHole.openings.single.id);
    expect(
      planLegend(erased).map((e) => e.symbol),
      isNot(contains(PlanLegendSymbol.opening)),
    );
  });

  test('the screen reads the key through the dictionary, the sheet prints it', () {
    // The key is one source and two surfaces: the screen in the app's language,
    // the sheet in the drawing's. A label missing from the dictionary falls
    // back to the English word, so a new entry is never a blank line.
    final d = PlanDoc.empty
        .addWall(Offset.zero, const Offset(6, 0), thicknessM: 0.25)
        .addBeam(const Offset(0, 3), const Offset(6, 3), widthM: 0.3)
        .addOpening(const Offset(1, 1), const Offset(2, 2));
    for (final e in planLegend(d)) {
      expect(tr(e.label), isNotEmpty);
      expect(
        e.label,
        matches(RegExp(r'^[A-Za-z ]+$')),
        reason: 'the sheet prints the drawing word, so it is Latin',
      );
    }
  });

  test('every entry says what its line is, in drawing words', () {
    final d = PlanDoc.empty
        .addWall(Offset.zero, const Offset(6, 0), thicknessM: 0.25)
        .addColumn(const Offset(0, 0), sizeM: 0.5)
        .addBeam(const Offset(0, 3), const Offset(6, 3), widthM: 0.3)
        .addOpening(const Offset(1, 1), const Offset(2, 2));
    final labels = planLegend(d).map((e) => e.label).toList();
    expect(labels, ['WALL', 'COLUMN', 'BEAM above slab', 'OPENING']);
    // One word per entry: a key is read at a glance, not studied.
    for (final l in labels) {
      expect(l.length, lessThan(20));
    }
  });
}
