import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';

// The picture is only worth looking at if the geometry under it is real, and if
// it is his geometry. So the things the eye cannot check are checked here: every
// box is a volume, the plan is the footprint he entered, every floor he entered
// is covered, nothing stands outside his box, and no element appears that he did
// not put there.

void main() {
  final model = BuildingModel(floors: 5);
  final plan = BuildingPlan(model);

  test('every box is a real volume', () {
    for (final b in buildBuildingBoxes(model)) {
      expect(b.x1 - b.x0, greaterThan(1e-6), reason: '${b.kind} has no width');
      expect(b.y1 - b.y0, greaterThan(1e-6), reason: '${b.kind} has no depth');
      expect(b.z1 - b.z0, greaterThan(1e-6), reason: '${b.kind} has no height');
    }
  });

  test('the plan is the footprint he entered, and nothing else', () {
    expect(plan.rects.length, 1, reason: 'one rectangle: his footprint');
    final fp = plan.footprint;
    expect(fp.x0, 0);
    expect(fp.y0, 0);
    expect(fp.x1, closeTo(model.widthM, 1e-9));
    expect(fp.y1, closeTo(model.depthM, 1e-9));
    final area = plan.rects.fold<double>(0, (a, r) => a + r.w * r.d);
    expect(area, closeTo(model.widthM * model.depthM, 1e-9));
  });

  test('every floor he entered is covered, square metre for square metre', () {
    final boxes = buildBuildingBoxes(model);
    for (var f = 1; f <= model.floors; f++) {
      final level = model.levelOf(f);
      final slabs = boxes
          .where((b) => b.kind == 'slab')
          .where((b) => (b.z1 - level).abs() < 1e-6)
          .toList();
      final area = slabs.fold<double>(
        0,
        (a, b) => a + (b.x1 - b.x0) * (b.y1 - b.y0),
      );
      expect(
        area,
        closeTo(model.widthM * model.depthM, 1e-6),
        reason: 'floor $f is short of the area he entered',
      );
    }
  });

  test('nothing is drawn outside the box he set', () {
    for (final b in buildBuildingBoxes(model)) {
      final cx = (b.x0 + b.x1) / 2, cy = (b.y0 + b.y1) / 2;
      expect(cx, greaterThanOrEqualTo(-1e-6));
      expect(
        cx,
        lessThanOrEqualTo(model.widthM + 1e-6),
        reason: '${b.kind} stands past his width',
      );
      expect(cy, greaterThanOrEqualTo(-1e-6));
      expect(
        cy,
        lessThanOrEqualTo(model.depthM + 1e-6),
        reason: '${b.kind} stands past his depth',
      );
      expect(
        b.z1,
        lessThanOrEqualTo(model.heightM + 1e-6),
        reason: '${b.kind} reaches above his height',
      );
    }
  });

  test('no element appears that he did not put there', () {
    // The kinds are the ones a number of his produces: a column on an
    // intersection, a beam between them, a slab over his floor, a wall he drew,
    // a footing he designed.
    const fromInput = {'column', 'beam', 'slab', 'wall', 'footing'};
    final kinds = buildBuildingBoxes(model).map((b) => b.kind).toSet();
    expect(
      kinds.difference(fromInput),
      isEmpty,
      reason: 'the drawing carries elements that are not his',
    );
    // One column box per column per storey, computed, not written down.
    final columnBoxes = buildBuildingBoxes(model)
        .where((b) => b.kind == 'column')
        .length;
    expect(columnBoxes, model.columns.length * model.floors);
    // And a model with no walls and no footings draws none.
    final boxes = buildBuildingBoxes(model);
    expect(boxes.where((b) => b.kind == 'wall'), isEmpty);
    expect(boxes.where((b) => b.kind == 'footing'), isEmpty);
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

  test('storeys of different heights are drawn at their own levels', () {
    final uneven = BuildingModel(
      floors: 3,
      storeyHeightM: 3.0,
      storeyHeights: const [3.0, 3.6, 3.0],
    );
    final levels = buildBuildingBoxes(
      uneven,
    ).where((b) => b.kind == 'slab').map((b) => b.z1).toSet().toList()..sort();
    expect(levels.length, 3);
    expect(levels[0], closeTo(3.0, 1e-6));
    expect(levels[1], closeTo(6.6, 1e-6));
    expect(levels[2], closeTo(9.6, 1e-6));
    expect(uneven.heightM, closeTo(9.6, 1e-9));
  });

  test('a one-bay building draws instead of throwing', () {
    // A single span across X used to throw a RangeError: the plan read xs[2]
    // for a balcony it no longer draws. A one-bay building is a building.
    for (final m in [
      BuildingModel(xSpans: const [5], ySpans: const [6]),
      BuildingModel(xSpans: const [5], ySpans: const [6, 6]),
    ]) {
      final boxes = buildBuildingBoxes(m, onlyFloor: 0);
      expect(boxes, isNotEmpty);
      expect(boxes.where((b) => b.kind == 'slab').length, 1);
      expect(boxes.where((b) => b.kind == 'column').length, m.columns.length);
    }
  });
}
