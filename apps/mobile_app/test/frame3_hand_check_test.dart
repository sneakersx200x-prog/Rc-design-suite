import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame3_for_model.dart';
import 'package:astruct/frame3d.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

// The hand check on the space frame: statics, and nothing the solver returns.
//
// Two checks, both from the loads and the node coordinates the frame carries:
//
//   1. The base shear. Whatever the stiffnesses are, the sum of the base
//      reactions along the push is the push itself.
//   2. The overturning. It is carried by the axial couple of the columns, not
//      by a moment reaction at the base: this frame's bases are held against
//      translation and left free to rotate, so the base moment is zero by
//      construction and summing it checks nothing. Summing the change the push
//      makes to each column's axial force, times its distance along the push,
//      gives the overturning moment - force times height - exactly.
//
// The second one is written down because the first attempt at this check summed
// the base moments, got zero, and read as an unbalanced frame. It was the check
// that was wrong: a pinned base has no moment to sum.
//
// A note on the setup: the frame's gravity is the project's, so a test that
// builds a model without a project gets a frame with no load at all -
// totalLoadKN 0, every member's wDown 0, and a solve that answers a problem
// nobody asked. The project is set up here for that reason, and the first
// expectation below is what catches it if that ever changes.
void main() {
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('frame3 hand check');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  test('the space frame balances the push it is given', () {
    final model = BuildingModel(
      xSpans: const [5, 5],
      ySpans: const [6, 6],
      floors: 2,
      loads: loadsFor(12.853),
    );
    final mf = frame3ForModel(model, fcuMpa: 30);
    final frame = mf.frame;

    // The frame carries the project's load, or the check below is arithmetic
    // about nothing.
    expect(mf.totalLoadKN, greaterThan(1000));

    final node = mf.nodeOf[1].first;
    final height = frame.nodes[node].y;
    const pushKN = 100.0;

    final plain = frame.solve();
    final pushed = Frame3(
      nodes: frame.nodes,
      members: frame.members,
      diaphragms: frame.diaphragms,
      loads: [
        ...frame.loads,
        Frame3Load(node, fx: pushKN),
      ],
    ).solve();

    var shearKN = 0.0;
    var coupleKNm = 0.0;
    for (final b in mf.nodeOf[0]) {
      shearKN += pushed.reactions[b]![0] - plain.reactions[b]![0];
      coupleKNm +=
          (pushed.reactions[b]![1] - plain.reactions[b]![1]) * frame.nodes[b].x;
    }

    // Hand: the push, and the moment it makes about the base, both from the
    // load and the height - no stiffness, no distribution.
    final handShearKN = pushKN;
    final handOverturningKNm = pushKN * height;

    expect(shearKN, closeTo(handShearKN, 0.01));
    expect(coupleKNm.abs(), closeTo(handOverturningKNm, 0.1));
  });

  test('a frame with no gravity load is refused by name', () {
    // The load comes from the project, so a model built with no project has
    // none. Before this refusal the frame came back with totalLoadKN 0 and
    // solved to nothing, which is the shape of defect this codebase keeps
    // meeting: zero standing in for a value nobody computed.
    AppState.instance.project = null;
    final model = BuildingModel(
      xSpans: const [5, 5],
      ySpans: const [6, 6],
      floors: 2,
      loads: loadsFor(12.853),
    );
    expect(
      () => frame3ForModel(model, fcuMpa: 30),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          kFrameNoLoadRefusal,
        ),
      ),
    );
  });
}
