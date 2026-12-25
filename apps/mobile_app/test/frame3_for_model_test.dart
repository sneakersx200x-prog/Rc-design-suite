import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame3_for_model.dart';
import 'package:astruct/frame3d.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

/// The grade these tests build their frames on. The frame has no default
/// any more - a frame on the engine's own 30 is a frame for another
/// building - so each test states its own. The numbers below are the ones
/// they had when 30 was the default.
const double _frameFcu = 30;

// The building as one space frame, and the two laws it has to obey.
//
// frame3d.dart solves a space frame and had no builder, so a finished solver
// changed nothing in the app. This holds the builder to physics rather than to
// recorded numbers: the reactions must carry exactly the load that was put on,
// and a push at one corner of a floor must reach every column on that floor,
// because the slab ties them and a column on the far side of the building
// cannot be told nothing happened.

void main() {
  // A bare BuildingModel has no loads and no grades: no line gets a section, no
  // beam is built, and the frame comes back as the twelve columns alone with
  // nothing on them - 60 members and a total load of zero, which balances
  // perfectly and is not a building. His grades, his cover and his loads, so
  // the frame that is solved is the one this file is about.
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('frame3 for model');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  BuildingModel building() => BuildingModel(loads: loadsFor(12.853));

  test('the frame carries the building\'s own load and balances it', () {
    final model = building();
    final mf = frame3ForModel(model, fcuMpa: _frameFcu);
    final r = mf.frame.solve();

    // Twelve columns over five storeys, and every line's spans above the base:
    // three X lines of three spans plus four Y lines of two.
    expect(mf.frame.nodes.length, 12 * 6);
    expect(mf.frame.members.length, 12 * 5 + (3 * 3 + 4 * 2) * 5);

    var sumY = 0.0, sumX = 0.0, sumZ = 0.0;
    for (final e in r.reactions.entries) {
      sumY += e.value[1];
      sumX += e.value[0];
      sumZ += e.value[2];
    }
    expect(sumY, closeTo(mf.totalLoadKN, 0.5), reason: 'gravity must balance');
    expect(sumX, closeTo(0, 0.5), reason: 'nothing pushes sideways yet');
    expect(sumZ, closeTo(0, 0.5));
    // His Q, not the tributary: 18,557.70 kN over six levels, against the
    // 21,368.3 the full-tributary line loads put on it. Both balance here,
    // which is why the balance alone could never find the double count.
    //
    // This number moves with the sections, so it is dated: 18,557.70 on
    // 25 Dec 2026, at the depths the design gives this building now that the
    // beam card's redistribution has lowered the moments and the beams are
    // lighter for it. It was 18,623.33 at the depths of 24 Dec, and 18,675.8
    // before that at the provisional 700 mm on every line. Recompute it when a
    // section changes, and say so here.
    expect(mf.totalLoadKN, closeTo(18557.70, 1.0));
  });

  test('a push at one corner of the roof reaches every column', () {
    final model = building();
    final probe = frame3ForModel(model, fcuMpa: _frameFcu);
    final roof = probe.nodeOf.last;
    final pushed = frame3ForModel(
      model,
      fcuMpa: _frameFcu,
      loads: [Frame3Load(roof.first, fx: 100)],
    );
    final r = pushed.frame.solve();
    // Participation, not a size. The floor is rigid, so every base column takes
    // a share of the push; how large the smallest share is depends on the
    // sections, and at the depths of 25 Dec the far corner takes 0.382 kN of
    // the 100. A 0.5 kN cutoff called that column absent, which it is not: the
    // twelve base reactions sum to exactly 100.000, so the base resists the
    // push and no column is told nothing happened. What the test exists for is
    // participation, so that is what it asserts.
    final carrying = [
      for (final e in r.reactions.entries)
        if (e.value[0].abs() > 1e-6) e.key,
    ];
    // Without a diaphragm only the two columns on the pushed line would take
    // it. With the floor rigid, every base column takes a share.
    expect(
      carrying.length,
      12,
      reason: 'a rigid floor hands the push to every column on it',
    );
    // And it is a share, not one line carrying the lot: the largest single
    // column takes 18.845 kN of the 100 at the depths of 25 Dec, so the push is
    // spread over the floor rather than gathered into one base.
    var biggest = 0.0;
    for (final e in r.reactions.entries) {
      if (e.value[0].abs() > biggest) biggest = e.value[0].abs();
    }
    expect(
      biggest,
      lessThan(50),
      reason: 'the push is spread over the floor, not taken by one column',
    );
    var sumX = 0.0;
    for (final e in r.reactions.entries) {
      sumX += e.value[0];
    }
    // The solver reports the support's resistance against the push, so the sum
    // comes back at the push's own magnitude; the sign convention is the
    // solver's and is asserted as a magnitude here rather than assumed.
    expect(sumX.abs(), closeTo(100, 0.5), reason: 'the base resists the push');
  });

  test('every joint sums to zero, and the moments are not all zero', () {
    final model = BuildingModel();
    final mf = frame3ForModel(model, fcuMpa: _frameFcu);
    final r = mf.frame.solve();
    final joints = mf.frame.jointMoments(r);

    // The moments have to be real before their sum means anything: a frame of
    // zero moments would close every joint and prove nothing. The first beam's
    // own end moment is the witness.
    var biggest = 0.0;
    for (final f in r.memberForces) {
      for (final v in [f.momentYI, f.momentZI, f.momentYJ, f.momentZJ]) {
        if (v.abs() > biggest) biggest = v.abs();
      }
    }
    expect(
      biggest,
      greaterThan(10),
      reason: 'the fixture must carry real moments or the sum proves nothing',
    );

    for (final e in joints.entries) {
      for (var a = 0; a < 3; a++) {
        expect(
          e.value[a].abs(),
          lessThan(1e-6),
          reason: 'joint ${e.key}, global axis $a does not close',
        );
      }
    }
  });
}
