import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame3_for_model.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

// The lateral cases in the column envelope.
//
// Gravity alone is not a column design: an interior joint balances under it,
// and a building that is symmetric under it carries nothing sideways. What a
// column is designed on is the envelope over the cases that break the symmetry
// - and wind and seismic break it in a way no live-load pattern does, because
// they push at every level at once.
//
// These tests hold two things: that a lateral case enters the envelope and is
// named beside the moment it governs, and that a family nobody supplied is
// named missing rather than counted as zero.
void main() {
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('frame3 lateral');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  BuildingModel building() => BuildingModel(
    xSpans: const [5, 5],
    ySpans: const [6, 6],
    floors: 2,
    loads: loadsFor(12.853),
  );

  ColumnEnvelopeMoment at(Frame3Envelope e, String columnId, int storey) =>
      e.moments.firstWhere(
        (m) => m.columnId == columnId && m.storey == storey,
      );

  test('with no lateral case the envelope names every family missing', () {
    final e = frame3Envelope(building());
    expect(
      e.casesMissing.keys,
      containsAll(['wind, along X', 'wind, along Y', 'seismic']),
    );
    expect(e.complete, isFalse);
    // Gravity and the live patterns are still solved and still there.
    expect(e.casesSolved, contains('gravity, all spans loaded'));
  });

  test('a wind case enters the envelope and governs the column it pushes', () {
    final m = building();
    final gravity = frame3Envelope(m);
    final wind = const LateralCase(
      name: 'wind, along X',
      axis: 'x',
      storeyForcesKN: [80, 60],
    );
    final withWind = frame3Envelope(m, lateralCases: [wind]);

    final first = m.columns.first.id;
    final g = at(gravity, first, 2);
    final w = at(withWind, first, 2);

    // The lateral case adds to the gravity moment at the same joint: the
    // column now carries a push no gravity case put there.
    expect(w.momentXKNm, greaterThan(g.momentXKNm));
    expect(w.governingCaseX, 'wind, along X');
    // And it is solved: the case is in the list, and the X family is no longer
    // named missing. Y still is, because nothing pushed that way.
    expect(withWind.casesSolved, contains('wind, along X'));
    expect(withWind.casesMissing.containsKey('wind, along X'), isFalse);
    expect(withWind.casesMissing.containsKey('wind, along Y'), isTrue);
    // Seismic is still named: a wind case is not a seismic case.
    expect(withWind.casesMissing.containsKey('seismic'), isTrue);
  });

  test('a case that pushes along Y governs the other direction', () {
    final m = building();
    final gravity = frame3Envelope(m);
    final windY = const LateralCase(
      name: 'wind, along Y',
      axis: 'y',
      storeyForcesKN: [80, 60],
    );
    final e = frame3Envelope(m, lateralCases: [windY]);
    final first = m.columns.first.id;
    expect(at(e, first, 2).momentYKNm, greaterThan(at(gravity, first, 2).momentYKNm));
    expect(at(e, first, 2).governingCaseY, 'wind, along Y');
  });

  test('a seismic case clears the seismic family and a wind one does not', () {
    final m = building();
    final seismic = const LateralCase(
      name: 'seismic, along X',
      axis: 'x',
      storeyForcesKN: [120, 90],
    );
    final e = frame3Envelope(m, lateralCases: [seismic]);
    expect(e.casesMissing.containsKey('seismic'), isFalse);
    expect(e.casesMissing.containsKey('wind, along Y'), isTrue);
  });

  test('a torsional moment turns the floor, and the far end carries it', () {
    final m = building();
    final plain = frame3Envelope(
      m,
      lateralCases: const [
        LateralCase(name: 'wind, along X', axis: 'x', storeyForcesKN: [80, 60]),
      ],
    );
    final twisted = frame3Envelope(
      m,
      lateralCases: const [
        LateralCase(
          name: 'wind, along X, eccentric',
          axis: 'x',
          storeyForcesKN: [80, 60],
          storeyTorsionKNm: [320, 240],
        ),
      ],
    );
    // A push along X turned about the vertical puts its extra force along Z, so
    // the moment about Y is what moves - and it moves most at the ends of the
    // plan, which is where a rotation puts its displacement.
    expect(
      at(twisted, 'C7', 2).momentYKNm,
      greaterThan(at(plain, 'C7', 2).momentYKNm + 1),
    );
    expect(at(twisted, 'C7', 2).governingCaseY, contains('eccentric'));
    // The end that the arm points at and the one it points away from are no
    // longer the same column: that difference is the rotation.
    final endA = at(twisted, 'C2', 2).momentYKNm;
    final endB = at(twisted, 'C8', 2).momentYKNm;
    expect(endA, closeTo(endB, 1e-9), reason: 'this plan is symmetric in x');
    expect(
      at(twisted, 'C2', 2).momentYKNm,
      greaterThan(at(plain, 'C2', 2).momentYKNm + 1),
    );
    // The push it already had is untouched: the torsion does not strengthen
    // the wind, it turns the floor.
    expect(
      at(twisted, 'C7', 2).momentXKNm,
      closeTo(at(plain, 'C7', 2).momentXKNm, 1e-6),
    );
  });

  test('a case taller than the building is refused, not truncated', () {
    expect(
      () => frame3Envelope(
        building(),
        lateralCases: const [
          LateralCase(name: 'wind, along X', axis: 'x', storeyForcesKN: [10, 10, 10]),
        ],
      ),
      throwsArgumentError,
    );
  });
}
