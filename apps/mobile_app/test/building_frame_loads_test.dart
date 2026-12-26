// The screen prints the two loads it actually has, not advice about them.
//
// His Beams sheet gives each span two shares of the panels beside it: Q, the
// shear-equivalent, and P, the moment-equivalent. The frame carries Q. The
// beam's section is sized on P plus the factored wall and self weight.
//
// The line used to warn that the beam moments were a quarter lower and must
// not be compared. The quarter is real arithmetic for a triangular load, but it
// is not what separates the two numbers on this building: the measured gap is
// 35.88 against 89.03 kNm, and the loads behind them are 16.07 against 39.57
// kN/m - the moments differ by the loads (2.46 against 2.48), not by the shape.
// A warning that names a difference the reader cannot find is how a reader
// learns to ignore warnings, so the line now prints the two loads and their
// ratio and says nothing about comparing moments.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/influence/building_frame.dart';
import 'package:astruct/influence/building_frame_view.dart';
import 'package:astruct/influence/frame_model.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);
  tearDown(() => AppState.instance.project = null);

  BuildingModel model() => BuildingModel(
    xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5, 5]),
    ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
    floors: AppState.instance.number('model', 'floors', 5).round(),
    storeyHeightM: AppState.instance.number('model', 'storeyHeightM', 3.1),
    loads: AppState.instance.loads,
  );

  test('the screen prints the frame load and the design load, from the model',
      () {
    final m = model();
    final bf = buildBuildingFrame(
      m,
      axis: 'X',
      lineIndex: 0,
      baseSupport: FrameSupport.pin,
    );
    final line = m.beamLines.firstWhere((l) => l.name == 'X1');
    final frameLoad = bf.perFloorKN / bf.spanTotal;

    // The frame carries the beam design's own line load, not the slab share
    // alone: his Q plus the factored wall and self weight. Pinned as the
    // relation, built from the design's own numbers, so it holds at whatever
    // depth the beam settles on instead of freezing tonight's figure.
    final design = designBeamLineWithLoads(m, line)!;
    final expected =
        line.beams.first.lineLoadKNm! +
        m.deadFactor * (design.wallKNm + design.selfWeightKNm);
    expect(
      frameLoad,
      closeTo(expected, 1e-9),
      reason: 'the frame carries Q plus factored wall and self weight',
    );
    expect(
      frameLoad,
      closeTo(design.frameLoadKNm, 1e-9),
      reason: 'and that is the design engine\'s own frameLoadKNm',
    );
    expect(bf.designLoadKNm, isNotNull);
    expect(
      bf.designLoadKNm!,
      closeTo(design.designLoadKNm, 1e-9),
      reason: 'the design load is the beam engine\'s own number',
    );

    // And the line on the screen carries both numbers and the ratio, with no
    // instruction about comparing moments.
    final text = frameLoadLine(bf)!;
    expect(text, contains(frameLoad.toStringAsFixed(2)));
    expect(text, contains(design.designLoadKNm.toStringAsFixed(2)));
    expect(
      text,
      contains((design.designLoadKNm / frameLoad).toStringAsFixed(2)),
    );
    expect(text, isNot(contains('متقارنش')));
  });

  test('a uniform load at the average is a quarter under the triangle', () {
    // The arithmetic behind the old sentence, kept because it is true in the
    // abstract and false as an account of the gap above: a triangular load
    // peaking at p gives pL²/12, the same load as a uniform one at its average
    // p/2 gives pL²/16.
    const l = 6.0;
    const p = 2.0; // the peak, kN/m
    final triangle = p * l * l / 12;
    final average = (p / 2) * l * l / 8;
    expect(average / triangle, closeTo(0.75, 1e-12));
    expect(triangle - average, closeTo(triangle * 0.25, 1e-12));
  });
}
