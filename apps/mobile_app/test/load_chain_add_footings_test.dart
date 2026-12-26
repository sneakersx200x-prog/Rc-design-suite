import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/load_chain_screen.dart';

import 'app_frame.dart';

// The one action the chain screen takes: a footing row for every column that
// has none, carrying the load the chain computed for it. What the test holds is
// that the number written into the footings is the chain's number and not a
// second one, that the chain closes afterwards, and that a column which already
// has a row is left as it is.
void main() {
  // One shared footing project: a value left behind is a footing
  // the next test did not enter.
  setUp(() {
    FootingsProject.resetShared();
  });

  /// The chain's own base load at a column: the floors' share once per floor,
  /// and the column's own weight once.
  double baseOn(LoadChain chain, String code) {
    final perFloor = chain
        .arrivingAt(code)
        .where((l) => l.from != LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    final own = chain
        .arrivingAt(code)
        .where((l) => l.from == LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    return perFloor * chain.floors + own;
  }

  testWidgets('every column without a footing gets one, on the chain load', (
    tester,
  ) async {
    AppState.instance.startProjectIfNone('add footings test');
    // The column's length comes off the levels, and the levels off his survey;
    // the chain itself starts from the loads, which are his too.
    enterSurvey();
    enterLoads();
    // The grades are the project's, not the footings config's: the footings
    // screen reads f_cu and f_y from the project and the chain's design syncs
    // the config to it, so a config carrying 30/400 over a project that has
    // neither is a value nothing in the app reads. Without this the design
    // refuses, no footing is sized, no column has a length and the action has
    // nothing to plant.
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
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

    final before = AppState.instance.buildingChain.storeys[0].chain;
    expect(before.noPathKN, greaterThan(0));
    // Before any row exists there is no footing thickness, so there is no
    // column length, so the chain carries no column self weight: what the
    // floors bring is the whole of the base load at this point.
    expect(AppState.instance.levels.columnLengthAt(0, 0), isNull);
    final slabsOnC1 = before
        .arrivingAt('C1')
        .where((l) => l.from != LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    final ownOnC1 = before
        .arrivingAt('C1')
        .where((l) => l.from == LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    expect(ownOnC1, closeTo(0, 1e-9));
    // C1 is a corner: its two lines carry the wall as well as the panels, so
    // what arrives at it is three parts - the panels, the wall, and the weight
    // of the beam it carries. The first two are his loads and his C43's
    // 11.024 kN/m and they do not move with any design: 127.06465625 a floor.
    // The third is the beams' own weight, which the chain takes from the depth
    // the beam design gives, so the number below is pinned for the stage this
    // test runs in - grades on the project, so the beams are designed: 132.21 a
    // floor at C1, of which 5.140625 is the beams. Without the grades the beams
    // are not designed, the chain carries the provisional 700 mm beam and the
    // same column reads 136.033406. A number that moves with a design is
    // pinned with the stage that produced it, or it is a number pinned twice.
    const panelAndWallPerFloor = 127.06465625;
    const beamEndsPerFloor = 132.205281;
    expect(slabsOnC1, closeTo(beamEndsPerFloor, 1e-6));
    expect(slabsOnC1 - panelAndWallPerFloor, closeTo(5.140625, 1e-6));
    // The pinned number is the six decimals a screen prints, so five of it is
    // five roundings out: the tolerance has to be wider than the constant.
    expect(
      slabsOnC1 * before.floors,
      closeTo(beamEndsPerFloor * before.floors, 1e-4),
    );
    final baseBefore = baseOn(before, 'C1');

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

    final after = AppState.instance.buildingChain.storeys[0].chain;
    // One footing per column, and nothing reaching no soil any more.
    expect(after.footings.length, 12);
    expect(after.noPathKN, closeTo(0, 1e-9));
    // The row that was added carries the chain's own base load, to the kN - the
    // chain as it stands once the row exists, which is the only chain that has
    // a column length in it. The number it was planted with was the chain's
    // before the design gave the column a length, and it is smaller by exactly
    // that weight: the row is written again rather than left on the load of a
    // column the chain had not measured yet.
    final added = FootingsProject.shared.columns.firstWhere(
      (c) => c.code == 'C1',
    );
    expect(added.puKN, closeTo(baseOn(after, 'C1'), 1e-9));
    final ownAfter = after
        .arrivingAt('C1')
        .where((l) => l.from == LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    expect(ownAfter, greaterThan(0));
    expect(added.puKN, closeTo(baseBefore + ownAfter, 1e-9));
    // With the rows now designed, the levels have the thickness they need and
    // the column's own weight is a number rather than nothing.
    final lengthAfter = AppState.instance.levels.columnLengthAt(0, 0);
    expect(lengthAfter, isNotNull);
    expect(0.25 * lengthAfter! * 25, greaterThan(0));
  });

  testWidgets('a column that already has a footing is not touched', (
    tester,
  ) async {
    AppState.instance.startProjectIfNone('add footings test');
    enterSurvey();
    enterLoads();
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
    // Every column gets a row from the model's own columns, and C1 is given his
    // own: a load he typed and two moments he entered. The action adds the
    // missing ones and leaves his row exactly as he left it.
    AppState.instance.seedFootingsFromModel();
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    final his = FootingsProject.shared.columns.firstWhere(
      (c) => c.code == 'C1',
    );
    his
      ..puKN = 999.0
      ..mxKNm = 12.0
      ..myKNm = 8.0;
    // One column has no row, so there is something to add.
    FootingsProject.shared.columns.removeWhere((c) => c.code == 'C5');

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

    final rows = FootingsProject.shared.columns;
    // C5 came back, and nothing was doubled.
    expect(rows.length, 12);
    expect(rows.where((c) => c.code == 'C5').length, 1);
    expect(rows.map((c) => c.code).toSet().length, 12);
    // And the row he owns still says what he said.
    final stillHis = rows.firstWhere((c) => c.code == 'C1');
    expect(stillHis.puKN, 999.0);
    expect(stillHis.mxKNm, 12.0);
    expect(stillHis.myKNm, 8.0);
  });
}
