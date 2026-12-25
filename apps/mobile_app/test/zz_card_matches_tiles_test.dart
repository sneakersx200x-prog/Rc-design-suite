// One material, one figure: the cost card's six lines are the six tiles.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/materials/project_cost.dart';
import 'package:astruct/design/results_screen.dart';

import 'results_project_fixture.dart';

void main() {
  test('the cost card prints the same six figures the tiles print', () {
    villaWithInputs();
    final cost = projectCost();
    final quantities = cost.quantities!;
    final bill = cost.steelBill!;
    final data = ResultsData.fromEngine();
    final tiles = {for (final k in data.kpis) k.label: k};

    // Steel is the bill on both: the tile and the card.
    expect(quantities.steelTon, closeTo(bill.computedKg / 1000, 0.0001));
    final steelTile = data.kpis.firstWhere((k) => k.label == 'Reinforcing steel');
    expect(steelTile.value, (bill.computedKg / 1000).toStringAsFixed(2));

    // The other five are the board's own, on the card and on the tile.
    final board = cost.board!;
    expect(quantities.concreteM3, board.tile('concrete')!.value);
    expect(quantities.cementBags, board.tile('cement')!.value);
    expect(quantities.sandM3, board.tile('sand')!.value);
    expect(quantities.dolomiteM3, board.tile('gravel')!.value);
    expect(quantities.bricks, board.tile('brick')!.value);
    expect(tiles.length, 6);
  });
}
