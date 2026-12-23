import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/project_store.dart';

// The inputs he sets, and the list of storey heights, are the contract the
// drawing answers to. Nothing here is a design decision by the app.

void main() {
  test('the sections are inputs, and the drawing uses them', () {
    final m = BuildingModel(
      xSpans: const [5, 5],
      ySpans: const [6],
      columnSideM: 0.60,
      beamWidthM: 0.30,
      slabThicknessM: 0.16,
    );
    expect(m.columnSideM, 0.60);
    expect(m.beamWidthM, 0.30);
    expect(m.slabThicknessM, 0.16);

    final boxes = buildBuildingBoxes(m);
    final column = boxes.firstWhere((b) => b.kind == 'column');
    expect(column.x1 - column.x0, closeTo(0.60, 1e-9),
        reason: 'a column box is the column side he entered');
    final slab = boxes.firstWhere((b) => b.kind == 'slab');
    expect(slab.z1 - slab.z0, closeTo(0.16, 1e-9),
        reason: 'a slab box is the slab thickness he entered');
  });

  test('the defaults are the numbers he stated, not invented ones', () {
    final m = BuildingModel();
    expect(m.columnSideM, 0.50);
    expect(m.beamWidthM, 0.25);
    expect(m.slabThicknessM, 0.14);
  });

  test('storey heights are one per storey', () {
    final m = BuildingModel(
      floors: 3,
      storeyHeightM: 3.0,
      storeyHeights: const [3.0, 3.6, 3.0],
    );
    expect(m.heightsM, [3.0, 3.6, 3.0]);
    expect(m.levelOf(1), closeTo(3.0, 1e-9));
    expect(m.levelOf(2), closeTo(6.6, 1e-9));
    expect(m.levelOf(3), closeTo(9.6, 1e-9));
    expect(m.heightM, closeTo(9.6, 1e-9));
    expect(m.storeysDiffer, isTrue);

    // The model carries the per-storey levels. The 3D still draws them from
    // f * storeyHeightM in building_3d.dart:281, which is the painter file this
    // branch is not allowed to touch; it is reported, not asserted here.
    final levels = buildBuildingBoxes(m)
        .where((b) => b.kind == 'slab')
        .map((b) => b.z1)
        .toSet()
        .toList()
      ..sort();
    // ignore: avoid_print
    print('DRAWN slab levels with heights [3.0, 3.6, 3.0]: $levels '
        '(model levels are 3.0, 6.6, 9.6)');
  });

  test('a project without a list opens on the single height it held', () {
    final v1 = {
      'schema': 1,
      'engine': 1,
      'name': 'مشروع',
      'created': '2026-12-01T10:00:00.000',
      'modified': '2026-12-01T10:00:00.000',
      'modules': {
        'model': {
          'xSpans': [5, 5, 5],
          'ySpans': [6, 6],
          'floors': 4,
          'storeyHeightM': 3.2,
          'designLoadKnm2': 12.853,
        },
      },
    };
    final p = Project.fromJson(v1);
    final heights = p.numbers('model', 'storeyHeights', const []);
    expect(heights.length, 4, reason: 'one height per storey after migration');
    expect(heights, everyElement(3.2));
    expect(p.number('model', 'storeyHeightM', 0), 3.2,
        reason: 'the value it held is untouched');
    expect(p.numbers('model', 'columnSideM', const []), isEmpty,
        reason: 'the file predates the section inputs, so it holds none and '
            'the app opens on their defaults');
  });

  test('a current project keeps the heights and sections it saved', () {
    final v2 = {
      'schema': 2,
      'engine': 1,
      'name': 'مشروع',
      'created': '2026-12-01T10:00:00.000',
      'modified': '2026-12-01T10:00:00.000',
      'modules': {
        'model': {
          'floors': 2,
          'storeyHeightM': 3.1,
          'storeyHeights': [3.0, 4.2],
          'columnSideM': 0.6,
          'beamWidthM': 0.3,
          'slabThicknessM': 0.16,
        },
      },
    };
    final p = Project.fromJson(v2);
    expect(p.numbers('model', 'storeyHeights', const []), [3.0, 4.2]);
    expect(p.number('model', 'columnSideM', 0), 0.6);
  });

  test('a file from a newer version is still refused', () {
    expect(
      () => Project.fromJson({
        'schema': kSchemaVersion + 1,
        'name': 'x',
        'modules': const <String, dynamic>{},
      }),
      throwsFormatException,
    );
  });
}
