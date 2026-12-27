// A column is designed on the axial the frame that produced its moment carries.
//
// The design used to compute its own axial from the beam line's reaction
// envelope, a third number beside the frame's. On this project that put the
// corner column on 930.6 kN where the frame carries 1039.9 - a column designed
// on 89.5% of the load whose moment it was designed for, which is the direction
// that under-designs.
//
// Two checks, and both have to pass:
//   1. the frame is in equilibrium: what its supports carry is what was put on
//      it, to within a hundredth;
//   2. the design's axial is the frame's axial, column by column.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/frame3_for_model.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);
  tearDown(() => AppState.instance.project = null);

  BuildingModel model() => BuildingModel(
    xSpans: const [5.0, 5.0, 5.0],
    ySpans: const [6.0, 6.0],
    floors: 5,
    storeyHeightM: 3.1,
    loads: AppState.instance.loads,
  );

  test('the frame carries what was put on it', () {
    final m = model();
    final cfg = columnsConfigFromAppState();
    final mf = frame3ForModel(m, fcuMpa: cfg.fcu!);
    final r = mf.frame.solve();

    // What the beams put on it: each line's frame load over its spans, at every
    // storey. The frame's node levels are one more than its storeys and its
    // loads are applied at `levels - 1` of them, which is the storey count -
    // reading `floors - 1` here counted four levels against the frame's five
    // and read a balanced frame as a quarter overloaded.
    var applied = 0.0;
    for (final line in m.beamLines) {
      final d = designBeamLineWithLoads(m, line);
      if (d == null) continue;
      for (final b in line.beams) {
        applied += d.frameLoadKNm * b.spanM * m.floors;
      }
    }
    // What the supports carry: the vertical component of every base reaction.
    var reacted = 0.0;
    for (final re in r.reactions.values) {
      reacted += re[1].abs();
    }
    expect(applied, greaterThan(0));
    expect(
      (reacted - applied).abs() / applied,
      lessThan(0.01),
      reason: 'the frame carries ${reacted.toStringAsFixed(1)} kN and was '
          'given ${applied.toStringAsFixed(1)} kN',
    );
  });

  test('the design axial is the frame axial, column by column', () {
    final m = model();
    final cfg = columnsConfigFromAppState();
    final mf = frame3ForModel(m, fcuMpa: cfg.fcu!);
    final r = mf.frame.solve();
    final space = spaceColumnMoments(mf, r, m);
    final base = <String, double>{};
    for (final s in space) {
      if (s.storey != 1) continue;
      base[s.columnId] = s.axialKN.abs();
    }

    final design = modelColumnDesign(m, cfg);
    expect(design.locations, isNotEmpty);
    for (final loc in design.locations) {
      final code = 'C${loc.id}';
      final frame = base[code];
      expect(frame, isNotNull, reason: '$code is not in the frame');
      final designed = loc.reactionKN * m.floors;
      expect(
        (designed - frame!).abs() / frame,
        lessThan(0.01),
        reason: '$code is designed on ${designed.toStringAsFixed(1)} kN and the '
            'frame carries ${frame.toStringAsFixed(1)} kN',
      );
    }
  });
}
