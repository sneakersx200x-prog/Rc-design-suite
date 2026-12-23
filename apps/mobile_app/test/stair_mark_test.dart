import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/project_store.dart';

// The stair is his: he marks the bay, the project keeps the mark, and the
// drawing shows the opening there - not a tower the app invented, and not a
// flight it designed.

void main() {
  final plain = BuildingModel(floors: 3);
  final marked = BuildingModel(floors: 3, stairI: 1, stairJ: 0);

  test('no mark, no opening: the slab covers the whole footprint', () {
    final boxes = buildBuildingBoxes(plain);
    expect(plain.hasStair, isFalse);
    final level = plain.levelOf(1);
    final slab = boxes
        .where((b) => b.kind == 'slab')
        .where((b) => (b.z1 - level).abs() < 1e-6)
        .toList();
    final area = slab.fold<double>(
      0,
      (a, b) => a + (b.x1 - b.x0) * (b.y1 - b.y0),
    );
    expect(area, closeTo(plain.widthM * plain.depthM, 1e-6));
  });

  test('the marked bay is the opening, on every floor', () {
    expect(marked.hasStair, isTrue);
    final bay = marked.stairBayM!;
    final bayArea = (bay.$3 - bay.$1) * (bay.$4 - bay.$2);
    // Bay (1, 0) of the default grid: x from 5 to 10, y from 0 to 6.
    expect(bay.$1, closeTo(5, 1e-9));
    expect(bay.$2, closeTo(0, 1e-9));
    expect(bay.$3, closeTo(10, 1e-9));
    expect(bay.$4, closeTo(6, 1e-9));
    expect(bayArea, closeTo(30, 1e-9));

    final boxes = buildBuildingBoxes(marked);
    for (var f = 1; f <= marked.floors; f++) {
      final level = marked.levelOf(f);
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
        closeTo(marked.widthM * marked.depthM - bayArea, 1e-6),
        reason: 'floor $f must be his area less the stair opening',
      );
      // No slab piece covers the opening.
      for (final s in slabs) {
        final covers = s.x0 < bay.$3 - 1e-6 &&
            s.x1 > bay.$1 + 1e-6 &&
            s.y0 < bay.$4 - 1e-6 &&
            s.y1 > bay.$2 + 1e-6;
        expect(covers, isFalse, reason: 'a slab piece covers the opening');
      }
    }
  });

  test('the opening is the only thing the mark changes', () {
    final a = buildBuildingBoxes(plain);
    final b = buildBuildingBoxes(marked);
    final kindsA = <String, int>{};
    final kindsB = <String, int>{};
    for (final x in a) {
      kindsA[x.kind] = (kindsA[x.kind] ?? 0) + 1;
    }
    for (final x in b) {
      kindsB[x.kind] = (kindsB[x.kind] ?? 0) + 1;
    }
    expect(kindsB.keys.toSet(), kindsA.keys.toSet(),
        reason: 'no new kind of element appears');
    expect(kindsB['column'], kindsA['column']);
    expect(kindsB['beam'], kindsA['beam']);
    // The slab is the same area split into more pieces.
    expect(kindsB['slab']! > kindsA['slab']!, isTrue);
  });

  test('the mark is saved with the project and comes back', () {
    final json = {
      'schema': 3,
      'engine': 1,
      'name': 'مشروع',
      'created': '2026-12-01T10:00:00.000',
      'modified': '2026-12-01T10:00:00.000',
      'modules': {
        'model': {
          'floors': 3,
          'storeyHeightM': 3.1,
          'stair': [1, 0],
        },
      },
    };
    final p = Project.fromJson(json);
    final stair = p.numbers('model', 'stair', const []);
    expect(stair, [1, 0]);
  });

  test('a project from before the stair opens with no stair', () {
    final json = {
      'schema': 2,
      'engine': 1,
      'name': 'مشروع',
      'created': '2026-12-01T10:00:00.000',
      'modified': '2026-12-01T10:00:00.000',
      'modules': {
        'model': {'floors': 3, 'storeyHeightM': 3.1},
      },
    };
    final p = Project.fromJson(json);
    expect(p.numbers('model', 'stair', const []), isEmpty);
    // And the drawing of that model has no opening.
    final m = BuildingModel(floors: 3);
    expect(m.hasStair, isFalse);
    final level = m.levelOf(1);
    final area = buildBuildingBoxes(m)
        .where((b) => b.kind == 'slab')
        .where((b) => (b.z1 - level).abs() < 1e-6)
        .fold<double>(0, (a, b) => a + (b.x1 - b.x0) * (b.y1 - b.y0));
    expect(area, closeTo(m.widthM * m.depthM, 1e-6));
  });
}
