// The guard on the cost card: a quantity that does not move with the design is
// a typed number wearing a computed label, and a total that does not move with
// its quantities is the same defect one line down.
//
// So this test changes one input at a time - the number of floors, then the
// slab thickness - and requires both the quantity and the total to change. It
// also holds the arithmetic: the total is the sum of the priced lines, and an
// unpriced line is named rather than counted at zero.
//
// The quantities here are the app's own chain (the footings design, the
// model's geometry and `engineering_core`'s takeoff), not a fixture of numbers,
// because a fixture would pass whatever the chain did.

import 'package:astruct/building_model.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/materials/building_concrete.dart';
import 'package:astruct/materials/material_cost.dart';
import 'package:astruct/materials/material_quantities.dart';
import 'package:astruct/materials/project_materials.dart';
import 'package:astruct/materials/quantity_board.dart';
import 'package:flutter_test/flutter_test.dart';

const prices = MaterialPrices({
  CostItem.concrete: 1800,
  CostItem.steel: 48000,
  CostItem.cement: 220,
  CostItem.sand: 320,
  CostItem.dolomite: 420,
  CostItem.brick: 9,
});

/// The six quantities for one building, by the same steps the card takes.
MaterialQuantities quantitiesFor(BuildingModel model) {
  final design = footingsForModel(model, config: sampleFootingsConfig);
  final rc = buildingConcreteM3(
    model,
    footingsConcreteM3: design.totalConcreteM3,
  );
  final materials = projectMaterialsFor(
    project: null,
    rcConcreteM3: rc,
    pileCapM3: 0,
    perimeterM: 2 * (model.widthM + model.depthM),
    planAreaM2: model.planAreaM2,
    floors: model.floors,
    beamSoffitAreaM2: beamSoffitAreaM2(model),
  );
  final takeoff = materials.takeoff;
  expect(takeoff, isNotNull, reason: materials.missingReason ?? '');
  return quantitiesOf(
    takeoff: takeoff!,
    concreteM3: materials.concreteVolumeM3!,
    steelKg: design.totalSteelKg,
  );
}

void main() {
  final base = BuildingModel();

  test(
    'the building takes concrete above the footings as well as under it',
    () {
      final design = footingsForModel(base, config: sampleFootingsConfig);
      final whole = buildingConcreteM3(
        base,
        footingsConcreteM3: design.totalConcreteM3,
      );
      expect(whole, greaterThan(design.totalConcreteM3 * 2));
    },
  );

  test('one more floor moves the quantities and the total', () {
    final five = quantitiesFor(base);
    final six = quantitiesFor(BuildingModel(floors: 6));

    expect(six.concreteM3, greaterThan(five.concreteM3));
    expect(six.cementBags, greaterThan(five.cementBags));
    expect(six.sandM3, greaterThan(five.sandM3));
    expect(six.bricks, greaterThan(five.bricks));

    final fiveCost = MaterialCost.of(five, prices);
    final sixCost = MaterialCost.of(six, prices);
    expect(sixCost.total!, greaterThan(fiveCost.total!));
    expect(fiveCost.complete, isTrue);
  });

  test('a thicker slab moves the concrete and the total', () {
    final thin = quantitiesFor(base);
    final thick = quantitiesFor(BuildingModel(slabThicknessM: 0.18));

    expect(thick.concreteM3, greaterThan(thin.concreteM3));
    final thinCost = MaterialCost.of(thin, prices);
    final thickCost = MaterialCost.of(thick, prices);
    expect(thickCost.total!, isNot(closeTo(thinCost.total!, 1)));
  });

  test('the total is the sum of the priced lines, and no other', () {
    final q = quantitiesFor(base);
    final cost = MaterialCost.of(q, prices);
    final sum = cost.lines.fold<double>(0, (s, l) => s + (l.amount ?? 0));
    expect(cost.total!, closeTo(sum, 1e-6));

    // One price removed: the line is named, and the total drops by exactly
    // that line's amount instead of silently counting it at zero.
    final withoutSteel = MaterialPrices({
      for (final e in prices.prices.entries)
        if (e.key != CostItem.steel) e.key: e.value,
    });
    final partial = MaterialCost.of(q, withoutSteel);
    expect(partial.unpriced, contains(CostItem.steel));
    expect(partial.complete, isFalse);
    expect(partial.total!, closeTo(cost.total! - q.steelTon * 48000, 1e-6));
  });

  test('with nothing priced the total is absent, not zero', () {
    final cost = MaterialCost.of(
      quantitiesFor(base),
      const MaterialPrices.empty(),
    );
    expect(cost.total, isNull);
    expect(cost.unpriced.length, CostItem.values.length);
  });

  test('the card reads the board, so one page cannot carry two quantities', () {
    final board = QuantityBoard.of(
      materials: projectMaterialsFor(
        project: null,
        rcConcreteM3: 120,
        pileCapM3: 0,
        perimeterM: 54,
        planAreaM2: 180,
        floors: 5,
        beamSoffitAreaM2: 60,
      ),
      concreteM3: 120,
      steelKg: 9000,
      builtAreaM2: 900,
    );
    final fromBoard = MaterialQuantities.fromBoard(board);
    expect(fromBoard.concreteM3, board.tile('concrete')!.value);
    expect(fromBoard.cementBags, board.tile('cement')!.value);
    expect(fromBoard.dolomiteM3, board.tile('gravel')!.value);
    expect(fromBoard.bricks, board.tile('brick')!.value);
  });

  test('a price is stored with the project, and a zero is not a price', () {
    final stored = MaterialPrices.empty()
        .withPrice(CostItem.cement, 220)
        .withPrice(CostItem.sand, 320);
    final back = MaterialPrices.fromJson(stored.toJson());
    expect(back[CostItem.cement], 220);
    expect(back[CostItem.sand], 320);
    expect(back[CostItem.steel], isNull);

    final zero = MaterialPrices.fromJson({
      'price_concrete_m3': 0,
      'price_steel_ton': 48000,
    });
    expect(zero[CostItem.concrete], isNull, reason: 'zero is not entered');
    expect(zero[CostItem.steel], 48000);
  });
}
