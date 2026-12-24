import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/model_walls.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_store.dart';

/// Seeding for a test: rows go in one at a time, through the only writer the
/// app has, so a test cannot set up a state the app could not reach.
void seedWalls(List<WallInput> walls) {
  for (final w in walls) {
    saveWallRow(w);
  }
}

// A wall is drawn where the plan says it stands, and nowhere else. A row with
// no place is still designed - the code does not need to know where a wall is -
// but the 3D does not invent a place for it.

WallInput wall({
  String id = 'W1',
  double? x0,
  double? y0,
  double? x1,
  double? y1,
  double? t = 200,
  double? h = 3000,
}) => WallInput(
  id: id,
  x0: x0,
  y0: y0,
  x1: x1,
  y1: y1,
  t: t,
  height: h,
  length: 5000,
  lf: 3000,
  bracing: 1,
  support: 1,
  rhoPct: 0.6,
  puKn: 800,
  m2Knm: 120,
  m1Knm: 60,
  k: 0.8,
);

void main() {
  tearDown(() => AppState.instance.project = null);

  test('a wall with a place becomes a wall in the model', () {
    final nodes = modelWalls([wall(x0: 0, y0: 0, x1: 5, y1: 0)]);
    expect(nodes, isNotNull);
    expect(nodes!.length, 1);
    final n = nodes.single;
    expect(n.id, 'W1');
    expect(n.x0, 0);
    expect(n.y0, 0);
    expect(n.x1, 5);
    expect(n.y1, 0);
    // The sheet's millimetres become the drawing's metres.
    expect(n.thicknessM, closeTo(0.2, 1e-9));
    expect(n.heightM, closeTo(3.0, 1e-9));
  });

  test('a wall with no place is not in the model, and is named', () {
    final walls = [wall(x0: 0, y0: 0, x1: 5, y1: 0), wall(id: 'W2')];
    final nodes = modelWalls(walls);
    expect(nodes!.map((n) => n.id), ['W1']);
    expect(unplacedWalls(walls), ['W2']);
  });

  test('a place with no length is a point, not a wall', () {
    expect(modelWalls([wall(x0: 2, y0: 2, x1: 2, y1: 2)]), isNull);
  });

  test('the drawing puts a wall box on the run the plan gives', () {
    final m = BuildingModel(
      xSpans: const [5, 5],
      ySpans: const [6],
      floors: 2,
      walls: modelWalls([wall(x0: 0, y0: 0, x1: 5, y1: 0)]),
    );
    final boxes = buildBuildingBoxes(m).where((b) => b.kind == 'wall').toList();
    expect(boxes, isNotEmpty);
    // On the line y = 0, from x = 0 to x = 5, its own thickness each side.
    for (final b in boxes) {
      expect(b.x0, closeTo(0, 1e-9));
      expect(b.x1, closeTo(5, 1e-9));
      expect(b.y0, closeTo(-0.1, 1e-9));
      expect(b.y1, closeTo(0.1, 1e-9));
    }
    // And a model with no walls draws none.
    expect(
      buildBuildingBoxes(BuildingModel(xSpans: const [5, 5], ySpans: const [6]))
          .where((b) => b.kind == 'wall'),
      isEmpty,
    );
  });

  test('the project keeps the place, and reads it back', () {
    AppState.instance.project = Project(name: 'test');
    seedWalls([wall(x0: 1.5, y0: 0, x1: 4.5, y1: 0), wall(id: 'W2')]);
    final raw = AppState.instance.project!.modules['walls']!['list'] as String;
    final decoded = jsonDecode(raw) as List;
    expect(decoded.length, 2);
    expect(decoded[0]['x1'], 4.5);
    // The row with no place carries no place keys at all.
    expect((decoded[1] as Map).containsKey('x0'), isFalse);

    final read = projectWalls();
    expect(read!.length, 2);
    expect(read[0].placed, isTrue);
    expect(read[0].x0, 1.5);
    expect(read[1].placed, isFalse);
    // And the model the screen draws carries the one that has a place.
    expect(AppState.instance.model.walls, isNotNull);
    expect(AppState.instance.model.walls!.single.id, 'W1');
  });
}
