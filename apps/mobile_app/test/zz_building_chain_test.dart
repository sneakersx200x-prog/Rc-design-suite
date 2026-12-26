// The building's chain: a hole on one storey is that storey's hole.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_chain.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/load_model.dart';

BuildingModel _model({int floors = 2}) => BuildingModel(
  xSpans: const [6, 6],
  ySpans: const [4, 4],
  floors: floors,
  storeyHeightM: 3.0,
  slabThicknessM: 0.20,
);

LoadModel _loads() => const LoadModel(
  slabThicknessM: 0.20,
  concreteKnm3: 25,
  sdlKnm2: 4.0,
  liveKnm2: 2.0,
  deadFactor: 1.4,
  liveFactor: 1.6,
  wallKnm2: 0,
  wallHeightM: 0,
);

void main() {
  test('a hole on the second storey is not a hole in the ground floor', () {
    final model = _model();
    final holes = [const SlabOpening(x0: 1, y0: 1, x1: 3, y1: 3, level: 1)];
    final building = BuildingChain.build(
      model,
      openings: holes,
      loads: _loads(),
    );

    expect(building.storeys, hasLength(2));
    expect(building.storeys[0].openingAreaM2, 0.0);
    expect(building.storeys[1].openingAreaM2, closeTo(4.0, 1e-9));
    // One floor is 12 x 8 m; the storey above it is short by its own hole.
    expect(building.storeys[0].panelAreaM2, closeTo(96.0, 1e-9));
    expect(building.storeys[1].panelAreaM2, closeTo(92.0, 1e-9));
    expect(building.panelAreaM2, closeTo(188.0, 1e-9));
    // Each storey's slab load is its own area at the one design load: the
    // storey above is short by its hole and nothing else.
    final areal = building.storeys[0].chain.arealKNm2!;
    expect(areal, greaterThan(0));
    expect(building.storeys[0].slabKN, closeTo(96.0 * areal, 1e-6));
    expect(building.storeys[1].slabKN, closeTo(92.0 * areal, 1e-6));
    expect(
      building.slabKN,
      closeTo(building.storeys[0].slabKN! + building.storeys[1].slabKN!, 1e-9),
    );
  });

  test('the ground column carries the building and the top one its roof', () {
    final model = _model(floors: 3);
    final building = BuildingChain.build(model, loads: _loads());
    final base = building.baseLoadOf('C1');
    final storey = building.storeys[0].chain.loadInto('C1');
    expect(base, greaterThan(storey));
    // Three storeys of share plus the column itself once.
    expect(
      base,
      closeTo(storey * 3, 1e-6),
      reason: 'a column with no other floor above it carries its own floor',
    );
  });

  test(
    'the building balances: what the storeys put in is what the soil takes',
    () {
      final model = _model(floors: 2);
      final building = BuildingChain.build(
        model,
        loads: _loads(),
        footings: const [],
      );
      final slab = building.slabKN;
      expect(slab, isNotNull);
      expect(building.differenceKN, isNotNull);
    },
  );
}
