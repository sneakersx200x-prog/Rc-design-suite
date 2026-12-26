import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

void main() {
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('sheet compare');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  test('his building: the app against his sheet, column by column', () {
    final model = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      loads: hisLoads(),
    );
    final config = ColumnsConfig(
      fcu: 30,
      fy: 400,
      coverMm: 25,
      nFloors: model.floors,
      floorsPerGroup: 3,
      hGroundM: model.storeyHeightM,
      hTypicalM: model.storeyHeightM,
    );
    final app = modelColumnDesign(model, config);
    final sheet = workbookDesign(config);

    // ignore: avoid_print
    print(
      '  app groups ${app.groups.length} sheet groups ${sheet.groups.length} '
      'app unanalysed ${app.unanalysed.length}',
    );
    // The sheet numbers its columns C1,C2,C3,C8,C9,C10,C15,... - its own grid
    // ids, three active columns a row - while the app numbers them C1..C12. A
    // comparison by code therefore compares different columns; the two lists
    // are in the same geometric order, so they are matched by position.
    final sheetByCode = <String, ColumnGroupResult>{};
    final sheetOrder = sheet.groups;
    for (var i = 0; i < app.groups.length && i < sheetOrder.length; i++) {
      sheetByCode[app.groups[i].code] = sheetOrder[i];
    }
    var maxDmx = 0.0, maxDmy = 0.0, sameSection = 0, groups = 0;
    for (final a in app.groups) {
      final b = sheetByCode[a.code];
      if (b == null) continue;
      groups++;
      if (a.bMm == b.bMm && a.hMm == b.hMm) sameSection++;
      if ((a.mxKNm - b.mxKNm).abs() > maxDmx)
        maxDmx = (a.mxKNm - b.mxKNm).abs();
      if ((a.myKNm - b.myKNm).abs() > maxDmy)
        maxDmy = (a.myKNm - b.myKNm).abs();
      final dmx = a.mxKNm - b.mxKNm;
      final dmy = a.myKNm - b.myKNm;
      // ignore: avoid_print
      print(
        '  ${a.code.padRight(7)} vs ${b.code.padRight(6)} '
        'Pu ${a.puKN.toStringAsFixed(0).padLeft(5)}/${b.puKN.toStringAsFixed(0).padLeft(5)}  '
        'Mx ${a.mxKNm.toStringAsFixed(1).padLeft(6)}/${b.mxKNm.toStringAsFixed(1).padLeft(6)} '
        '(${dmx >= 0 ? "+" : ""}${dmx.toStringAsFixed(1)})  '
        'My ${a.myKNm.toStringAsFixed(1).padLeft(6)}/${b.myKNm.toStringAsFixed(1).padLeft(6)} '
        '(${dmy >= 0 ? "+" : ""}${dmy.toStringAsFixed(1)})  '
        '${a.bMm.toStringAsFixed(0)}x${a.hMm.toStringAsFixed(0)}'
        '/${b.bMm.toStringAsFixed(0)}x${b.hMm.toStringAsFixed(0)}  '
        'As ${a.asProvidedMm2.toStringAsFixed(0)}/${b.asProvidedMm2.toStringAsFixed(0)}',
      );
    }
  });
}
