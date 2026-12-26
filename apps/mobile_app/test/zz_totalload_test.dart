import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/line_frame.dart';

import 'loads_fixture.dart';

import 'package:astruct/beam_loads.dart';

void main() {
  test('total load per line', () {
    final model = BuildingModel(
      xSpans: const [5.0, 5.0, 5.0],
      ySpans: const [6.0, 6.0],
      floors: 5,
      storeyHeightM: 3.1,
      loads: loadsFor(2.0),
    );
    var total = 0.0;
    for (final line in model.beamLines) {
      final s = spanLoads(model, line, fcu: 30, fy: 400);
      if (s == null) {
        print('${line.name}: null');
        continue;
      }
      final len = line.beams.fold(0.0, (a, b) => a + b.spanM);
      print(
        '${line.name}: frameLoad ${designBeamLineWithLoads(model, line, fcu: 30, fy: 400)?.frameLoadKNm} '
        'designLoad ${designBeamLineWithLoads(model, line, fcu: 30, fy: 400)?.designLoadKNm}',
      );
      final w =
          s.dead.fold(0.0, (a, b) => a + b) + s.live.fold(0.0, (a, b) => a + b);
      final per = w * model.floors;
      total += per;
      print(
        '${line.name}: len ${len.toStringAsFixed(2)} dead ${s.dead.map((e) => e.toStringAsFixed(2)).toList()} '
        'live ${s.live.map((e) => e.toStringAsFixed(2)).toList()} total ${per.toStringAsFixed(2)}',
      );
    }
    print('GRAND TOTAL ${total.toStringAsFixed(2)} kN');
  });
}
