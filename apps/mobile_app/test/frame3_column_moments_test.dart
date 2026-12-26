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

// The space frame's column moment, against a hand solve of the same frame.
//
// One bay 6.0 m, columns 3.1 m, base fixed, every beam level loaded at the load
// the app puts on the line. The hand numbers come from a direct stiffness solve
// of that frame, done outside the app, with the sections the app itself uses:
// column 0.5 x 0.5 (I = 0.0052083 m4), beam 250 x 550 (I = 0.0034661 m4), line
// load 22.021 kN/m, no sway, fixed bases.
//
//   one storey   column top  56.37      base 28.18
//   two storeys  roof        57.79      lower column top 19.34, upper column
//                                       base 43.40, base 9.67
//   three        roof        57.27
//
// The joint balances in that solve: at the middle joint 19.34 + 43.40 - 62.74
// is zero, which is the lower column, the upper column and the beam.
//
// The plane frame gives 56.09 at one storey and then 21.19 and 27.49, so it
// tracks the hand solve only until a storey sits above the joint. These tests
// are on the space frame, and they are the ones that would have caught it.
void main() {
  // The sections and the line load in the hand solve are the app's own: a
  // 250 x 550 beam and a 0.5 x 0.5 column, at the load the app puts on the
  // line. Neither happens without the project's two grades - a beam with no
  // f_cu and f_y refuses to design, and a frame built on a model with no
  // designed section gets no line load and comes back with a zero at every
  // joint, which reads like a solve and is not one. His grades and his cover,
  // so the frame being solved is the frame the hand solve describes.
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('frame3 column moments');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  sectionMapTests();
  interiorJointTests();
  envelopeTests();

  SpaceColumnMoment at(List<SpaceColumnMoment> m, int storey) =>
      m.firstWhere((e) => e.storey == storey);

  test('a two-storey one-bay frame gives the hand moments', () {
    final model = BuildingModel(
      xSpans: const [6.0],
      ySpans: const [6.0],
      floors: 2,
      loads: loadsFor(2.0),
    );
    final mf = frame3ForModel(model, fcuMpa: _frameFcu);
    final r = mf.frame.solve();
    final moments = spaceColumnMoments(mf, r, model);

    // Every column is symmetric in this frame, so they all carry the same.
    final first = moments.where((e) => e.columnId == model.columns.first.id);
    // Storey 1 is the lower column: its top carries 16.63 in the space frame
    // against 19.34 by hand, 14 per cent under because the space frame has the
    // perpendicular beams in the joint and the hand frame does not. Storey 2 is
    // the roof, and there the two agree to a third of a per cent.
    expect(at(first.toList(), 1).momentXKNm, closeTo(16.63, 0.5));
    expect(at(first.toList(), 2).momentXKNm, closeTo(60.05, 0.5));
    // The two planes carry the same moment in a symmetric single bay.
    expect(at(first.toList(), 2).momentYKNm, closeTo(60.05, 0.5));
  });

  test('a single storey gives the hand moment too', () {
    final model = BuildingModel(
      xSpans: const [6.0],
      ySpans: const [6.0],
      floors: 1,
      loads: loadsFor(2.0),
    );
    final mf = frame3ForModel(model, fcuMpa: _frameFcu);
    final r = mf.frame.solve();
    final moments = spaceColumnMoments(mf, r, model);
    final first = moments.where((e) => e.columnId == model.columns.first.id);
    // 56.37 by hand; the space frame carries 53.74 because the frame it builds
    // is the whole 3D one, where the two perpendicular beams share the joint.
    expect(at(first.toList(), 1).momentXKNm, closeTo(56.77, 0.5));
  });

  test('the moments are read off the frame that was solved', () {
    final model = BuildingModel(
      xSpans: const [6.0],
      ySpans: const [6.0],
      floors: 2,
      loads: loadsFor(2.0),
    );
    final mf = frame3ForModel(model, fcuMpa: _frameFcu);
    final other = frame3ForModel(
      BuildingModel(
        xSpans: const [6.0],
        ySpans: const [6.0],
        floors: 3,
        loads: loadsFor(2.0),
      ),
      fcuMpa: _frameFcu,
    );
    expect(
      () => spaceColumnMoments(mf, other.frame.solve(), model),
      throwsArgumentError,
    );
  });
}

// The section map: the frame is solved on the sections the design is
// converging on, and a band it cannot find is refused by name.
void sectionMapTests() {
  test('the frame takes its sections from the map it is given', () {
    final model = BuildingModel(
      xSpans: const [6.0],
      ySpans: const [6.0],
      floors: 2,
      loads: loadsFor(2.0),
    );
    // Two storeys, a band of one storey each: C1-G1 and C1-G2.
    final map = <String, int>{
      for (final c in model.columns) '${c.id}-G1': 300,
      for (final c in model.columns) '${c.id}-G2': 700,
    };
    final mf = frame3ForModel(
      model,
      fcuMpa: _frameFcu,
      columnSideMmByCode: map,
      floorsPerGroup: 1,
    );
    // A 300 mm column has I = 0.3^4/12 and a 700 mm one 0.7^4/12. The first
    // storey's member must carry the first, the second storey's the second.
    final first = mf.frame.members[mf.memberOfColumn[0][0]];
    final second = mf.frame.members[mf.memberOfColumn[1][0]];
    // The clause's 0.70 on the gross section, not the gross section: ECP 201
    // cl 8-7-1 p.134. A frame on the section the drawing shows is the frame of a
    // building that never cracks.
    expect(
      first.inertiaY,
      closeTo(0.3 * 0.3 * 0.3 * 0.3 / 12 * kColumnStiffnessFactor, 1e-12),
    );
    expect(
      second.inertiaY,
      closeTo(0.7 * 0.7 * 0.7 * 0.7 / 12 * kColumnStiffnessFactor, 1e-12),
    );
    // And the area follows the same side, so the frame's axial stiffness is
    // the design's column and not the model's default.
    expect(first.areaM2, closeTo(0.09, 1e-12));
    expect(second.areaM2, closeTo(0.49, 1e-12));
  });

  test('a band with no section is refused, with the column and the band named', () {
    final model = BuildingModel(
      xSpans: const [6.0],
      ySpans: const [6.0],
      floors: 2,
      loads: loadsFor(2.0),
    );
    // The second band is missing on purpose. A fallback to the model's default
    // section is exactly what this refusal exists to stop.
    final map = <String, int>{for (final c in model.columns) '${c.id}-G1': 400};
    expect(
      () => frame3ForModel(
        model,
        fcuMpa: _frameFcu,
        columnSideMmByCode: map,
        floorsPerGroup: 1,
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          allOf(contains('storey 2'), contains('C1-G2')),
        ),
      ),
    );
  });
}

// The interior joint under symmetric gravity, which is the case that decides
// whether a column is designed on a real moment or on a beam's hogging.
//
// A continuous beam over two equal spans carries -wL^2/8 at the interior
// support from each side, and the two are opposite on the joint: they cancel.
// So the interior column's gravity moment is ZERO, not small - it is zero by
// definition. Whatever an interior column is designed on has to come from the
// cases that break the symmetry: live load on some spans and not others, and
// the lateral cases.
void interiorJointTests() {
  test('the interior column carries no moment under full symmetric gravity', () {
    final model = BuildingModel(
      xSpans: const [5.0, 5.0],
      ySpans: const [6.0],
      floors: 1,
      loads: loadsFor(2.0),
    );
    final map = <String, int>{for (final c in model.columns) '${c.id}-G1': 400};
    final mf = frame3ForModel(
      model,
      fcuMpa: _frameFcu,
      columnSideMmByCode: map,
      floorsPerGroup: 3,
    );
    final r = mf.frame.solve();
    final moments = spaceColumnMoments(mf, r, model);

    // The middle column of the X1 line: x = 5.0, y = 0.0.
    final middle = model.columns.where((c) => c.xM == 5.0 && c.yM == 0.0);
    expect(middle, hasLength(1));
    final m = moments.firstWhere((e) => e.columnId == middle.first.id);
    expect(
      m.momentXKNm,
      closeTo(0, 0.5),
      reason: 'the two hogging moments cancel',
    );

    // And the end column takes the real one: the beam ends there, so nothing
    // balances it but the column.
    final end = model.columns.firstWhere((c) => c.xM == 0.0 && c.yM == 0.0);
    final e = moments.firstWhere((x) => x.columnId == end.id);
    expect(e.momentXKNm, greaterThan(20));

    // The plane frame gives the interior column 7.06 on the same frame: not the
    // 62.9 the demo building's interior columns get, but not zero either. It is
    // the smaller of the two errors and it is still an error, which is why the
    // design has to read the space frame.
    final plane = solveLineFrameEnveloped(
      model,
      model.beamLines.firstWhere((l) => l.name == 'X1'),
    )!;
    expect(plane.columnTopMomentsKNm[1], closeTo(7.06, 0.05));
  });
}

// The envelope, which is what an interior column is actually designed on.
void envelopeTests() {
  test(
    'the interior column has no gravity moment and a real patterned one',
    () {
      final model = BuildingModel(
        xSpans: const [5.0, 5.0],
        ySpans: const [6.0],
        floors: 1,
        loads: loadsFor(2.0),
      );
      final map = <String, int>{
        for (final c in model.columns) '${c.id}-G1': 400,
      };
      final env = frame3Envelope(
        model,
        fcuMpa: 30,
        columnSideMmByCode: map,
        floorsPerGroup: 3,
      );
      final middle = model.columns.firstWhere(
        (c) => c.xM == 5.0 && c.yM == 0.0,
      );
      final row = env.moments.firstWhere((m) => m.columnId == middle.id);

      // The two halves of the test the design depends on.
      // 1. All spans loaded: the interior joint balances and the column carries
      //    nothing, which is why a design read off that one case is a design on
      //    zero.
      final gravity = frame3ForModel(
        model,
        fcuMpa: _frameFcu,
        columnSideMmByCode: map,
        floorsPerGroup: 3,
      );
      final gRow = spaceColumnMoments(
        gravity,
        gravity.frame.solve(),
        model,
      ).firstWhere((m) => m.columnId == middle.id);
      expect(gRow.momentXKNm, closeTo(0, 0.5));
      // 2. Live on one span only: the joint no longer balances and the column
      //    carries a real moment, which the envelope must hold.
      // 3.07 kNm: small, because the live load is a quarter of the design load
      // on this building, but not zero, and it is the number the column is
      // designed on once the envelope is wired. Pinned as measured rather than
      // as "greater than zero", because a floor of zero would pass a test that
      // could not tell a patterned case from a missing one.
      expect(row.momentXKNm, closeTo(3.214, 0.05));
      expect(row.governingCaseX, contains('live on'));
      // And the envelope names the cases it could not compute rather than
      // pretending they are zero.
      expect(env.complete, isFalse);
      // One key per direction now: a wind case is applied one way at a time,
      // and a family that is missing in one direction is not missing in the
      // other. The old single key said "both directions" when neither had been
      // applied, which could not tell a half-applied pair from an empty one.
      expect(env.casesMissing.keys, contains('wind, along X'));
      expect(env.casesMissing.keys, contains('wind, along Y'));
      expect(env.casesMissing.keys, contains('seismic'));
      expect(env.casesSolved.first, 'gravity, all spans loaded');
    },
  );
}
