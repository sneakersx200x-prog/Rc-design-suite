import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/set_for_app.dart';
import 'package:astruct/schedule_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('what costs what on open', () async {
    void mark(String s, Stopwatch w) {
      // ignore: avoid_print
      print('T ${s.padRight(28)} ${w.elapsedMilliseconds} ms');
      w.reset();
    }

    final dir = Directory.systemTemp.createTempSync('time-probe');
    AppState.instance.store = ProjectStore(root: dir);
    final w = Stopwatch()..start();

    await AppState.instance.ensureLoaded();
    mark('ensureLoaded', w);

    final model = BuildingModel();
    mark('BuildingModel()', w);

    final cols = convergeColumns(model);
    mark('convergeColumns (${cols.design.groups.length} groups)', w);

    for (final line in model.beamLines) {
      designBeamLineWithLoads(model, line, columnWidthM: model.columnSideM);
    }
    mark('beam lines (${model.beamLines.length})', w);

    final sch = scheduleForModel(model);
    mark('scheduleForModel', w);

    final bytes = await appSet(date: DateTime(2026, 12, 23)).build();
    mark('appSet().build() ${bytes.length ~/ 1024} KB', w);

    dir.deleteSync(recursive: true);
  });
}
