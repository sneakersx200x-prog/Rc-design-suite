import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/load_chain_screen.dart';

import 'full_project_fixture.dart';

import 'app_frame.dart';

// The one action the chain screen takes: a footing row for every column that
// has none, carrying the load the chain computed for it. What the test holds is
// that the number written into the footings is the chain's number and not a
// second one, and that the chain closes afterwards.
void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  testWidgets('every column without a footing gets one, on the chain load', (
    tester,
  ) async {
    AppState.instance.startProjectIfNone('add footings test');
    // The column's length comes off the levels, and the levels off his survey;
    // the chain itself starts from the loads, which are his too.
    enterSurvey();
    enterLoads();
    // A project with no footings at all, so every column is missing one. The
    // allowable bearing pressure is his soil report's 250 kN/m2: without it
    // there is no design, and the chain would have a row it cannot size.
    FootingsProject.shared = FootingsProject(
      columns: [],
      config: const FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        fcu: 30,
        fy: 400,
        serviceRatio: 1.44496908375492,
      ),
    );

    final before = AppState.instance.loadChain;
    expect(before.noPathKN, greaterThan(0));
    // The slabs' share of C1 over the floors, and the column's own weight,
    // which the base carries once.
    final slabsOnC1 = before
        .arrivingAt('C1')
        .where((l) => l.from != LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    final ownOnC1 = before
        .arrivingAt('C1')
        .where((l) => l.from == LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    final baseOnC1 = slabsOnC1 * before.floors + ownOnC1;
    // The column's length comes off the levels, and the levels need the
    // thickness of a designed footing: a thickness that is not designed is
    // null, not the 600 mm the app used to assume. A project with no footing in
    // it therefore has no column length and no column self weight, and what the
    // chain carries at the base is the floors' share alone. The number the row
    // must carry is still the chain's own, which is what the assertions below
    // hold; the last one shows the self weight appearing once a footing exists.
    expect(AppState.instance.levels.columnLengthAt(0, 0), isNull);
    const ownExpected = 0.0;
    // C1 is a corner: its two lines carry the wall as well as the panels, so
    // what arrives at it is three parts - the panels, the wall, and the weight
    // of the beam it carries. The first two are his loads and his C43's
    // 11.024 kN/m, and they are the number that is written down here:
    // 127.06465625 a floor. The third is the beam's own weight, which comes off
    // the depth the design gives, so it is read from the chain's own beam-weight
    // links rather than written down - at the provisional 700 mm it is 8.96875,
    // and it was 5.765625 when the number here was pinned to a 500 mm beam.
    // The two parts that do not move with the depth: what the panels and the
    // wall put on C1 a floor (127.06465625, from his areal load over the
    // corner's tributary plus his C43 wall), and C1's share of its two lines'
    // length for the beams' own weight (2.5625 m, the continuous lines'
    // reaction share). The third part - the beams' weight - is the depth times
    // the width times the concrete over that length, so it is worked here from
    // the model's own depth: 8.96875 at the provisional 700 mm, and 5.765625 at
    // the 500 mm this file's number was pinned to.
    const panelAndWallPerFloor = 127.06465625;
    const beamShareLengthM = 2.5625;
    final m = AppState.instance.model;
    final net = m.beamDepthM - m.slabThicknessM;
    final expectedPerFloor =
        panelAndWallPerFloor + m.beamWidthM * net * 25.0 * beamShareLengthM;
    expect(slabsOnC1, closeTo(expectedPerFloor, 1e-9));
    expect(
      slabsOnC1 * before.floors,
      closeTo(expectedPerFloor * before.floors, 1e-9),
    );
    expect(ownOnC1, closeTo(ownExpected, 1e-9));

    await tester.pumpWidget(appFrame(const LoadChainScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Totals').last);
    await tester.pumpAndSettle();

    final button = find.textContaining('footing row');
    await tester.scrollUntilVisible(
      button,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(button.first);
    await tester.pumpAndSettle();

    final after = AppState.instance.loadChain;
    // One footing per column, and nothing reaching no soil any more.
    expect(after.footings.length, 12);
    expect(after.noPathKN, closeTo(0, 1e-9));
    // The row that was added carries the chain's own base load, to the kN.
    final added = FootingsProject.shared.columns.firstWhere(
      (c) => c.code == 'C1',
    );
    expect(added.puKN, closeTo(baseOnC1, 1e-9));
    expect(
      added.puKN,
      closeTo(expectedPerFloor * before.floors + ownExpected, 1e-9),
    );
    // With the rows now designed, the levels have the thickness they need and
    // the column's own weight is a number rather than nothing.
    final lengthAfter = AppState.instance.levels.columnLengthAt(0, 0);
    expect(lengthAfter, isNotNull);
    expect(0.25 * lengthAfter! * 25, greaterThan(0));
  });
}
