import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/frame3_for_model.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

void main() {
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('space vs sheet');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  test('gravity only: the plane frame, the space frame, and the sheet', () {
    final model = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      loads: hisLoads(),
    );
    final config = ColumnsConfig(beamMaxDepthMm: 700, 
      fcu: 30,
      fy: 400,
      coverMm: 25,
      nFloors: model.floors,
      floorsPerGroup: 3,
      hGroundM: model.storeyHeightM,
      hTypicalM: model.storeyHeightM,
    );
    final plane = modelColumnDesign(model, config);
    final space = frame3Envelope(model, fcuMpa: 30);
    final sheet = workbookDesign(config);

    // The space frame's envelope over its storeys, per column.
    Map<String, double> maxX = {}, maxY = {};
    for (final m in space.moments) {
      maxX[m.columnId] = mathMax(maxX[m.columnId] ?? 0, m.momentXKNm.abs());
      maxY[m.columnId] = mathMax(maxY[m.columnId] ?? 0, m.momentYKNm.abs());
    }

    // ignore: avoid_print
    print(
      '  space cases ${space.casesSolved.length} '
      'missing ${space.casesMissing.keys.join(",")}',
    );
    for (var i = 0; i < model.columns.length && i < sheet.groups.length; i++) {
      final col = model.columns[i];
      final p = plane.groups
          .where((g) => g.code.startsWith('C${col.id}-'))
          .toList();
      final s = sheet.groups[i * 2];
      // ignore: avoid_print
      print(
        '  ${col.id.toString().padLeft(2)} (${col.i},${col.j})  '
        'plane Mx ${p.isEmpty ? "-" : p.first.mxKNm.toStringAsFixed(1)} '
        'My ${p.isEmpty ? "-" : p.first.myKNm.toStringAsFixed(1)}   '
        'space Mx ${(maxX[col.id] ?? 0).toStringAsFixed(1)} '
        'My ${(maxY[col.id] ?? 0).toStringAsFixed(1)}   '
        'sheet ${s.code} Mx ${s.mxKNm.toStringAsFixed(1)} '
        'My ${s.myKNm.toStringAsFixed(1)}',
      );
    }
  });
}

double mathMax(double a, double b) => a > b ? a : b;
