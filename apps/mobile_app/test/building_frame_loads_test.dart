// The frame carries Q, the beam is designed on P, and the screen says so.
//
// His Beams sheet gives each span two shares of the panels beside it: Q, the
// shear-equivalent, and P, the moment-equivalent. The frame and the columns
// read Q - the right total for a two-way floor, because half-bay tributary in
// both directions counts the slab twice. The beam's moment is designed on P.
//
// A uniform load at the average of a two-way panel's triangular share gives
// pL²/16 where the triangle itself gives pL²/12: the frame's beam moments are a
// quarter under the design's. That is not an error in either, and it is exactly
// the kind of difference a reader will treat as one unless the screen says
// otherwise - so the screen says it, and this holds both numbers to the
// engines that produce them.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/influence/building_frame.dart';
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

  test('the two loads are both carried, and P is the larger', () {
    final m = model();
    final bf = buildBuildingFrame(
      m,
      axis: 'X',
      lineIndex: 0,
      baseSupport: FrameSupport.pin,
    );
    final line = m.beamLines.firstWhere((l) => l.name == 'X1');
    final q = bf.perFloorKN / bf.spanTotal;

    // The frame's own number is Q, the share the model carries.
    expect(
      q,
      closeTo(line.beams.first.lineLoadKNm!, 1e-6),
      reason: 'the frame is built on Q',
    );
    // And the design's is P, the same sheet's other share.
    expect(bf.momentLoadKNm, isNotNull);
    expect(
      bf.momentLoadKNm!,
      closeTo(line.beams.first.slabMomentKNm!, 1e-6),
      reason: 'the beam is designed on P',
    );
    // P is larger than Q on this building, which is why the frame's beam
    // moments are under the design's and the two must not be compared.
    expect(bf.momentLoadKNm!, greaterThan(q));
  });

  test('a uniform load at the average is a quarter under the triangle', () {
    // The arithmetic the screen's sentence rests on, on a bare span: a
    // triangular load peaking at p gives pL²/12, the same load as a uniform one
    // at its average p/2 gives pL²/16.
    const l = 6.0;
    const p = 2.0; // the peak, kN/m
    final triangle = p * l * l / 12;
    final average = (p / 2) * l * l / 8;
    expect(average / triangle, closeTo(0.75, 1e-12));
    expect(triangle - average, closeTo(triangle * 0.25, 1e-12));
  });
}
