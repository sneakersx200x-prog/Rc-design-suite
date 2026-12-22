import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';

// The picture is only worth looking at if the geometry under it is real, so the
// things the eye cannot check are checked here: every box is a volume, nothing
// is drawn outside the element it belongs to, and the outline is not a
// rectangle.

void main() {
  test('exactly one tower wall is open at every yaw, and it follows the camera', () {
    final model = BuildingModel();
    final t = BuildingPlan(model).tower;
    String sideOf(B3Box w) {
      // The end wall runs the tower's whole depth; the two side walls are the
      // thin ones at y0 and y1.
      if ((w.y1 - w.y0) > 0.3) return 'end';
      if ((w.y1 - t.y1).abs() < 1e-6) return 'front';
      return 'back';
    }

    final seen = <String>{};
    for (var deg = 0; deg < 360; deg += 15) {
      final yaw = deg * math.pi / 180;
      final walls = buildBuildingBoxes(
        model,
        yaw: yaw,
      ).where((b) => b.kind == 'wall').toList();
      final open = walls.where((b) => b.cutAway).toList();
      expect(
        open.length,
        model.floors,
        reason: 'one open tower wall per storey at $deg degrees',
      );
      // The open wall is one of the tower's three, the same one at every storey.
      final sides = open.map(sideOf).toSet();
      expect(
        sides.length,
        1,
        reason: 'the same wall is open on every storey at $deg degrees',
      );
      seen.add(sides.single);
      // And it is the one the camera meets: its outward normal is the most
      // aligned with the camera direction in the model's own axes.
      final camX = math.cos(yaw) + math.sin(yaw);
      final camY = math.cos(yaw) - math.sin(yaw);
      final best = [
        ('front', camY),
        ('back', -camY),
        ('end', camX),
      ].reduce((a, b) => a.$2 >= b.$2 ? a : b).$1;
      expect(
        sides.single,
        best,
        reason: 'at $deg degrees the camera faces $best',
      );
    }
    // The opening is not a fixed one: it visits every side as the model turns.
    expect(seen, containsAll(['front', 'back', 'end']));
  });

  final model = BuildingModel(floors: 5);
  final plan = BuildingPlan(model);

  test('every box is a real volume', () {
    for (final b in buildBuildingBoxes(model)) {
      expect(b.x1 - b.x0, greaterThan(1e-6), reason: '${b.kind} has no width');
      expect(b.y1 - b.y0, greaterThan(1e-6), reason: '${b.kind} has no depth');
      expect(b.z1 - b.z0, greaterThan(1e-6), reason: '${b.kind} has no height');
    }
  });

  test('the outline is not a rectangle', () {
    // Four sides would be a box. A step in and a step out add sides, and the
    // outline is computed from the rectangles rather than declared.
    expect(plan.outline.length, greaterThan(4));
    final area = plan.rects.fold<double>(0, (a, r) => a + r.w * r.d);
    expect(
      area,
      lessThan(model.widthM * model.depthM + plan.tower.w * plan.tower.d - 1),
    );
  });

  test('the stair stays inside the tower it stands in', () {
    for (final b in buildBuildingBoxes(model)) {
      if (b.kind != 'stair' && b.kind != 'landing') continue;
      expect(b.x0, greaterThanOrEqualTo(plan.tower.x0 - 1e-9));
      expect(b.x1, lessThanOrEqualTo(plan.tower.x1 + 1e-9));
      expect(b.y0, greaterThanOrEqualTo(plan.tower.y0 - 1e-9));
      expect(b.y1, lessThanOrEqualTo(plan.tower.y1 + 1e-9));
    }
  });

  test('the balcony leaves the facade and its rail stands on its own edge', () {
    final b = plan.balcony;
    expect(b.y0, model.depthM, reason: 'the balcony must start on the facade');
    final boxes = buildBuildingBoxes(model, onlyFloor: 0);
    final slab = boxes.where((x) => x.kind == 'balcony').toList();
    expect(slab, isNotEmpty);
    for (final s in slab) {
      expect(s.y0, b.y0);
      expect(s.y1, b.y1);
    }
    for (final r in boxes.where((x) => x.kind == 'railing')) {
      expect(r.x0, greaterThanOrEqualTo(b.x0 - 0.05));
      expect(r.x1, lessThanOrEqualTo(b.x1 + 0.05));
      expect(r.y0, greaterThanOrEqualTo(b.y0));
      expect(r.y1, lessThanOrEqualTo(b.y1 + 0.05));
      expect(r.z0, greaterThanOrEqualTo(slab.first.z1 - 1e-9));
    }
  });

  test('every balcony slab sits at a floor level', () {
    // Against the floor levels, not against the facade: a balcony that lands
    // between two slabs is a balcony nobody can walk onto.
    for (final floors in [2, 5]) {
      final m = BuildingModel(floors: floors);
      final levels = [for (var f = 1; f <= floors; f++) f * m.storeyHeightM];
      final slabs = buildBuildingBoxes(m)
          .where((b) => b.kind == 'balcony')
          .toList();
      expect(slabs.length, floors);
      for (final s in slabs) {
        final level = levels.reduce(
          (a, b) => (a - s.z1).abs() < (b - s.z1).abs() ? a : b,
        );
        expect(
          (s.z1 - level).abs(),
          lessThan(1e-9),
          reason: 'balcony top ${s.z1} is not a floor level in $levels',
        );
      }
    }
  });

  test(
    'the section keeps what is behind the plane and marks the cut faces',
    () {
      final full = buildBuildingBoxes(model);
      final cut = buildBuildingBoxes(model, cutY: 8.0);
      expect(cut.length, lessThan(full.length));
      for (final b in cut) {
        expect(b.y1, lessThanOrEqualTo(8.0 + 1e-9));
      }
      expect(cut.where((b) => b.cut), isNotEmpty);
    },
  );

  test('no two slabs or columns share volume', () {
    final boxes = buildBuildingBoxes(model)
        .where((b) => b.kind == 'slab' || b.kind == 'column')
        .toList();
    bool overlaps(B3Box a, B3Box b) =>
        a.x0 < b.x1 - 1e-6 &&
        b.x0 < a.x1 - 1e-6 &&
        a.y0 < b.y1 - 1e-6 &&
        b.y0 < a.y1 - 1e-6 &&
        a.z0 < b.z1 - 1e-6 &&
        b.z0 < a.z1 - 1e-6;
    for (var i = 0; i < boxes.length; i++) {
      for (var j = i + 1; j < boxes.length; j++) {
        expect(
          overlaps(boxes[i], boxes[j]),
          isFalse,
          reason: '${boxes[i].kind} overlaps ${boxes[j].kind}',
        );
      }
    }
  });

  test('the tower front wall is in the model and drawn open', () {
    // The stair is built at every storey and the shaft's only doorway faces the
    // building, so the flights are invisible from outside unless the tower's
    // front is drawn open. The opening is a drawing decision: the wall must stay
    // in the box list, at every storey, or the plan view and anything that
    // measures the tower would lose it.
    final plan = BuildingPlan(model);
    final t = plan.tower;
    final walls = buildBuildingBoxes(model).where((b) => b.kind == 'wall');
    expect(walls.length, model.floors * 3, reason: 'three walls per storey');
    final front = walls.where((b) => b.cutAway).toList();
    expect(front.length, model.floors, reason: 'one open front per storey');
    for (final w in front) {
      expect(w.y1, closeTo(t.y1, 1e-9));
      expect(w.y0, closeTo(t.y1 - 0.20, 1e-9));
      expect(w.x0, closeTo(t.x0, 1e-9));
      expect(w.x1, closeTo(t.x1, 1e-9));
    }
    // And the flights themselves are there at every storey, not only at the top.
    for (var f = 0; f < model.floors; f++) {
      final lo = f * model.storeyHeightM, hi = (f + 1) * model.storeyHeightM;
      final treads = buildBuildingBoxes(model)
          .where(
            (b) => b.kind == 'stair' && b.z0 >= lo - 1e-6 && b.z1 <= hi + 1e-6,
          )
          .length;
      expect(treads, 18, reason: 'storey ${f + 1} carries both flights');
    }
  });
}
