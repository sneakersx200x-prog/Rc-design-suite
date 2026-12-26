import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/line_frame.dart';
import 'package:astruct/beam_loads.dart';

import 'schedule_materials_fixture.dart';

void main() {
  test('his project, load per line', () {
    projectWithMaterials();
    final model = BuildingModel(
      xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5, 5]),
      ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
      floors: AppState.instance.number('model', 'floors', 5).round(),
      storeyHeightM: AppState.instance.number('model', 'storeyHeightM', 3.1),
      loads: AppState.instance.loads,
    );
    print(
      'MODEL x ${model.xSpans} y ${model.ySpans} floors ${model.floors} '
      'areal ${AppState.instance.loads.factoredKnm2}',
    );
    var total = 0.0;
    for (final line in model.beamLines) {
      final s = spanLoads(model, line);
      final d = designBeamLineWithLoads(model, line);
      if (s == null) {
        print('${line.name}: null');
        continue;
      }
      final w =
          s.dead.fold(0.0, (a, b) => a + b) + s.live.fold(0.0, (a, b) => a + b);
      final per = w * model.floors;
      total += per;
      print(
        '${line.name}: frameLoad ${d?.frameLoadKNm?.toStringAsFixed(3)} '
        'dead ${s.dead.map((e) => e.toStringAsFixed(2)).toList()} '
        'live ${s.live.map((e) => e.toStringAsFixed(2)).toList()} '
        'total ${per.toStringAsFixed(2)}',
      );
    }
    print('GRAND TOTAL ${total.toStringAsFixed(2)} kN');
  });
}
