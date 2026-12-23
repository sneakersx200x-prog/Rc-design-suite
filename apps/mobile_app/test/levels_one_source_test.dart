import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';

// The storey levels come from one place: the model's own heights. If the
// drawing ever goes back to a single number times the floor index, a building
// with storeys of different heights is drawn on the wrong levels - and the
// slabs, the beams and the columns would each have to be checked by eye. These
// tests read the boxes the drawing makes and hold every one of them to the
// model's level.

void main() {
  // Ground to 3.0, then a 3.6 m storey, then 3.0 again: 3.0, 6.6, 9.6.
  final uneven = BuildingModel(
    xSpans: const [5, 5],
    ySpans: const [6],
    floors: 3,
    storeyHeights: const [3.0, 3.6, 3.0],
  );
  final levels = [for (var f = 1; f <= uneven.floors; f++) uneven.levelOf(f)];

  test('the model says 3.0, 6.6, 9.6 - not three equal storeys', () {
    expect(uneven.heightsM, [3.0, 3.6, 3.0]);
    expect(levels[0], closeTo(3.0, 1e-9));
    expect(levels[1], closeTo(6.6, 1e-9));
    expect(levels[2], closeTo(9.6, 1e-9));
    expect(uneven.heightM, closeTo(9.6, 1e-9));
  });

  test('every floor is poured on the model level', () {
    final boxes = buildBuildingBoxes(uneven);
    final tops =
        boxes.where((b) => b.kind == 'slab').map((b) => b.z1).toSet().toList()
          ..sort();
    expect(tops.length, uneven.floors);
    for (var f = 0; f < uneven.floors; f++) {
      expect(
        tops[f],
        closeTo(levels[f], 1e-9),
        reason: 'slab of floor ${f + 1}',
      );
    }
  });

  test('the columns stop at the model level and start at the one below', () {
    final boxes = buildBuildingBoxes(uneven);
    final columns = boxes.where((b) => b.kind == 'column').toList();
    // Three storeys of columns, each column present on every storey.
    expect(columns.length, uneven.columns.length * uneven.floors);
    for (final c in columns) {
      final floor = levels.indexWhere(
        (l) => (c.z1 - (l - uneven.slabThicknessM)).abs() < 1e-9,
      );
      expect(floor, isNot(-1), reason: 'a column top is on a floor soffit');
      final below = floor == 0 ? 0.0 : levels[floor - 1];
      expect(
        c.z0,
        closeTo(below, 1e-9),
        reason: 'a column stands on the floor below',
      );
    }
  });

  test('the beams hang from the model level, not from a flat height', () {
    final boxes = buildBuildingBoxes(uneven);
    final beams = boxes.where((b) => b.kind == 'beam').toList();
    expect(beams, isNotEmpty);
    for (final b in beams) {
      final onLevel = levels.any(
        (l) => (b.z1 - (l - uneven.slabThicknessM)).abs() < 1e-9,
      );
      expect(
        onLevel,
        isTrue,
        reason: 'every beam soffit is on a floor of the model',
      );
      expect(b.z1, lessThanOrEqualTo(uneven.heightM + 1e-9));
    }
  });

  test('one height for the whole building still moves everything together', () {
    final flat = BuildingModel(
      xSpans: const [5, 5],
      ySpans: const [6],
      floors: 3,
      storeyHeightM: 4.2,
    );
    final want = [4.2, 8.4, 12.6];
    for (var f = 1; f <= flat.floors; f++) {
      expect(flat.levelOf(f), closeTo(want[f - 1], 1e-9));
    }
    final boxes = buildBuildingBoxes(flat);
    final slabTops =
        boxes.where((b) => b.kind == 'slab').map((b) => b.z1).toSet().toList()
          ..sort();
    expect(slabTops.length, 3);
    for (var f = 0; f < 3; f++) {
      expect(slabTops[f], closeTo(want[f], 1e-9));
    }
    // The top of the building is the sum of the storeys, and the tallest
    // column reaches it.
    expect(flat.heightM, closeTo(12.6, 1e-9));
    final top = boxes
        .where((b) => b.kind == 'column')
        .map((b) => b.z1)
        .reduce((a, b) => a > b ? a : b);
    expect(top, closeTo(12.6 - flat.slabThicknessM, 1e-9));
  });
}
