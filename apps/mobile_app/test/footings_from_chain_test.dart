// The footings are fed by the chain the screen shows, and by no other one.
//
// Two defects this holds shut. The rows were seeded from `LoadChain.build(m)` -
// a chain built from the model alone, with no walls and no beam weight - so a
// footing was sized for 426.77 kN under a column the screen said carries
// 766.71. And they were seeded once, at project creation, before any load was
// entered: twelve rows carrying zero, with a flag that stopped anything from
// filling them. The screen said "12 of 12 designed on less than the chain
// gives" and was right.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/load_chain.dart';

import 'app_frame.dart';

/// The chain's own base load at a column: the floors' share once per floor and
/// the column's own weight once.
double chainBase(LoadChain c, String code) {
  final perFloor = c
      .arrivingAt(code)
      .where((l) => l.from != LoadChain.kSelfWeight)
      .fold(0.0, (a, l) => a + l.loadKN);
  final own = c
      .arrivingAt(code)
      .where((l) => l.from == LoadChain.kSelfWeight)
      .fold(0.0, (a, l) => a + l.loadKN);
  return perFloor * c.floors + own;
}

void main() {
  setUp(() {
    FootingsProject.resetShared();
    AppState.instance.project = null;
  });
  tearDown(() {
    FootingsProject.resetShared();
    AppState.instance.project = null;
  });

  /// The project the app opens on, with the survey, the cover, the loads and
  /// the two grades entered - everything the chain and the design need.
  void enterEverything() {
    AppState.instance.startProjectIfNone('footings from chain');
    enterSurvey();
    enterCover();
    enterLoads();
    AppState.instance
      ..touch('slab', 'fcu', 30.0)
      ..touch('slab', 'fy', 400.0);
  }

  test('a footing seeded before the loads carries the chain once they arrive', () {
    AppState.instance.startProjectIfNone('footings from chain');
    // Seeded at creation, with nothing entered: the columns are there, which is
    // what the screen needs, and the rows carry the starter example's own loads.
    // What says the seeding is not done is the flag the chain sets, not the
    // rows: a row with a Pu in it is the example's, not this building's.
    expect(FootingsProject.shared.columns, isNotEmpty);
    expect(FootingsProject.shared.seededFromModel, isFalse);

    enterSurvey();
    enterCover();
    enterLoads();
    AppState.instance
      ..touch('slab', 'fcu', 30.0)
      ..touch('slab', 'fy', 400.0);
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    // The loads are in, so the seeding happens again - the flag is not a lock.
    AppState.instance.seedFootingsFromModel();

    // The building's chain, not one floor multiplied by the count: on a
    // building those are two different numbers (C1 is 766.40 by the old
    // arithmetic and 680.17 by the chain that carries every storey), and the
    // rows are designed on the second.
    final chain = AppState.instance.buildingChain;
    for (final row in FootingsProject.shared.columns) {
      expect(row.puKN, greaterThan(0), reason: row.code);
      expect(
        row.puKN,
        closeTo(chain.baseLoadOf(row.code), 1e-9),
        reason: row.code,
      );
    }
  });

  test(
    're-designing twice gives the same footings, and no row goes to zero',
    () {
      enterEverything();
      FootingsProject.shared
        ..setAllowableBearing(250)
        ..setFoundingDepth(1.5);
      AppState.instance.seedFootingsFromModel();

      final first = AppState.instance.reseedFootingsFromChain();
      expect(first, isNotEmpty);
      final afterOne = {
        for (final r in FootingsProject.shared.design().results)
          r.code: (r.sizeBM, r.sizeLM, r.thicknessMm, r.puKN),
      };
      // Every row is designed on the chain's own number, not on a second one.
      final chain = AppState.instance.loadChain;
      for (final e in afterOne.entries) {
        expect(e.value.$4, greaterThan(0), reason: e.key);
        expect(
          e.value.$4,
          closeTo(chainBase(chain, e.key), 1e-9),
          reason: e.key,
        );
      }

      final second = AppState.instance.reseedFootingsFromChain();
      expect(AppState.instance.lastReseedSettled, isTrue);
      final afterTwo = {
        for (final r in FootingsProject.shared.design().results)
          r.code: (r.sizeBM, r.sizeLM, r.thicknessMm, r.puKN),
      };
      expect(afterTwo.length, afterOne.length);
      for (final e in afterOne.entries) {
        final other = afterTwo[e.key];
        expect(other, isNotNull, reason: e.key);
        expect(other!.$1, e.value.$1, reason: e.key);
        expect(other.$2, e.value.$2, reason: e.key);
        expect(other.$3, e.value.$3, reason: e.key);
        expect(other.$4, closeTo(e.value.$4, 1e-9), reason: e.key);
      }
      // And the second press had nothing to change: a fixed point, not a nudge.
      expect(
        second.where(
          (c) => c.newB != c.oldB || c.newL != c.oldL || c.newT != c.oldT,
        ),
        isEmpty,
      );
    },
  );
}
