import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame3_for_model.dart';
import 'package:astruct/line_frame.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

/// The grade these tests build their frames on. The frame has no default
/// any more - a frame on the engine's own 30 is a frame for another
/// building - so each test states its own. The numbers below are the ones
/// they had when 30 was the default.
const double _frameFcu = 30;

// The plane frame's column moment, compared with the space frame's, over the
// storeys. This is the test that would have caught the comparison that cost a
// day: the two numbers were printed side by side and one of them was the
// bottom storey's row while the other was a maximum over every level.
//
// The hand solve of the same one-bay frame (direct stiffness, fixed bases, the
// app's own sections and line load) gives, at two storeys: roof 57.79, lower
// column top 19.34. The plane frame's envelope is 57.26 and the space frame's
// is 58.00 - the same structural answer from two solvers. Its bottom storey
// row alone is 21.19, which is what the screen used to print.
void main() {
  // The hand solve is on the app's own sections at the app's own line load, and
  // neither exists without the project's two grades: the beam refuses to
  // design, and a line frame on a model with no designed section has no load
  // to solve - it comes back null, not zero. His grades and his cover.
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('frame2d envelope');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  test('the plane frame envelope holds the roof joint, and the bottom row does '
      'not', () {
    final model = BuildingModel(
      xSpans: const [6.0],
      ySpans: const [6.0],
      floors: 2,
      loads: loadsFor(2.0),
    );
    final line = model.beamLines.first;
    final f = solveLineFrameEnveloped(model, line)!;

    expect(f.columnTopMomentEnvelopeKNm, closeTo(57.26, 0.5));
    // The bottom storey alone is a quarter of it. A screen that prints this
    // beside the space frame's 58.00 is comparing a row with a maximum.
    final bottom = f.columnTopMomentsKNm
        .map((v) => v.abs())
        .reduce((a, b) => a > b ? a : b);
    expect(bottom, closeTo(21.19, 0.5));
    expect(f.columnTopMomentEnvelopeKNm, greaterThan(2 * bottom));
  });

  test(
    'one storey is the case where the row and the envelope are the same',
    () {
      final model = BuildingModel(
        xSpans: const [6.0],
        ySpans: const [6.0],
        floors: 1,
        loads: loadsFor(2.0),
      );
      final f = solveLineFrameEnveloped(model, model.beamLines.first)!;
      // Which is exactly why nothing showed until a second storey existed.
      expect(f.columnTopMomentEnvelopeKNm, closeTo(56.09, 0.5));
      expect(
        f.columnTopMomentEnvelopeKNm,
        closeTo(
          f.columnTopMomentsKNm
              .map((v) => v.abs())
              .reduce((a, b) => a > b ? a : b),
          1e-9,
        ),
      );
    },
  );

  test(
    'the two solvers agree on the demo building once both are envelopes',
    () {
      final model = BuildingModel();
      final line = model.beamLines.first; // X1
      final f = solveLineFrameEnveloped(model, line)!;
      final mf = frame3ForModel(model, fcuMpa: _frameFcu);
      final r = mf.frame.solve();
      final space = spaceColumnMoments(mf, r, model)
          .where((e) => e.columnId == model.columns.first.id)
          .map((e) => e.momentXKNm)
          .reduce((a, b) => a > b ? a : b);

      // 63.84 against 66.88: 4.8 per cent, which is the perpendicular beams in
      // the space frame's joint and the plane frame's single line, not a defect
      // in either. The ratio that used to be reported was 2.26, and it was the
      // bottom storey's row against the space frame's maximum.
      //
      // Both numbers were 62.89 and 66.62 until 182c75e9 sized the bottom steel
      // on the envelope's span moment: the beam on this line went from 500 mm to
      // 450 mm, and a shallower beam is a softer one, so the joint hands the
      // columns more. The same probe reads 500 mm and 62.8902960439678 on
      // 439732f1, one commit earlier, and 450 mm and 63.83875681976514 here.
      // For 62.89 to be right the beam would still have to be designed at
      // 500 mm, a 360 mm web under the 140 mm slab, which the redistribution
      // replaced; the space frame moved with it, which is what says the two
      // solvers still agree.
      expect(f.columnTopMomentEnvelopeKNm, closeTo(63.84, 0.5));
      expect(space, closeTo(66.88, 0.5));
      expect(space / f.columnTopMomentEnvelopeKNm, lessThan(1.1));
    },
  );
}
