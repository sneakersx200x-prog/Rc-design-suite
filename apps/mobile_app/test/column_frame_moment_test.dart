import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/frame3_for_model.dart';
import 'package:astruct/line_frame.dart';

import 'engine_fixtures.dart';

// The column's joint moment comes from the frame, not from the full hogging of
// the beam line. This holds the wiring: the moment on the card is the frame's
// share, and it is smaller than the hogging it replaced.
//
// The frame is the space one now. The plane frame per line gives a column the
// whole of its own line's joint moment because the perpendicular beams that
// share it are not in that frame - 13.62 kNm at C8 against the space frame's
// 7.53 on this fixture. The space frame is the analysis the design runs on, and
// the elastic joint moment it gives stays printed beside the design moment the
// steel is checked against.

void main() {
  // The grades are the project's and the app has no fallback for them: without
  // them the beam has no design and the `!` below throws instead of asserting.
  installFixtureProject();
  // Every test, not only the first: tearDown clears the project, so a one-time
  // install at the top of main leaves the second test designing on nothing.
  setUp(installFixtureProject);
  tearDown(clearFixtureProject);

  final model = fixtureModel();
  final design = modelColumnDesign(
    model,
    const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
  );
  final x2 = model.beamLines.firstWhere((l) => l.name == 'X2');
  final hogging = designBeamLineWithLoads(model, x2)!.result.maxHogging.abs();
  // The design reads the pattern envelope, so the test reads the same solve:
  // comparing it with the single all-spans-loaded case would test a path the
  // design no longer takes.
  final frame = solveLineFrameEnveloped(model, x2);
  // The space frame's envelope over its cases, which is what the design reads.
  final space = frame3Envelope(model, fcuMpa: 30);

  test('the column moment is the frame\'s share, not the beam hogging', () {
    // C8 is the interior column on X2's line at support index 2.
    final c8 = design.groups.firstWhere((g) => g.code == 'C8-G1');
    // The design takes the envelope over the storeys, so it is the largest of
    // the per-storey moments at that joint, not one storey's value.
    // The design takes the envelope over the storeys, so it is the largest of
    // the space frame's moments at that column, not one storey's value.
    // The design reads the group's own storeys, not the building's maximum. A
    // group of three storeys built with one section carries the worst moment in
    // its own three, and the worst moment in the building belongs to whichever
    // group holds that storey.
    final byStorey = [
      for (final m in space.moments)
        if (m.columnId == 'C8') m.momentXKNm.abs(),
    ];
    expect(byStorey, isNotEmpty, reason: 'the space frame has no C8');
    const fpg = 3; // ColumnsConfig.floorsPerGroup
    final storeys = design.config.nFloors;
    final to = math.min(fpg, storeys);
    final own = [
      for (final m in space.moments)
        if (m.columnId == 'C8' && m.storey <= to) m.momentXKNm.abs(),
    ];
    expect(own, isNotEmpty, reason: 'the space frame has no C8 in group 1');
    expect(c8.mxKNm, closeTo(own.reduce((a, b) => a > b ? a : b), 1e-6));
    expect(
      own.reduce((a, b) => a > b ? a : b),
      lessThanOrEqualTo(byStorey.reduce((a, b) => a > b ? a : b)),
      reason: 'a group cannot carry more than the building',
    );
    // And the plane frame's share is still the larger of the two, which is why
    // the space frame is the analysis: 13.62 against 7.53 here.
    final planeByStorey = [
      for (final level in frame!.momentByStoreyKNm) level[2].abs(),
    ];
    expect(
      c8.mxKNm,
      lessThan(planeByStorey.reduce((a, b) => a > b ? a : b)),
      reason: 'the space frame distributes the joint the plane frame cannot',
    );
    expect(
      c8.mxKNm,
      lessThan(hogging),
      reason:
          'the frame shares the joint moment; the hogging is the beam\'s own',
    );
  });

  test('every column moment is finite and inside its own line\'s hogging', () {
    // This used to hold every column's moment, both axes, against X2's
    // hogging. That was only true while the Y lines carried less than X2 did:
    // the frame is now loaded with each beam's design load, Y2 and Y3 carry
    // 54.73 kN/m against X2's 45.99, and their joints get more moment than X2's
    // hogging, which is correct and says nothing about the frame. A column's
    // moment about X belongs against the hogging of its X line, and about Y
    // against its Y line's.
    final byId = {for (final c in model.columns) c.id: c};
    double hoggingOf(String name) {
      final d = designBeamLineWithLoads(
        model,
        model.beamLines.firstWhere((l) => l.name == name),
      );
      // The line has to design: a beam the engine refuses has no hogging to
      // hold a column's moment against, and that is a fixture with the wrong
      // inputs rather than a pass.
      expect(d, isNotNull);
      return d!.result.maxHogging.abs();
    }

    for (final g in design.groups) {
      final c = byId[g.code.split('-').first]!;
      final xHog = hoggingOf('X${c.j + 1}');
      final yHog = hoggingOf('Y${c.i + 1}');
      expect(g.mxKNm.isFinite, isTrue);
      expect(g.myKNm.isFinite, isTrue);
      expect(
        g.mxKNm,
        lessThanOrEqualTo(xHog + 1e-6),
        reason: '${g.code} about X against X${c.j + 1}\'s $xHog',
      );
      expect(
        g.myKNm,
        lessThanOrEqualTo(yHog + 1e-6),
        reason: '${g.code} about Y against Y${c.i + 1}\'s $yHog',
      );
    }
  });

  test('the section comes down with the moment', () {
    // Before the frame, C8 designed at 600 square on the full hogging. With the
    // joint moment it must be no larger, and the reference's own 300 for the
    // upper group is the direction of travel.
    final c8g1 = design.groups.firstWhere((g) => g.code == 'C8-G1');
    expect(c8g1.bMm, lessThanOrEqualTo(600));
    expect(c8g1.hMm, lessThanOrEqualTo(600));
  });

  test('pattern loading gives an interior support the moment a single case cancels', () {
    final single = solveLineFrame(model, x2)!;
    final enveloped = solveLineFrameEnveloped(model, x2);
    final singleMax = [for (final l in single.momentByStoreyKNm) l[1].abs()]
        .reduce((a, b) => a > b ? a : b);
    final envMax = [for (final l in enveloped!.momentByStoreyKNm) l[1].abs()]
        .reduce((a, b) => a > b ? a : b);
    expect(envMax, greaterThan(singleMax + 1e-6));
  });
}

// Pattern loading is the only thing that puts a moment into an interior joint:
// with every span loaded the two beam ends meeting there cancel, and the column
// is handed zero. This holds the envelope in place.
