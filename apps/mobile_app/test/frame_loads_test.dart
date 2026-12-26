import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame_loads_screen.dart';
import 'package:astruct/frame_loads.dart';
import 'package:astruct/load_model.dart';
import 'package:astruct/project_store.dart';

import 'loads_fixture.dart';
import 'app_frame.dart';

void main() {
  _oneHomeTests();

  // The project's grades, so the lines are actually sized. Without them the
  // engine refuses and every line falls back to the model's section - which is
  // how a test can pass on code that weighs every line on the deepest one.
  //
  // Measured against the rule this replaces (`model.beamWidthM x
  // model.beamDepthM` for every line, on this same fixture): a line designed
  // at 250 x 450 weighed 4.375 kN/m where its own section gives 2.8125, 55.6%
  // more than the beam the screen draws beside it.
  group('a sized model, where the lines do not share one section', () {
    setUp(() {
      AppState.instance.project = Project(
        name: 'grades',
        modules: <String, Map<String, dynamic>>{
          'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
        },
      );
    });
    tearDown(() => AppState.instance.project = null);

    test('every line is weighed on its own section, never the deepest', () {
      final model = BuildingModel();
      final inputs = FrameLoadInputs.ofLoads(hisLoads())!;
      final r = computeFrameLoads(model, inputs);
      final depths = model.beamDepthPerLine;
      final widths = model.beamWidthMmPerLine;
      expect(depths, isNotEmpty, reason: 'the grades let the engine size');
      expect(
        depths.values.toSet().length,
        greaterThan(1),
        reason: 'the plan has 5 m and 6 m lines, so they do not share a depth',
      );
      final deepest = model.beamDepthM;
      final widest = model.beamWidthM;
      var thinner = 0;
      for (final l in r.lines) {
        final lineName = l.name.split('-').first;
        final w = (widths[lineName] ?? widest * 1000) / 1000;
        final d = (depths[lineName] ?? deepest * 1000) / 1000;
        expect(l.selfWeightKnm, closeTo(w * d * 25.0, 1e-9), reason: l.name);
        if (d < deepest - 1e-9) {
          thinner++;
          expect(
            l.selfWeightKnm,
            lessThan(widest * deepest * 25.0 - 1e-9),
            reason: l.name,
          );
        }
      }
      expect(thinner, greaterThan(0), reason: 'at least one line is shallower');
    });
  });
  final model = BuildingModel();
  final inputs = FrameLoadInputs.ofLoads(hisLoads())!;

  test('every beam of the grid gets its own line, each load separate', () {
    final r = computeFrameLoads(model, inputs);
    // 3 X lines x 3 spans + 4 Y lines x 2 spans
    expect(r.lines.length, 17);
    final x1 = r.lines.firstWhere((l) => l.name == 'X1-1');
    expect(x1.tributaryWidthM, closeTo(3.0, 1e-9));
    // The line does not carry its full tributary: it carries its yield-line
    // share of the panel. The 45 degree lines leave the triangle against the
    // short edge, so the X line, whose span IS the short side, takes it:
    // wu x S / 4 = 12.853 x 5 / 4 = 16.07 kN/m. With self weight and wall at
    // the dead factor that is the 37.2 kN/m the card prints.
    expect(
      x1.factoredKnm(inputs),
      closeTo(16.07 + 1.4 * (x1.selfWeightKnm + x1.wallKnm), 0.05),
    );
    expect(x1.wallKnm, closeTo(11.024, 1e-9));
    // An interior line carries both sides and has no wall.
    final x2 = r.lines.firstWhere((l) => l.name == 'X2-1');
    expect(x2.tributaryWidthM, closeTo(6.0, 1e-9));
    // An interior line carries the share of the panels on both sides: twice
    // the share, so the factored slab part doubles.
    final x1Share = 1.4 * x1.slabDeadKnm + 1.6 * x1.liveKnm;
    final x2Share = 1.4 * x2.slabDeadKnm + 1.6 * x2.liveKnm;
    expect(x2Share, closeTo(2 * x1Share, 0.1));
    // The Y line, whose span is the long side, takes his Q: the larger of the
    // trapezoid wu x S(2L - S)/(4L) = 18.74 and the r^4 branch
    // wu x S/2 x r^4/(1 + r^4) = 21.68 kN/m. On a 5.0 x 6.0 panel the r^4
    // branch wins, which is the sheet's own expression and the reason the
    // floor balance below is not zero.
    final y1 = r.lines.firstWhere((l) => l.name == 'Y1-1');
    expect(1.4 * y1.slabDeadKnm + 1.6 * y1.liveKnm, closeTo(21.68, 0.05));
    // And what the screen prints beside it is the same number now, not a
    // second answer: both come from the one rule.
    expect(x1.hisQKnm, closeTo(16.07, 0.05));
    expect(y1.hisQKnm, closeTo(21.68, 0.05));
    expect(1.4 * y1.slabDeadKnm + 1.6 * y1.liveKnm, closeTo(y1.hisQKnm, 1e-9));
    expect(x2.wallKnm, 0);
  });

  test('each line takes the region against the edge it sits on', () {
    // One panel, 5.0 by 6.0, so there is nothing to average away. The 45 degree
    // lines leave the triangle against the short edge: the X line spans the
    // short side and takes w x S / 4; the Y line spans the long side and takes
    // the trapezoid, w x S(2L - S) / (4L).
    final one = BuildingModel(xSpans: const [5.0], ySpans: const [6.0]);
    final r = computeFrameLoads(one, inputs);
    const w = 8.895; // unfactored dead plus live, his 6.895 + 2.000
    final x = r.lines.firstWhere((l) => l.name.startsWith('X'));
    final y = r.lines.firstWhere((l) => l.name.startsWith('Y'));
    // The shares, unfactored, before the factors are applied.
    expect(x.slabDeadKnm + x.liveKnm, closeTo(w * 5 / 4, 0.01));
    // The long direction takes the larger of the trapezoid and the r^4 branch:
    // w x 5/2 x 2.0736/3.0736 = 15.00, against the trapezoid's 12.97.
    expect(
      y.slabDeadKnm + y.liveKnm,
      closeTo(w * 5 / 2 * 2.0736 / 3.0736, 0.01),
    );
    // Which is why one panel's four edges do not add up to the panel: two
    // short edges at 11.12 over 5 m plus two long edges at 15.00 over 6 m is
    // 291.2 kN against the panel's 266.85, 1.091 times. The sheet's own
    // expressions do that, and the number is measured, not tuned.
    expect(r.appliedSlabKN / r.expectedSlabKN, closeTo(1.0913, 0.001));
  });

  test('the frame is loaded from the same load model as the beams', () {
    // One load model: the factored areal figure the beams design on and the
    // frame's dead and live are the same numbers.
    final loads = LoadModel.reference();
    final r = computeFrameLoads(model, FrameLoadInputs.fromLoads(loads));
    final x1 = r.lines.firstWhere((l) => l.name == 'X1-1');
    expect(loads.factoredKnm2, closeTo(12.853, 1e-9));
    // The slab on the line is a share of the same factored areal load, and its
    // dead and live parts add back up to that share.
    final share = 1.4 * x1.slabDeadKnm + 1.6 * x1.liveKnm;
    expect(share, closeTo(16.07, 0.05));
    expect(
      x1.factoredKnm(FrameLoadInputs.fromLoads(loads)),
      closeTo(share + 1.4 * (x1.selfWeightKnm + x1.wallKnm), 0.05),
    );
    // The balance check: every line's share, summed, against the floor's own
    // factored load. It does not balance on Q, and the screen says by how
    // much rather than hiding it.
    expect(r.floorAreaM2, closeTo(180, 1e-9));
    expect(r.expectedSlabKN, closeTo(180 * 12.853, 0.1));
    // His Q is not the floor's load divided out. On 5.0 x 6.0 panels the r^4
    // branch beats the trapezoid on the long edges, so the edges carry 1.091
    // times the panel and the screen prints +9.1 per cent. Pinning the sign
    // and the size: a balance that drifted to zero would mean the rule had
    // been quietly replaced by one that divides the load out.
    expect(r.appliedSlabKN / r.expectedSlabKN, closeTo(1.0913, 0.001));
    expect(r.balancePercent, closeTo(9.13, 0.1));
  });

  test('dead and live are combined with the factors that are shown', () {
    final r = computeFrameLoads(model, inputs);
    final l = r.lines.first;
    final expected = 1.4 * l.deadKnm + 1.6 * l.liveKnm;
    expect(l.factoredKnm(inputs), closeTo(expected, 1e-9));
    // Changing a factor changes the result, so the factors are live inputs.
    final heavier = computeFrameLoads(model, inputs.copyWith(liveFactor: 1.5));
    expect(
      heavier.lines.first.factoredKnm(heavier.inputs),
      lessThan(l.factoredKnm(inputs)),
    );
  });

  test('joint loads are the half-span reactions that meet at the joint', () {
    final r = computeFrameLoads(model, inputs);
    expect(r.joints.length, 12);
    final corner = r.joints.firstWhere((j) => j.name == 'J1-1');
    final x = r.lines.firstWhere((l) => l.name == 'X1-1');
    final y = r.lines.firstWhere((l) => l.name == 'Y1-1');
    expect(
      corner.loadKN,
      closeTo(x.endReactionKN(inputs) + y.endReactionKN(inputs), 1e-9),
    );
    // A corner carries less than the heaviest interior joint.
    expect(corner.loadKN, lessThan(r.heaviestJoint!.loadKN));
  });

  test('every editable load reaches the numbers', () {
    final base = computeFrameLoads(model, inputs);
    final moreLive = computeFrameLoads(model, inputs.copyWith(liveKnm2: 3.0));
    expect(moreLive.totalFactoredKnm, greaterThan(base.totalFactoredKnm));
    final noWall = computeFrameLoads(model, inputs.copyWith(wallKnm: 0));
    expect(noWall.totalDeadKnm, lessThan(base.totalDeadKnm));
  });
}

// One fact, one home.
//
// The frame loads screen kept its own boxes for the slab's self weight, the
// finishes, the wall and the two factors, and wrote two of them - the slab's
// self weight and the wall - to keys nothing in the app reads. An edit there
// was lost without a word: the number on the screen moved and the design did
// not. Now the live load is the one thing this screen types, and it writes the
// same key the Loads screen writes.
void _oneHomeTests() {
  testWidgets('the frame screen types the live load and nothing else', (
    tester,
  ) async {
    AppState.instance.startProjectIfNone('frame loads keys');
    enterLoads();
    for (final k in ['sdl', 'slabSelf', 'wall']) {
      AppState.instance.clearInput('loads', k);
    }
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FrameLoadsScreen()));
    await tester.pumpAndSettle();

    final box = find.byType(TextField);
    expect(box, findsOneWidget, reason: 'one editable load: the live load');
    await tester.enterText(box, '3.25');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(AppState.instance.number('loads', 'live', 0), 3.25);

    // And the keys the screen used to write are untouched: nothing writes a
    // number no reader asks for.
    for (final k in ['sdl', 'slabSelf', 'wall']) {
      expect(
        AppState.instance.hasInput('loads', k),
        isFalse,
        reason: 'nothing may write loads/$k',
      );
    }
    // The write is scheduled, not immediate: let it land before the test ends.
    await tester.pump(const Duration(seconds: 1));
  });
}
