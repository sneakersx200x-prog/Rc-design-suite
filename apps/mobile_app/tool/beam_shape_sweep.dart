// The shape sweep behind the beam numbers reported to main: every beam line of
// eight building shapes, designed by the app's own engine, printed as
// line, depth, width, q, q_umax, legs, spacing. Run it with:
//   cd apps/mobile_app && dart run tool/beam_shape_sweep.dart
// It is a harness, not a test: it prints, it does not assert.
import 'dart:math' as math;

import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

void main() {
  final cases = <String, BuildingModel>{
    'demo': BuildingModel(),
    'light 8': BuildingModel(designLoadKnm2: 8),
    'heavy 16': BuildingModel(designLoadKnm2: 16),
    'heavy 24': BuildingModel(designLoadKnm2: 24),
    '3 floors': BuildingModel(floors: 3),
    '8 floors': BuildingModel(floors: 8),
    'narrow bays': BuildingModel(xSpans: const [3, 3, 3], ySpans: const [3, 3]),
    'wide bays': BuildingModel(xSpans: const [8, 8, 8], ySpans: const [7, 7]),
  };
  var lines = 0, over = 0, fourLegs = 0;
  for (final e in cases.entries) {
    for (final line in e.value.beamLines) {
      final b = designBeamLineWithLoads(e.value, line);
      lines++;
      // No result is a line the engine could not design - a project with no
      // loads or no inputs - and this sweep says so rather than crashing on it.
      if (b == null) {
        print('UNRESOLVED ${e.key} ${line.name}');
        continue;
      }
      final d = b.design;
      final inputs = b.inputs;
      if (d == null || inputs == null) {
        print('UNRESOLVED ${e.key} ${line.name}');
        continue;
      }
      final qUmax = math.min(0.70 * math.sqrt(inputs.fcu / 1.5), 4.4);
      if (d.depthMm <= 0) {
        print('UNRESOLVED ${e.key} ${line.name}');
        continue;
      }
      if (d.qMPa > qUmax) over++;
      if (d.stirrupLegs >= 4) fourLegs++;
      print(
        'LINE ${e.key} ${line.name} d=${d.depthMm.toStringAsFixed(0)} '
        'b=${d.widthMm.toStringAsFixed(0)} q=${d.qMPa.toStringAsFixed(3)} '
        'qumax=${qUmax.toStringAsFixed(3)} legs=${d.stirrupLegs.toStringAsFixed(0)} '
        's=${d.stirrupSpacingMm.toStringAsFixed(0)}',
      );
    }
  }
  print('TOTAL lines=$lines over=$over fourLegs=$fourLegs');
}
