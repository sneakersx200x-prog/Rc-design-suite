import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame3_for_model.dart';
import 'package:astruct/frame3d.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

// What ECP 201 cl 8-7-1 costs the column moments.
//
// The clause (printed p.134) gives the analysis stiffnesses: 0.70 Ig columns and
// uncracked walls, 0.35 cracked walls, 0.50 Ig beams with the slab contributing,
// 0.25 Ig slabs, A_eff = A_g. The engine solves on those now, by default. Before
// 26 Dec it solved on gross inertia everywhere and the seismic module told the
// engineer to analyse on the clause's factors - two stiffnesses for one
// building, and no way for a reader to know which one produced the moment in
// front of him.
//
// This file holds the measurement that made the change a judgement rather than
// an alarm: switching the whole frame between gross and the clause's factors
// moves every governing column moment by under 3 per cent on his building, and
// the interior X moments that move 46 per cent are the small ones a section is
// not sized on. The tripwire stays: a future change that makes the distribution
// more stiffness-sensitive says so here instead of drifting.
void main() {
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('stiffness 8-7-1');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  test('the clause moves the governing column moments by under 3 per cent', () {
    final model = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      loads: hisLoads(),
    );
    final mf = frame3ForModel(model, fcuMpa: 30);
    final f = mf.frame;

    Frame3 scaled(double colFactor, double beamFactor) => Frame3(
      nodes: f.nodes,
      members: [
        for (final m in f.members)
          Frame3Member(
            i: m.i,
            j: m.j,
            eModulusKNm2: m.eModulusKNm2,
            gModulusKNm2: m.gModulusKNm2,
            areaM2: m.areaM2,
            inertiaY: m.inertiaY * _factor(f, m, colFactor, beamFactor),
            inertiaZ: m.inertiaZ * _factor(f, m, colFactor, beamFactor),
            torsionJ: m.torsionJ,
            wDownKNm: m.wDownKNm,
          ),
      ],
      diaphragms: f.diaphragms,
      loads: f.loads,
    );

    // The members are already built on the clause's factors, so gross is the
    // inverse of them applied on top: 1/0.70 on the columns, 1/0.50 on the
    // beams. Asking for "1.0" here would only ask for the clause again.
    final gross = scaled(
      1 / kColumnStiffnessFactor,
      1 / kBeamStiffnessFactor,
    ).solve();
    final reduced = f.solve();
    var worst = 0.0;
    for (final col in model.columns) {
      final gx = _max(mf, gross, model, col.id, true);
      final ex = _max(mf, reduced, model, col.id, true);
      final gy = _max(mf, gross, model, col.id, false);
      final ey = _max(mf, reduced, model, col.id, false);
      // ignore: avoid_print
      print(
        '  ${col.id} (${col.i},${col.j})  '
        'X ${gx.toStringAsFixed(2).padLeft(6)} -> ${ex.toStringAsFixed(2).padLeft(6)}   '
        'Y ${gy.toStringAsFixed(2).padLeft(6)} -> ${ey.toStringAsFixed(2).padLeft(6)}',
      );
      for (final pair in [(gx, ex), (gy, ey)]) {
        if (pair.$1 < 10)
          continue; // the small numbers are not what sizes a section
        final pct = (pair.$2 - pair.$1).abs() / pair.$1 * 100;
        if (pct > worst) worst = pct;
      }
    }

    // Measured 26 Dec 2026 on his building: every column moment above 10 kNm
    // moves by at most 2 per cent - the edge columns' Y moments 100.45 to
    // 101.88 and 112.07 to 113.08, their X moments 66.51 to 65.85 - while the
    // small interior X moments, 3.67 and 4.40, fall to 1.99 and 2.39. So the
    // gap between the engine and his sheet is not a gross-stiffness artefact:
    // the reduction neither closes it nor widens it where a section is sized.
    expect(
      worst,
      lessThan(3.0),
      reason:
          'a governing column moment moved by ${worst.toStringAsFixed(1)} per '
          'cent. That is not the 2 this test was written for, and it means the '
          'distribution is more sensitive to the stiffness ratio than measured '
          '- settle it before trusting either number.',
    );
  });
}

double _factor(Frame3 f, Frame3Member m, double colFactor, double beamFactor) {
  final a = f.nodes[m.i];
  final b = f.nodes[m.j];
  final vertical = a.x == b.x && a.z == b.z;
  return vertical ? colFactor : beamFactor;
}

double _max(
  ModelFrame3 mf,
  Frame3Result r,
  BuildingModel model,
  String columnId,
  bool aboutX,
) {
  var out = 0.0;
  for (final m in spaceColumnMoments(mf, r, model)) {
    if (m.columnId != columnId) continue;
    final v = aboutX ? m.momentXKNm.abs() : m.momentYKNm.abs();
    if (v > out) out = v;
  }
  return out;
}
