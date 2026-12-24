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
// second one, and that the chain closes afterwards.
void main() {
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
      config: const FootingsConfig(qAllow: 250),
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
    // The floors alone are 7.5 m2 x 12.853 x 5 = 481.9875 kN; the column adds
    // its own section over the length the levels give it.
    final length = AppState.instance.levels.columnLengthAt(0, 0)!;
    final ownExpected = 0.25 * length * 25;
    // C1 is a corner: its two lines carry the wall as well as the panels, so what
    // arrives at it is 132.83028125 a floor and 664.15140625 at the base. The
    // wall is his C43's 11.024 kN/m (the Loads screen holds it as a weight per
    // square metre times a height), so this number moves with that input and
    // with nothing else.
    expect(slabsOnC1 * before.floors, closeTo(664.15140625, 1e-9));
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
    expect(added.puKN, closeTo(664.15140625 + ownExpected, 1e-9));
  });
}
