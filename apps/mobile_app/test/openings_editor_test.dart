import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/load_chain_screen.dart';
import 'package:astruct/levels_screen.dart';

import 'app_frame.dart';

// A hole is entered on the chain screen, because the chain is where its effect
// shows: add one and the slab, the beams, the columns, the footings and the
// soil all come down by the load that would have stood on it.
void main() {
  testWidgets('a hole added on the screen takes its area out of the chain', (
    tester,
  ) async {
    AppState.instance.startProjectIfNone('openings test');
    // The soil stage hangs off the column length, which hangs off the survey.
    enterSurvey();
    enterLoads();
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
    AppState.instance.reseedFootingsFromChain();
    // A footing is sized on the soil report's capacity, so a project without one has no footings.
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    FootingsProject.shared.setMaterials(fcu: 30, fy: 400);
    FootingsProject.shared.setServiceRatio(serviceRatioFromAppState());
    AppState.instance.saveFootings();
    AppState.instance.setOpenings(const []);
    final before = AppState.instance.buildingChain.storeys[0].chain;
    expect(before.openingAreaM2, closeTo(0, 1e-9));

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const LoadChainScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Totals').last);
    await tester.pumpAndSettle();

    final add = find.text('Add a hole');
    await tester.scrollUntilVisible(
      add,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();

    // A 2 x 2 m hole at the middle of the first bay: 4 m2, and the same 4 m2
    // less on every floor.
    expect(AppState.instance.openings.length, 1);
    final after = AppState.instance.buildingChain.storeys[0].chain;
    expect(after.openingAreaM2, closeTo(4.0, 1e-9));
    expect(after.panelAreaM2, closeTo(176.0, 1e-9));
    final perFloorDrop = before.panelTotalKN! - after.panelTotalKN!;
    expect(perFloorDrop, closeTo(4.0 * 12.853, 1e-6));
    // The soil takes the same drop over five floors.
    expect(
      before.soilTotalKN - after.soilTotalKN,
      closeTo(perFloorDrop * 5, 1e-6),
    );
  });

  testWidgets('the fall of the ground is an input on the levels screen', (
    tester,
  ) async {
    AppState.instance.project = null;
    FootingsProject.resetShared();
    AppState.instance.startProjectIfNone('slope test');
    enterSurvey();
    enterLoads();
    enterFootingInputs();
    AppState.instance.touch('levels', 'slopeX', 0.0);
    // 27.515 roof - 10.105 bottom of footing - 0.500 footing = 16.91. The 0.500
    // is the footing thickness of cl. 6-7-1 (p.6-69), max(300, the column's
    // least side, 400 mm floor, ceil(d_required + cover + barDepth)), on this
    // project's loads. This read 16.696 while the thickness was 0.714: that
    // 714 came from 40 phi, which cl. 4-2-5-1-c (p.4-51) sets as a limit on
    // the dowel's anchorage, not on the depth of the concrete. It is a
    // detailing output now (dowelEmbedRequiredMm), so the column is 214 mm
    // longer than the number this test was written against.
    expect(AppState.instance.levels.columnLengthAt(0, 0), closeTo(16.91, 1e-9));

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const LevelsScreen()));
    await tester.pumpAndSettle();

    // The two fields are on the survey tab, and the project holds what they
    // write. (The field itself is exercised through the project, because a
    // label and its box are separate widgets on this sheet.)
    expect(find.text('Fall of the ground along X'), findsWidgets);
    expect(find.text('Fall of the ground along Y'), findsWidgets);

    AppState.instance.touch('levels', 'slopeX', -0.02);
    await tester.pumpAndSettle();

    // The ground at x = 15 is 0.30 m lower, so the column there is 0.30 m
    // longer and the one at the origin is unchanged.
    expect(AppState.instance.levelsInput.groundSlopeX, closeTo(-0.02, 1e-9));
    expect(AppState.instance.levels.columnLengthAt(0, 0), closeTo(16.91, 1e-9));
    expect(
      AppState.instance.levels.columnLengthAt(15, 0),
      closeTo(17.21, 1e-9),
    );
    // The project save is debounced; let its timer run out before the test
    // ends, or the framework reports it as a leak.
    await tester.pump(const Duration(seconds: 1));
  });
}
