import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

import 'loads_fixture.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

const Map<String, List<String>> targets = {
  'heavy 24': ['Y2', 'Y3'],
  'wide bays': ['X2', 'Y2', 'Y3'],
};

void main() {
  // The project's grades, set once. The app has no fallback for f_cu and f_y:
  // it was removed on purpose, because a design on grades nobody entered is a
  // design for another building. A test that wants a designed element has to
  // give the project its grades.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);

  test('the page agrees with the sweep for the five 400 mm lines', () {
    final cases = <String, BuildingModel>{
      'demo': BuildingModel(),
      'light 8': BuildingModel(loads: loadsFor(8)),
      'heavy 16': BuildingModel(loads: loadsFor(16)),
      'heavy 24': BuildingModel(loads: loadsFor(24)),
      '3 floors': BuildingModel(floors: 3),
      '8 floors': BuildingModel(floors: 8),
      'narrow bays': BuildingModel(
        xSpans: const [3, 3, 3],
        ySpans: const [3, 3],
      ),
      'wide bays': BuildingModel(xSpans: const [8, 8, 8], ySpans: const [7, 7]),
    };
    var bad = 0;
    for (final e in cases.entries) {
      final want = targets[e.key];
      if (want == null) continue;
      for (final line in e.value.beamLines) {
        if (!want.contains(line.name)) continue;
        final b = designBeamLineWithLoads(e.value, line)!;
        final d = b.design;
        final spanMm = line.beams.first.spanM * 1000;
        final positions = (spanMm / d.stirrupSpacingMm).ceil() + 1;
        final per = (d.stirrupLegs / 2).ceil();
        final links = positions * per;
        // The cut carries the two hook bends as well as the two 10 d tails: a
        // link cut without them does not close on its cover, and this test used
        // to leave them out while the page counted them.
        final cut =
            2 * ((d.widthMm - 2 * 25) + (d.depthMm - 2 * 25)) +
            2 * math.max(10 * d.stirrupBarMm, 75) +
            2 * hookBendMm(d.stirrupBarMm);
        final kg = links * cut / 1000 * d.stirrupBarMm * d.stirrupBarMm / 162.2;
        final row = beamElementSchedules(
          e.value,
          line,
          b,
          nominalMaxAggMm: 20,
        ).first.rows.firstWhere((r) => r.mark.endsWith('-S1'));
        final agree =
            row.count == links &&
            (row.cutMm - cut).abs() < 1e-6 &&
            (row.weightKg - kg).abs() < 0.05;
        if (!agree) bad++;
        // ignore: avoid_print
        print(
          'CHECK ${e.key} ${line.name}: hand links=$links steel=${kg.toStringAsFixed(1)} | '
          'page count=${row.count} cut=${row.cutMm.toStringAsFixed(0)} '
          'steel=${row.weightKg.toStringAsFixed(1)} | ${agree ? 'AGREE' : 'DISAGREE'}',
        );
      }
    }
    expect(bad, 0);
  });
}
