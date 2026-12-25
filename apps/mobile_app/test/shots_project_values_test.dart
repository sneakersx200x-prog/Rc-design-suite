@Tags(['golden'])
library;

// The two screens whose words changed when a value the project does not hold
// stopped being a default: the bar schedule's footings row and the walls
// screen's header. Recorded at 360 dp so the refusal is read as instructions on
// a phone, not as a broken screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/walls_screen.dart';

import 'app_frame.dart';

void main() {
  setUp(FootingsProject.resetShared);

  Future<void> shot(
    WidgetTester t,
    Widget screen,
    String name, {
    double height = 780,
  }) async {
    t.view.physicalSize = Size(360, height);
    t.view.devicePixelRatio = height > 1000 ? 1.0 : 2.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(screen));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('the bar schedule with no soil report', (t) async {
    await shot(t, const BarSchedulesScreen(), 'pv-bar-schedule-refused');
  });

  testWidgets('the bar schedule element rows, tall', (t) async {
    await shot(
      t,
      const BarSchedulesScreen(),
      'pv-bar-schedule-rows',
      height: 2600,
    );
  });

  testWidgets('the walls screen with no grades', (t) async {
    await shot(t, const WallsScreen(), 'pv-walls-undesigned');
  });
}
