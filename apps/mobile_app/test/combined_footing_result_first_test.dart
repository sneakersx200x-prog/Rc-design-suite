import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/combined_footing_screen.dart';

import 'app_frame.dart';

// The combined footing already opened on its results - five sections of them -
// but the governing ratio was one row of twelve inside the first section, and
// four ratios are spread across four sections. A reader who stops at BEARING
// believes the bearing ratio is the answer.
//
// The answer tab opens on the three numbers now: the worst of the four ratios
// and its name, the bearing ratio, and the size the ratios decided.

Future<void> _pump(
  WidgetTester tester, {
  double width = 360,
  double scale = 1.0,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // The screen refuses to design until the project holds the pressure and both
  // grades, so the fixture supplies them before the pump. Without them the file
  // was testing the refusal, which is correct and is not what it is named for.
  // The numbers are the parity sample's: 200 kN/m2, C30, 400.
  CombinedFootingProject.shared.update(
    const CombinedFootingInput(
      qAllKnm2: 200,
      fcu: 30,
      fy: 400,
      p1Kn: 1600,
      p2Kn: 1600,
    ),
  );
  addTearDown(CombinedFootingProject.resetShared);
  await tester.pumpWidget(appFrame(const CombinedFootingScreen()));
  await tester.pumpAndSettle();
}

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  testWidgets(
    'the strip is above the first section, and names the worst ratio',
    (tester) async {
      await _pump(tester);

      final governing = tester.getRect(find.text('Governing')).top;
      final bearing = tester.getRect(find.text('BEARING')).top;
      expect(governing, lessThan(bearing));

      // The worst of the four, and its name under it, taken from the engine on
      // the seeded footing rather than from the starter's numbers: the strip is
      // right when it prints what the design says, not when it prints 0.998.
      final d = CombinedFootingDesign.tryFrom(
        CombinedFootingProject.shared.input,
      )!;
      final ratios = <String, double>{
        'bearing': d.utilisation,
        'shear, length': d.shearRatioLongitudinal,
        'shear, transverse': d.shearRatioTransverse,
        'punching': d.punchingRatio,
      };
      final worst = ratios.entries.reduce((a, b) => b.value > a.value ? b : a);
      expect(find.text(worst.value.toStringAsFixed(3)), findsWidgets);
      expect(find.text(worst.key), findsOneWidget);
      final over = ratios.values.where((v) => v > 1.0).length;
      expect(
        find.textContaining(
          over == 0
              ? 'All four ratios are within 1.00'
              : '$over of the four ratios are over 1.00',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('every ratio is still in its own section', (tester) async {
    await _pump(tester);
    // The strip is a summary, not a replacement: the four rows that carry the
    // ratios are still where they were, further down the same tab.
    expect(find.text('q max / q allowable'), findsWidgets);
    for (final label in const [
      'q_u / q_cu, length',
      'q_u / q_cu, transverse',
      'q_up / q_cup',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('the strip fits a 360 dp phone at 1.5 text', (tester) async {
    await _pump(tester, scale: 1.5);
    expect(tester.takeException(), isNull);
    final size = tester.getRect(find.text('Size'));
    expect(size.right, lessThanOrEqualTo(360));
  });
}
