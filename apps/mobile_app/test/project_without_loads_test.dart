import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/aggregate_screen.dart';
import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/frame_actions_screen.dart';
import 'package:astruct/frame_loads_screen.dart';
import 'package:astruct/load_chain_screen.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/inputs_screen.dart';
import 'package:astruct/layout_screen.dart';
import 'package:astruct/levels_screen.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/portal_frame_screen.dart';
import 'package:astruct/punching_screen.dart';
import 'package:astruct/stairs_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/ribbed_screen.dart';
import 'package:astruct/schedule_screen.dart';
import 'package:astruct/slab_screen.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/wind_screen.dart';

import 'app_frame.dart';

// A project he has just made, with nothing entered on it yet.
//
// This is the state the app is in the moment he taps "new project": a plan, a
// building, and no survey and no loads. The screens may say the inputs are not
// entered; what they may not do is throw. A null-check on a load that does not
// exist yet is the app broken at the first thing he tries.
void main() {
  Future<void> openEach(WidgetTester tester) async {
    // His phone: 360 by 800 logical points, the width the sheets are laid out
    // for. A wider viewport hides the overflow a real phone shows and a
    // narrower one invents one.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // A new project: no survey, no loads, nothing typed.
    AppState.instance.startProjectIfNone('new project');
    expect(AppState.instance.loadsResult, isNull);
    expect(AppState.instance.model.designLoadKnm2, isNull);

    for (final screen in <Widget>[
      const PlanScreen(),
      const BuildingScreen(),
      const FrameLoadsScreen(),
      const AnalysisScreen(),
      const FrameActionsScreen(),
      const ColumnScreen(),
      const ChartsScreen(),
      const BeamsScreen(),
      const SlabScreen(),
      const RibbedScreen(),
      const FootingScreen(),
      const CombinedFootingScreen(),
      const LoadChainScreen(),
      const ScheduleScreen(),
      const BarSchedulesScreen(),
      const LoadsScreen(),
      const WallsScreen(),
      const WindScreen(),
      const AggregateScreen(),
      const LevelsScreen(),
      const LayoutScreen(),
      const InputsScreen(),
      const PileCapScreen(),
      const PunchingScreen(),
      const PortalFrameScreen(),
      const GeotechScreen(),
      const StairsScreen(),
    ]) {
      await tester.pumpWidget(appFrame(screen));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: '${screen.runtimeType} threw on a project with no loads',
      );
    }
  }

  testWidgets('a project with nothing entered opens without throwing', (
    tester,
  ) async {
    await openEach(tester);
  });

  testWidgets('and it says the loads are not entered, not blank', (
    tester,
  ) async {
    // His phone: 360 by 800 logical points, the width the sheets are laid out
    // for. A wider viewport hides the overflow a real phone shows and a
    // narrower one invents one.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    AppState.instance.startProjectIfNone('new project');
    await tester.pumpWidget(appFrame(const FrameLoadsScreen()));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('not entered'),
      findsWidgets,
      reason: 'the page must name the missing input',
    );
  });
}
